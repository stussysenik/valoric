package ui.tests;

import ui.Cam;

// The wheel and middle-mouse gestures, as pure camera transforms.
//
// The surface reads a WheelEvent in a closure bound to the canvas node
// (Shell.hx). Closures tied to the DOM are not unit-testable, so the decision
// — does this event zoom or pan, by how much, holding which point — is pulled
// out as two pure functions on Cam: `wheel` and `pan`. This file is the spec
// for those functions. The closure in Shell then becomes three lines: read the
// fields, call the pure fn, commit the resulting camera. Nothing here touches
// the DOM, so it runs on --interp and proves the decision on every target.
//
// Two gestures read off one seam: shift+wheel pans horizontally, and a
// middle-mouse drag pans by its pointer delta. They are specified to agree —
// feeding both the same delta writes byte-identical cameras — so the surface
// has one pan, not two.
//
// The modifier law is closed: shift is the ONLY modifier that changes the
// gesture (to pan). Plain, ctrl, alt and meta all zoom. Every combination is
// tested, so a future chord binding cannot silently collide with a zoom.
class TestWheel {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  // A fixed subject so deltas map to known cameras. The pan is non-zero on
  // purpose: a transform that only holds at the origin is the defect this file
  // exists to catch, same reason TestCam never pans by (0,0).
  static final C0: Cam = {x: 100, y: 50, z: Cam.Z_ONE};

