package kernel.eval;

import kernel.canonical.*;
import kernel.ir.Ir;
import kernel.ir.Ser;

// Opaque immutable runtime snapshot. Every step returns a new Rt; the fields
// are never mutated in place, so an old snapshot keeps answering with its own
// values. Sources are cells, sinks are node slots and no edge targets a cell —
// the dependency graph is bipartite, hence acyclic, so no cycle check exists.
@:structInit class Rt {
  public var app: App;
  public var cellTy: Map<String, Ty>;
  public var cells: Map<String, Val>;
  public var slots: Map<String, String>;
  public var kinds: Map<String, NodeKind>;
  public var paths: Map<String, String>;
  public var byCell: Map<String, Array<Int>>;
  public var order: Array<Int>;
}

enum Stepped { SOk(rt: Rt); SRefusal(refusal: Refusal); }

class Eval {
  // Test instrumentation: one increment per edge evaluation, so glitch-freedom
  // is measured rather than asserted.
  public static var evals = 0;

  public static function seat(n: NodeId, s: Slot): String {
    return '$n\t${Ir.slotName(s)}';
  }

  public static function init(a: App): Rt {
    var own = Ir.copyApp(a);
    var cellTy = new Map<String, Ty>();
    var cells = new Map<String, Val>();
    for (c in own.cells) {
      cellTy.set(c.id, c.ty);
      cells.set(c.id, c.init);
    }
    var kinds = new Map<String, NodeKind>();
    var paths = new Map<String, String>();
    var slots = new Map<String, String>();
    seed(own.root, "root", kinds, paths, slots);

    // one fixed evaluation order, computed once: document order of edges,
    // which is topological because every edge runs cell -> slot
    var order = [for (i in 0...own.edges.length) i];
    var byCell = new Map<String, Array<Int>>();
    for (i in order) {
      var src: String = own.edges[i].src;
      if (!byCell.exists(src)) byCell.set(src, []);
      byCell.get(src).push(i);
    }

    var rt: Rt = {
      app: own, cellTy: cellTy, cells: cells, slots: slots,
      kinds: kinds, paths: paths, byCell: byCell, order: order
    };
    // genesis pulse: every slot is consistent with the initial cells from t0
    run(rt, [for (i in order) i]);
    return rt;
  }

