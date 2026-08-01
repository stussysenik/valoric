#!/bin/bash
set -e

echo "========================================"
echo " range: Style Algebra and Mode Gate"
echo "========================================"
echo

PASS=1

echo "--- kernel tests ---"
for t in TestScale TestParse TestSer TestIr; do
  # The exit code is the test binary's, never the pipe's: a piped `tail`
  # returns 0 over a crashed run, which read as PASS over a throw.
  out=$(haxe -cp kernel --main tests.$t --interp 2>&1) && rc=0 || rc=1
  echo "$out" | tail -1
  if [ "$rc" -eq 0 ] && ! echo "$out" | grep -qE '(^| )0 failed'; then rc=1; fi
  if [ "$rc" -eq 0 ]; then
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
  for g in type stroke radius elevation measure track weight align family space motion; do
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

echo "--- the display register stays out of chrome ---"
# Ts5..Ts7 are editorial sizes. Chrome is 11/12/14, so a chrome source naming
# a display step is the Face Law split failing as a compile-time fact.
CHROME_DIR=${CHROME_DIR:-ui}
if hits=$(grep -rn -E '\bTs[567]\b' "$CHROME_DIR" --include='*.hx' 2>/dev/null); then
  echo "FAIL: a display step is set in $CHROME_DIR; the chrome register is _2 _1 0 1 2 mono_2 mono_1 mono0"
  echo "$hits" | head -5
  PASS=0
else
  echo "PASS: no display step in $CHROME_DIR"
fi
echo

echo "--- ds/themes/ retirement ---"
# Derived, never asserted in prose: the leg greps for what still reads the
# directory, so it flips to PASS the session the last reader goes — nobody has
# to remember to edit a sentence here.
if [ ! -d ds/themes ]; then
  echo "PASS: ds/themes/ retired"
else
  READERS=$(grep -rl "ds/themes" --include='*.hx' --include='*.sh' \
    ds golem kernel mac sync tasks ui 2>/dev/null | grep -v '^kernel/verify_range.sh$' || true)
  if [ -n "$READERS" ]; then
    echo "NOT PROVEN: ds/themes/ retired — still read by (range task 6, second clause):"
    echo "$READERS" | sed 's/^/            /'
  else
    echo "NOT PROVEN: ds/themes/ retired — no source reads it; the directory is removable"
  fi
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: a mode pack's look — the gate reads that a pack is total over the"
echo "            base groups and varies a non-colour one; whether the four modes read"
echo "            as four designs is an owner review verdict on a served page."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
