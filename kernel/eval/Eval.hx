package kernel.eval;

import kernel.canonical.*;
import kernel.ir.Anim;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;

// Opaque immutable runtime snapshot. Every step returns a new Rt; the fields
// are never mutated in place, so an old snapshot keeps answering with its own
// values. Sources are cells and derived cells' from expressions; sinks are node
// slots. Derived cells make the dependency graph potentially cyclic — gate 2
// refuses cycles before a document reaches the evaluator.
@:structInit class Rt {
  public var app: App;
  public var cellTy: Map<String, Ty>;
  public var cells: Map<String, Val>;
  public var slots: Map<String, String>;
  public var kinds: Map<String, NodeKind>;
  public var paths: Map<String, String>;
  public var byCell: Map<String, Array<Int>>;
  public var order: Array<Int>;
  // Derived cells: from expression per cell, source cells each reads, and the
  // reverse map for pulse. The evaluation order of derived cells is topological
  // and computed once at init.
  public var derivedFrom: Map<String, Expr>;
  public var derivedSources: Map<String, Array<CellId>>;
  public var derivedBySrc: Map<String, Array<CellId>>;
  public var derivedOrder: Array<CellId>;
}

enum Stepped {
  SOk(rt: Rt);
  SRefusal(refusal: Refusal);
  // The served page reads the cart cell `list` and POSTs it to the merchant's
  // payment endpoint, then navigates to the returned checkout URL.
  SCheckout(list: CellId);
}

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
    var derivedFrom = new Map<String, Expr>();
    var derivedSources = new Map<String, Array<CellId>>();
    var derivedBySrc = new Map<String, Array<CellId>>();
    for (c in own.cells) {
      cellTy.set(c.id, c.ty);
      if (c.from != null) {
        derivedFrom.set(c.id, c.from);
        derivedSources.set(c.id, exprCellIds(c.from));
        cells.set(c.id, Ir.zero(c.ty));
        for (src in exprCellIds(c.from)) {
          if (!derivedBySrc.exists(src)) derivedBySrc.set(src, []);
          derivedBySrc.get(src).push(c.id);
        }
      } else {
        cells.set(c.id, c.init);
      }
    }
    var derivedOrder = topoOrder(derivedFrom, derivedSources);

    // Evaluate derived cells in topological order before any slot reads them
    for (cid in derivedOrder) {
      cells.set(cid, Ir.eval(derivedFrom.get(cid),
        c -> cells.get(c), _ -> VStr("")));
    }

    var kinds = new Map<String, NodeKind>();
    var paths = new Map<String, String>();
    var slots = new Map<String, String>();
    seed(own.root, "root", kinds, paths, slots);

    var order = [for (i in 0...own.edges.length) i];
    var byCell = new Map<String, Array<Int>>();
    for (i in order) {
      switch own.edges[i].src {
        case SCell(src):
          if (!byCell.exists(src)) byCell.set(src, []);
          byCell.get(src).push(i);
        case SField(_):
      }
    }

    var rt: Rt = {
      app: own, cellTy: cellTy, cells: cells, slots: slots,
      kinds: kinds, paths: paths, byCell: byCell, order: order,
      derivedFrom: derivedFrom, derivedSources: derivedSources,
      derivedBySrc: derivedBySrc, derivedOrder: derivedOrder
    };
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
      case NEach(_, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NGrid(_, _, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NScreen(_, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NText(content): slots.set(seat(n.id, SText), content);
      case NButton(label, _) | NCheckout(label, _): slots.set(seat(n.id, SLabel), label);
      case NInput(_, _) | NImg(_, _):
    }
  }

  static function seedEntry(e: ChildEntry, path: String, kinds: Map<String, NodeKind>,
      paths: Map<String, String>, slots: Map<String, String>): Void {
    kinds.set(e.id, e.k);
    paths.set(e.id, path);
    switch e.k {
      case NStack(_, _, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NEach(_, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NGrid(_, _, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NScreen(_, kids):
        for (i in 0...kids.length) seedEntry(kids[i], '$path.kids[$i]', kinds, paths, slots);
      case NText(content): slots.set(seat(e.id, SText), content);
      case NButton(label, _) | NCheckout(label, _): slots.set(seat(e.id, SLabel), label);
      case NInput(_, _) | NImg(_, _):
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
      if (!Ir.eqTy(Ir.tyOf(w.val), held)) {
        return SRefusal({gate: G2Graph, path: 'writes[$i].val',
          msg: 'cell "$cid" is ${Ir.tyName(held)}, the write holds ${Ir.tyName(Ir.tyOf(w.val))}'});
      }
      if (rt.derivedFrom.exists(cid)) {
        return SRefusal({gate: G2Graph, path: 'writes[$i].cell',
          msg: 'cell "$cid" is derived, only its sources may be written'});
      }
    }

    var next: Rt = {
      app: rt.app, cellTy: rt.cellTy, kinds: rt.kinds, paths: rt.paths,
      byCell: rt.byCell, order: rt.order,
      derivedFrom: rt.derivedFrom, derivedSources: rt.derivedSources,
      derivedBySrc: rt.derivedBySrc, derivedOrder: rt.derivedOrder,
      cells: rt.cells.copy(), slots: rt.slots.copy()
    };
    var touched: Array<Int> = [];
    var changed = new Map<String, Bool>();
    for (w in writes) {
      next.cells.set(w.cell, w.val);
      changed.set(w.cell, true);
      var fed = next.byCell.get(w.cell);
      if (fed != null) for (i in fed) touched.push(i);
    }

    // Re-evaluate derived cells whose sources changed, in topological order
    for (cid in next.derivedOrder) {
      var srcs = next.derivedSources.get(cid);
      var dirty = false;
      if (srcs != null) for (src in srcs) {
        if (changed.exists(src)) { dirty = true; break; }
      }
      if (!dirty) continue;
      var before = next.cells.get(cid);
      var after = Ir.eval(next.derivedFrom.get(cid),
        c -> next.cells.get(c), _ -> VStr(""));
      if (!Ir.eqVal(before, after)) {
        next.cells.set(cid, after);
        changed.set(cid, true);
        var fed = next.byCell.get(cid);
        if (fed != null) for (i in fed) touched.push(i);
      }
    }

    run(next, touched);
    return SOk(next);
  }

  // Cell ids referenced by an expression, for tracking derived cell dependencies
  static function exprCellIds(x: Expr): Array<CellId> {
    return [for (c in Ir.exprCells(x)) (c : CellId)];
  }

  // Topological order of derived cells: Kahn's algorithm over the dependency
  // graph. Gate 2 guarantees acyclicity, so the order is always total.
  static function topoOrder(derivedFrom: Map<String, Expr>,
      derivedSources: Map<String, Array<CellId>>): Array<CellId> {
    var inDegree = new Map<String, Int>();
    for (cid in derivedFrom.keys()) {
      inDegree.set(cid, 0);
      var srcs = derivedSources.get(cid);
      if (srcs != null) for (src in srcs) {
        if (derivedFrom.exists(src)) {
          inDegree.set(cid, inDegree.get(cid) + 1);
        }
      }
    }
    var queue: Array<CellId> = [];
    for (cid in inDegree.keys()) {
      if (inDegree.get(cid) == 0) queue.push(cid);
    }
    var order: Array<CellId> = [];
    var i = 0;
    while (i < queue.length) {
      var cid = queue[i++];
      order.push(cid);
      for (other in derivedFrom.keys()) {
        var srcs = derivedSources.get(other);
        if (srcs != null && srcs.indexOf(cid) >= 0) {
          var deg = inDegree.get(other) - 1;
          inDegree.set(other, deg);
          if (deg == 0) queue.push(other);
        }
      }
    }
    return order;
  }

  // Interactions are data, not closures: the action is read off the node and
  // turned into a write, then one pulse. Never a crash, never a no-op.
  public static function press(rt: Rt, id: NodeId): Stepped {
    var nid: String = id;
    // A rendered row carries its item's key in its id; the node it was drawn
    // from is the part before it. Only ids the document does not hold are read
    // this way, so an authored id containing the mark still wins.
    var row: Null<String> = null;
    if (!rt.kinds.exists(nid)) {
      var cut = nid.lastIndexOf("__");
      if (cut > 0) {
        var base = nid.substr(0, cut);
        if (rt.kinds.exists(base)) {
          row = nid.substr(cut + 2);
          nid = base;
        }
      }
    }
    if (!rt.kinds.exists(nid)) {
      return SRefusal({gate: G2Graph, path: "press.id", msg: 'no node named "$nid"'});
    }
    var k = rt.kinds.get(nid);
    return switch k {
      case NButton(_, act):
        try pulse(rt, write(rt, act, row))
        catch (r: Refusal) SRefusal(r);
      case NCheckout(_, list):
        SCheckout(list);
      case NStack(_, _, _) | NText(_) | NInput(_, _) | NEach(_, _)
         | NImg(_, _) | NGrid(_, _, _) | NScreen(_, _):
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
      case NEach(_, _): "a repeater";
      case NImg(_, _): "an image";
      case NGrid(_, _, _): "a grid";
      case NScreen(_, _): "a router";
      case NCheckout(_, _): "a checkout button";
    }
  }

  static function refuse(path: String, msg: String): Dynamic {
    throw ({gate: G2Graph, path: path, msg: msg} : Refusal);
  }

  // An expression is read at press time. The arithmetic is Ir.eval's; the two
  // lookups are this module's, because only it holds the cell table and knows
  // which row the press came from.
  static function opVal(rt: Rt, x: Expr, list: Null<CellId>, row: Null<String>): Val {
    return Ir.eval(x, c -> rt.cells.get(c), name -> rowField(rt, name, list, row));
  }

  // A field belongs to the row the press came from: pressed outside a repeater
  // there is none, and a row that no longer carries the field is named.
  static function rowField(rt: Rt, name: String, list: Null<CellId>, row: Null<String>): Val {
    if (row == null || list == null) refuse("press.act", 'field "$name" has no row: this press came from no repeater');
    var item = Ir.resolve(rt.cells.get(list), [PKey(row)]);
    if (item == null) refuse("press.act", 'no row keyed "$row"');
    var v = Ir.resolve(item, [PField(name)]);
    if (v == null) refuse("press.act", 'row "$row" carries no field "$name"');
    return v;
  }

  static function write(rt: Rt, act: ActionData, row: Null<String>): Array<{cell: CellId, val: Val}> {
    return switch act {
      case ASet(cell, to): [{cell: cell, val: to}];
      case AToggle(path): {
        var p = Ir.bindRow(path, row);
        var cur = Ir.resolve(rt.cells.get(p.root), p.steps);
        if (cur == null) refuse("press.act.path", 'toggle resolves nothing in cell "${p.root}"');
        var next = Ir.patchIn(rt.cells.get(p.root), p.steps, flip(cur));
        if (next == null) refuse("press.act.path", 'toggle resolves nothing in cell "${p.root}"');
        [{cell: p.root, val: next}];
      }
      case AIncr(cell): [{cell: cell, val: step(rt.cells.get(cell))}];
      // The key is the kernel's to issue: a counter cell names it and moves on,
      // so two appends can never collide however the list is edited between them.
      case AAppend(list, seq, fields): {
        var cur = rt.cells.get(list);
        var items = switch cur {
          case VList(_, items): items.copy();
          case VInt(_) | VStr(_) | VBool(_) | VRec(_): throw 'gate 2 admitted append on ${Ir.tyName(Ir.tyOf(cur))}';
        }
        var n = switch rt.cells.get(seq) {
          case VInt(i): i;
          case v: throw 'gate 2 admitted append counting on ${Ir.tyName(Ir.tyOf(v))}';
        }
        var elem = switch rt.cellTy.get(list) {
          case TList(of): of;
          case t: throw 'gate 2 admitted append on ${Ir.tyName(t)}';
        }
        var m = switch Ir.zero(elem) {
          case VRec(f): f;
          case _: throw 'gate 2 admitted append building ${Ir.tyName(elem)}';
        }
        m.set("key", VStr("i" + n));
        for (f in fields) m.set(f.name, opVal(rt, f.from, list, row));
        items.push(VRec(m));
        var out = [{cell: list, val: VList(elem, items)}, {cell: seq, val: VInt(n + 1)}];
        // Append consumes what it read: a cell source returns to its type's
        // zero, so the field it was typed into is emptied by the same press.
        for (f in fields) switch f.from {
          case XCell(c): out.push({cell: c, val: Ir.zero(rt.cellTy.get(c))});
          case XLit(_) | XField(_) | XBin(_, _, _) | XFn(_, _):
        }
        out;
      }
      case ADrop(list, key): {
        var cur = rt.cells.get(list);
        var k = switch opVal(rt, key, list, row) {
          case VStr(s): s;
          case v: refuse("press.act.key", 'drop names a row by key, the operand held ${Ir.tyName(Ir.tyOf(v))}');
        }
        switch cur {
          case VList(of, items):
            var kept = items.filter(v -> switch v { case VRec(f): switch f.get("key") { case VStr(kk): kk != k; case _: true; }; case _: true; });
            if (kept.length == items.length) refuse("press.act.key", 'no row keyed "$k"');
            [{cell: list, val: VList(of, kept)}];
          case VInt(_) | VStr(_) | VBool(_) | VRec(_): throw 'gate 2 admitted drop on ${Ir.tyName(Ir.tyOf(cur))}';
        }
      }
      case APatch(path, to): {
        var p = Ir.bindRow(path, row);
        var next = Ir.patchIn(rt.cells.get(p.root), p.steps, to);
        if (next == null) refuse("press.act.path", 'patch resolves nothing in cell "${p.root}"');
        [{cell: p.root, val: next}];
      }
      case AMove(from, to, key, before): {
        var fcur = rt.cells.get(from);
        var tcur = rt.cells.get(to);
        switch fcur {
          case VList(of, fitems):
            var moving: Null<Val> = null;
            var kept = fitems.filter(v -> {
              var match = switch v { case VRec(f): switch f.get("key") { case VStr(k): k == key; case _: false; }; case _: false; };
              if (match) moving = v;
              return !match;
            });
            var titems = if (from == to) {
              kept.copy();
            } else switch tcur {
              case VList(_, items): items.copy();
              case VInt(_) | VStr(_) | VBool(_) | VRec(_): throw 'gate 2 admitted move on ${Ir.tyName(Ir.tyOf(tcur))}';
            }
            if (moving != null) {
              if (before != null) {
                var result: Array<Val> = [];
                for (v in titems) {
                  var match = switch v { case VRec(f): switch f.get("key") { case VStr(k): k == before; case _: false; }; case _: false; };
                  if (match) {
                    result.push(moving);
                    result.push(v);
                  } else {
                    result.push(v);
                  }
                }
                titems = result;
              } else {
                titems.push(moving);
              }
            }
            [
              {cell: from, val: VList(of, kept)},
              {cell: to, val: VList(of, titems)}
            ];
          case VInt(_) | VStr(_) | VBool(_) | VRec(_): throw 'gate 2 admitted move on ${Ir.tyName(Ir.tyOf(fcur))}';
        }
      }
    }
  }

  // Gate 2 admits toggle only on bool cells and incr only on int cells.
  static function flip(v: Val): Val {
    return switch v {
      case VBool(b): VBool(!b);
      case VInt(_) | VStr(_) | VList(_, _) | VRec(_): throw 'gate 2 admitted toggle on ${Ir.tyName(Ir.tyOf(v))}';
    }
  }

  static function step(v: Val): Val {
    return switch v {
      case VInt(i): VInt(i + 1);
      case VBool(_) | VStr(_) | VList(_, _) | VRec(_): throw 'gate 2 admitted incr on ${Ir.tyName(Ir.tyOf(v))}';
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
      case NStack(_, _, _) | NText(_) | NButton(_, _) | NEach(_, _)
         | NImg(_, _) | NGrid(_, _, _) | NScreen(_, _) | NCheckout(_, _):
        SRefusal({gate: G2Graph, path: rt.paths.get(nid),
          msg: '"$nid" is ${aKind(k)} node; only inputs edit'});
    }
  }

  // The web seam (ship spec, `GET /c/<c>`). Canonical snapshot bytes in, one
  // self-contained document out: the same parse and the same fold the
  // workbench runs, then the page. A document the web target cannot serve
  // comes back as its refusal rendered — never as a page with a dead control
  // standing in it.
  public static function renderPage(stateBytes: String, ?tokens: String, ?theme: String,
                                    ?langJson: String, ?creation: String, ?screen: String,
                                    runtime: Bool = false): String {
    var look = Site.themed(tokens != null ? tokens : haxe.Resource.getString("tokens"), theme);
    var lang = Site.readLang(langJson);
    var c = creation == null ? "" : creation;
    return switch Parse.parseApp(stateBytes) {
      case PRefusal(r): Site.refused(r, look, lang, c);
      case PApp(app): switch Site.check(app, runtime) {
        case null: Site.html(opened(app, screen), look, lang, c, runtime);
        case r: Site.refused(r, look, lang, c);
      }
    };
  }

  // The page a screen is emitted as opens on that screen, and it opens the way
  // a press would: one set into the router's cell, no second mechanism.
  static function opened(app: App, screen: Null<String>): Rt {
    var rt = init(app);
    if (screen == null) return rt;
    for (r in Site.routes(app)) {
      if (r.screens.indexOf(screen) < 0) continue;
      switch pulse(rt, [{cell: r.at, val: VStr(screen)}]) {
        case SOk(next): rt = next;
        case SRefusal(_):
        case SCheckout(_):
      }
    }
    return rt;
  }

  // The runtime folded back into a document: one IR→IR morphism, so a rendering
  // walks a document and never a runtime. `state = fold(ledger)` applied one turn
  // further — the evaluator holds the state, so the fold lives here and no target
  // is ever handed an Rt.
  //
  // What the answer carries: every slot resolved (a repeated row's own field,
  // then the language pack `txt`, then the value the evaluated document holds), a
  // repeater expanded into its rows with each row's key scoping the ids it
  // renders, a router holding only the screen that stands, and no edges — every
  // slot one fed is already a string. `txt` keys the authored node id, because
  // that is the id the author wrote and the pack was written against.
  //
  // Cells survive with their current value as `init` and no `from`: they render
  // nothing, but the walk reads the element type of an appended list off them,
  // and a document that emits its own controls has to be able to say one.
  public static function fold(rt: Rt, txt: Map<String, String>): App {
    var cells = [for (c in rt.app.cells) ({
      id: c.id, ty: c.ty, from: null,
      init: cellVal(rt, c.id) == null ? Ir.zero(c.ty) : cellVal(rt, c.id)
    } : Cell)];
    var root: Node = {
      id: rt.app.root.id,
      k: foldKind(rt, rt.app.root.k, rt.app.root.id, txt, null),
      style: Ir.copyStyle(rt.app.root.style)
    };
    return Ir.app(rt.app.v, cells, [], root, null);
  }

  static function foldKind(rt: Rt, k: NodeKind, id: NodeId, txt: Map<String, String>,
      item: Null<Val>): NodeKind {
    return switch k {
      case NText(_): NText(said(rt, id, SText, txt, item));
      case NButton(_, act): NButton(said(rt, id, SLabel, txt, item), act);
      case NInput(cell, placeholder): NInput(cell, placeholder);
      case NCheckout(label, list): NCheckout(label, list);
      case NImg(src, alt): NImg(src, txt.exists(id) ? txt.get(id) : alt);
      case NStack(dir, gap, kids): NStack(dir, gap, foldKids(rt, kids, txt, item));
      case NGrid(cols, gap, kids): NGrid(cols, gap, foldKids(rt, kids, txt, item));
      // Every row's kids in row order, under the box a repeater already draws.
      // An id is unique in the document, so a row scopes every node standing
      // under it, not only the one the repeater names.
      case NEach(src, kids): {
        var tmpl = sortKids(kids);
        var rows: Array<ChildEntry> = [];
        for (row in listOf(rt, src))
          for (e in tmpl) rows.push(foldKid(rt, e, txt, row, rows.length));
        NStack(DV, Within, rows);
      }
      // At most one screen stands; the rest are absent from the answer rather
      // than hidden by style. A router naming no screen keeps an empty kid list,
      // which a rendering draws as nothing.
      case NScreen(at, kids): {
        var only = shownKid(rt, at, kids);
        NScreen(at, only == null ? [] : [foldKid(rt, only, txt, item, 0)]);
      }
    }
  }

  static function foldKids(rt: Rt, kids: Array<ChildEntry>, txt: Map<String, String>,
      item: Null<Val>): Array<ChildEntry> {
    var sorted = sortKids(kids);
    return [for (i in 0...sorted.length) foldKid(rt, sorted[i], txt, item, i)];
  }

  // `pos` is re-issued as the index the fold placed the child at, zero-padded so
  // the string sort every rendering does is the order written here. A repeater's
  // rows would otherwise carry the template's own pos once per row, and equal
  // sort keys have no stated tie-break.
  static function foldKid(rt: Rt, e: ChildEntry, txt: Map<String, String>,
      item: Null<Val>, at: Int): ChildEntry {
    return ({
      id: item == null ? e.id : scopedId(e.id, item),
      pos: StringTools.lpad(Std.string(at), "0", 8),
      k: foldKind(rt, e.k, e.id, txt, item),
      style: Ir.copyStyle(e.style)
    } : ChildEntry);
  }

  static function sortKids(kids: Array<ChildEntry>): Array<ChildEntry> {
    var sorted = kids.copy();
    sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
    return sorted;
  }

  static function scopedId(id: NodeId, item: Val): NodeId {
    return switch Ir.resolve(item, [PField("key")]) {
      case VStr(k): Ir.scopeId(id, k);
      case _: id;
    }
  }

  static function listOf(rt: Rt, src: CellId): Array<Val> {
    return switch rt.cells.get(src) { case VList(_, its): its; case _: []; };
  }

  // The string a slot shows. A repeated row reads its field first — the pack keys
  // the authored node, and a row's text is data, not chrome.
  static function said(rt: Rt, id: NodeId, slot: Slot, txt: Map<String, String>,
      item: Null<Val>): String {
    var live = fieldSlot(rt, id, slot, item);
    if (live != null) return live;
    if (txt.exists(id)) return txt.get(id);
    var held = rt.slots.get(seat(id, slot));
    return held == null ? "" : held;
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
        m.set("kids", new JsonArray([for (kid in kids) childView(rt, kid, null)]));
      case NGrid(cols, gap, kids):
        m.set("cols", new JsonString(Ir.colsName(cols)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        m.set("kids", new JsonArray([for (kid in kids) childView(rt, kid, null)]));
      case NImg(src, alt):
        m.set("src", new JsonString(src));
        m.set("alt", new JsonString(alt));
      case NText(_):
        m.set("content", new JsonString(rt.slots.get(seat(n.id, SText))));
      case NButton(_, act):
        m.set("label", new JsonString(rt.slots.get(seat(n.id, SLabel))));
        m.set("act", Ser.actJson(act));
      case NInput(cell, placeholder):
        m.set("cell", new JsonString(cell));
        m.set("placeholder", new JsonString(placeholder));
        m.set("value", new JsonString(bound(rt.cells.get(cell))));
      case NCheckout(label, list):
        m.set("label", new JsonString(label));
        m.set("list", new JsonString(list));
      case NEach(src, kids):
        m.set("src", new JsonString(src));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray(eachView(rt, src, sorted)));
      case NScreen(at, kids):
        m.set("at", new JsonString(at));
        m.set("kids", new JsonArray(screenView(rt, at, kids, null)));
    }
    return new JsonObject(m);
  }

  // The screen a router's cell names, or null when it names none. The one
  // body of the shown-screen rule (D40): Site's pages and ui's layout, paint
  // and layers marking all read it here.
  public static function shownKid(rt: Rt, at: CellId, kids: Array<ChildEntry>): Null<ChildEntry> {
    var cur = switch rt.cells.get(at) { case VStr(s): s; case _: ""; };
    for (kid in kids) if ((kid.id : String) == cur) return kid;
    return null;
  }

  // Every screen is indexed, one is painted: the kid the router's cell names.
  // Gate 2 proved the cell holds one of their ids, so this is at most one kid.
  static function screenView(rt: Rt, at: CellId, kids: Array<ChildEntry>,
      item: Null<Val>): Array<JsonValue> {
    var only = shownKid(rt, at, kids);
    return only == null ? [] : [childView(rt, only, item)];
  }

  static function eachView(rt: Rt, src: CellId, kids: Array<ChildEntry>): Array<JsonValue> {
    var items: Array<Val> = switch rt.cells.get(src) { case VList(_, items): items; case _: []; };
    var out: Array<JsonValue> = [];
    for (item in items) {
      var key = switch Ir.resolve(item, [PField("key")]) { case VStr(k): k; case _: "?"; };
      for (kid in kids) {
        out.push(childView(rt, kid, item));
      }
    }
    return out;
  }

  static function keyOf(item: Val): String {
    return switch Ir.resolve(item, [PField("key")]) { case VStr(k): k; case _: "?"; };
  }


  public static function fieldSlot(rt: Rt, id: NodeId, slot: Slot, item: Null<Val>): Null<String> {
    if (item == null) return null;
    for (e in rt.app.edges) {
      if ((e.dst : String) != (id : String) || e.slot != slot) continue;
      switch e.src {
        case SField(name):
          var v = Ir.resolve(item, [PField(name)]);
          return v == null ? null : lam(e.fn, v);
        case SCell(_):
      }
    }
    return null;
  }

  static function childView(rt: Rt, e: ChildEntry, item: Null<Val>): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(item == null ? e.id : Ir.scopeId(e.id, keyOf(item))));
    m.set("k", new JsonString(Ir.kindName(e.k)));
    m.set("pos", new JsonString(e.pos));
    switch e.k {
      case NStack(dir, gap, kids):
        m.set("dir", new JsonString(Ir.dirName(dir)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        m.set("kids", new JsonArray([for (kid in kids) childView(rt, kid, item)]));
      case NGrid(cols, gap, kids):
        m.set("cols", new JsonString(Ir.colsName(cols)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        m.set("kids", new JsonArray([for (kid in kids) childView(rt, kid, item)]));
      case NImg(src, alt):
        m.set("src", new JsonString(src));
        m.set("alt", new JsonString(alt));
      case NText(_):
        var live = fieldSlot(rt, e.id, SText, item);
        m.set("content", new JsonString(live != null ? live : rt.slots.get(seat(e.id, SText))));
      case NButton(_, act):
        var live = fieldSlot(rt, e.id, SLabel, item);
        m.set("label", new JsonString(live != null ? live : rt.slots.get(seat(e.id, SLabel))));
        m.set("act", Ser.actJson(act));
      case NInput(cell, placeholder):
        m.set("cell", new JsonString(cell));
        m.set("placeholder", new JsonString(placeholder));
        m.set("value", new JsonString(bound(rt.cells.get(cell))));
      case NCheckout(label, list):
        m.set("label", new JsonString(label));
        m.set("list", new JsonString(list));
      case NEach(src, kids):
        m.set("src", new JsonString(src));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray(eachView(rt, src, sorted)));
      case NScreen(at, kids):
        m.set("at", new JsonString(at));
        m.set("kids", new JsonArray(screenView(rt, at, kids, item)));
    }
    return new JsonObject(m);
  }

  // Gate 2 admits only str cells as input bindings.
  static function bound(v: Val): String {
    return switch v {
      case VStr(s): s;
      case VInt(_) | VBool(_) | VList(_, _) | VRec(_): throw 'gate 2 admitted an input on ${Ir.tyName(Ir.tyOf(v))}';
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
      switch e.src {
        case SCell(id):
          // When an edge sources the clock and carries an `anim`, the slot is
          // fed the sampled value (a function of the clock), not the raw
          // millisecond count — so a clock edge can ease between keyframes.
          // Absent `anim` binds the raw cell value exactly as before.
          var v = rt.cells.get(id);
          if (e.anim != null) {
            var ms = switch (v) { case VInt(m): m; case _: 0; };
            v = AnimTools.sample(e.anim, ms);
          }
          rt.slots.set(seat(e.dst, e.slot), lam(e.fn, v));
          evals++;
        case SField(_):
      }
    }
  }

  // The str projection of Ir.apply, which is the one definition of what a λ
  // computes. A slot holds a str, so a λ yielding anything else is refused by
  // gate 2 before it can reach here.
  public static function lam(f: Fn, v: Val): String {
    return switch Ir.apply(f, v) {
      case VStr(s): s;
      case out: throw 'gate 2 admitted ${Ir.fnName(f)} yielding ${Ir.tyName(Ir.tyOf(out))} into a slot';
    }
  }
}
