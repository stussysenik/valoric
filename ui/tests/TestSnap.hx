package ui.tests;

import ui.Cam;
import ui.Backend.Tok;
import ui.Snap;

// The resolver's three claims, measured: the threshold is a constant number of
// SCREEN pixels at every zoom, the stronger source wins a tie, and the lattice
// is a floor nothing falls through. All pure — no camera, no DOM, no document.
class TestSnap {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    threshold();
    reach();
    ties();
    lattice();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // Under one lattice cell in screen pixels, so a snap can never reach past the
  // neighbouring cell — and never zero, so the top of the zoom range does not
  // silently turn snapping off.
  static function threshold() {
    var u = Tok.unit();
    assert(Snap.px() < u, 'the threshold ${Snap.px()} is under one lattice cell $u');
    assert(Snap.px() >= 5, 'the threshold ${Snap.px()} takes a five-pixel miss');
    for (z in Cam.LADDER) {
      assert(Snap.tol(z) >= 1, 'the threshold at z=$z is at least one scene pixel');
      // Converted back to screen pixels it is the same threshold, to within the
      // one pixel the integer ceiling adds.
      var back = Snap.tol(z) * z / Cam.Z_ONE;
      assert(back >= Snap.px() - 1, 'the threshold at z=$z is ${back}px on screen, not ${Snap.px()}');
    }
  }

  // A candidate five screen pixels away is taken at every zoom. This is the
  // claim a scene-pixel threshold fails: it would tighten as the camera zooms
  // in, so the same hand movement would stop snapping at 400%.
  static function reach() {
    for (z in [250, 1000, 4000]) {
      var d = Math.round(5 * Cam.Z_ONE / z);
      if (d < 1) d = 1;
      var got = Snap.take(100, [{v: 100 + d, src: SEdge}], Snap.tol(z));
      assert(got != null && got.v == 100 + d,
        'a candidate 5 screen px away ($d scene px) is taken at z=$z, got $got');
      // And one well outside it is not: the threshold is a bound, not a hint.
      var far = 100 + Snap.tol(z) + 1;
      assert(Snap.take(100, [{v: far, src: SEdge}], Snap.tol(z)) == null,
        'a candidate past the threshold is refused at z=$z');
    }
  }

  // Nearest wins; on an equal distance the stronger source wins. A guide beats
  // a lattice cell standing the same distance away, because the guide was put
  // there by a person and the cell is only the floor.
  static function ties() {
    var t = Snap.tol(Cam.Z_ONE);
    var tie = Snap.take(100, [{v: 104, src: SCell}, {v: 104, src: SGuide}], t);
    assert(tie != null && tie.src == SGuide, 'a guide beats a lattice cell on a tie, got $tie');
    var tie2 = Snap.take(100, [{v: 104, src: SCell}, {v: 104, src: SEdge}], t);
    assert(tie2 != null && tie2.src == SEdge, 'a sibling edge beats a lattice cell on a tie, got $tie2');
    var tie3 = Snap.take(100, [{v: 104, src: SEdge}, {v: 104, src: SGuide}], t);
    assert(tie3 != null && tie3.src == SGuide, 'a guide beats a sibling edge on a tie, got $tie3');
    // Distance still outranks source: a nearer cell beats a further guide, or
    // the threshold would be the only thing keeping a guide from capturing the
    // whole axis.
    var near = Snap.take(100, [{v: 101, src: SCell}, {v: 105, src: SGuide}], t);
    assert(near != null && near.src == SCell && near.v == 101,
      'a nearer cell beats a further guide, got $near');
    // Order in the list changes nothing.
    var rev = Snap.take(100, [{v: 105, src: SGuide}, {v: 101, src: SCell}], t);
    assert(rev != null && rev.v == 101, 'the answer does not depend on candidate order, got $rev');
    assert(Snap.take(100, [], t) == null, "no candidates is no snap");
  }

  // The floor: `of` always offers the lattice, so a value with no guide and no
  // sibling near it still lands somewhere a re-run reproduces.
  static function lattice() {
    var u = Tok.unit();
    for (v in [0, 1, 3, 4, 13, 16, 100, -3, -13]) {
      var c = Snap.cell(v);
      assert(c % u == 0, 'the cell for $v is on the lattice, got $c');
      var d = c - v;
      if (d < 0) d = -d;
      assert(d <= u, 'the cell for $v is within one cell of it, got $c');
    }
    assert(Snap.cell(13) == 16, 'the cell for 13 is 16, got ${Snap.cell(13)}');
    assert(Snap.cell(16) == 16, 'the cell for 16 is 16, got ${Snap.cell(16)}');
    var cs = Snap.of(13, [], []);
    var hasCell = false;
    for (c in cs) if (c.src == SCell) hasCell = true;
    assert(hasCell, "the candidate list always offers the lattice");
    var taken = Snap.take(13, cs, Snap.tol(Cam.Z_ONE));
    assert(taken != null && taken.v == 16, '13 with no guide and no sibling lands on 16, got $taken');
  }
}
