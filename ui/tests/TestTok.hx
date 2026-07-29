package ui.tests;

import kernel.ir.Ir;
import ui.Backend;

// Task 1's law: a role is not a name, it is a promise that a Face Law token
// exists behind it. This test walks the whole role set — not the roles a
// fixture happens to use — so an unbacked role is caught at the gate rather
// than as a blank rectangle in front of the user.
class TestTok {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    colors();
    types();
    radii();
    spaces();
    workbench();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function colors() {
    for (c in Tok.colors) {
      var name = Tok.colorName(c);
      var v = Tok.color(c);
      assert(v != null && v != "", 'color role ${name} resolves');
      assert(v.charAt(0) == "#", 'color role ${name} resolves to a hex token, got $v');
      assert(v.length == 7, 'color role ${name} is a full 6-digit token, got $v');
    }
    // 1:1 with the Face Law: eleven roles, eleven distinct token names
    var names = [for (c in Tok.colors) Tok.colorName(c)];
    var seen = new Map<String, Bool>();
    for (n in names) seen.set(n, true);
    assert([for (k in seen.keys()) k].length == names.length, "no two roles share one token name");
  }

  static function types() {
    for (t in Tok.types) {
      assert(Tok.size(t) > 0, 'type role ${Tok.typeName(t)} has a size');
      assert(Tok.line(t) >= Tok.size(t), 'type role ${Tok.typeName(t)} line >= size');
      var f = Tok.font(t);
      assert(f.indexOf("px") > 0, 'type role ${Tok.typeName(t)} builds a font string, got $f');
    }
    assert(Tok.font(TrMono).indexOf("Mono") > 0, "mono role uses the mono family");
  }

  static function radii() {
    assert(Tok.radius(RNone) == 0, "RNone is flat");
    for (r in Tok.radii)
      assert(Tok.radius(r) >= 0, 'radius role ${Tok.radiusName(r)} resolves');
    assert(Tok.radius(RS) < Tok.radius(RM), "radius scale is ordered s < m");
    assert(Tok.radius(RM) < Tok.radius(RL), "radius scale is ordered m < l");
  }

  // The grammar's space ranks and the Face Law's space keys are one lattice.
  static function spaces() {
    var u = Tok.unit();
    assert(u > 0, "unit token resolves");
    for (r in Ir.ranks) {
      var v = Tok.space(r);
      assert(v > 0, 'space rank ${Ir.rankName(r)} resolves to a token');
    }
    assert(Tok.space(Micro) < Tok.space(Inline), "space lattice is ordered");
    assert(Tok.space(Page) == u * 8, "page rank is a unit multiple");
  }

  static function workbench() {
    for (k in ["toolbar", "panel-title-row", "row", "ctl", "stage-min", "status-bar", "preview"]) {
      var v = Tok.wb(k);
      assert(v > 0, 'workbench token $k resolves');
      assert(v % Tok.unit() == 0, 'workbench token $k is on the lattice');
    }
    for (k in ["default", "icon-only"]) {
      var v = Tok.rail(k);
      assert(v > 0, 'rail token $k resolves');
      assert(v % Tok.unit() == 0, 'rail token $k is on the lattice');
    }
    assert(Tok.dock("min") < Tok.dock("default"), "dock default is above its floor");
    assert(Tok.dock("default") < Tok.dock("max"), "dock default is below its ceiling");
    assert(Tok.bezelBand() > 0, 'bezel band token resolves');
    var g = Tok.gutter();
    assert(g > 0, 'gutter token resolves');
    assert(g % Tok.unit() == 0, 'gutter token is on the lattice');
  }
}