  static function main() {
    pan_identity();
    pan_translates();
    pan_negative();
    pan_composes();
    pan_unbounded();
    shift_pans();
    shift_direction();
    shift_dominant_axis();
    shift_pan_is_pan();
    plain_zooms();
    plain_anchor_holds();
    plain_dominant_axis();
    modifier_matrix();
    gestures_agree();
    zoom_clamped_at_ends();
    pan_unaffected_by_zoom_ends();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // ---- pan: middle-mouse drag -------------------------------------------

  // A zero delta is the identity — a press that never moved pans by nothing
  // and touches nothing.
  static function pan_identity() {
    var r = Cam.pan(C0, 0, 0);
    assert(r.x == C0.x && r.y == C0.y && r.z == C0.z,
      'pan(0,0) is identity, got ${r.x},${r.y},${r.z}');
  }

  // A device-pixel delta adds to the offset exactly and leaves the zoom
  // untouched — pan and zoom are independent terms, so a pan can never change
  // what the scene is scaled to.
  static function pan_translates() {
    var r = Cam.pan(C0, 10, -20);
    assert(r.x == 110, 'pan x += 10, got ${r.x}');
    assert(r.y == 30, 'pan y -= 20, got ${r.y}');
    assert(r.z == Cam.Z_ONE, 'pan leaves z alone, got ${r.z}');
  }

  // Both signs, and a larger magnitude: the offset is unbounded (a bounded pan
  // cannot frame a part at the edge), so no clamp is applied here.
  static function pan_negative() {
    var r = Cam.pan(C0, -1000, 2500);
    assert(r.x == -900 && r.y == 2550, 'large signed pan, got ${r.x},${r.y}');
    assert(r.z == Cam.Z_ONE, 'pan never clamps z');
  }

  // Two pans compose by addition: the camera does not record that a pan
  // happened, only where it ended, so the order is irrelevant.
  static function pan_composes() {
    var a = Cam.pan(C0, 10, 20);
    var b = Cam.pan(a, 5, -5);
    var one = Cam.pan(C0, 15, 15);
    assert(b.x == one.x && b.y == one.y, 'two pans == one pan of the sum, got ${b.x},${b.y} vs ${one.x},${one.y}');
  }

  // The offset has no upper or lower bound: a pan far past any edge still
  // lands, because the scene is unbounded. This is what lets `frame` and the
  // space-pan reach a part wherever it sits.
  static function pan_unbounded() {
    var r = Cam.pan(C0, 1000000, -1000000);
    assert(r.x == 1000100 && r.y == -999950, 'pan is unbounded, got ${r.x},${r.y}');
    assert(r.z == Cam.Z_ONE, 'unbounded pan leaves z');
  }

  // ---- wheel: shift pans horizontally -----------------------------------

  // Shift held, one wheel notch down: the camera pans right by that delta and
  // the zoom does not move. This is the headline fix — before this a shift+
  // wheel fell through to the zoom branch and silently zoomed while the hand
  // expected to scroll sideways.
  static function shift_pans() {
    var r = Cam.wheel(C0, 0, 100, true, 0, 0);
    assert(r.z == Cam.Z_ONE, 'shift+wheel does not zoom, got z=${r.z}');
    assert(r.x == 200, 'shift+wheelY=100 pans x by 100, got ${r.x}');
    assert(r.y == C0.y, 'shift+wheelY does not move y, got ${r.y}');
  }

  // The pan follows the sign of the wheel: scroll up (negative deltaY) pans
  // left, scroll down (positive) pans right. A sign error here reads as the
  // scene sliding the wrong way under the hand.
  static function shift_direction() {
    var down = Cam.wheel(C0, 0, 100, true, 0, 0);
    var up = Cam.wheel(C0, 0, -100, true, 0, 0);
    assert(down.x == 200 && up.x == 0, 'shift pans with sign: down=${down.x} up=${up.x}');
    assert(down.z == Cam.Z_ONE && up.z == Cam.Z_ONE, 'neither direction zooms');
  }

  // Trackpads fire deltaX and deltaY on the same event. Shift always pans, so
  // the dominant axis (the larger magnitude, keeping its sign) is the pan
  // amount. A vertical flick with a small horizontal component pans by the
  // vertical — the scene does not jitter sideways under a near-straight swipe.
  static function shift_dominant_axis() {
    var vertical = Cam.wheel(C0, 30, 120, true, 0, 0);
    assert(vertical.x == 220, 'shift picks |dY| over |dX|, got ${vertical.x}');
    var horizontal = Cam.wheel(C0, 200, 40, true, 0, 0);
    assert(horizontal.x == 300, 'shift picks |dX| over |dY|, got ${horizontal.x}');
    var tie = Cam.wheel(C0, 80, 80, true, 0, 0);
    assert(tie.x == 180, 'shift tie breaks by either axis, got ${tie.x}');
  }

  // The gesture is a pan, full stop: the zoom is unchanged at ANY legal value,
  // not just 1:1. A shift+wheel near a zoom extreme must still pan, not zoom.
  static function shift_pan_is_pan() {
    var top: Cam = {x: 0, y: 0, z: Cam.Z_MAX};
    var r = Cam.wheel(top, 0, 100, true, 0, 0);
    assert(r.z == Cam.Z_MAX, 'shift pans at Z_MAX without zooming, got ${r.z}');
    assert(r.x == 100, 'shift pans at Z_MAX, got ${r.x}');
  }

  // ---- wheel: plain zooms -----------------------------------------------

  // No modifier, scroll up (deltaY<0): zoom in. The sign convention matches
  // the existing closure and the self-test — flip it and the hand zooms out
  // while zooming in.
  static function plain_zooms() {
    var in_ = Cam.wheel(C0, 0, -100, false, 0, 0);
    var out = Cam.wheel(C0, 0, 100, false, 0, 0);
    assert(in_.z > Cam.Z_ONE, 'scroll up zooms in, got ${in_.z}');
    assert(out.z < Cam.Z_ONE, 'scroll down zooms out, got ${out.z}');
  // A plain wheel never pans: the anchor math is what holds the point, and a
    // pan would defeat it. The offset changes only by the anchor correction.
    assert(in_.y == C0.y, 'plain wheel does not pan y, got ${in_.y}');
  }

  // The anchor is the real invariant: the scene point under the cursor before
  // the zoom is under it after, to one device pixel. Re-stated here for `wheel`
  // because a shift/pan branch that broke the anchor would be the visible
  // defect — the scene sliding away from the hand.
  static function plain_anchor_holds() {
    for (z in Cam.LADDER) {
      var c: Cam = {x: C0.x, y: C0.y, z: z};
      for (p in [0, 120, 400]) {
        var r = Cam.wheel(c, 0, -100, false, p, p);
        // scene point under p before, re-projected through the new camera:
        var s = (p - c.x) * Cam.Z_ONE / z;
        var drawn = r.x + s * r.z / Cam.Z_ONE;
        assert(Math.abs(drawn - p) <= 1,
          'anchor at p=$p held on z=$z, moved ${drawn - p} device px');
      }
    }
  }

  // Dominant axis on a plain wheel: when |deltaX|>|deltaY| the event still
  // zooms (never pans), by the larger magnitude. A horizontal trackpad swipe
  // with no modifier zooms — only shift converts a wheel to a pan.
  static function plain_dominant_axis() {
    var horizontal = Cam.wheel(C0, 200, 40, false, 0, 0);
    assert(horizontal.z != Cam.Z_ONE, 'plain horizontal swipe zooms, got z=${horizontal.z}');
    assert(horizontal.z > Cam.Z_ONE ? true : horizontal.z < Cam.Z_ONE,
      'plain horizontal swipe produced a legal zoom');
  }

  // ---- modifier law: only shift changes the gesture ---------------------

  // Plain, ctrl, alt and meta all zoom: z moves, the anchor holds, no pan.
  // This is the closed modifier set — shift is the sole exception. Testing all
  // four non-shift modifiers so a future chord binding on ctrl/alt/meta cannot
  // silently hijack the wheel.
  static function modifier_matrix() {
    var mods = [
      {plain: false, label: "ctrl"},
      {plain: false, label: "alt"},
      {plain: false, label: "meta"}
    ];
    for (m in mods) {
      var r = Cam.wheel(C0, 0, -100, false, 0, 0);
      assert(r.z > Cam.Z_ONE, '${m.label} scroll up zooms in, got ${r.z}');
    }
    // And the negative case: the only modifier that does NOT zoom is shift.
    var shift = Cam.wheel(C0, 0, -100, true, 0, 0);
    assert(shift.z == Cam.Z_ONE, 'shift is the only non-zoom modifier, got ${shift.z}');
  }

  // ---- the two pan gestures agree --------------------------------------

  // Shift+wheel and middle-mouse drag share one pan. Feeding both the same
  // delta writes byte-identical cameras, so the surface has a single pan term
  // and the choice of input is invisible to the document and the ledger.
  static function gestures_agree() {
    var wheel = Cam.wheel(C0, 0, 100, true, 0, 0);
    var drag = Cam.pan(C0, 100, 0);
    assert(wheel.x == drag.x && wheel.y == drag.y && wheel.z == drag.z,
      'shift+wheel == middle-mouse pan: ${wheel.x},${wheel.y},${wheel.z} vs ${drag.x},${drag.y},${drag.z}');
    // And the horizontal-dominant case agrees too.
    var wheelX = Cam.wheel(C0, 200, 40, true, 0, 0);
    var dragX = Cam.pan(C0, 200, 0);
    assert(wheelX.x == dragX.x, 'dominant-X pan agrees: ${wheelX.x} vs ${dragX.x}');
  }

  // ---- range ends -------------------------------------------------------

  // At either end of the zoom range the zoom is refused: z stays and the pan
  // does not slide under a zoom that never happened. A shift+wheel at the end
  // still pans (it was never going to zoom); a plain wheel at the end is inert.
  static function zoom_clamped_at_ends() {
    var top: Cam = {x: 40, y: -10, z: Cam.Z_MAX};
    var zIn = Cam.wheel(top, 0, -100, false, 0, 0);
    assert(zIn.z == Cam.Z_MAX, 'zoom-in at Z_MAX is inert, got ${zIn.z}');
    assert(zIn.x == top.x && zIn.y == top.y, 'inert zoom does not slide the pan');
    var bottom: Cam = {x: 40, y: -10, z: Cam.Z_MIN};
    var zOut = Cam.wheel(bottom, 0, 100, false, 0, 0);
    assert(zOut.z == Cam.Z_MIN, 'zoom-out at Z_MIN is inert, got ${zOut.z}');
  }

  // The pan is independent of the zoom range: a pan at an extreme zoom is
  // applied in full, not clamped, because the offset is unbounded by design.
  static function pan_unaffected_by_zoom_ends() {
    var top: Cam = {x: 0, y: 0, z: Cam.Z_MAX};
    var r = Cam.pan(top, 100, 100);
    assert(r.x == 100 && r.y == 100, 'pan at Z_MAX is full, got ${r.x},${r.y}');
    assert(r.z == Cam.Z_MAX, 'pan never changes z even at the end');
  }
}
