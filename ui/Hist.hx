package ui;

import kernel.canonical.*;
import kernel.eval.Eval;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.ledger.Ledger;
import kernel.ops.Ops;

// History is the ledger, not a stack. A step writes one Op and one Version;
// undo applies that Op's inverse and moves the head to its parent; redo walks
// back down the branch the undo left. The only mutable arrays here are the
// ledger's own storage — versions and ops, both content-addressed and both
// read by Ledger.state — so no list of undo entries exists and capacity is the
// ledger's, which is unbounded.
//
// `cur` is the incremental state the head names. Ledger.state folds the same
// head from genesis; the two are proven equal in TestHist, which is what
// licenses carrying the fast one.
@:structInit class Hist {
  public var genesis: JsonValue;
  public var versions: Array<Version>;
  public var ops: Array<Op>;
  public var head: String;
  public var cur: JsonValue;
  public var tip: String;   // branch tip an undo walked away from, "" when at it
}

class Doc {
  // --- the seam between the runtime and the ledger -------------------------

  // What the ledger stores: the document and its cell values. Slots are
  // derived by the pulse, so recording them would be a second copy of a
  // computed thing. The document is held as its canonical bytes rather than
  // as nested JSON — one string the serializer already produces, so the
  // ledger cannot hold a shape the parser would refuse.
  public static function snap(rt: Rt): JsonValue {
    var cells = new Map<String, JsonValue>();
    for (c in rt.app.cells) {
      var v = Eval.cellVal(rt, c.id);
      if (v != null) cells.set(c.id, toJ(v));
    }
    var root = new Map<String, JsonValue>();
    root.set("app", JsonValue.stringV(Ser.serializeApp(rt.app)));
    root.set("cells", new JsonObject(cells));
    return new JsonObject(root);
  }

  // The inverse: a state the ledger folded, put back through the one write
  // path the runtime has. Types are re-checked by the pulse, so a ledger that
  // disagrees with the document refuses instead of drawing.
  // The document comes back first: a structural step changed which nodes and
  // cells exist, so the values are written into the document the ledger names
  // rather than the one on screen. Bytes that already match rebuild nothing.
  public static function restore(rt: Rt, state: JsonValue): Stepped {
    var live = rt;
    var doc = str(state, "app");
    if (doc != null && doc != Ser.serializeApp(rt.app))
      switch Parse.parseApp(doc) {
        case PRefusal(r): return SRefusal(r);
        case PApp(a): live = Eval.init(a);
      }

    var cells = at(state, "cells");
    var writes: Array<{cell: CellId, val: Val}> = [];
    for (c in live.app.cells) {
      var j = cells == null ? null : cells.oval.get(c.id);
      if (j == null) continue;
      var v = ofJ(live.cellTy.get(c.id), j);
      if (v == null)
        return SRefusal({gate: G2Graph, path: 'cells.${c.id}',
          msg: 'the ledger holds a value this cell cannot take'});
      writes.push({cell: c.id, val: v});
    }
    if (writes.length == 0) return SOk(live);
    return Eval.pulse(live, writes);
  }

  // A structural edit keeps the running state. Every cell the new document
  // still declares at the same type is written back at the value it held, so
  // a counter standing at three stays at three across a move; a cell the edit
  // removed goes with it, and one it added opens at its declared init.
  //
  // Both gates run first, and they run here because this is the one seam every
  // structural edit passes through: a document built in memory has been through
  // no parse, so shape and graph are checked by writing it and reading it back.
  // The refusal that comes out is the kernel's own, path-qualified, so a surface
  // never has to invent a sentence about a document the grammar rejected.
  public static function morph(rt: Rt, doc: App): Stepped {
    switch Parse.parseApp(Ser.serializeApp(doc)) {
      case PRefusal(r): return SRefusal(r);
      case PApp(_):
    }
    var next = Eval.init(doc);
    var writes: Array<{cell: CellId, val: Val}> = [];
    for (c in next.app.cells) {
      var was = rt.cellTy.get(c.id);
      if (was == null || !Ir.eqTy(was, c.ty)) continue;
      var v = Eval.cellVal(rt, c.id);
      if (v != null) writes.push({cell: c.id, val: v});
    }
    if (writes.length == 0) return SOk(next);
    return Eval.pulse(next, writes);
  }

  // --- history -------------------------------------------------------------

  public static function start(rt: Rt): Hist {
    var g = snap(rt);
    return {genesis: g, versions: [], ops: [], head: "", cur: g, tip: ""};
  }

  // One step of the document, recorded. Cells that did not move write no
  // patch, so a press that changes nothing costs no version.
  public static function step(h: Hist, next: Rt, name: String): Hist {
    var after = snap(next);
    var op = diff(h.cur, after, name);
    if (op == null) return h;
    var c = Ledger.commit(h.head, [op]);
    return {
      genesis: h.genesis,
      versions: h.versions.concat([c.version]),
      ops: h.ops.concat([op]),
      head: c.head,
      cur: Ops.applyOp(h.cur, op),
      tip: ""   // a new step forks the branch: what was undone is unreachable
    };
  }

  public static function undoable(h: Hist): Bool {
    return h.head != "";
  }

  public static function redoable(h: Hist): Bool {
    return h.tip != "" && h.tip != h.head;
  }

