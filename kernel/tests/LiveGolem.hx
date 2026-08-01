package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Repair;
import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;

// One real request, run by kernel/golem/run.sh and by nothing in verify.sh. It
// prints the provider's bytes and the parser's verdict, and writes nothing: a
// proposal reaches state only through the face's accept path.
class LiveGolem {
  static function main() {
    var key = Sys.getEnv("GOLEM_KEY");
    if (key == null || key == "") { Sys.println("GOLEM_KEY unset"); Sys.exit(1); }

    var said = Sys.args()[0];
    if (said == null) said = "a counter with one button that adds one";

    var g = Reg.of(Cerebras);
    var w = Wires.live(key);
    Sys.println('${Reg.name(g.kind)} ${g.model}');

    // spawn, not create: create collapses a provider fault to empty bytes, and
    // empty bytes read as a grammar refusal at gate 1 — which names the wrong
    // boundary. The live instrument must say which side gave way.
    var made = "";
    Golem.spawn(g, w, said, a -> switch a {
      case ABytes(b): made = b;
      case ANo(r): Sys.println('provider fault: ${r.render()}'); Sys.exit(1);
    });
    Sys.println('bytes: ${made.length}');
    Sys.println(made);

    switch Repair.parseWithRepair(made, Golem.repair(g, w)) {
      case RApp(a, tries): Sys.println('accepted after $tries repair(s)\n${Ser.serializeApp(a)}');
      case RTrail(t): for (r in t) Sys.println('refused ${r.render()}');
    }
  }
}
