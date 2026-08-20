package tests;

import kernel.ir.Anim;
import kernel.ir.Ir;
import Type;

class TestAnimSmoke {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function f(x: Float): Float return Math.round(x * 1000) / 1000;

  static function main() {
    // Ease boundaries
    assert(EaseTools.apply(ELinear, 0.0) == 0.0, "ease 0");
    assert(EaseTools.apply(ELinear, 1.0) == 1.0, "ease 1");
    assert(EaseTools.apply(EaseIn, 0.0) == 0.0, "easein 0");
    assert(EaseTools.apply(EaseInOut, 1.0) == 1.0, "easeinout 1");

    // Non-linear midpoint is not 0.5
    assert(f(EaseTools.apply(EaseIn, 0.5)) != 0.5, "easein midpoint != 0.5");
    assert(f(EaseTools.apply(EaseIn, 0.5)) == 0.25, "easein midpoint = 0.25");

    // Spring overshoots mid-flight (>1) and settles to exactly 1.0 at p=1
    var peak = 0.0;
    var p = 0.0;
    while (p < 1.0) {
      var v = EaseTools.apply(ESpring(180, 12), p);
      if (v > peak) peak = v;
      p += 0.01;
    }
    assert(peak > 1.0, "spring overshoots (peak=" + f(peak) + ")");
    assert(EaseTools.apply(ESpring(180, 12), 1.0) == 1.0, "spring settles to 1.0");

    // Determinism: twice is identical
    assert(EaseTools.apply(ESpring(180, 12), 0.3) == EaseTools.apply(ESpring(180, 12), 0.3), "spring deterministic");

    // sample: holds ends
    var anim: Anim = { keys: [
      { t: 0, v: VInt(0), ease: ELinear },
      { t: 1000, v: VInt(100), ease: ELinear }
    ]};
    assert(Type.enumEq(AnimTools.sample(anim, 0), VInt(0)), "sample holds first");
    assert(Type.enumEq(AnimTools.sample(anim, 1000), VInt(100)), "sample holds last");
    assert(Type.enumEq(AnimTools.sample(anim, -500), VInt(0)), "sample before first");
    assert(Type.enumEq(AnimTools.sample(anim, 5000), VInt(100)), "sample after last");

    // sample: linear midpoint is 50
    assert(Type.enumEq(AnimTools.sample(anim, 500), VInt(50)), "sample linear midpoint 50");

    // sample: non-linear ease is not 50 at the midpoint
    var easeAnim: Anim = { keys: [
      { t: 0, v: VInt(0), ease: EaseIn },
      { t: 1000, v: VInt(100), ease: ELinear }
    ]};
    assert(!Type.enumEq(AnimTools.sample(easeAnim, 500), VInt(50)), "sample easeIn midpoint != 50");

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