  public static function undo(h: Hist): Hist {
    if (!undoable(h)) return h;
    var v = version(h, h.head);
    if (v == null) return h;
    var state = h.cur;
    for (id in v.ops) {
      var op = op(h, id);
      if (op != null) state = Ops.applyOp(state, Ops.invert(op));
    }
    return {
      genesis: h.genesis, versions: h.versions, ops: h.ops,
      head: v.parents.length > 0 ? v.parents[0] : "",
      cur: state,
      tip: h.tip == "" ? h.head : h.tip
    };
  }

  public static function redo(h: Hist): Hist {
    if (!redoable(h)) return h;
    var v = down(h, h.tip, h.head);
    if (v == null) return h;
    var state = h.cur;
    for (id in v.ops) {
      var op = op(h, id);
      if (op != null) state = Ops.applyOp(state, op);
    }
    return {
      genesis: h.genesis, versions: h.versions, ops: h.ops,
      head: v.v, cur: state,
      tip: v.v == h.tip ? "" : h.tip
    };
  }

  // The version one step below `head` on the branch ending at `tip` — the DAG
  // walk that stands in for a redo stack.
  static function down(h: Hist, tip: String, head: String): Null<Version> {
    var v = version(h, tip);
    while (v != null) {
      var p = v.parents.length > 0 ? v.parents[0] : "";
      if (p == head) return v;
      if (p == "") return null;
      v = version(h, p);
    }
    return null;
  }

  static function version(h: Hist, id: String): Null<Version> {
    for (v in h.versions) if (v.v == id) return v;
    return null;
  }

  static function op(h: Hist, id: String): Null<Op> {
    for (o in h.ops) if (o.id == id) return o;
    return null;
  }

  // --- patches -------------------------------------------------------------

  // Two snapshots become one Op: the document and every cell whose canonical
  // bytes moved get a forward Set and an inverse Set, so the step is
  // reversible by construction. The patch path splits on "." and "[", and
  // Parse.id admits neither, so a cell name can never be read as two segments.
  // The document is patched before the values, the order restore reads them.
  public static function diff(before: JsonValue, after: JsonValue, name: String): Null<Op> {
    var b = at(before, "cells");
    var a = at(after, "cells");
    if (a == null) return null;
    var keys = [for (k in a.oval.keys()) k];
    keys.sort(Canonical.compareUtf8);

    var fwd: Array<PatchItem> = [];
    var inv: Array<PatchItem> = [];

    var da = str(after, "app");
    var db = str(before, "app");
    if (da != null && da != db) {
      var was = db == null ? JsonValue.nullV() : JsonValue.stringV(db);
      fwd.push(new PatchItem("app", Set, was, JsonValue.stringV(da)));
      inv.push(new PatchItem("app", Set, JsonValue.stringV(da), was));
    }
    for (k in keys) {
      var to = a.oval.get(k);
      var from = b == null ? null : b.oval.get(k);
      if (from != null && Canonical.serialize(from) == Canonical.serialize(to)) continue;
      fwd.push(new PatchItem('cells.$k', Set, from, to));
      inv.push(new PatchItem('cells.$k', Set, to,
        from == null ? JsonValue.nullV() : from));
    }
    if (fwd.length == 0) return null;

    var op = new Op("", name, fwd, inv, 0, 0);
    op.id = Ops.opHash(op);
    return op;
  }

  static function str(v: JsonValue, key: String): Null<String> {
    if (v == null || v.kind != JObject) return null;
    var c = v.oval.get(key);
    return (c != null && c.kind == JString) ? c.sval : null;
  }

  static function at(v: JsonValue, key: String): Null<JsonValue> {
    if (v == null || v.kind != JObject) return null;
    var c = v.oval.get(key);
    return (c != null && c.kind == JObject) ? c : null;
  }

  // --- values --------------------------------------------------------------

  public static function toJ(v: Val): JsonValue {
    return switch v {
      case VInt(i): JsonValue.intV(i);
      case VStr(s): JsonValue.stringV(s);
      case VBool(b): JsonValue.boolV(b);
      case VList(_, items): JsonValue.arrayV([for (i in items) toJ(i)]);
      case VRec(fields):
        var m = new Map<String, JsonValue>();
        for (k in fields.keys()) m.set(k, toJ(fields.get(k)));
        JsonValue.objectV(m);
    }
  }

  // Null is a refusal, not a default: a value the declared type cannot take
  // must reach the surface as one.
  public static function ofJ(t: Ty, j: JsonValue): Null<Val> {
    if (t == null || j == null) return null;
    return switch [t, j.kind] {
      case [TInt, JInt]: VInt(j.ival);
      case [TStr, JString]: VStr(j.sval);
      case [TBool, JBool]: VBool(j.bval);
      case [TList(of), JArray]:
        var items: Array<Val> = [];
        for (e in j.aval) {
          var v = ofJ(of, e);
          if (v == null) return null;
          items.push(v);
        }
        VList(of, items);
      case [TRec(fs), JObject]:
        var m = new Map<String, Val>();
        for (f in fs) {
          var e = j.oval.get(f.name);
          if (e == null) return null;
          var v = ofJ(f.ty, e);
          if (v == null) return null;
          m.set(f.name, v);
        }
        VRec(m);
      case _: null;
    }
  }
}
