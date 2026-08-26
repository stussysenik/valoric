package tests;

import kernel.ir.Ir;
import kernel.ir.Anim;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.eval.Eval;

class TestAnim {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function refuses(bytes: String, gate: Gate, render: String, what: String) {
    switch Parse.parseApp(bytes) {
      case PApp(_): assert(false, '$what: accepted, expected refusal "$render"');
      case PRefusal(r):
        assert(r.gate == gate && r.render() == render,
          '$what\n  got:  ${r.gate} ${r.render()}\n  want: $gate $render');
    }
  }

  static function accepts(bytes: String, what: String): App {
    return switch Parse.parseApp(bytes) {
      case PApp(a): a;
      case PRefusal(r): { assert(false, '$what: refused with ${r.render()}'); throw 'refused'; }
    }
  }

  // The clock-bearing document from the parity golden, verbatim. Proves the
  // change is additive: a clock doc with no anim re-serializes byte-identical.
  static var clockDoc = '{"cells":[{"id":"count","init":0,"ty":"int"},{"id":"t","init":0,"ty":"int"}],"clock":"t","edges":[{"dst":"ms","fn":"show-int","slot":"text","src":"t"}],"root":{"dir":"v","gap":"within-group","id":"col","k":"stack","kids":[{"content":"0","id":"ms","k":"text","pos":"a0"},{"act":{"a":"incr","cell":"count"},"id":"inc","k":"button","label":"+1","pos":"aG"}]},"v":0}';

  static function okStep(s: Stepped): Rt {
    return switch s {
      case SOk(rt): rt;
      case SRefusal(r): throw 'unexpected refusal: ${r.render()}';
      case SCheckout(_): throw 'unexpected checkout';
    }
  }

