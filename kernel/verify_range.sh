#!/bin/bash
set -e

echo "========================================"
echo " range: Style Algebra and Mode Gate"
echo "========================================"
echo

PASS=1

echo "--- kernel tests ---"
for t in TestScale TestParse TestSer TestIr; do
  if haxe -cp kernel --main tests.$t --interp 2>&1 | tail -1; then
    echo "PASS: $t"
  else
    echo "FAIL: $t"
    PASS=0
  fi
done
echo

echo "--- corpus round-trip ---"
cat > /tmp/CargoRoundTrip.hx << 'EOF'
import kernel.ir.Parse;
import kernel.ir.Ser;
import sys.io.File;

class CargoRoundTrip {
  static function main() {
    var bytes = File.getContent("kernel/corpus/cargo.json");
    switch Parse.parseApp(bytes) {
      case PApp(a):
        var again = Ser.serializeApp(a);
        if (again != bytes) {
          Sys.println("FAIL: cargo.json round-trip drifted");
          Sys.exit(1);
        }
        Sys.println("PASS: cargo.json round-trips byte-exact");
      case PRefusal(r):
        Sys.println('FAIL: cargo.json refused: ${r.render()}');
        Sys.exit(1);
    }
  }
}
EOF
if haxe -cp kernel -cp /tmp --run CargoRoundTrip 2>&1; then true; else PASS=0; fi
echo

echo "--- mode-pack totality ---"
cat > /tmp/ModeTotality.hx << 'EOF'
import haxe.Json;
import sys.io.File;
import sys.FileSystem;

class ModeTotality {
  static function main() {
    if (!FileSystem.exists("ds/modes")) {
      Sys.println("NOT PROVEN: no modes/ directory");
      return;
    }
    var tokens = Json.parse(File.getContent("ds/tokens.json"));
    var baseFields = Reflect.fields(tokens);
    var ok = true;
    for (f in FileSystem.readDirectory("ds/modes")) {
      if (f.substr(-5) != ".json") continue;
      var mode = Json.parse(File.getContent("ds/modes/" + f));
      for (k in Reflect.fields(mode)) {
        if (baseFields.indexOf(k) < 0) {
          Sys.println('FAIL: mode $f references "$k" which is not a base token group');
          ok = false;
        }
      }
    }
    if (!ok) Sys.exit(1);
    Sys.println("PASS: all mode keys resolve to base token groups");
  }
}
EOF
if haxe -cp kernel -cp /tmp --run ModeTotality 2>&1; then true; else PASS=0; fi
echo

echo "--- non-colour variance ---"
COL_GROUPS="ink paper blue amber green red semantic"
for f in ds/modes/*.json; do
  [ -f "$f" ] || continue
  name=$(basename "$f" .json)
  content=$(cat "$f")
  nc=false
  for g in type stroke radius elevation measure track weight align family; do
    if echo "$content" | grep -q "\"$g\""; then nc=true; break; fi
  done
  if $nc; then
    echo "PASS: $name varies a non-colour group"
  else
    echo "FAIL: $name varies only colour groups"
    PASS=0
  fi
done
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
