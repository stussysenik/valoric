package tests;

import kernel.ir.Ir;
import kernel.eval.Eval;

// A scripted 20-step interaction over the kitchen app. Pure: no IO, no clock —
// so its lines are byte-identical on every target. Refused steps keep the
// previous snapshot, which is itself part of what the trace proves.
class Trace {
  public static function run(): Array<String> {
    var rt = Eval.init(Fix.kitchen());
    var out = ['00 init ok ${Eval.renderView(rt)}'];

    var steps: Array<{name: String, go: Rt->Stepped}> = [
      {name: "press inc", go: r -> Eval.press(r, "inc")},
      {name: "press tog", go: r -> Eval.press(r, "tog")},
      {name: "edit in a", go: r -> Eval.edit(r, "in", "a")},
      {name: "press put", go: r -> Eval.press(r, "put")},
      {name: "pulse s=z", go: r -> Eval.pulse(r, [{cell: "s", val: VStr("z")}])},
      {name: "press t1", go: r -> Eval.press(r, "t1")},
      {name: "edit tog", go: r -> Eval.edit(r, "tog", "x")},
      {name: "pulse zz", go: r -> Eval.pulse(r, [{cell: "zz", val: VInt(1)}])},
      {name: "pulse n=str", go: r -> Eval.pulse(r, [{cell: "n", val: VStr("nope")}])},
      {name: "press tog", go: r -> Eval.press(r, "tog")},
      {name: "press inc", go: r -> Eval.press(r, "inc")},
      {name: "edit in empty", go: r -> Eval.edit(r, "in", "")},
      {name: "pulse b=false", go: r -> Eval.pulse(r, [{cell: "b", val: VBool(false)}])},
      {name: "press put", go: r -> Eval.press(r, "put")},
      {name: "press row", go: r -> Eval.press(r, "row")},
      {name: "edit t4", go: r -> Eval.edit(r, "t4", "x")},
      {name: "press zz", go: r -> Eval.press(r, "zz")},
      {name: "pulse n=-5", go: r -> Eval.pulse(r, [{cell: "n", val: VInt(-5)}])},
      {name: "press inc", go: r -> Eval.press(r, "inc")},
      {name: "edit in end", go: r -> Eval.edit(r, "in", "end")}
    ];

    for (i in 0...steps.length) {
      var n = i + 1;
      var tag = (n < 10 ? '0$n' : '$n') + " " + steps[i].name;
      switch steps[i].go(rt) {
        case SOk(next):
          rt = next;
          out.push('$tag ok ${Eval.renderView(rt)}');
        case SCheckout(list):
          out.push('$tag checkout $list');
        case SRefusal(r):
          out.push('$tag no ${r.gate == G1Shape ? "g1" : "g2"} ${r.render()}');
      }
    }
    return out;
  }
}
