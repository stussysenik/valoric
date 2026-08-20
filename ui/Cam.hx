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

  // The known place: 1:1 with the scene origin at the region's top-left. This
  // is what `100%` sets and what a surface drawn in device pixels already has,
  // so a canvas with no camera of its own passes this rather than a second
  // convention.
  public static function one(): Cam {
    return {x: 0, y: 0, z: Z_ONE};
  }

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

  // The camera that frames `box` inside a region of `vw` x `vh`, with `pad`
  // device pixels of margin on every side, centred. The largest legal `z` that
  // achieves it, so `Fit` is the answer to a question with one answer rather
  // than a heuristic that lands somewhere near it.
  //
  // The zoom is chosen first and the pan is derived from the zoom actually
  // adopted, so at the ends of the range the scene is still centred rather than
  // centred for a zoom that was refused.
  public static function fit(box: {x: Int, y: Int, w: Int, h: Int}, vw: Int, vh: Int, pad: Int): Cam {
    var aw = vw - pad * 2, ah = vh - pad * 2;
    if (aw < 1) aw = 1;
    if (ah < 1) ah = 1;
    var zw = box.w > 0 ? Std.int(aw * Z_ONE / box.w) : Z_MAX;
    var zh = box.h > 0 ? Std.int(ah * Z_ONE / box.h) : Z_MAX;
    var z = zw < zh ? zw : zh;
    if (z < Z_MIN) z = Z_MIN;
    if (z > Z_MAX) z = Z_MAX;
    // The box's centre, in device pixels at the adopted zoom, placed at the
    // region's centre. The offset is where the SCENE origin lands, so the
    // box's own origin is subtracted rather than added.
    var cx = box.x + Std.int(box.w / 2);
    var cy = box.y + Std.int(box.h / 2);
    return {x: Std.int(vw / 2) - rnd(cx * z / Z_ONE),
            y: Std.int(vh / 2) - rnd(cy * z / Z_ONE),
            z: z};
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

  // Pan: add the device-pixel delta to the offset, leave the zoom untouched.
  // Unbounded — a bounded pan cannot frame a part at an edge. This is the
  // one pan: shift+wheel and middle-mouse drag both call it, so the surface
  // has a single pan term and the choice of input is invisible to the document.
  public static function pan(c: Cam, dx: Int, dy: Int): Cam {
    return {x: c.x + dx, y: c.y + dy, z: c.z};
  }

  // The wheel gesture, as a pure camera transform. The surface reads a
  // WheelEvent in a closure bound to the canvas node (Shell.hx); the decision
  // — zoom or pan, by how much, holding which point — is pulled out here so it
  // is unit-testable on --interp and identical on every target.
  //
  // shift is the ONLY modifier that changes the gesture: shift+wheel pans by
  // the dominant axis (the larger magnitude, keeping its sign). Every other
  // modifier (plain, ctrl, alt, meta) zooms by the dominant axis, anchoring
  // at (px, py) so the scene point under the cursor holds to one device pixel.
  public static function wheel(c: Cam, dx: Int, dy: Int, shift: Bool, px: Int, py: Int): Cam {
    var adx = dx < 0 ? -dx : dx;
    var ady = dy < 0 ? -dy : dy;
    if (shift) {
      var delta = adx >= ady ? dx : dy;
      return pan(c, delta, 0);
    } else {
      var delta = adx >= ady ? dx : dy;
      var factor = Math.exp(-delta * 0.000005);
      var z1 = Std.int(c.z * factor);
      if (z1 == c.z) z1 = c.z + (factor > 1 ? 1 : -1);
      return zoomAt(c, px, py, z1);
    }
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

  // The one place the surface asks the browser where a box is. Every hit,
  // overlay, ruler and geometry dump reads the region through this call, so a
  // second mapping between client pixels and the scene cannot exist: the moment
  // two readers disagree about where the region starts, the pointer and the
  // drawing disagree too, and the camera's pan term is what makes that
  // disagreement visible rather than latent.
  #if js
  public static function box(e: js.html.Element): js.html.DOMRect {
    return e.getBoundingClientRect();
  }

  // Client pixels -> the scene, through the region the scene is drawn in. This
  // is `scene` with the region origin subtracted first; the region is the
  // untransformed box, so the camera's translate and scale are divided out by
  // the mapping rather than read back off the layout.
  public static function hit(c: Cam, region: js.html.Element, cx: Float, cy: Float): {x: Int, y: Int} {
    var r = box(region);
    return scene(c, Math.round(cx - r.left), Math.round(cy - r.top));
  }
  #end

  // The single rounding point of the camera. `floor(v + 0.5)` rather than
  // `Math.round` so the halfway case is defined here instead of inherited from
  // a target's library, and so the multiply happens in Float: an Int product
  // would wrap at 32 bits on cpp and promote to a double on js, which is a
  // parity failure that shows up as a frame differing between targets.
  static inline function rnd(v: Float): Int {
    return Math.floor(v + 0.5);
  }
}
