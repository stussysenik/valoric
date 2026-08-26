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

    // Bezier boundaries are exact and identity control points stay linear
    assert(EaseTools.apply(EBezier(0, 0, 1, 1), 0.0) == 0.0, "bezier 0");
    assert(EaseTools.apply(EBezier(0, 0, 1, 1), 1.0) == 1.0, "bezier 1");
    assert(f(EaseTools.apply(EBezier(0, 0, 1, 1), 0.3)) == 0.3, "identity bezier is linear");
    assert(f(EaseTools.apply(EBezier(0, 0, 1, 1), 0.72)) == 0.72, "identity bezier is linear past half");

    // A symmetric S-curve passes through the centre: mirrored control points
    // make x(s)=0.5 land on y(s)=0.5 exactly.
    assert(f(EaseTools.apply(EBezier(0.42, 0, 0.58, 1), 0.5)) == 0.5, "symmetric bezier midpoint = 0.5");
    assert(f(EaseTools.apply(EBezier(0.25, 0.1, 0.25, 1), 0.5)) != 0.5, "asymmetric bezier midpoint != 0.5");

    // Monotone non-decreasing in progress for x-restricted control points.
    var prev = -1.0;
    var mono = true;
    var q = 0.0;
    while (q <= 1.0) {
      var v = EaseTools.apply(EBezier(0.25, 0.1, 0.25, 1), q);
      if (v < prev) mono = false;
      prev = v;
      q += 0.01;
    }
    assert(mono, "classic ease is monotone non-decreasing");

    // Y control points outside [0,1] overshoot mid-flight, settle to 1.0.
    var bpeak = 0.0;
    var bp = 0.0;
    while (bp < 1.0) {
      var v = EaseTools.apply(EBezier(0.5, -1, 0.5, 2), bp);
      if (v > bpeak) bpeak = v;
      bp += 0.01;
    }
    assert(bpeak > 1.0, "bezier overshoots (peak=" + f(bpeak) + ")");
    assert(EaseTools.apply(EBezier(0.5, -1, 0.5, 2), 1.0) == 1.0, "bezier settles to 1.0");
    assert(EaseTools.apply(EBezier(0.5, -1, 0.5, 2), 0.0) == 0.0, "bezier departs 0.0");

    // Determinism: twice is identical
    assert(EaseTools.apply(EBezier(0.25, 0.1, 0.25, 1), 0.3) ==
      EaseTools.apply(EBezier(0.25, 0.1, 0.25, 1), 0.3), "bezier deterministic");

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