  static function main() {
    roundTrip();
    refusals();
    evalSamples();
    bezierSample();
    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // The slot shows the sampled value, not the raw clock: a linear 0->100 over
  // 0->1000 at clock 500 reads "50", not "500". A plain (non-animated) clock
  // edge is unchanged and still shows the raw count.
  static function evalSamples() {
    var animDoc = StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"linear"},{"t":1000,"v":100,"ease":"linear"}]}}');
    var rt0 = Eval.init(accepts(animDoc, "eval doc"));
    var rt = okStep(Eval.pulse(rt0, [{cell: "t", val: VInt(500)}]));
    assert(Eval.slotVal(rt, "ms", SText) == "50",
      'animated slot shows sampled value 50 at clock 500, got ${Eval.slotVal(rt, "ms", SText)}');

    // Spring overshoots: at the peak the slot exceeds the final keyframe.
    var springDoc = StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"spring(180,12)"},{"t":1000,"v":100,"ease":"linear"}]}}');
    var s0 = Eval.init(accepts(springDoc, "spring doc"));
    // Sample across the run; the peak must exceed 100.
    var peak = 0;
    for (ms in 0...1001) {
      var sr = okStep(Eval.pulse(s0, [{cell: "t", val: VInt(ms)}]));
      var slot = Eval.slotVal(sr, "ms", SText);
      var n = Std.parseInt(slot == null ? "0" : slot);
      if (n != null && n > peak) peak = n;
    }
    assert(peak > 100, 'spring overshoots the final keyframe (peak=$peak)');

    // A plain clock edge (no anim) is unchanged: shows the raw clock value.
    var plain0 = Eval.init(accepts(clockDoc, "plain clock doc"));
    var plain = okStep(Eval.pulse(plain0, [{cell: "t", val: VInt(500)}]));
    assert(Eval.slotVal(plain, "ms", SText) == "500",
      'plain clock slot shows raw value 500, got ${Eval.slotVal(plain, "ms", SText)}');
  }

  // The additive-only law: existing clock goldens carry no anim key and
  // re-serialize byte-identically.
  static function roundTrip() {
    // Additive-only: a clock doc with no anim re-serializes byte-identical.
    assert(Ser.serializeApp(accepts(clockDoc, "clock doc")) == clockDoc,
      "clock golden round-trips byte-identical (no anim key injected)");

    // An animated edge is serialize-idempotent: the canonical serializer sorts
    // keys, so the stable proof is parse→serialize twice yields the same bytes.
    var animDoc = StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"in"},{"t":1000,"v":100,"ease":"spring(180,12)"},{"t":2000,"v":0,"ease":"linear"}]}}');
    var once = Ser.serializeApp(accepts(animDoc, "animated clock doc"));
    var twice = Ser.serializeApp(accepts(once, "re-parsed animated doc"));
    assert(once == twice, "animated clock doc is serialize-idempotent");
    // And the anim key + spring string survive the round trip intact.
    assert(StringTools.contains(once, '"anim"'), "serialized doc carries the anim key");
    assert(StringTools.contains(once, '"spring(180,12)"'), "serialized doc carries the spring string");

    // A bezier keyframe parses to the EBezier constructor and the wire string
    // survives serialize→parse byte-stable, same comma-joined law as spring.
    var bezDoc = StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"bezier(0.42,0,0.58,1)"},{"t":1000,"v":100,"ease":"linear"}]}}');
    var bezOnce = Ser.serializeApp(accepts(bezDoc, "bezier clock doc"));
    var bezTwice = Ser.serializeApp(accepts(bezOnce, "re-parsed bezier doc"));
    assert(bezOnce == bezTwice, "bezier doc is serialize-idempotent");
    assert(StringTools.contains(bezOnce, '"bezier(0.42,0,0.58,1)"'), "serialized doc carries the bezier string");

    // Ease wire names parse back to the same constructor.
    var a = accepts(animDoc, "animated clock doc (ease read)");
    var ease0 = a.edges[0].anim.keys[0].ease;
    var ease1 = a.edges[0].anim.keys[1].ease;
    assert(Type.enumEq(ease0, EaseIn), "first keyframe ease parses to EaseIn");
    assert(Type.enumEq(ease1, ESpring(180, 12)), "second keyframe ease parses to ESpring(180,12)");

    var bez = accepts(bezDoc, "bezier clock doc (ease read)");
    assert(Type.enumEq(bez.edges[0].anim.keys[0].ease, EBezier(0.42, 0, 0.58, 1)),
      "bezier ease parses to EBezier(0.42,0,0.58,1)");
  }

  // The slot value is the eased sample: at clock 500 the bezier-eased doc
  // shows round(100 * apply(EBezier,0.5)), not the raw clock and not the
  // linear 50.
  static function bezierSample() {
    var bezDoc = StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"bezier(0.25,0.1,0.25,1)"},{"t":1000,"v":100,"ease":"linear"}]}}');
    var b0 = Eval.init(accepts(bezDoc, "bezier eval doc"));
    var br = okStep(Eval.pulse(b0, [{cell: "t", val: VInt(500)}]));
    var want = Math.round(100 * EaseTools.apply(EBezier(0.25, 0.1, 0.25, 1), 0.5));
    var got = Eval.slotVal(br, "ms", SText);
    assert(got == Std.string(want),
      'bezier slot shows the eased sample $want at clock 500, got $got');
    assert(want != 50, "the sampled bezier midpoint is distinguishable from linear");
  }

  // Gate 2 refuses an anim that violates any of the five rules.
  static function refusals() {
    // non-clock edge: anim on a data-cell edge.
    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"count","anim":{"keys":[{"t":0,"v":0,"ease":"linear"},{"t":100,"v":1,"ease":"linear"}]}}'),
      G2Graph, 'edges[0].anim: animation is a function of the clock; edge "edges[0]" sources cell "count", not the clock',
      "anim on a non-clock edge");

    // <2 keys.
    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"linear"}]}}'),
      G2Graph, 'edges[0].anim: an animation names two or more keyframes, found 1',
      "anim with one keyframe");

    // unordered keys.
    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":100,"v":0,"ease":"linear"},{"t":0,"v":1,"ease":"linear"}]}}'),
      G2Graph, 'edges[0].anim: keyframes are not strictly increasing (100 -> 0)',
      "anim with unordered keyframes");

    // non-VInt keyframe value.
    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":"x","ease":"linear"},{"t":100,"v":1,"ease":"linear"}]}}'),
      G2Graph, 'edges[0].anim[0].v: keyframes hold integer values, found str',
      "anim with a string keyframe value");

    // λ that does not accept TInt (upper wants TStr) — trips the generic
    // fn-versus-source-type check, since the clock cell is TInt and the sampled
    // value is an int.
    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"upper","slot":"label","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"linear"},{"t":100,"v":1,"ease":"linear"}]}}'),
      G2Graph, 'edges[0].fn: upper wants a str source, cell "t" holds int',
      "anim with a λ that rejects TInt");

    // bezier: wrong arity, x outside [0,1], non-number coordinate.
    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"bezier(0.42,0,0.58)"},{"t":1000,"v":100,"ease":"linear"}]}}'),
      G1Shape, 'edges[0].anim[0].ease: bezier expects "bezier(x1,y1,x2,y2)"',
      "bezier with three coordinates");

    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"bezier(1.5,0,0.58,1)"},{"t":1000,"v":100,"ease":"linear"}]}}'),
      G1Shape, 'edges[0].anim[0].ease: bezier x1/x2 must lie in [0,1]; y may overshoot',
      "bezier with x1 outside [0,1]");

    refuses(StringTools.replace(clockDoc,
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"bezier(a,0,0.58,1)"},{"t":1000,"v":100,"ease":"linear"}]}}'),
      G1Shape, 'edges[0].anim[0].ease: bezier coordinates must be numbers',
      "bezier with a non-number coordinate");
  }
}
