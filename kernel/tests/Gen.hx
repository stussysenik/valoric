package tests;

import kernel.ir.Ir;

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
    return {id: id, k: NStack(Ir.dirs[next(2)], Ir.ranks[next(7)], kids)};
  }

  function treeEntry(depth: Int): ChildEntry {
    var id = "n" + (nid++);
    if (depth <= 0 || next(3) == 0) return leafEntry(id);
    var kids = [for (i in 0...(1 + next(3))) treeEntry(depth - 1)];
    return {id: id, pos: pos(), k: NStack(Ir.dirs[next(2)], Ir.ranks[next(7)], kids)};
  }

  function leafEntry(id: String): ChildEntry {
    var strCell = pick(TStr);
    var k = switch next(strCell == null ? 2 : 3) {
      case 0:
        texts.push(id);
        NText("t" + next(100));
      case 1:
        buttons.push(id);
        NButton("b" + next(100), act());
      default:
        NInput(strCell, "p" + next(100));
    };
    return {id: id, pos: pos(), k: k};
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
    var strCell = pick(TStr);
    return switch next(strCell == null ? 2 : 3) {
      case 0:
        texts.push(id);
        {id: id, k: NText("t" + next(100))};
      case 1:
        buttons.push(id);
        {id: id, k: NButton("b" + next(100), act())};
      default:
        {id: id, k: NInput(strCell, "p" + next(100))};
    }
  }

  // The action must fit the cell it writes: toggle needs bool, incr needs int.
  function act(): ActionData {
    var t = Ir.tys[next(3)];
    var cell = pick(t);
    if (cell == null) return act();
    return switch t {
      case TBool: next(2) == 0 ? AToggle(cell) : ASet(cell, VBool(next(2) == 0));
      case TInt: next(2) == 0 ? AIncr(cell) : ASet(cell, VInt(next(1000) - 500));
      case TStr: ASet(cell, VStr("v" + next(1000)));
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
        var fns = [for (f in Ir.fns) if (Ir.sig(f).inn == ty && Ir.sig(f).outt == Ir.slotTy(seat.slot)) f];
        if (fns.length == 0) continue;
        out.push({src: src, fn: fns[next(fns.length)], dst: id, slot: seat.slot});
      }
    }
    return out;
  }

  function cellTy(id: String): Ty {
    for (c in cells) if ((c.id : String) == id) return c.ty;
    throw 'generator drift: no cell "$id"';
  }
}
