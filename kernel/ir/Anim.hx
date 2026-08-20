package kernel.ir;

import kernel.ir.Ir;

// Motion over time is data on the clock edge, never a property of a node.
// An `Anim` is an ordered list of keyframes; `Anim.sample(anim, ms)` is the
// single pure function that maps clock-ms to a property value. Sampling is a
// function of progress (motion.dev's model), not a per-frame physics step, so
// replay is deterministic on every target.

// A keyframe states its time, the value it holds, and the easing that carries
// the property from this keyframe to the next. The easing belongs to the lower
// keyframe — motion is named by where it departs from, not where it lands.
@:structInit class Key {
  public var t: Int; // ms; strictly increasing across the keyframe list
  public var v: Val; // VInt only; gate 2 refuses any other
  public var ease: Ease;
}

@:structInit class Anim {
  public var keys: Array<Key>;
}

// The closed easing set. Every easing is a pure function of normalized
// progress p in [0,1] returning the eased progress; total over the enum and
// deterministic — no wall clock, no accumulated velocity. The spring is the
// damped-harmonic closed form sampled over progress, so it is stateless and
// replayable (it overshoots mid-flight and settles to 1.0 at p == 1.0).
enum Ease {
  ELinear;
  EaseIn;
  EaseOut;
  EaseInOut;
  ESpring(stiffness: Float, damping: Float);
}

class EaseTools {
  // Pure and total. The two boundary short-circuits are what make the spring
  // settle to exactly 1.0 at p == 1.0 (the closed form only asymptotes there):
  // p <= 0 departs the origin, p >= 1 has arrived.
  public static function apply(e: Ease, p: Float): Float {
    if (p <= 0.0) return 0.0;
    if (p >= 1.0) return 1.0;
    return switch (e) {
      case ELinear:
        p;
      case EaseIn:
        p * p;
      case EaseOut:
        1.0 - (1.0 - p) * (1.0 - p);
      case EaseInOut:
        if (p < 0.5) 2.0 * p * p
        else 1.0 - Math.pow(-2.0 * p + 2.0, 2.0) / 2.0;
      case ESpring(stiffness, damping):
        spring(p, stiffness, damping);
    }
  }

  // Damped harmonic oscillator sampled over normalized progress. Ported from
  // motionone's spring generator: from=0, to=1, velocity=0. Underdamped
  // (dampingRatio < 1) is the overshooting case; the overdamped closed form
  // covers critical and heavy damping. The formula returns the eased progress,
  // which may exceed [0,1] mid-flight — that overshoot is correct spring
  // behaviour and is NOT clamped.
  static function spring(p: Float, stiffness: Float, damping: Float): Float {
    var mass: Float = 1.0;
    var w0: Float = Math.sqrt(stiffness / mass);
    var zeta: Float = damping / (2.0 * Math.sqrt(stiffness * mass));
    var from: Float = 0.0;
    var to: Float = 1.0;
    var delta: Float = to - from;
    if (zeta < 1.0) {
      var wd: Float = w0 * Math.sqrt(1.0 - zeta * zeta);
      return to - Math.exp(-zeta * w0 * p) *
        (((zeta * w0 * delta) / wd) * Math.sin(wd * p) + delta * Math.cos(wd * p));
    }
    var r0: Float = -w0 * (zeta - Math.sqrt(zeta * zeta - 1.0));
    var r1: Float = -w0 * (zeta + Math.sqrt(zeta * zeta - 1.0));
    var a: Float = (0.0 - delta * r1) / (r0 - r1);
    return to - (a * Math.exp(r0 * p) + (delta - a) * Math.exp(r1 * p));
  }
}

class AnimTools {
  // The value the animated property holds at `ms`, as VInt. Holds the ends
  // (first keyframe before it, last after it), otherwise eased integer lerp by
  // the lower keyframe's easing. A spring or overshooting easing may carry the
  // value outside the two keyframes' range — correct, not clamped.
  public static function sample(anim: Anim, ms: Int): Val {
    var keys = anim.keys;
    if (ms <= keys[0].t) return keys[0].v;
    var last = keys[keys.length - 1];
    if (ms >= last.t) return last.v;
    var i = 0;
    while (i < keys.length - 1 && keys[i + 1].t <= ms) i++;
    var a = keys[i];
    var b = keys[i + 1];
    var span = b.t - a.t;
    var p = span == 0 ? 0.0 : (ms - a.t) / span;
    var e = EaseTools.apply(a.ease, p);
    var av = switch (a.v) { case VInt(v): v; case _: 0; };
    var bv = switch (b.v) { case VInt(v): v; case _: 0; };
    return VInt(Math.round(av + (bv - av) * e));
  }
}
