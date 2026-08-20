package;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.ir.Ir.Parsed;

// Validate.hx — the template gate checker.
//
// A template is held to the same gate a runtime mount is: it must parse clean
// through kernel.ir.Parse.parseApp (gate 1 shape + gate 2 graph). That is the
// pass/fail criterion. Byte-exact round-tripping through Ser is *not* the gate
// — Ser re-sorts kids by pos and canonicalizes key order, so a well-formed
// template whose kids are merely unsorted still mounts fine. Validate therefore
// reports Ser idempotence as a signal, not a failure: `idem=false` means "kids
// out of pos order; re-run tasks/Templates to regenerate" rather than "broken".
//
//   haxe -cp kernel -cp templates --main Validate --interp
//
// Run from the repository root; every path is relative to it.

class Validate {
  static function main() {
    var names = sys.FileSystem.readDirectory("templates").filter(n -> StringTools.endsWith(n, ".json"));
    names.sort(Reflect.compare);
    var pass = 0, fail = 0, unsorted = 0;
    for (n in names) {
      var bytes = sys.io.File.getContent('templates/$n');
      switch (Parse.parseApp(bytes)) {
        case PApp(app):
          var rt = Ser.serializeApp(app);
          switch (Parse.parseApp(rt)) {
            case PApp(app2):
              var rt2 = Ser.serializeApp(app2);
              var idem = rt == rt2;
              if (!idem) unsorted++;
              Sys.println('PASS $n (${bytes.length}b${idem ? "" : "  ser-idem=false (kids unsorted)"})');
              pass++;
            case PRefusal(r):
              // Ser emitted something the parse gate refuses — a Ser bug, since
              // it just serialized a gate-clean app. Report as a failure.
              Sys.println('FAIL $n: ser-output refused ${r.gate} at ${r.path}: ${r.msg}');
              fail++;
          }
        case PRefusal(r):
          Sys.println('FAIL $n: refused gate ${r.gate} at ${r.path}: ${r.msg}');
          fail++;
      }
    }
    Sys.println('$pass passed, $fail failed (${unsorted} unsorted)');
    if (fail > 0) Sys.exit(1);
  }
}