  // A node's own content/label is its slot's value until an edge writes it.
  // Tree paths are kept so runtime refusals stay path-qualified.
  static function seed(n: Node, path: String, kinds: Map<String, NodeKind>,
      paths: Map<String, String>, slots: Map<String, String>): Void {
    kinds.set(n.id, n.k);
    paths.set(n.id, path);
    switch n.k {
      case NStack(_, _, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NText(content): slots.set(seat(n.id, SText), content);
      case NButton(label, _): slots.set(seat(n.id, SLabel), label);
      case NInput(_, _):
    }
  }

  static function seedEntry(e: ChildEntry, path: String, kinds: Map<String, NodeKind>,
      paths: Map<String, String>, slots: Map<String, String>): Void {
    kinds.set(e.id, e.k);
    paths.set(e.id, path);
    switch e.k {
      case NStack(_, _, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NText(content): slots.set(seat(e.id, SText), content);
      case NButton(label, _): slots.set(seat(e.id, SLabel), label);
      case NInput(_, _):
    }
  }

  public static function cellVal(rt: Rt, c: CellId): Null<Val> {
    return rt.cells.exists(c) ? rt.cells.get(c) : null;
  }

  public static function slotVal(rt: Rt, n: NodeId, s: Slot): Null<String> {
    if (!rt.kinds.exists(n)) return null;
    if (!Ir.ownsSlot(rt.kinds.get(n), s)) return null;
    return rt.slots.get(seat(n, s));
  }

  public static function pulse(rt: Rt, writes: Array<{cell: CellId, val: Val}>): Stepped {
    for (i in 0...writes.length) {
      var w = writes[i];
      var cid: String = w.cell;
      if (!rt.cellTy.exists(cid)) {
        return SRefusal({gate: G2Graph, path: 'writes[$i].cell', msg: 'no cell named "$cid"'});
      }
      var held = rt.cellTy.get(cid);
      if (Ir.tyOf(w.val) != held) {
        return SRefusal({gate: G2Graph, path: 'writes[$i].val',
          msg: 'cell "$cid" is ${Ir.tyName(held)}, the write holds ${Ir.tyName(Ir.tyOf(w.val))}'});
      }
    }

    var next: Rt = {
      app: rt.app, cellTy: rt.cellTy, kinds: rt.kinds, paths: rt.paths,
      byCell: rt.byCell, order: rt.order,
      cells: rt.cells.copy(), slots: rt.slots.copy()
    };
    var touched: Array<Int> = [];
    for (w in writes) {
      next.cells.set(w.cell, w.val);
      var fed = next.byCell.get(w.cell);
      if (fed != null) for (i in fed) touched.push(i);
    }
    run(next, touched);
    return SOk(next);
  }

  // Interactions are data, not closures: the action is read off the node and
  // turned into a write, then one pulse. Never a crash, never a no-op.
  public static function press(rt: Rt, id: NodeId): Stepped {
    var nid: String = id;
    if (!rt.kinds.exists(nid)) {
      return SRefusal({gate: G2Graph, path: "press.id", msg: 'no node named "$nid"'});
    }
    var k = rt.kinds.get(nid);
    return switch k {
      case NButton(_, act): pulse(rt, [write(rt, act)]);
      case NStack(_, _, _) | NText(_) | NInput(_, _):
        SRefusal({gate: G2Graph, path: rt.paths.get(nid),
          msg: '"$nid" is ${aKind(k)} node; only buttons press'});
    }
  }

  static function aKind(k: NodeKind): String {
    return switch k {
      case NStack(_, _, _): "a stack";
      case NText(_): "a text";
      case NButton(_, _): "a button";
      case NInput(_, _): "an input";
    }
  }

  static function write(rt: Rt, act: ActionData): {cell: CellId, val: Val} {
    return switch act {
      case ASet(cell, to): {cell: cell, val: to};
      case AToggle(cell): {cell: cell, val: flip(rt.cells.get(cell))};
      case AIncr(cell): {cell: cell, val: step(rt.cells.get(cell))};
    }
  }

  // Gate 2 admits toggle only on bool cells and incr only on int cells.
  static function flip(v: Val): Val {
    return switch v {
      case VBool(b): VBool(!b);
      case VInt(_) | VStr(_): throw 'gate 2 admitted toggle on ${Ir.tyName(Ir.tyOf(v))}';
    }
  }

  static function step(v: Val): Val {
    return switch v {
      case VInt(i): VInt(i + 1);
      case VBool(_) | VStr(_): throw 'gate 2 admitted incr on ${Ir.tyName(Ir.tyOf(v))}';
    }
  }

  public static function edit(rt: Rt, id: NodeId, text: String): Stepped {
    var nid: String = id;
    if (!rt.kinds.exists(nid)) {
      return SRefusal({gate: G2Graph, path: "edit.id", msg: 'no node named "$nid"'});
    }
    var k = rt.kinds.get(nid);
    return switch k {
      case NInput(cell, _): pulse(rt, [{cell: cell, val: VStr(text)}]);
      case NStack(_, _, _) | NText(_) | NButton(_, _):
        SRefusal({gate: G2Graph, path: rt.paths.get(nid),
          msg: '"$nid" is ${aKind(k)} node; only inputs edit'});
    }
  }

  // The view is a projection: same Rt, same bytes, on every target.
  public static function renderView(rt: Rt): String {
    return Canonical.serialize(view(rt, rt.app.root));
  }

  static function view(rt: Rt, n: Node): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(n.id));
    m.set("k", new JsonString(Ir.kindName(n.k)));
    switch n.k {
      case NStack(dir, gap, kids):
        m.set("dir", new JsonString(Ir.dirName(dir)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        m.set("kids", new JsonArray([for (kid in kids) childView(rt, kid)]));
      case NText(_):
        m.set("content", new JsonString(rt.slots.get(seat(n.id, SText))));
      case NButton(_, act):
        m.set("label", new JsonString(rt.slots.get(seat(n.id, SLabel))));
        m.set("act", Ser.actJson(act));
      case NInput(cell, placeholder):
        m.set("cell", new JsonString(cell));
        m.set("placeholder", new JsonString(placeholder));
        m.set("value", new JsonString(bound(rt.cells.get(cell))));
    }
    return new JsonObject(m);
  }

  static function childView(rt: Rt, e: ChildEntry): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(e.id));
    m.set("k", new JsonString(Ir.kindName(e.k)));
    m.set("pos", new JsonString(e.pos));
    switch e.k {
      case NStack(dir, gap, kids):
        m.set("dir", new JsonString(Ir.dirName(dir)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        m.set("kids", new JsonArray([for (kid in kids) childView(rt, kid)]));
      case NText(_):
        m.set("content", new JsonString(rt.slots.get(seat(e.id, SText))));
      case NButton(_, act):
        m.set("label", new JsonString(rt.slots.get(seat(e.id, SLabel))));
        m.set("act", Ser.actJson(act));
      case NInput(cell, placeholder):
        m.set("cell", new JsonString(cell));
        m.set("placeholder", new JsonString(placeholder));
        m.set("value", new JsonString(bound(rt.cells.get(cell))));
    }
    return new JsonObject(m);
  }

  // Gate 2 admits only str cells as input bindings.
  static function bound(v: Val): String {
    return switch v {
      case VStr(s): s;
      case VInt(_) | VBool(_): throw 'gate 2 admitted an input on ${Ir.tyName(Ir.tyOf(v))}';
    }
  }

  // Every touched edge fires exactly once, in the fixed order, after all
  // writes have landed — no observer can see a stale-mixed state. A pulse
  // never triggers another pulse: edges cannot fire actions.
  static function run(rt: Rt, touched: Array<Int>): Void {
    var due = new Map<Int, Bool>();
    for (i in touched) due.set(i, true);
    for (i in rt.order) {
      if (!due.exists(i)) continue;
      var e = rt.app.edges[i];
      rt.slots.set(seat(e.dst, e.slot), lam(e.fn, rt.cells.get(e.src)));
      evals++;
    }
  }

  // Gate 2 admits only edges whose source type matches the λ's input, so the
  // remaining combinations are unreachable by construction.
  static function lam(f: Fn, v: Val): String {
    return switch [f, v] {
      case [FIdStr, VStr(s)]: s;
      case [FUpper, VStr(s)]: s.toUpperCase();
      case [FShowInt, VInt(i)]: Std.string(i);
      case [FShowBool, VBool(b)]: b ? "true" : "false";
      case [FIdStr, VInt(_) | VBool(_)] | [FUpper, VInt(_) | VBool(_)]
         | [FShowInt, VStr(_) | VBool(_)] | [FShowBool, VStr(_) | VInt(_)]:
        throw 'gate 2 admitted an ill-typed edge: ${Ir.fnName(f)} on ${Ir.tyName(Ir.tyOf(v))}';
    }
  }
}
