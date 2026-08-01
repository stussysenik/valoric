package ui.tests;

import ui.Cam;

// The camera's two claims, measured rather than asserted in a comment: the
// mapping round-trips within one device pixel at every legal zoom, and the range
// is closed by a total function. Both are pure, so this test is the whole proof
// — no served page, no pointer, no frame.
//
// The tolerance is stated in DEVICE pixels because that is the only space in
// which it is a bound at all: at z = 100 one device pixel covers ten scene
// pixels, so a scene-pixel tolerance would be a claim about information that
// was never in the screen coordinate.
class TestCam {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  // Non-zero pans, in both signs and both magnitudes: a mapping that only holds
  // at the origin is the defect this file exists to catch.
  static final PANS: Array<Cam> = [
    {x: 37, y: -91, z: 0}, {x: -640, y: 480, z: 0}, {x: 1234, y: 8, z: 0}
  ];

  static final POINTS = [0, 1, 7, 64, 519, 1000, -8, -333];

  static function main() {
    ladder();
    identity();
    roundTrip();
    clamp();
    anchor();
    rung();
    hitmap();
    fit();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // A closed value set: ordered, bounded by its own constants, and free of the
  // duplicate that would make a keyboard step land twice on one value.
  static function ladder() {
    var l = Cam.LADDER;
    assert(l.length > 0, "the ladder has steps");
    assert(l[0] == Cam.Z_MIN, 'the ladder starts at Z_MIN, got ${l[0]}');
    assert(l[l.length - 1] == Cam.Z_MAX, 'the ladder ends at Z_MAX, got ${l[l.length - 1]}');
    assert(l.indexOf(Cam.Z_ONE) >= 0, "1:1 is a step on the ladder");
    for (i in 1...l.length)
      assert(l[i] > l[i - 1], 'the ladder is ordered at step $i (${l[i - 1]} then ${l[i]})');
    for (z in l)
      assert(z >= Cam.Z_MIN && z <= Cam.Z_MAX, 'ladder step $z is in range');
  }

  // At 1:1 with no pan the mapping is the identity, and a pan alone is a
  // translation by exactly its own value — the two cases a reader can check by
  // hand, so a sign error cannot hide behind the general round trip.
  static function identity() {
    var o: Cam = {x: 0, y: 0, z: Cam.Z_ONE};
    for (p in POINTS) {
      var s = Cam.screen(o, p, p);
      assert(s.x == p && s.y == p, 'identity camera maps $p to itself, got ${s.x},${s.y}');
    }
    var t: Cam = {x: 100, y: -25, z: Cam.Z_ONE};
    var s = Cam.screen(t, 64, 25);
    assert(s.x == 164 && s.y == 0, 'pan translates exactly, got ${s.x},${s.y}');
    var b = Cam.scene(t, 164, 0);
    assert(b.x == 64 && b.y == 25, 'the translation inverts exactly, got ${b.x},${b.y}');
  }

  // scene ∘ screen and screen ∘ scene, over every ladder step × a non-zero pan.
  static function roundTrip() {
    for (z in Cam.LADDER) for (pan in PANS) {
      var c: Cam = {x: pan.x, y: pan.y, z: z};
      for (p in POINTS) for (q in POINTS) {
        var s = Cam.screen(c, p, q);
        var back = Cam.scene(c, s.x, s.y);
        // The scene error is only legal because it is sub-pixel on screen.
        var dx = Math.abs(back.x - p) * z / Cam.Z_ONE;
        var dy = Math.abs(back.y - q) * z / Cam.Z_ONE;
        assert(dx <= 1 && dy <= 1,
          'scene∘screen at z=$z pan=${c.x},${c.y} on $p,$q drifted $dx,$dy device px');

        // The other direction starts from a device pixel, so it is the one that
        // must hold to a device pixel exactly.
        var sc = Cam.scene(c, s.x, s.y);
        var fwd = Cam.screen(c, sc.x, sc.y);
        assert(Math.abs(fwd.x - s.x) <= 1 && Math.abs(fwd.y - s.y) <= 1,
          'screen∘scene at z=$z on device ${s.x},${s.y} drifted to ${fwd.x},${fwd.y}');
      }
    }
  }

  // Above, below and inside: every input lands in range, nothing is refused,
  // and the pan is carried through untouched.
  static function clamp() {
    var ins = [Cam.Z_MIN, 250, Cam.Z_ONE, 4000, Cam.Z_MAX];
    var out = [0, -5, 99, 6401, 99999, -99999];
    for (z in ins.concat(out)) {
      var c = Cam.clamp({x: 12, y: -34, z: z});
      assert(c.z >= Cam.Z_MIN && c.z <= Cam.Z_MAX, 'clamp lands $z in range, got ${c.z}');
      assert(c.x == 12 && c.y == -34, 'clamp leaves the pan alone, got ${c.x},${c.y}');
    }
    for (z in ins) {
      var c = Cam.clamp({x: 0, y: 0, z: z});
      assert(c.z == z, 'clamp is the identity inside the range at $z, got ${c.z}');
    }
    assert(Cam.clamp({x: 0, y: 0, z: 6401}).z == Cam.Z_MAX, "above the range lands on Z_MAX");
    assert(Cam.clamp({x: 0, y: 0, z: 99}).z == Cam.Z_MIN, "below the range lands on Z_MIN");
  }

  // The zoom that holds its point, over every ordered pair of rungs. The anchor
  // is checked as the invariant, not as the formula: the real scene point that
  // was under the device pixel is re-projected through the new camera and must
  // land back on that pixel. It is a real point deliberately — the anchor is
  // where the pointer is, not a lattice cell, so quantising it before the
  // comparison would hide exactly the error being measured.
  static function anchor() {
    var at = [0, 1, 640, 1279, -120];
    for (z0 in Cam.LADDER) for (z1 in Cam.LADDER) for (pan in PANS) {
      var c0: Cam = {x: pan.x, y: pan.y, z: z0};
      for (p in at) {
        var c1 = Cam.zoomAt(c0, p, p, z1);
        assert(c1.z == z1, 'zoomAt adopts a legal z, asked $z1 got ${c1.z}');
        var s = (p - c0.x) * Cam.Z_ONE / z0;         // the scene point under p
        var drawn = c1.x + s * z1 / Cam.Z_ONE;       // where it is drawn after
        assert(Math.abs(drawn - p) <= 1,
          'anchor at $p moved ${drawn - p} device px on $z0 -> $z1 (pan ${c0.x})');
        var sy = (p - c0.y) * Cam.Z_ONE / z0;
        assert(Math.abs(c1.y + sy * z1 / Cam.Z_ONE - p) <= 1,
          'anchor y at $p moved on $z0 -> $z1');
      }
    }
    // At either end of the range the zoom does not move, so neither may the pan:
    // a refused zoom that slid the scene sideways is the visible defect.
    var top: Cam = {x: 55, y: -13, z: Cam.Z_MAX};
    var t = Cam.zoomAt(top, 400, 300, 99999);
    assert(t.x == top.x && t.y == top.y && t.z == Cam.Z_MAX,
      'a zoom past Z_MAX is inert, got ${t.x},${t.y},${t.z}');
    var bot: Cam = {x: 55, y: -13, z: Cam.Z_MIN};
    var b = Cam.zoomAt(bot, 400, 300, 0);
    assert(b.x == bot.x && b.y == bot.y && b.z == Cam.Z_MIN,
      'a zoom past Z_MIN is inert, got ${b.x},${b.y},${b.z}');
  }

  // The keyboard lands on a rung from anywhere, including from a zoom no key
  // produced.
  static function rung() {
    var mid: Cam = {x: 0, y: 0, z: 1200};
    assert(Cam.step(mid, true) == 1500, 'up from 1200 is 1500, got ${Cam.step(mid, true)}');
    assert(Cam.step(mid, false) == 1000, 'down from 1200 is 1000, got ${Cam.step(mid, false)}');
    var back: Cam = {x: 0, y: 0, z: Cam.step(mid, true)};
    assert(Cam.step(back, false) == 1000, "up then down from 1200 returns to 1000");

    var l = Cam.LADDER;
    for (i in 0...l.length) {
      var c: Cam = {x: 0, y: 0, z: l[i]};
      var up = i == l.length - 1 ? Cam.Z_MAX : l[i + 1];
      var dn = i == 0 ? Cam.Z_MIN : l[i - 1];
      assert(Cam.step(c, true) == up, 'up from ${l[i]} is $up, got ${Cam.step(c, true)}');
      assert(Cam.step(c, false) == dn, 'down from ${l[i]} is $dn, got ${Cam.step(c, false)}');
    }
    // Total from a zoom off the ladder and from one outside the range.
    for (z in [101, 999, 1001, 6399, 0, -50, 99999]) {
      var c: Cam = {x: 0, y: 0, z: z};
      for (up in [true, false]) {
        var n = Cam.step(c, up);
        assert(n >= Cam.Z_MIN && n <= Cam.Z_MAX, 'step from $z lands in range, got $n');
        assert(Cam.LADDER.indexOf(n) >= 0, 'step from $z lands on a rung, got $n');
      }
    }
  }

  // The composed claim task 4 makes: a press at a part's DRAWN position returns
  // that part. The old mapping divided the drawn box's width out of the client
  // point, which is the display scale read back off the layout — correct only
  // while the pan is zero. Here the pan is never zero, and the press point is
  // computed by the same `screen` the drawing uses, so a hit that disagrees
  // with the picture fails by name.
  static function hitmap() {
    var parts: Array<ui.Project.Hit> = [
      {id: cast "inc", x: 16, y: 16, w: 96, h: 32},
      {id: cast "cnt", x: 16, y: 96, w: 64, h: 24},
      {id: cast "list", x: 160, y: 240, w: 200, h: 120}
    ];
    for (p in PANS) for (z in Cam.LADDER) {
      var c: Cam = {x: p.x, y: p.y, z: z};
      for (h in parts) {
        // The part's centre, drawn: scene -> device through the camera.
        var d = Cam.screen(c, h.x + Std.int(h.w / 2), h.y + Std.int(h.h / 2));
        var at = Cam.scene(c, d.x, d.y);
        var got = ui.Project.at(parts, at.x, at.y);
        assert(got != null && (got : String) == (h.id : String),
          'press at the drawn centre of ${h.id} under pan ${p.x},${p.y} at z=$z returns it, got $got');
      }
      // A press outside every part is nothing, not the nearest part: the
      // mapping must not fold the miss back onto the scene.
      var far = Cam.screen(c, -4000, -4000);
      var off = Cam.scene(c, far.x, far.y);
      assert(ui.Project.at(parts, off.x, off.y) == null,
        'a press off the scene at z=$z takes nothing');
    }
  }

  // `Fit` framed as an equation with one answer: the box is inside the region
  // with its margin, and no larger legal zoom also achieves that. The second
  // half is what makes it a fit rather than a zoom-out — a heuristic that lands
  // somewhere near the right value passes the first half and fails here.
  static function fit() {
    var boxes = [
      {x: 0, y: 0, w: 390, h: 844},        // a phone frame at the origin
      {x: -120, y: -40, w: 2400, h: 300},  // wide, and left of the origin
      {x: 900, y: 900, w: 24, h: 24},      // small and far out
      {x: 0, y: 0, w: 100000, h: 100000}   // past the bottom of the range
    ];
    for (b in boxes) for (r in [{w: 1280, h: 800}, {w: 400, h: 900}, {w: 96, h: 96}]) {
      var pad = 32;
      var c = Cam.fit(b, r.w, r.h, pad);
      assert(c.z >= Cam.Z_MIN && c.z <= Cam.Z_MAX, 'fit lands in range, got ${c.z}');
      var inside = fits(b, c, r.w, r.h, pad);
      // Only claim containment where the range can express it: a box larger
      // than the region at Z_MIN cannot be framed, and the honest answer there
      // is Z_MIN rather than an illegal zoom.
      if (c.z > Cam.Z_MIN)
        assert(inside, 'fit frames $b in ${r.w}x${r.h}, got $c');
      // Maximality, stated at a resolution the integer arithmetic can carry:
      // one percent more zoom does not fit. A `Fit` that lands a whole percent
      // short is the zoom-out this assertion exists to catch.
      if (inside && c.z < Cam.Z_MAX)
        assert(!fitsAt(b, Std.int(c.z * 101 / 100) + 1, r.w, r.h, pad),
          'no zoom a percent above ${c.z} also frames $b in ${r.w}x${r.h}');
      // Centred: the slack left over is the same on both sides, within the one
      // pixel the integer halving can lose.
      var l = c.x + Std.int(b.x * c.z / Cam.Z_ONE);
      var rr = r.w - (c.x + Std.int((b.x + b.w) * c.z / Cam.Z_ONE));
      assert(Math.abs(l - rr) <= 2, 'fit centres $b horizontally, left $l right $rr');
    }
  }

  // Whether the box, seen through this camera, lies inside the padded region.
  static function fits(b: {x: Int, y: Int, w: Int, h: Int}, c: Cam, vw: Int, vh: Int, pad: Int): Bool {
    var a = Cam.screen(c, b.x, b.y);
    var d = Cam.screen(c, b.x + b.w, b.y + b.h);
    return a.x >= pad && a.y >= pad && d.x <= vw - pad && d.y <= vh - pad;
  }

  // The same question at a zoom the fit did not choose, centred the same way.
  static function fitsAt(b: {x: Int, y: Int, w: Int, h: Int}, z: Int, vw: Int, vh: Int, pad: Int): Bool {
    if (z > Cam.Z_MAX) return false;
    var cx = b.x + Std.int(b.w / 2);
    var cy = b.y + Std.int(b.h / 2);
    var c: Cam = {x: Std.int(vw / 2) - Std.int(cx * z / Cam.Z_ONE),
                  y: Std.int(vh / 2) - Std.int(cy * z / Cam.Z_ONE), z: z};
    return fits(b, c, vw, vh, pad);
  }
}
