package tests;

import haxe.ds.Option;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// Seeded generator of valid apps. Every draw is a 32-bit xorshift so the
// sequence is byte-identical on every target (canon 21: seeded determinism).
class Gen {
  var s: Int;
  var nid: Int = 0;
  var cells: Array<Cell> = [];
  var byTy: Map<String, Array<String>> = new Map();
  var texts: Array<String> = [];
  var buttons: Array<String> = [];

  public function new(seed: Int) {
    s = seed <= 0 ? 1 : seed;
  }

  public function next(n: Int): Int {
    s ^= s << 13;
    s &= 0x7FFFFFFF;
    s ^= s >> 17;
    s ^= s << 5;
    s &= 0x7FFFFFFF;
    return s % n;
  }

  public function app(maxDepth: Int = 3): App {
    nid = 0;
    cells = [];
    byTy = new Map();
    texts = [];
    buttons = [];
    for (t in Ir.tys) byTy.set(Ir.tyName(t), []);

    var n = 1 + next(4);
    for (i in 0...n) {
      var id = "c" + i;
      var ty = Ir.tys[next(3)];
      cells.push({id: id, ty: ty, init: init(ty)});
      byTy.get(Ir.tyName(ty)).push(id);
    }
    var root = tree(maxDepth);
    return {v: 0, cells: cells, edges: edges(), root: root};
  }

  function init(t: Ty): Val {
    return switch t {
      case TInt: VInt(next(1000) - 500);
      case TStr: VStr("s" + next(1000));
      case TBool: VBool(next(2) == 0);
      case TList(of): VList(of, []);
      case TRec(fields): {
        var m = new Map<String, Val>();
        for (f in fields) m.set(f.name, init(f.ty));
        VRec(m);
      }
    }
  }

  function pick(t: Ty): Null<String> {
    var pool = byTy.get(Ir.tyName(t));
    return pool.length == 0 ? null : pool[next(pool.length)];
  }

  function tree(depth: Int): Node {
    var id = "n" + (nid++);
    if (depth <= 0 || next(3) == 0) return leaf(id);
    var kids = [for (i in 0...(1 + next(3))) treeEntry(depth - 1)];
    var k = switch next(3) {
      case 0 | 1: NStack(Ir.dirs[next(2)], Ir.ranks[next(7)], kids);
      default: NGrid(Ir.cols[next(4)], Ir.ranks[next(7)], kids);
    }
    return {id: id, k: k, style: style(k)};
  }

  function treeEntry(depth: Int): ChildEntry {
    var id = "n" + (nid++);
    if (depth <= 0 || next(3) == 0) return leafEntry(id);
    var kids = [for (i in 0...(1 + next(3))) treeEntry(depth - 1)];
    var k = switch next(3) {
      case 0 | 1: NStack(Ir.dirs[next(2)], Ir.ranks[next(7)], kids);
      default: NGrid(Ir.cols[next(4)], Ir.ranks[next(7)], kids);
    }
    return {id: id, pos: pos(), k: k, style: style(k)};
  }

  function leafEntry(id: String): ChildEntry {
    var k = switch next(4) {
      case 0:
        texts.push(id);
        NText("t" + next(100));
      case 1:
        buttons.push(id);
        NButton("b" + next(100), act());
      case 2:
        var strCell = pick(TStr);
        if (strCell == null) {
          texts.push(id);
          NText("t" + next(100));
        } else {
          NInput(strCell, "p" + next(100));
        }
      default:
        NImg("https://picsum.photos/400/300?img=" + next(100), "img " + next(100));
    };
    return {id: id, pos: pos(), k: k, style: style(k)};
  }

