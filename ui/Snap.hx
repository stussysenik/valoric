package ui;

import ui.Backend.Tok;

// Where a dragged edge is allowed to land. Three sources propose a value and
// one is taken: the nearest inside the threshold, and on a tie the source with
// the stronger claim. Guides are placed by a person and win; a sibling's edge
// is a relationship the document already has; the lattice is the floor every
// position falls back to.
//
// Pure and in ONE space. The threshold is stated in screen pixels — that is
// where the hand feels it, and a scene-pixel threshold would tighten as the
// camera zooms in, which is backwards — so the caller converts it once through
// `tol` and everything after that is scene arithmetic. Nothing here reads the
// camera, the DOM, or the document.
enum SnapSrc {
  SGuide;   // a guide the person dragged off a ruler
  SEdge;    // a sibling's edge or centre
  SCell;    // the lattice
}

typedef Cand = {v: Int, src: SnapSrc};

class Snap {
  // The threshold in screen pixels: three quarters of a lattice cell. Large
  // enough that a five-pixel miss is taken, and strictly under one cell, so a
  // snap can never reach past the neighbouring cell to the one after it.
  public static function px(): Int {
    return Std.int(Tok.unit() * 3 / 4);
  }

  // The same threshold as scene pixels at this zoom — the one conversion, made
  // by the caller before it asks. Rounded up, so a candidate sitting exactly on
  // the threshold in screen pixels is inside it rather than a rounding away.
  // Never below one scene pixel: at the top of the range a threshold of zero
  // would turn snapping off precisely where the hand needs it most.
  public static function tol(z: Int): Int {
    var t = Math.ceil(px() * Cam.Z_ONE / z);
    return t < 1 ? 1 : t;
  }

  // The lattice cell nearest a scene value. This is the floor: every position
  // the document can hold is one of these, so a drag that matches no guide and
  // no sibling still lands somewhere a re-run reproduces.
  public static function cell(v: Int): Int {
    var u = Tok.unit();
    return Std.int(Math.round(v / u)) * u;
  }

  // The value taken, or `null` when nothing is close enough. Nearest wins;
  // on an equal distance the stronger source wins, which is why the comparison
  // is `<` on distance and `<` on rank rather than one combined score — a score
  // would let a far guide beat a near cell, and the threshold is the only place
  // distance is traded away.
  public static function take(v: Int, cands: Array<Cand>, t: Int): Null<Cand> {
    var best: Null<Cand> = null;
    var bd = 0;
    for (c in cands) {
      var d = c.v - v;
      if (d < 0) d = -d;
      if (d > t) continue;
      if (best == null || d < bd || (d == bd && rank(c.src) < rank(best.src))) {
        best = c;
        bd = d;
      }
    }
    return best;
  }

  // The candidate list for one axis: the guides given, every sibling edge and
  // centre, and the lattice cell under the value. One derivation, so the drag,
  // the nudge and the typed number cannot be offered different places to land.
  public static function of(v: Int, guides: Array<Int>, edges: Array<Int>): Array<Cand> {
    var out: Array<Cand> = [for (g in guides) {v: g, src: SGuide}];
    for (e in edges) out.push({v: e, src: SEdge});
    out.push({v: cell(v), src: SCell});
    return out;
  }

  // Guide over sibling over lattice. A person's own mark outranks a
  // relationship the document happens to have, which outranks the floor.
  static function rank(s: SnapSrc): Int {
    return switch s {
      case SGuide: 0;
      case SEdge: 1;
      case SCell: 2;
    };
  }
}
