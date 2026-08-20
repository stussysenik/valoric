package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.Eval;
import ui.Backend;
import ui.Cam;
import ui.Snap;
import ui.Project;
import ui.Shell;

class TestInteraction {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function run(): Rt {
    var raw = haxe.Resource.getString("counter");
    return switch Parse.parseApp(raw) {
      case PApp(a): Eval.init(a);
      case PRefusal(r): throw 'counter rejected: ${r.render()}';
    }
  }

  static function m(s: String, _: TypeRole): Int {
    return s.length * 8;
  }

  public static function main() {
    Sys.println("--- interaction: direct canvas manipulation & feedback ---");
    testHoverHalo();
    testBoundingBoxHandles();
    testZoomTransformation();
    testSnappingLattice();
    testNodeKindTotality();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function testHoverHalo() {
    var rt = run();
    var p = Project.project(rt, null, 1440, 900, m, false);
    assert(p.hits.length > 0, "project emits hit boundaries");

    var target = p.hits[0];
    var overHover = Project.overlay(rt, p.hits, null, null, null, 1440, 900, m, target.id);
    assert(overHover.cmds.length > 0, "overlay with hover emits draw commands");

    var hasHalo = false;
    for (c in overHover.cmds) {
      switch c {
        case DRect(_, _, _, _, fill, stroke, _):
          if (fill == null && stroke == CGrammarSoft) hasHalo = true;
        case _:
      }
    }
    assert(hasHalo, "hovered unselected target renders 1px dashed CGrammarSoft halo");

    // When hovered is also selected, hover halo does not duplicate
    var overBoth = Project.overlay(rt, p.hits, target.id, null, null, 1440, 900, m, target.id);
    var haloCount = 0;
    for (c in overBoth.cmds) {
      switch c {
        case DRect(_, _, _, _, fill, stroke, _):
          if (fill == null && stroke == CGrammarSoft) haloCount++;
        case _:
      }
    }
    assert(haloCount == 0, "selected node does not emit redundant hover halo");
  }

  static function testBoundingBoxHandles() {
    var rt = run();
    var p = Project.project(rt, null, 1440, 900, m, false);
    var target = p.hits[0];

    var over = Project.overlay(rt, p.hits, target.id, null, null, 1440, 900, m, null);
    var handleCount = 0;
    for (c in over.cmds) {
      switch c {
        case DRect(_, _, w, h, fill, stroke, _):
          if (w == 8 && h == 8 && fill == CDesk && stroke == CGrammar) handleCount++;
        case _:
      }
    }
    assert(handleCount == 8, '8-point bounding box emits exactly 8 handles, got $handleCount');
  }

  static function testZoomTransformation() {
    var c50: Cam = {x: 0, y: 0, z: Std.int(Cam.Z_ONE * 0.5)};
    var c100: Cam = {x: 0, y: 0, z: Cam.Z_ONE};
    var c200: Cam = {x: 0, y: 0, z: Cam.Z_ONE * 2};

    // Tol scaling test
    var t50 = Snap.tol(c50.z);
    var t100 = Snap.tol(c100.z);
    var t200 = Snap.tol(c200.z);
    assert(t50 >= t100, "lower zoom has larger scene tolerance");
    assert(t100 >= t200, "higher zoom has smaller scene tolerance");
    assert(t200 >= 1, "tolerance is at least 1 scene pixel at 200% zoom");
  }

  static function testSnappingLattice() {
    var u = Tok.unit();
    assert(Snap.cell(0) == 0, "cell at 0 is 0");
    assert(Snap.cell(u) == u, 'cell at unit $u is $u');
    assert(Snap.cell(Std.int(u * 0.4)) == 0, "cell snaps down under midpoint");
    assert(Snap.cell(Std.int(u * 0.6)) == u, "cell snaps up above midpoint");

    var tol = Snap.tol(Cam.Z_ONE);
    var cands = [{v: 100, src: SnapSrc.SCell}, {v: 108, src: SnapSrc.SGuide}];
    var snap = Snap.take(102, cands, tol);
    assert(snap != null && snap.v == 100, "nearest candidate is taken");
  }

  static function testNodeKindTotality() {
    var rt = run();
    var all = Project.order(rt.app);
    assert(all.length >= 3, "order returns active document AST nodes");
    for (n in all) {
      assert(Say.kind(n) != "", 'node ${n.id} has a valid Say.kind');
      assert(Say.val(rt, n) != "", 'node ${n.id} has a valid Say.val');
    }
  }
}
