package tests;

import kernel.ir.Ir;
import kernel.ir.Anim;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.eval.Eval;

// Three-target replay of an animated document. Prints without Sys so the same
// class runs on eval, node and C++ and the canvas gate can diff the three byte
// streams. The claim: sampling is a pure function of the clock, so an animated
// doc walked through the same deltas reads identically on every target.
class TestAnimThree {
  static final DELTAS = [16, 16, 17, 16, 33, 16, 16, 50, 16, 16, 8, 16];

  // The clock fixture with a linear 0->100 over 0->1000 anim on its text edge.
  static var ANIM = '{"cells":[{"id":"count","init":0,"ty":"int"},{"id":"t","init":0,"ty":"int"}],"clock":"t","edges":[{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"linear"},{"t":1000,"v":100,"ease":"linear"}]}}],"root":{"dir":"v","gap":"within-group","id":"col","k":"stack","kids":[{"content":"0","id":"ms","k":"text","pos":"a0"},{"act":{"a":"incr","cell":"count"},"id":"inc","k":"button","label":"+1","pos":"aG"}]},"v":0}';

  // And the same with a spring, to prove the overshoot samples deterministically.
  static var SPRING = '{"cells":[{"id":"count","init":0,"ty":"int"},{"id":"t","init":0,"ty":"int"}],"clock":"t","edges":[{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"spring(180,12)"},{"t":1000,"v":100,"ease":"linear"}]}}],"root":{"dir":"v","gap":"within-group","id":"col","k":"stack","kids":[{"content":"0","id":"ms","k":"text","pos":"a0"},{"act":{"a":"incr","cell":"count"},"id":"inc","k":"button","label":"+1","pos":"aG"}]},"v":0}';

  static function say(s: String): Void {
    #if js
      js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
      Sys.print(s + "\n");
    #end
  }

  static function slotVal(r: Rt, id: String): String {
    return Eval.slotVal(r, id, SText);
  }

  static function val(r: Rt, c: String): Int {
    return switch Eval.cellVal(r, c) { case VInt(n): n; case _: 0; };
  }

  static function tick(r: Rt, ms: Int): Rt {
    var id = r.app.clock;
    var cur = val(r, id);
    return switch Eval.pulse(r, [{cell: id, val: VInt(cur + ms)}]) {
      case SOk(next): next;
      case SRefusal(rf): throw 'refused: ${rf.render()}';
      case SCheckout(_): r;
      case null: throw "no clock";
    }
  }

  static function replay(bytes: String): Array<String> {
    var rt = Eval.init(switch Parse.parseApp(bytes) {
      case PApp(a): a;
      case PRefusal(r): throw 'doc refused: ${r.render()}';
    });
    var trace = [slotVal(rt, "ms")];
    for (dt in DELTAS) { rt = tick(rt, dt); trace.push(slotVal(rt, "ms")); }
    return trace;
  }

  static function main() {
    say("--- anim replay: linear 0->100/0->1000 ---");
    say(replay(ANIM).join(" "));
    say("--- anim replay: spring(180,12) 0->100/0->1000 ---");
    say(replay(SPRING).join(" "));
  }
}