  // Applicability-lawful styles: bg/pad/radius everywhere, fg/step on
  // text-bearing kinds, motion on interactive kinds. Half the nodes bare.
  function style(k: NodeKind): Style {
    if (next(2) == 0) return {};
    var s: Style = {};
    if (next(3) == 0) s.bg = Some(PRole(Scale.roles[next(10)]));
    if (next(3) == 0) s.pad = Some(Ir.ranks[next(7)]);
    if (next(3) == 0) s.radius = Some(Scale.radii[next(4)]);
    if (next(3) == 0) s.border = Some({w: Scale.strokes[next(Scale.strokes.length)], p: PRole(Scale.roles[next(10)])});
    if (next(3) == 0) s.shadow = Some(Scale.elevs[next(Scale.elevs.length)]);
    if (next(3) == 0) s.measure = Some(Scale.measures[next(Scale.measures.length)]);
    if (next(3) == 0) s.align = Some(Scale.aligns[next(Scale.aligns.length)]);
    if (next(3) == 0) s.family = Some(Scale.families[next(Scale.families.length)]);
    if (next(3) == 0) s.weight = Some(Scale.weights[next(Scale.weights.length)]);
    if (next(3) == 0) s.track = Some(Scale.tracks[next(Scale.tracks.length)]);
    switch k {
      case NText(_) | NButton(_, _) | NInput(_, _) | NCheckout(_, _):
        if (next(3) == 0) s.fg = Some(PRole(Scale.roles[next(10)]));
        if (next(3) == 0) s.step = Some(Scale.steps[next(10)]);
      case NStack(_, _, _):
      case NEach(_, _):
      case NScreen(_, _):
      case NImg(_, _):
      case NGrid(_, _, _):
    }
    switch k {
      case NButton(_, _) | NInput(_, _) | NCheckout(_, _):
        if (next(3) == 0) s.motion = Some(Scale.motions[next(3)]);
      case NStack(_, _, _) | NText(_):
      case NEach(_, _):
      case NScreen(_, _):
      case NImg(_, _):
      case NGrid(_, _, _):
    }
    return s;
  }

  var posCtr = 0;

  function pos(): String {
    return base64Pos(posCtr++);
  }

  function base64Pos(i: Int): String {
    var chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz$_";
    var s = "";
    do {
      s = chars.charAt(i % 64) + s;
      i = Std.int(i / 64);
    } while (i > 0);
    return s;
  }

  function leaf(id: String): Node {
    var k = switch next(4) {
      case 0:
        texts.push(id);
        NText("t" + next(100));
      case 1:
        buttons.push(id);
        NButton("b" + next(100), act());
      case 2:
        var strCell = pick(TStr);
        if (strCell == null) {
          texts.push(id);
          NText("t" + next(100));
        } else {
          NInput(strCell, "p" + next(100));
        }
      default:
        NImg("https://picsum.photos/400/300?img=" + next(100), "img " + next(100));
    };
    return {id: id, k: k, style: style(k)};
  }

  // The action must fit the cell it writes: toggle needs bool, incr needs int.
  function act(): ActionData {
    var t = Ir.tys[next(3)];
    var cell = pick(t);
    if (cell == null) return act();
    return switch t {
      case TBool: next(2) == 0 ? AToggle({root: cell, steps: []}) : ASet(cell, VBool(next(2) == 0));
      case TInt: next(2) == 0 ? AIncr(cell) : ASet(cell, VInt(next(1000) - 500));
      case TStr: ASet(cell, VStr("v" + next(1000)));
      case TList(_): throw "generator cannot act on a list cell";
      case TRec(_): throw "generator cannot act on a record cell";
    }
  }

  // One writer per slot: each (node, slot) seat is filled at most once.
  function edges(): Array<EdgeData> {
    var out: Array<EdgeData> = [];
    for (seat in [{ids: texts, slot: SText}, {ids: buttons, slot: SLabel}]) {
      for (id in seat.ids) {
        if (next(4) == 0) continue;
        var src = pick(Ir.tys[next(3)]);
        if (src == null) continue;
        var ty = cellTy(src);
        var fns = [for (f in Ir.fns) if (fits(f, ty, seat.slot)) f];
        if (fns.length == 0) continue;
        out.push({src: SCell(src), fn: fns[next(fns.length)], dst: id, slot: seat.slot});
      }
    }
    return out;
  }

  // A λ fits a seat when it types against the source and lands in the slot.
  static function fits(f: Fn, ty: Ty, slot: Slot): Bool {
    return switch Ir.check(f, ty) {
      case COk(outt): Ir.eqTy(outt, Ir.slotTy(slot));
      case CRefusal(_): false;
    }
  }

  function cellTy(id: String): Ty {
    for (c in cells) if ((c.id : String) == id) return c.ty;
    throw 'generator drift: no cell "$id"';
  }
}
