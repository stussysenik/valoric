package ui;

// The view onto the scene, as a value.
//
// A canvas that scales its own box in CSS has a display size and no camera:
// there is no term a pan could be written in, so a guide, an alignment, or a
// hit under a panned pointer has no coordinate to stand in. This is the
// scene/screen split every retained renderer carries — the scene is authored in
// its own units, and the view is a transform applied when the scene is
// submitted — held here as one value and two pure functions.
//
// `x`/`y` is where the scene's origin sits inside the region, in DEVICE pixels.
// `z` is the zoom in per-mille of 1:1, so 1000 is 100% and the resolution at the
// pointer is 0.1%. Per-mille rather than a float percent because the legal value
// set must be nameable: an `Int` in a closed range is one, a float is not, and
// the same requirement is why the value is session state that never reaches the
// ledger.
//
// The offset is device pixels rather than scene pixels because the pan quantum
// is then one device pixel at every zoom, which is what makes the anchored zoom
// hold its point to the one-device-pixel bound the gate measures. A scene-pixel
// offset quantises the scene origin to `z / 1000` device pixels — 6.4 of them at
// 640% — so the anchor would drift by half of that however the arithmetic is
// written. The cost is the mirror case: below 1:1 the pan lands on multiples of
// `1000 / z` scene pixels, which nothing requires, because position resolution
// belongs to the document's lattice and the camera is only a view of it.
//
// Nothing here reads the DOM. The mapping is therefore testable on `--interp`
// and identical on every target, which is what lets the gate compare a drawn
// frame across interp, js and cpp.
@:structInit class Cam {
  public var x: Int;
  public var y: Int;
  public var z: Int;

  public static final Z_MIN = 100;    // 10%
  public static final Z_MAX = 6400;   // 640%
  public static final Z_ONE = 1000;   // 1:1 — the divisor of both mappings

  // Where the keyboard lands. Any integer `z` in range stays legal, so a pinch
  // or a scrub is not quantised; the ladder exists because a key press must
  // reach a known place, and the steps are dense where the work happens (100%
  // to 200%) rather than uniform.
  public static final LADDER: Array<Int> = [
    100, 125, 167, 250, 333, 500, 667, 1000, 1500, 2000, 3000, 4000, 6400
  ];

  // Scene point -> device pixels inside the region. The offset is added after
  // the scale and outside the rounding, so it stays exact however far the camera
  // travels: a pan accumulates no error at all, and only the scale rounds.
  public static function screen(c: Cam, x: Int, y: Int): {x: Int, y: Int} {
    var s = c.z / Z_ONE;
    return {x: c.x + rnd(x * s), y: c.y + rnd(y * s)};
  }

  // Device pixels inside the region -> scene point: `screen` inverted, to within
  // one device pixel. Exact inversion is not available at every `z` — below 1:1
  // many scene pixels share one device pixel, and those lost bits are why the
  // tolerance is stated in device pixels rather than scene ones.
  public static function scene(c: Cam, x: Int, y: Int): {x: Int, y: Int} {
    var s = Z_ONE / c.z;
    return {x: rnd((x - c.x) * s), y: rnd((y - c.y) * s)};
  }

  // The zoom that holds its point: after it, the scene point under the device
  // pixel `px`/`py` is the one that was under it before. Solving
  // `(p - c) / z0 == (p - c') / z1` for the new offset gives the correction
  // below, which is the spec's equation and rounds exactly once.
  //
  // `z1` is brought into range first, so the correction is computed against the
  // zoom actually adopted: at the end of the range the zoom does not move and
  // neither does the pan, rather than the pan sliding under a zoom that was
  // refused.
  public static function zoomAt(c: Cam, px: Int, py: Int, z1: Int): Cam {
    var z = clamp({x: c.x, y: c.y, z: z1}).z;
    var s = z / c.z;
    return {x: px - rnd((px - c.x) * s), y: py - rnd((py - c.y) * s), z: z};
  }

  // The next rung above or below the camera's current zoom. Total from any `z`,
  // including one no key produced: a pinch leaves the zoom between two rungs,
  // and the next press lands on the rung, not on `z` plus a step. At either end
  // the answer is that end — an act with nothing left to do returns the value it
  // was given.
  public static function step(c: Cam, up: Bool): Int {
    if (up) {
      for (z in LADDER) if (z > c.z) return z;
      return Z_MAX;
    }
    var i = LADDER.length;
    while (i-- > 0) if (LADDER[i] < c.z) return LADDER[i];
    return Z_MIN;
  }

  // The camera with `z` brought into range. Total and silent: an act that
  // arrives at the end of the range has nothing left to do, and a refusal for
  // an act that did nothing is noise. The pan is untouched — the scene is
  // unbounded, because a bounded pan cannot frame a part that sits at an edge.
  public static function clamp(c: Cam): Cam {
    var z = c.z < Z_MIN ? Z_MIN : (c.z > Z_MAX ? Z_MAX : c.z);
    return {x: c.x, y: c.y, z: z};
  }

  // The single rounding point of the camera. `floor(v + 0.5)` rather than
  // `Math.round` so the halfway case is defined here instead of inherited from
  // a target's library, and so the multiply happens in Float: an Int product
  // would wrap at 32 bits on cpp and promote to a double on js, which is a
  // parity failure that shows up as a frame differing between targets.
  static inline function rnd(v: Float): Int {
    return Math.floor(v + 0.5);
  }
}
