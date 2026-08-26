package kernel.ir;

import kernel.canonical.*;
import kernel.ir.Anim;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// Two gates. Gate 1 is shape: strict keys, exact JSON types, closed enum
// spellings, id charset, integers only. Nothing is coerced and nothing is
// defaulted — the first refusal in canonical document order is returned.
// Internally gate failures throw a Refusal; the public surface is a variant.
class Parse {
  public static function parseApp(bytes: String): Parsed {
    var doc: JsonValue;
    try {
      doc = Canonical.parse(bytes);
    } catch (e: String) {
      return PRefusal(fromCanonical(e));
    }
    try {
      return PApp(graph(app(doc)));
    } catch (r: Refusal) {
      return PRefusal(r);
    }
  }

  // Gate 2 over an App that was built rather than read. The collection λs carry
  // a payload and so have no wire word yet (NOTES N3), which would otherwise
  // put every document holding one beyond the reach of its own gate.
  public static function checkApp(a: App): Parsed {
    try {
      return PApp(graph(a));
    } catch (r: Refusal) {
      return PRefusal(r);
    }
  }

  // Canonical.parse reports 'at <path>: <msg>' with a "$"-rooted path; the IR
  // paths are root-relative. Whole-document problems keep the path "$".
  static function fromCanonical(e: String): Refusal {
    var at = e.indexOf(": ");
    if (e.substr(0, 3) != "at " || at < 0) return {gate: G1Shape, path: "$", msg: e};
    var path = e.substring(3, at);
    var msg = e.substr(at + 2);
    if (path == "$") return {gate: G1Shape, path: "$", msg: msg};
    if (path.substr(0, 2) == "$.") return {gate: G1Shape, path: path.substr(2), msg: msg};
    return {gate: G1Shape, path: "$", msg: msg};
  }

  static function g1<T>(path: String, msg: String): T {
    throw ({gate: G1Shape, path: path, msg: msg} : Refusal);
  }

  static function g2<T>(path: String, msg: String): T {
    throw ({gate: G2Graph, path: path, msg: msg} : Refusal);
  }

  // Locals are read in canonical key order throughout, so the refusal
  // returned is the first one in document order.
  static function app(v: JsonValue): App {
    var o = obj(v, "$");
    keys(o, "", ["cells", "edges", "root", "v"], ["clock", "fork"]);
    var cellsJson = arr(o.get("cells"), "cells");
    var cells = [for (i in 0...cellsJson.length) cell(cellsJson[i], 'cells[$i]')];
    var edgesJson = arr(o.get("edges"), "edges");
    var edges = [for (i in 0...edgesJson.length) edge(edgesJson[i], 'edges[$i]')];
    var cellTy = new Map<String, Ty>();
    for (c in cells) if (!cellTy.exists(c.id)) cellTy.set(c.id, c.ty);
    var root = node(o.get("root"), "root", cellTy);
    var ver = int(o.get("v"), "v");
    var clock = o.get("clock") == null ? null : str(o.get("clock"), "clock");
    var fork = o.get("fork");
    return {v: ver, cells: cells, edges: edges, root: root, clock: clock, fork: fork};
  }

  // Gate 2 is meaning: declared once, references resolved, every edge typed at
  // both ends, at most one writer per slot. Items are visited in document
  // order (cells, edges, root, v); a check that needs another key's value runs
  // after that precondition but still reports at its own path.
  static function graph(a: App): App {
    var cellTy = new Map<String, Ty>();
    for (i in 0...a.cells.length) {
      var c = a.cells[i];
      var cid: String = c.id;
      if (cellTy.exists(cid)) g2('cells[$i].id', 'cell "$cid" is already declared');
      // A derived cell states no init: its type is checked against its
      // expression instead, which needs the whole cell table and so runs once
      // the table is complete.
      if (c.init != null) {
        if (!Ir.eqTy(Ir.tyOf(c.init), c.ty)) {
          g2('cells[$i].init',
            'cell "$cid" is ${Ir.tyName(c.ty)}, init holds ${Ir.tyName(Ir.tyOf(c.init))}');
        }
        checkVal(c.init, c.ty, 'cells[$i].init');
      }
      checkTy(c.ty, 'cells[$i].ty');
      cellTy.set(cid, c.ty);
    }

    // Derived cells: their expression type must match their declared type.
    // While the cell table is being walked, also index which cells are derived
    // so actions and inputs can refuse to write to them.
    var derived = new Map<String, Bool>();
    for (i in 0...a.cells.length) {
      var c = a.cells[i];
      if (c.from != null) {
        var cid: String = c.id;
        derived.set(cid, true);
        checkNoField(c.from, 'cells[$i].from');
        var got = exprTy(c.from, cellTy, 'cells[$i].from');
        if (got != null && !Ir.eqTy(got, c.ty)) {
          g2('cells[$i].from', 'cell "$cid" is ${Ir.tyName(c.ty)}, expression yields ${Ir.tyName(got)}');
        }
      }
    }

    // Check for cycles among derived cells: if a derived cell's transitive
    // dependencies reach back to itself, the expression would never settle.
    checkCycle(derived, a.cells);

    // The clock is a cell reference, so it is checked once the cell table is
    // complete and reported at its own key — document order between cells and
    // edges. Only an int cell can hold elapsed milliseconds.
    if (a.clock != null) {
      var cid: String = a.clock;
      if (!cellTy.exists(cid)) g2("clock", 'no cell named "$cid"');
      var held = cellTy.get(cid);
      if (!Ir.eqTy(held, TInt)) {
        g2("clock", 'cell "$cid" is ${Ir.tyName(held)}, the clock wants ${Ir.tyName(TInt)}');
      }
    }

    var kinds = new Map<String, NodeKind>();
    index(a.root, kinds);

    var inEach = new Map<String, Bool>();
    indexInsideEach(a.root, inEach, false);

    var writer = new Map<String, Bool>();
    for (i in 0...a.edges.length) {
      var e = a.edges[i];
      var p = 'edges[$i]';
      var dst: String = e.dst;
      var slot = Ir.slotName(e.slot);
      if (!kinds.exists(dst)) g2('$p.dst', 'no node named "$dst"');
      switch e.src {
        case SCell(src):
          if (!cellTy.exists(src)) g2('$p.src', 'no cell named "$src"');
          var held = cellTy.get(src);
          switch Ir.check(e.fn, held) {
            case CRefusal(m): g2('$p.fn', '$m, cell "$src" holds ${Ir.tyName(held)}');
            case COk(outt):
              if (!Ir.eqTy(outt, Ir.slotTy(e.slot))) {
                g2('$p.slot',
                  '${Ir.fnName(e.fn)} yields ${Ir.tyName(outt)}, slot $slot wants ${Ir.tyName(Ir.slotTy(e.slot))}');
              }
          }
        case SField(name):
          if (!inEach.exists(dst)) g2('$p.src', 'field source ".$name" has no enclosing NEach');
      }
      var k = kinds.get(dst);
      if (!Ir.ownsSlot(k, e.slot)) {
        g2('$p.slot',
          'slot $slot belongs to a ${owner(e.slot)} node, node "$dst" has kind ${Ir.kindName(k)}');
      }
      var seat = '$dst\t$slot';
      if (writer.exists(seat)) g2(p, 'slot $slot of node "$dst" already has a writer');
      writer.set(seat, true);
      // Animation is a function of the document's time: an `anim` is valid
      // only on a clock-sourced edge, naming a TInt cell, so it is refused
      // here with the edge's path. The λ must accept TInt too, since every
      // sampled value is an integer.
      if (e.anim != null) {
        switch e.src {
          case SCell(src):
            // The λ-input check (the λ must accept the sampled TInt value) is
            // already enforced by the generic fn-versus-source-type check
            // above: an animated edge sources the clock, and the clock cell is
            // TInt (enforced at its own key), so that check refuses any λ that
            // cannot take an int. Animation is a function of the clock, so an
            // anim on any other cell source is refused here.
            var held = cellTy.get(src);
            var isClock = (a.clock != null && (src : String) == (a.clock : String));
            if (!isClock) g2('$p.anim', 'animation is a function of the clock; edge "$p" sources cell "$src", not the clock');
            var ks = e.anim.keys;
            if (ks.length < 2) g2('$p.anim', 'an animation names two or more keyframes, found ${ks.length}');
            var prev = ks[0].t;
            for (i in 1...ks.length) {
              if (ks[i].t <= prev) g2('$p.anim', 'keyframes are not strictly increasing (${prev} -> ${ks[i].t})');
              prev = ks[i].t;
            }
            for (i in 0...ks.length) {
              switch (ks[i].v) {
                case VInt(_):
                case _: g2('$p.anim[$i].v', 'keyframes hold integer values, found ${Ir.valName(ks[i].v)}');
              }
            }
          case SField(_):
            g2('$p.anim', 'animation is a function of the clock; edge "$p" sources a field, not the clock');
        }
      }
    }

    var rs = routers(a);
    for (r in rs) {
      var init = null;
      for (c in a.cells) if ((c.id : String) == r.at) init = c.init;
      switch init {
        case VStr(v) if (r.kids.exists(v)):
        case VStr(v): g2('${r.path}.at', 'cell "${r.at}" opens on "$v", which is not a screen of this router');
        case _: g2('${r.path}.at', 'cell "${r.at}" must open on a screen of this router');
      }
    }
    routes(a.root.k, "root", rs);

    check(a.root, "root", new Map<String, Bool>(), cellTy, derived);
    if (a.v != 0) g2("v", 'schema version must be 0, found ${a.v}');
    return a;
  }

  // Every router in the document, with the ids of its screens. A router is
  // refused inside another router and inside a repeater: both would make the
  // screen shown a function of something other than the router's own cell.
  static function routers(a: App): Array<{at: String, path: String, kids: Map<String, Bool>}> {
    var out = [];
    walkRouters(a.root.k, "root", out, false, false);
    return out;
  }

  static function walkRouters(k: NodeKind, path: String,
      out: Array<{at: String, path: String, kids: Map<String, Bool>}>,
      inRouter: Bool, inEach: Bool): Void {
    switch k {
      case NScreen(at, kids):
        if (inRouter) g2(path, 'a router cannot stand inside another router');
        if (inEach) g2(path, 'a router cannot stand inside a repeater');
        var ids = new Map<String, Bool>();
        for (kid in kids) ids.set(kid.id, true);
        out.push({at: at, path: path, kids: ids});
        for (i in 0...kids.length) walkRouters(kids[i].k, '$path.kids[$i]', out, true, inEach);
      case NEach(_, kids):
        for (i in 0...kids.length) walkRouters(kids[i].k, '$path.kids[$i]', out, inRouter, true);
      case NStack(_, _, kids) | NGrid(_, _, kids):
        for (i in 0...kids.length) walkRouters(kids[i].k, '$path.kids[$i]', out, inRouter, inEach);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  // A link is an ASet carrying a literal, so a link that leads nowhere is
  // decided here: no runtime branch for an unknown screen exists.
  static function routes(k: NodeKind, path: String,
      rs: Array<{at: String, path: String, kids: Map<String, Bool>}>): Void {
    switch k {
      case NButton(_, ASet(cell, to)):
        for (r in rs) {
          if (r.at != (cell : String)) continue;
          switch to {
            case VStr(v) if (r.kids.exists(v)):
            case VStr(v): g2('$path.act.to', 'no screen named "$v" on router "${r.path}"');
            case _: g2('$path.act.to', 'a screen is named by a str, cell "${r.at}" was set to ${Ir.tyName(Ir.tyOf(to))}');
          }
        }
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
        for (i in 0...kids.length) routes(kids[i].k, '$path.kids[$i]', rs);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  // Gate 2 applicability: bg, pad, radius bind everywhere; fg and step to
  // text-bearing kinds; motion to interactive kinds. Fields visited in
  // canonical style key order.
  static function applies(k: NodeKind, s: Style, path: String): Void {
    switch s.fg {
      case Some(_): switch k {
        case NStack(_, _, _):
          g2('$path.style.fg', 'a stack bears no type; fg belongs to text-bearing nodes (text, button, input)');
        case NText(_) | NButton(_, _) | NInput(_, _) | NCheckout(_, _):
        case NEach(_, _):
          g2('$path.style.fg', 'a repeater bears no type; fg belongs to text-bearing nodes (text, button, input, checkout)');
        case NGrid(_, _, _):
          g2('$path.style.fg', 'a grid bears no type; fg belongs to text-bearing nodes (text, button, input)');
        case NImg(_, _):
          g2('$path.style.fg', 'an image bears no type; fg belongs to text-bearing nodes (text, button, input)');
        case NScreen(_, _):
          g2('$path.style.fg', 'a router bears no type; fg belongs to text-bearing nodes (text, button, input)');
      }
      case None:
    }
    switch s.motion {
      case Some(_): switch k {
        case NStack(_, _, _):
          g2('$path.style.motion', 'a stack has no state flips; motion belongs to interactive nodes (button, input)');
        case NText(_):
          g2('$path.style.motion', 'a text node has no state flips; motion belongs to interactive nodes (button, input)');
        case NButton(_, _) | NInput(_, _) | NCheckout(_, _):
        case NEach(_, _):
          g2('$path.style.motion', 'a repeater has no state flips; motion belongs to interactive nodes (button, input, checkout)');
        case NGrid(_, _, _):
          g2('$path.style.motion', 'a grid has no state flips; motion belongs to interactive nodes (button, input)');
        case NImg(_, _):
          g2('$path.style.motion', 'an image has no state flips; motion belongs to interactive nodes (button, input)');
        case NScreen(_, _):
          g2('$path.style.motion', 'a router has no state flips; motion belongs to interactive nodes (button, input)');
      }
      case None:
    }
    switch s.step {
      case Some(_): switch k {
        case NStack(_, _, _):
          g2('$path.style.step', 'a stack bears no type; steps belong to text-bearing nodes (text, button, input)');
        case NText(_) | NButton(_, _) | NInput(_, _) | NCheckout(_, _):
        case NEach(_, _):
          g2('$path.style.step', 'a repeater bears no type; steps belong to text-bearing nodes (text, button, input, checkout)');
        case NGrid(_, _, _):
          g2('$path.style.step', 'a grid bears no type; steps belong to text-bearing nodes (text, button, input)');
        case NImg(_, _):
          g2('$path.style.step', 'an image bears no type; steps belong to text-bearing nodes (text, button, input)');
        case NScreen(_, _):
          g2('$path.style.step', 'a router bears no type; steps belong to text-bearing nodes (text, button, input)');
      }
      case None:
    }
  }

  // First occurrence wins; duplicates are reported by check() in tree order.
  static function index(n: Node, kinds: Map<String, NodeKind>): Void {
    var nid: String = n.id;
    if (!kinds.exists(nid)) kinds.set(nid, n.k);
    switch n.k {
      case NStack(_, _, kids): for (kid in kids) indexEntry(kid, kinds);
      case NEach(_, kids): for (kid in kids) indexEntry(kid, kinds);
      case NGrid(_, _, kids): for (kid in kids) indexEntry(kid, kinds);
      case NScreen(_, kids): for (kid in kids) indexEntry(kid, kinds);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  static function indexEntry(e: ChildEntry, kinds: Map<String, NodeKind>): Void {
    var eid: String = e.id;
    if (!kinds.exists(eid)) kinds.set(eid, e.k);
    switch e.k {
      case NStack(_, _, kids): for (kid in kids) indexEntry(kid, kinds);
      case NEach(_, kids): for (kid in kids) indexEntry(kid, kinds);
      case NGrid(_, _, kids): for (kid in kids) indexEntry(kid, kinds);
      case NScreen(_, kids): for (kid in kids) indexEntry(kid, kinds);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  static function indexInsideEach(n: Node, inEach: Map<String, Bool>, inside: Bool): Void {
    switch n.k {
      case NStack(_, _, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, inside);
      case NEach(_, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, true);
      case NGrid(_, _, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, inside);
      case NScreen(_, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, inside);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  static function indexInsideEachEntry(e: ChildEntry, inEach: Map<String, Bool>, inside: Bool): Void {
    if (inside) inEach.set(e.id, true);
    switch e.k {
      case NStack(_, _, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, inside);
      case NEach(_, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, true);
      case NGrid(_, _, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, inside);
      case NScreen(_, kids):
        for (kid in kids) indexInsideEachEntry(kid, inEach, inside);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  // Per kind, keys are visited in canonical order: act before id on a button,
  // cell before id on an input, id before kids on a stack.
  static function check(n: Node, path: String, seen: Map<String, Bool>, cellTy: Map<String, Ty>, derived: Map<String, Bool>): Void {
    switch n.k {
      case NStack(_, _, kids):
        dup(n, path, seen);
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
      case NText(_):
        dup(n, path, seen);
      case NButton(_, act):
        actTypes(act, path, cellTy, derived);
        dup(n, path, seen);
      case NInput(cell, _):
        var cid: String = cell;
        if (!cellTy.exists(cid)) g2('$path.cell', 'no cell named "$cid"');
        if (derived.exists(cid)) g2('$path.cell', 'cell "$cid" is derived, inputs need an authored cell');
        var held = cellTy.get(cid);
        if (held != TStr) {
          g2('$path.cell', 'input binds cell "$cid" which is ${Ir.tyName(held)}, inputs need str');
        }
        dup(n, path, seen);
      case NCheckout(_, list):
        var cid: String = list;
        if (!cellTy.exists(cid)) g2('$path.list', 'no cell named "$cid"');
        var held = cellTy.get(cid);
        switch held {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.list', 'checkout list cell "$cid" is ${Ir.tyName(held)}, checkout needs a list');
        }
        dup(n, path, seen);
      case NEach(src, kids):
        var cid: String = src;
        if (!cellTy.exists(cid)) g2('$path.src', 'no cell named "$cid"');
        var held = cellTy.get(cid);
        switch held {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.src', 'each source cell "$cid" is ${Ir.tyName(held)}, each needs a list');
        }
        dup(n, path, seen);
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
      case NImg(_, alt):
        if (alt == "") g2('$path.alt', 'image "${n.id}" has no alt; an image carries a description');
        dup(n, path, seen);
      case NGrid(_, _, kids):
        dup(n, path, seen);
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
      case NScreen(_, kids):
        dup(n, path, seen);
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
    }
    applies(n.k, n.style, path);
  }

  static function checkEntry(e: ChildEntry, path: String, seen: Map<String, Bool>, cellTy: Map<String, Ty>, derived: Map<String, Bool>): Void {
    var eid: String = e.id;
    if (seen.exists(eid)) g2('$path.id', 'node "$eid" is already declared');
    seen.set(eid, true);
    switch e.k {
      case NStack(_, _, kids):
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
      case NText(_):
      case NButton(_, act):
        actTypes(act, path, cellTy, derived);
      case NInput(cell, _):
        var cid: String = cell;
        if (!cellTy.exists(cid)) g2('$path.cell', 'no cell named "$cid"');
        if (derived.exists(cid)) g2('$path.cell', 'cell "$cid" is derived, inputs need an authored cell');
        var held = cellTy.get(cid);
        if (held != TStr) {
          g2('$path.cell', 'input binds cell "$cid" which is ${Ir.tyName(held)}, inputs need str');
        }
      case NCheckout(_, list):
        var cid: String = list;
        if (!cellTy.exists(cid)) g2('$path.list', 'no cell named "$cid"');
        var held = cellTy.get(cid);
        switch held {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.list', 'checkout list cell "$cid" is ${Ir.tyName(held)}, checkout needs a list');
        }
      case NEach(src, kids):
        var cid: String = src;
        if (!cellTy.exists(cid)) g2('$path.src', 'no cell named "$cid"');
        var held = cellTy.get(cid);
        switch held {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.src', 'each source cell "$cid" is ${Ir.tyName(held)}, each needs a list');
        }
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
      case NImg(_, alt):
        if (alt == "") g2('$path.alt', 'image "$eid" has no alt; an image carries a description');
      case NGrid(_, _, kids):
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
      case NScreen(_, kids):
        for (i in 0...kids.length) checkEntry(kids[i], '$path.kids[$i]', seen, cellTy, derived);
    }
    applies(e.k, e.style, path);
  }

  static function dup(n: Node, path: String, seen: Map<String, Bool>): Void {
    var nid: String = n.id;
    if (seen.exists(nid)) g2('$path.id', 'node "$nid" is already declared');
    seen.set(nid, true);
  }

  // Walks a declared type down a path. A key step and a row step both select
  // an element, so they type the same; only the row's identity differs, and
  // identity is a runtime fact.
  static function pathTy(t: Ty, steps: Array<Step>): Null<Ty> {
    var cur = t;
    for (s in steps) {
      switch [cur, s] {
        case [TList(of), PKey(_)] | [TList(of), PRow]: cur = of;
        case [TRec(fs), PField(n)]: {
          var ft: Null<Ty> = null;
          for (f in fs) if (f.name == n) ft = f.ty;
          if (ft == null) return null;
          cur = ft;
        }
        case [_, _]: return null;
      }
    }
    return cur;
  }

  // The type an expression yields, or none when only the repeater's item could
  // say — gate 2 holds the cell table, never the row. An XField yields none
  // because its type depends on the enclosing repeater's element record.
  static function exprTy(x: Expr, cellTy: Map<String, Ty>, path: String): Null<Ty> {
    return switch x {
      case XLit(v): Ir.tyOf(v);
      case XCell(c): {
        var cid: String = c;
        if (!cellTy.exists(cid)) g2('$path.cell', 'no cell named "$cid"');
        cellTy.get(cid);
      }
      case XField(_): null;
      case XBin(op, l, r): {
        var lt = exprTy(l, cellTy, '$path.l');
        var rt = exprTy(r, cellTy, '$path.r');
        if (lt == null || rt == null) return null;
        switch op {
          case BAdd:
            if (Ir.eqTy(lt, TStr) && Ir.eqTy(rt, TStr)) return TStr;
            if (Ir.eqTy(lt, TInt) && Ir.eqTy(rt, TInt)) return TInt;
            g2(path, '${Ir.binName(op)} wants two ints or two strs, left holds ${Ir.tyName(lt)}, right holds ${Ir.tyName(rt)}');
          case BSub | BMul | BDiv | BMod:
            if (Ir.eqTy(lt, TInt) && Ir.eqTy(rt, TInt)) return TInt;
            g2(path, '${Ir.binName(op)} wants two ints, left holds ${Ir.tyName(lt)}, right holds ${Ir.tyName(rt)}');
        }
      }
      case XFn(f, of): {
        var inn = exprTy(of, cellTy, '$path.of');
        if (inn == null) return null;
        switch Ir.check(f, inn) {
          case COk(t): {
            predOperand(f, inn, cellTy, path);
            return t;
          }
          case CRefusal(m): g2(path, m);
        }
      }
    }
  }

  // A filter's operand is compared with the field it tests. Gate 1 types only a
  // literal operand — every other shape reads a cell or the enclosing row, so
  // only gate 2 can resolve it. A null yield means the row alone could say, and
  // the comparison waits for the repeater rather than guessing.
  static function predOperand(f: Fn, inn: Ty, cellTy: Map<String, Ty>, path: String): Void {
    var pred = switch f {
      case FFilter(p): p;
      case _: return;
    }
    var fs = Ir.elemFields(inn);
    if (fs == null) return;
    var want = Ir.fieldTy(fs, pred.field);
    if (want == null) return;
    var got = exprTy(pred.to, cellTy, '$path.pred');
    if (got == null) return;
    if (!Ir.eqTy(got, want)) {
      g2('$path.pred',
        'filter "${pred.field}" is ${Ir.tyName(want)}, the operand holds ${Ir.tyName(got)}');
    }
  }

  static function actTypes(act: ActionData, path: String, cellTy: Map<String, Ty>, derived: Map<String, Bool>): Void {
    var cell: String = actCell(act);
    if (!cellTy.exists(cell)) g2('$path.act.cell', 'no cell named "$cell"');
    if (derived.exists(cell)) g2('$path.act.cell', 'cell "$cell" is derived, actions need an authored cell');
    var held = cellTy.get(cell);
    switch act {
      case ASet(_, to):
        if (!Ir.eqTy(Ir.tyOf(to), held)) {
          g2('$path.act.to',
            'cell "$cell" is ${Ir.tyName(held)}, to holds ${Ir.tyName(Ir.tyOf(to))}');
        }
        checkVal(to, held, '$path.act.to');
      case AToggle(p):
        if (p.steps.length == 0) {
          if (held != TBool) g2('$path.act.cell', 'toggle needs a bool cell, "$cell" is ${Ir.tyName(held)}');
        } else switch pathTy(held, p.steps) {
          case TBool:
          case null: g2('$path.act.path', 'toggle path does not resolve in cell "$cell"');
          case t: g2('$path.act.path', 'toggle needs a bool, the path holds ${Ir.tyName(t)}');
        }
      case AIncr(_):
        if (held != TInt) g2('$path.act.cell', 'incr needs an int cell, "$cell" is ${Ir.tyName(held)}');
      case AAppend(_, seq, fields):
        var sid: String = seq;
        if (!cellTy.exists(sid)) g2('$path.act.seq', 'no cell named "$sid"');
        if (cellTy.get(sid) != TInt) {
          g2('$path.act.seq', 'append counts keys with an int cell, "$sid" is ${Ir.tyName(cellTy.get(sid))}');
        }
        switch held {
          case TList(TRec(fs)):
            for (i in 0...fields.length) {
              var f = fields[i];
              if (f.name == "key") {
                g2('$path.act.fields[$i].name', 'the key is issued by append, never authored');
              }
              var want: Null<Ty> = null;
              for (rf in fs) if (rf.name == f.name) want = rf.ty;
              if (want == null) {
                g2('$path.act.fields[$i].name',
                  'field "${f.name}" is absent, the record carries ${Ir.fieldNames(fs)}');
              }
              var got = exprTy(f.from, cellTy, '$path.act.fields[$i].from');
              if (got != null && !Ir.eqTy(got, want)) {
                g2('$path.act.fields[$i].from',
                  'field "${f.name}" is ${Ir.tyName(want)}, the operand holds ${Ir.tyName(got)}');
              }
            }
          case TList(elemTy):
            g2('$path.act.list', 'append builds a record, list "$cell" holds ${Ir.tyName(elemTy)}');
          case TInt | TStr | TBool | TRec(_):
            g2('$path.act.list', 'append needs a list cell, "$cell" is ${Ir.tyName(held)}');
        }
      case ADrop(_, k):
        switch held {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.act.list', 'drop needs a list cell, "$cell" is ${Ir.tyName(held)}');
        }
        var got = exprTy(k, cellTy, '$path.act.key');
        if (got != null && got != TStr) {
          g2('$path.act.key', 'drop names a row by key, the operand holds ${Ir.tyName(got)}');
        }
      case APatch(_, _):
      case AMove(fc, tc, _, _):
        var fcid: String = fc;
        var tcid: String = tc;
        if (!cellTy.exists(fcid)) g2('$path.act.from', 'no cell named "$fcid"');
        if (!cellTy.exists(tcid)) g2('$path.act.to', 'no cell named "$tcid"');
        var fheld = cellTy.get(fcid);
        var theld = cellTy.get(tcid);
        switch fheld {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.act.from', 'move needs a list source, "$fcid" is ${Ir.tyName(fheld)}');
        }
        switch theld {
          case TList(_):
          case TInt | TStr | TBool | TRec(_):
            g2('$path.act.to', 'move needs a list destination, "$tcid" is ${Ir.tyName(theld)}');
        }
    }
  }

  static function actCell(a: ActionData): CellId {
    return switch a {
      case ASet(cell, _): cell;
      case AToggle(path): path.root;
      case AIncr(cell): cell;
      case AAppend(list, _, _): list;
      case ADrop(list, _): list;
      case APatch(path, _): path.root;
      case AMove(from, _, _, _): from;
    }
  }

  // A cycle among derived cells means a cell depends on itself transitively:
  // the expression would never settle because evaluating it needs its own
  // value first. Detected once the cell table is complete and every derived
  // cell's type has been validated, then reported at the cell's path.
  static function checkCycle(derived: Map<String, Bool>, cells: Array<Cell>): Void {
    var deps = new Map<String, Array<String>>();
    for (c in cells) if (c.from != null) deps.set(c.id, exprCellIds(c.from));
    for (c in cells) {
      if (c.from == null) continue;
      var gray = new Map<String, Bool>();
      var ring = visitCycle(c.id, deps, gray, []);
      if (ring != null) {
        g2('cells[${cellIndex(c.id, cells)}].from',
          'cell "${c.id}" would form a cycle: ${ring.join(" -> ")}');
      }
    }
  }

  // Returns the participants of the first cycle reached, in encounter order,
  // closed by the cell the back edge lands on. Children are walked in the order
  // the expression reads them, so the ring a document names never depends on
  // map iteration.
  static function visitCycle(id: String, deps: Map<String, Array<String>>,
      gray: Map<String, Bool>, path: Array<String>): Null<Array<String>> {
    gray.set(id, true);
    path.push(id);
    var children = deps.get(id);
    if (children != null) {
      for (child in children) {
        if (!deps.exists(child)) continue;
        if (gray.exists(child)) return path.slice(path.indexOf(child)).concat([child]);
        var ring = visitCycle(child, deps, gray, path);
        if (ring != null) return ring;
      }
    }
    gray.remove(id);
    path.pop();
    return null;
  }

  // A cell has no enclosing repeater, so a field source has nothing to scope it.
  static function checkNoField(x: Expr, path: String): Void {
    switch x {
      case XField(name): g2('$path.field', 'field source ".$name" has no enclosing NEach');
      case XBin(_, l, r): checkNoField(l, '$path.l'); checkNoField(r, '$path.r');
      case XFn(FFilter(p), of): checkNoField(of, '$path.of'); checkNoField(p.to, '$path.pred');
      case XFn(_, of): checkNoField(of, '$path.of');
      case XLit(_) | XCell(_):
    }
  }

  static function exprCellIds(x: Expr): Array<String> {
    return Ir.exprCells(x);
  }

  static function cellIndex(id: String, cells: Array<Cell>): Int {
    for (i in 0...cells.length) if (cells[i].id == id) return i;
    return -1;
  }

  static function owner(s: Slot): String {
    return switch s {
      case SText: "text";
      case SLabel: "button";
    }
  }

  // A record used as a list element carries the reserved field "key" of type
  // str: item identity is a key, never a position. Sub-types are visited in
  // serialized order, so the refusal path names the document.
  static function checkTy(t: Ty, path: String): Void {
    switch t {
      case TInt | TStr | TBool:
      case TList(of):
        switch of {
          case TRec(fields):
            var kt: Null<Ty> = null;
            for (f in fields) if (f.name == "key") kt = f.ty;
            if (kt == null) g2(path, 'list elements are records without the reserved field "key"');
            if (!Ir.eqTy(kt, TStr)) g2(path, 'reserved field "key" is str, found ${Ir.tyName(kt)}');
          case TInt | TStr | TBool | TList(_):
        }
        checkTy(of, '$path.of');
      case TRec(fields):
        var sorted = Ir.sortFields(fields);
        for (i in 0...sorted.length) checkTy(sorted[i].ty, '$path.fields[$i].ty');
    }
  }

  // Keys are opaque: read as bytes, never parsed, ordered or measured.
  static function itemKey(v: Val): Null<String> {
    return switch v {
      case VRec(fields): switch fields.get("key") {
        case VStr(s): s;
        case _: null;
      }
      case VInt(_) | VStr(_) | VBool(_) | VList(_, _): null;
    }
  }

  static function checkVal(v: Val, expected: Ty, path: String): Void {
    switch [v, expected] {
      case [VList(of, items), TList(elemTy)]:
        // Keys identify items within one list, so the scope of uniqueness is
        // this list alone: the same key in a sibling list is a different item.
        var at = new Map<String, Int>();
        for (i in 0...items.length) {
          var itemPath = '$path.items[$i]';
          var itemTy = Ir.tyOf(items[i]);
          if (!Ir.eqTy(itemTy, elemTy)) {
            g2(itemPath, 'expected ${Ir.tyName(elemTy)}, found ${Ir.tyName(itemTy)}');
          }
          var k = itemKey(items[i]);
          if (k != null) {
            if (at.exists(k)) g2(path, 'duplicate key "$k" at items[${at.get(k)}] and items[$i]');
            at.set(k, i);
          }
          checkVal(items[i], elemTy, itemPath);
        }
      case _:
    }
  }

  // A cell states exactly one origin. Both seats are optional keys and the pair
  // is refused at the cell's own path, so neither the missing-key machinery nor
  // a defaulted value can decide which one was meant.
  static function cell(v: JsonValue, path: String): Cell {
    var o = obj(v, path);
    keys(o, path, ["id", "ty"], ["from", "init"]);
    var hasInit = o.get("init") != null;
    var hasFrom = o.get("from") != null;
    if (hasInit && hasFrom) g1(path, 'a cell states "init" or "from", never both');
    if (!hasInit && !hasFrom) g1(path, 'a cell states "init" or "from", it states neither');
    var cid = id(str(o.get("id"), '$path.id'), '$path.id');
    var init = hasInit ? val(o.get("init"), '$path.init') : null;
    var from = hasFrom ? readExpr(o.get("from"), '$path.from') : null;
    var ty = readTyJson(o.get("ty"), '$path.ty');
    return {id: cid, ty: ty, init: init, from: from};
  }

  static function edge(v: JsonValue, path: String): EdgeData {
    var o = obj(v, path);
    keys(o, path, ["dst", "fn", "slot", "src"], ["anim"]);
    var dst = id(str(o.get("dst"), '$path.dst'), '$path.dst');
    var fnName = str(o.get("fn"), '$path.fn');
    var fn = Ir.readFn(fnName);
    if (fn == null) g1('$path.fn', 'unknown fn "$fnName"');
    var slotName = str(o.get("slot"), '$path.slot');
    var slot = Ir.readSlot(slotName);
    if (slot == null) g1('$path.slot', 'unknown slot "$slotName"');
    var srcRaw = str(o.get("src"), '$path.src');
    var src: Source = if (StringTools.startsWith(srcRaw, ".")) SField(srcRaw.substring(1)) else SCell(id(srcRaw, '$path.src'));
    var anim = o.get("anim") == null ? null : readAnim(o.get("anim"), '$path.anim');
    return {src: src, fn: fn, dst: dst, slot: slot, anim: anim};
  }

  static function readAnim(v: JsonValue, path: String): Anim {
    var o = obj(v, path);
    keys(o, path, ["keys"]);
    var kfs = arr(o.get("keys"), '$path.keys');
    var out: Array<Key> = [];
    for (i in 0...kfs.length) {
      var ko = obj(kfs[i], '$path[$i]');
      keys(ko, '$path[$i]', ["t", "v", "ease"]);
      var t = int(ko.get("t"), '$path[$i].t');
      var kval = val(ko.get("v"), '$path[$i].v');
      var ease = readEase(ko.get("ease"), '$path[$i].ease');
      out.push({t: t, v: kval, ease: ease});
    }
    return {keys: out};
  }

  static function readEase(v: JsonValue, path: String): Ease {
    if (v.kind != JString) g1(path, 'expected an easing string, found ${found(v)}');
    var s = v.sval;
    return switch (s) {
      case "linear": ELinear;
      case "in": EaseIn;
      case "out": EaseOut;
      case "inOut": EaseInOut;
      default:
        if (StringTools.startsWith(s, "spring(") && StringTools.endsWith(s, ")")) {
          var inner = s.substr(7, s.length - 8); // strip "spring(" and trailing ")"
          var parts = inner.split(",");
          if (parts.length != 2) g1(path, 'spring expects "spring(stiffness,damping)"');
          var stiffness = Std.parseFloat(parts[0]);
          var damping = Std.parseFloat(parts[1]);
          if (Math.isNaN(stiffness) || Math.isNaN(damping)) g1(path, 'spring stiffness/damping must be numbers');
          ESpring(stiffness, damping);
        } else if (StringTools.startsWith(s, "bezier(") && StringTools.endsWith(s, ")")) {
          var inner = s.substr(7, s.length - 8); // strip "bezier(" and trailing ")"
          var parts = inner.split(",");
          if (parts.length != 4) g1(path, 'bezier expects "bezier(x1,y1,x2,y2)"');
          var x1 = Std.parseFloat(parts[0]);
          var y1 = Std.parseFloat(parts[1]);
          var x2 = Std.parseFloat(parts[2]);
          var y2 = Std.parseFloat(parts[3]);
          if (Math.isNaN(x1) || Math.isNaN(y1) || Math.isNaN(x2) || Math.isNaN(y2)) g1(path, 'bezier coordinates must be numbers');
          // The CSS law: x pins the curve to a function of progress; y is free
          // so authored curves may overshoot.
          if (x1 < 0.0 || x1 > 1.0 || x2 < 0.0 || x2 > 1.0) g1(path, 'bezier x1/x2 must lie in [0,1]; y may overshoot');
          EBezier(x1, y1, x2, y2);
        } else {
          g1(path, 'unknown easing "$s"');
          ELinear; // unreachable; total over the error
        }
    };
  }

  static function node(v: JsonValue, path: String, cellTy: Map<String, Ty>): Node {
    var o = obj(v, path);
    if (o.get("k") == null) g1(path, 'missing key "k"');
    var kName = str(o.get("k"), '$path.k');
    // The kind is walked first so a node with both an unknown kind and an
    // unknown role refuses on the kind; the role is read once the id is known.
    var n = switch kName {
      case "stack":
        keys(o, path, ["dir", "gap", "id", "k", "kids"]);
        var dirName = str(o.get("dir"), '$path.dir');
        var dir = Ir.readDir(dirName);
        if (dir == null) g1('$path.dir', 'unknown dir "$dirName"');
        var gap = rank(o.get("gap"), '$path.gap');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        ({id: nid, k: NStack(dir, gap, kids), style: sty(o, path)} : Node);
      case "text":
        keys(o, path, ["content", "id", "k"]);
        var content = str(o.get("content"), '$path.content');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        ({id: nid, k: NText(content), style: sty(o, path)} : Node);
      case "button":
        keys(o, path, ["act", "id", "k", "label"]);
        var a = act(o.get("act"), '$path.act');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var label = str(o.get("label"), '$path.label');
        ({id: nid, k: NButton(label, a), style: sty(o, path)} : Node);
      case "input":
        keys(o, path, ["cell", "id", "k", "placeholder"]);
        var cell = id(str(o.get("cell"), '$path.cell'), '$path.cell');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var placeholder = str(o.get("placeholder"), '$path.placeholder');
        ({id: nid, k: NInput(cell, placeholder), style: sty(o, path)} : Node);
      case "each":
        keys(o, path, ["id", "k", "kids", "src"]);
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var src = id(str(o.get("src"), '$path.src'), '$path.src');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        ({id: nid, k: NEach(src, kids), style: sty(o, path)} : Node);
      case "img":
        keys(o, path, ["alt", "id", "k", "src"]);
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var src = str(o.get("src"), '$path.src');
        var alt = str(o.get("alt"), '$path.alt');
        ({id: nid, k: NImg(src, alt), style: sty(o, path)} : Node);
      case "grid":
        keys(o, path, ["cols", "gap", "id", "k", "kids"]);
        var cols = colsOf(o.get("cols"), '$path.cols');
        var gap = rank(o.get("gap"), '$path.gap');
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        ({id: nid, k: NGrid(cols, gap, kids), style: sty(o, path)} : Node);
      case "screen":
        keys(o, path, ["at", "id", "k", "kids"]);
        var at = id(str(o.get("at"), '$path.at'), '$path.at');
        atCell(at, path, cellTy);
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        screens(kids, path);
        ({id: nid, k: NScreen(at, kids), style: sty(o, path)} : Node);
      default: g1('$path.k', 'unknown kind "$kName"');
    };
    n.role = roleOf(o, path, n.id);
    return n;
  }

  // A rank seat refuses a number with its two nearest tokens and an unknown
  // name with the closed set — never coerced, never rounded, never defaulted.
  static function rank(v: JsonValue, path: String): SpaceRank {
    if (v.kind == JInt) g1(path, Scale.offRank(v.ival));
    var s = str(v, path);
    var r = Ir.readRank(s);
    if (r == null) g1(path, Scale.badRank(s));
    return r;
  }

  // "style" is the one optional node key; its absence is the canonical form.
  static function sty(o: JsonObject, path: String): Style {
    var v = o.get("style");
    return v == null ? ({} : Style) : style(v, '$path.style');
  }

  static function style(v: JsonValue, path: String): Style {
    var o = obj(v, path);
    var found = [for (k in o.keys()) k];
    if (found.length == 0) {
      g1(path, '"style":{} is not canonical; an absent style is the canonical form');
    }
    found.sort(Canonical.compareUtf8);
    var s: Style = {};
    for (k in found) {
      var p = '$path.$k';
      var fv = o.get(k);
      switch k {
        case "bg": s.bg = Some(role(fv, p));
        case "fg": s.fg = Some(role(fv, p));
        case "border": {
          var bo = obj(fv, p);
          var w = Scale.readStroke(str(bo.get("w"), '$p.w'));
          if (w == null) g1('$p.w', 'unknown stroke "${str(bo.get("w"), '$p.w')}"');
          var pn = Scale.readPaint(str(bo.get("p"), '$p.p'));
          if (pn == null) g1('$p.p', 'unknown paint "${str(bo.get("p"), '$p.p')}"');
          s.border = Some({w: w, p: pn});
        }
        case "shadow": s.shadow = Some(elevOf(fv, p));
        case "measure": s.measure = Some(measureOf(fv, p));
        case "align": s.align = Some(alignOf(fv, p));
        case "family": s.family = Some(familyOf(fv, p));
        case "weight": s.weight = Some(weightOf(fv, p));
        case "track": s.track = Some(trackOf(fv, p));
        case "motion": s.motion = Some(motionOf(fv, p));
        case "pad": s.pad = Some(rank(fv, p));
        case "radius": s.radius = Some(radiusOf(fv, p));
        case "step": s.step = Some(stepOf(fv, p));
        default: g1(p, 'unknown key "$k"');
      }
    }
    return s;
  }

  static function role(v: JsonValue, path: String): Paint {
    var s = str(v, path);
    var p = Scale.readPaint(s);
    if (p == null) g1(path, Scale.badPaint(s));
    return p;
  }

  static function stepOf(v: JsonValue, path: String): TypeStep {
    if (v.kind == JInt) g1(path, Scale.offStep(v.ival));
    var s = str(v, path);
    var t = Scale.readStep(s);
    if (t == null) g1(path, Scale.badStep(s));
    return t;
  }

  static function radiusOf(v: JsonValue, path: String): Radius {
    if (v.kind == JInt) g1(path, Scale.offRadius(v.ival));
    var s = str(v, path);
    var r = Scale.readRadius(s);
    if (r == null) g1(path, Scale.badRadius(s));
    return r;
  }

  static function motionOf(v: JsonValue, path: String): Motion {
    if (v.kind == JInt) g1(path, Scale.offMotion(v.ival));
    var s = str(v, path);
    var m = Scale.readMotion(s);
    if (m == null) g1(path, Scale.badMotion(s));
    return m;
  }

  static function elevOf(v: JsonValue, path: String): Elev {
    if (v.kind == JInt) g1(path, 'elevation ${v.ival} is not a member; elevations are 1, 2, 3, hard');
    var s = str(v, path);
    var e = Scale.readElev(s);
    if (e == null) g1(path, Scale.badElevation(s));
    return e;
  }

  static function measureOf(v: JsonValue, path: String): Measure {
    if (v.kind == JInt) g1(path, 'measure ${v.ival} is not a member; measures: narrow, text, wide, full');
    var s = str(v, path);
    var m = Scale.readMeasure(s);
    if (m == null) g1(path, Scale.badMeasure(s));
    return m;
  }

  static function alignOf(v: JsonValue, path: String): Align {
    if (v.kind == JInt) g1(path, 'alignment ${v.ival} is not a member; alignments: start, center, end');
    var s = str(v, path);
    var a = Scale.readAlign(s);
    if (a == null) g1(path, Scale.badAlign(s));
    return a;
  }

  static function familyOf(v: JsonValue, path: String): Family {
    if (v.kind == JInt) g1(path, 'family ${v.ival} is not a member; families: sans, serif, mono');
    var s = str(v, path);
    var f = Scale.readFamily(s);
    if (f == null) g1(path, Scale.badFamily(s));
    return f;
  }

  static function weightOf(v: JsonValue, path: String): Weight {
    if (v.kind == JInt) g1(path, 'weight ${v.ival} is not a member; weights: light, book, med, bold, black');
    var s = str(v, path);
    var w = Scale.readWeight(s);
    if (w == null) g1(path, Scale.badWeight(s));
    return w;
  }

  static function trackOf(v: JsonValue, path: String): Track {
    if (v.kind == JInt) g1(path, 'track ${v.ival} is not a member; tracks: tight, flat, wide');
    var s = str(v, path);
    var t = Scale.readTrack(s);
    if (t == null) g1(path, Scale.badTrack(s));
    return t;
  }

  // A column count is a member of a closed set, never an authored integer.
  // A role is optional and absence is the canonical form, so "none" spelled out
  // is refused the way an empty style is. The domain is derived from Ir.roles,
  // so a tenth word reaches the refusal without a second list.
  static function roleOf(o: JsonObject, path: String, nid: String): Role {
    var v = o.get("role");
    if (v == null) return RNone;
    var p = '$path.role';
    var s = str(v, p);
    var r = Ir.readRole(s);
    if (r == null) {
      var domain = [for (w in Ir.roles) if (!w.match(RNone)) Ir.roleName(w)].join(", ");
      g1(p, 'unknown role "$s" on node "$nid"; roles: $domain');
    }
    if (r.match(RNone)) {
      g1(p, 'role "none" on node "$nid" is not canonical; an absent role is the canonical form');
    }
    return r;
  }

  static function colsOf(v: JsonValue, path: String): Cols {
    if (v.kind == JInt) g1(path, 'column count ${v.ival} is not a member; grids take 2, 3, 4, 6');
    var s = str(v, path);
    var c = Ir.readCols(s);
    if (c == null) g1(path, 'unknown column count "$s"; grids take 2, 3, 4, 6');
    return c;
  }

  static function child(v: JsonValue, path: String, cellTy: Map<String, Ty>): ChildEntry {
    var o = obj(v, path);
    if (o.get("k") == null) g1(path, 'missing key "k"');
    var kName = str(o.get("k"), '$path.k');
    var cid = id(str(o.get("id"), '$path.id'), '$path.id');
    var pos = str(o.get("pos"), '$path.pos');
    var k = switch kName {
      case "stack":
        keys(o, path, ["dir", "gap", "id", "k", "kids", "pos"]);
        var dirName = str(o.get("dir"), '$path.dir');
        var dir = Ir.readDir(dirName);
        if (dir == null) g1('$path.dir', 'unknown dir "$dirName"');
        var gap = rank(o.get("gap"), '$path.gap');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        NStack(dir, gap, kids);
      case "text":
        keys(o, path, ["content", "id", "k", "pos"]);
        var content = str(o.get("content"), '$path.content');
        NText(content);
      case "button":
        keys(o, path, ["act", "id", "k", "label", "pos"]);
        var a = act(o.get("act"), '$path.act');
        var label = str(o.get("label"), '$path.label');
        NButton(label, a);
      case "input":
        keys(o, path, ["cell", "id", "k", "placeholder", "pos"]);
        var cell = id(str(o.get("cell"), '$path.cell'), '$path.cell');
        var placeholder = str(o.get("placeholder"), '$path.placeholder');
        NInput(cell, placeholder);
      case "each":
        keys(o, path, ["id", "k", "kids", "pos", "src"]);
        var src = id(str(o.get("src"), '$path.src'), '$path.src');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        NEach(src, kids);
      case "img":
        keys(o, path, ["alt", "id", "k", "pos", "src"]);
        var src = str(o.get("src"), '$path.src');
        var alt = str(o.get("alt"), '$path.alt');
        NImg(src, alt);
      case "grid":
        keys(o, path, ["cols", "gap", "id", "k", "kids", "pos"]);
        var cols = colsOf(o.get("cols"), '$path.cols');
        var gap = rank(o.get("gap"), '$path.gap');
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        NGrid(cols, gap, kids);
      case "screen":
        keys(o, path, ["at", "id", "k", "kids", "pos"]);
        var at = id(str(o.get("at"), '$path.at'), '$path.at');
        atCell(at, path, cellTy);
        var kidsJson = arr(o.get("kids"), '$path.kids');
        var kids = [for (i in 0...kidsJson.length) child(kidsJson[i], '$path.kids[$i]', cellTy)];
        screens(kids, path);
        NScreen(at, kids);
      case "checkout":
        keys(o, path, ["id", "k", "label", "list", "pos"]);
        var nid = id(str(o.get("id"), '$path.id'), '$path.id');
        var label = str(o.get("label"), '$path.label');
        var list = id(str(o.get("list"), '$path.list'), '$path.list');
        NCheckout(label, list);
      default: g1('$path.k', 'unknown kind "$kName"');
    };
    var x = o.get("x");
    var y = o.get("y");
    var w = o.get("w");
    var h = o.get("h");
    return {id: cid, pos: pos, k: k, style: sty(o, path), role: roleOf(o, path, cid),
      x: x == null ? null : int(x, '$path.x'), y: y == null ? null : int(y, '$path.y'),
      w: w == null ? null : int(w, '$path.w'), h: h == null ? null : int(h, '$path.h')};
  }

  // A router's cell is read at gate 1: the cells are parsed before the root,
  // so the seat that holds the current screen is a shape fact, not a graph one.
  static function atCell(at: String, path: String, cellTy: Map<String, Ty>): Void {
    if (!cellTy.exists(at)) g1('$path.at', 'no cell named "$at"');
    var held = cellTy.get(at);
    if (held != TStr) g1('$path.at', 'router cell "$at" is ${Ir.tyName(held)}, a router needs str');
  }

  // Screens are named by their kid ids, so a router with none has nothing to
  // show and two with one name have no route between them.
  static function screens(kids: Array<ChildEntry>, path: String): Void {
    if (kids.length == 0) g1('$path.kids', 'a router has no screens');
    var seen = new Map<String, Bool>();
    for (i in 0...kids.length) {
      var kid: String = kids[i].id;
      if (seen.exists(kid)) g1('$path.kids[$i].id', 'screen "$kid" is already declared');
      seen.set(kid, true);
    }
  }

  static function act(v: JsonValue, path: String): ActionData {
    var o = obj(v, path);
    if (o.get("a") == null) g1(path, 'missing key "a"');
    var aName = str(o.get("a"), '$path.a');
    return switch aName {
      case "set":
        keys(o, path, ["a", "cell", "to"]);
        ASet(id(str(o.get("cell"), '$path.cell'), '$path.cell'), val(o.get("to"), '$path.to'));
      // A cell is the degenerate path; the older, shorter form still reads.
      case "toggle":
        if (o.get("path") != null) {
          keys(o, path, ["a", "path"]);
          AToggle(readPath(o.get("path"), '$path.path'));
        } else {
          keys(o, path, ["a", "cell"]);
          AToggle({root: id(str(o.get("cell"), '$path.cell'), '$path.cell'), steps: []});
        }
      case "incr":
        keys(o, path, ["a", "cell"]);
        AIncr(id(str(o.get("cell"), '$path.cell'), '$path.cell'));
      case "append":
        keys(o, path, ["a", "fields", "list", "seq"]);
        var fj = arr(o.get("fields"), '$path.fields');
        AAppend(id(str(o.get("list"), '$path.list'), '$path.list'),
          id(str(o.get("seq"), '$path.seq'), '$path.seq'),
          [for (i in 0...fj.length) readAField(fj[i], '$path.fields[$i]')]);
      case "drop":
        keys(o, path, ["a", "key", "list"]);
        ADrop(id(str(o.get("list"), '$path.list'), '$path.list'),
          readExpr(o.get("key"), '$path.key'));
      case "patch":
        keys(o, path, ["a", "path", "to"]);
        APatch(readPath(o.get("path"), '$path.path'), val(o.get("to"), '$path.to'));
      case "move":
        keys(o, path, ["a", "from", "key", "to"]);
        var before: Null<String> = o.get("before") != null ? str(o.get("before"), '$path.before') : null;
        AMove(id(str(o.get("from"), '$path.from'), '$path.from'),
          id(str(o.get("to"), '$path.to'), '$path.to'),
          str(o.get("key"), '$path.key'), before);
      default: g1('$path.a', 'unknown action "$aName"');
    }
  }

  static function readPath(v: JsonValue, path: String): Path {
    var pj = obj(v, path);
    keys(pj, path, ["root", "steps"]);
    var root = id(str(pj.get("root"), '$path.root'), '$path.root');
    var sj = arr(pj.get("steps"), '$path.steps');
    return {root: root, steps: [for (i in 0...sj.length) readStep(sj[i], '$path.steps[$i]')]};
  }

  static function readAField(v: JsonValue, path: String): AField {
    var o = obj(v, path);
    keys(o, path, ["from", "name"]);
    return {name: str(o.get("name"), '$path.name'), from: readExpr(o.get("from"), '$path.from')};
  }

  // The five tag keys, sorted: exactly one of them names the shape, and the
  // shape names which companion keys it requires.
  static final TAGS = ["cell", "field", "fn", "lit", "op"];

  // Exactly one tag names where the value comes from; two is as illegal as none.
  // d counts the composite constructors already entered above this expression,
  // so MAX_EXPR bounds a root-to-leaf path and is refused at the path of the
  // expression that crosses it.
  static function readExpr(v: JsonValue, path: String, d: Int = 0): Expr {
    var o = obj(v, path);
    var all = [for (k in o.keys()) k];
    all.sort(Canonical.compareUtf8);
    var tags = all.filter(k -> TAGS.indexOf(k) >= 0);
    if (tags.length == 0) {
      g1(path, all.length == 0
        ? 'an operand names no source'
        : 'unknown operand source "${all[0]}"');
    }
    if (tags.length > 1) g1(path, 'an operand names ${tags.length} sources: ${tags.join(", ")}');
    return switch tags[0] {
      case "lit":
        keys(o, path, ["lit"]);
        XLit(val(o.get("lit"), '$path.lit'));
      case "cell":
        keys(o, path, ["cell"]);
        XCell(id(str(o.get("cell"), '$path.cell'), '$path.cell'));
      case "field":
        keys(o, path, ["field"]);
        XField(str(o.get("field"), '$path.field'));
      case "op":
        if (d + 1 > Ir.MAX_EXPR) g1(path, 'an expression nests past MAX_EXPR=${Ir.MAX_EXPR}');
        keys(o, path, ["l", "op", "r"]);
        var name = str(o.get("op"), '$path.op');
        var op = Ir.readBin(name);
        if (op == null) g1('$path.op', 'unknown operator "$name"');
        XBin(op, readExpr(o.get("l"), '$path.l', d + 1), readExpr(o.get("r"), '$path.r', d + 1));
      case "fn":
        if (d + 1 > Ir.MAX_EXPR) g1(path, 'an expression nests past MAX_EXPR=${Ir.MAX_EXPR}');
        keys(o, path, ["fn", "of"]);
        var name = str(o.get("fn"), '$path.fn');
        var f = Ir.readFn(name);
        if (f == null) g1('$path.fn', 'unknown fn "$name"');
        XFn(f, readExpr(o.get("of"), '$path.of', d + 1));
      case t: g1(path, 'unknown operand source "$t"');
    }
  }

  static function readStep(v: JsonValue, path: String): Step {
    var o = obj(v, path);
    keys(o, path, ["k", "v"]);
    var k = str(o.get("k"), '$path.k');
    var v = str(o.get("v"), '$path.v');
    return switch k {
      case "key": PKey(v);
      case "field": PField(v);
      case "row": PRow;
      default: g1('$path.k', 'unknown step kind "$k"');
    }
  }

  // Within one object: missing required keys first, then unknown keys — both
  // in canonical (sorted) order, so refusal choice is target-independent.
  // An optional key is admitted by `opt` and never required; "style" is
  // admitted for every node object centrally, a node being the object whose
  // required set names "k".
  static function keys(o: JsonObject, path: String, required: Array<String>, ?opt: Array<String>): Void {
    var prefix = path == "" ? "" : '$path.';
    for (k in required) if (o.get(k) == null) g1(path, 'missing key "$k"');
    var allow = opt == null ? required.copy() : required.concat(opt);
    if (required.indexOf("k") >= 0) { allow.push("style"); allow.push("role"); allow.push("x"); allow.push("y"); allow.push("w"); allow.push("h"); }
    var found = [for (k in o.keys()) k];
    found.sort(Canonical.compareUtf8);
    for (k in found) if (allow.indexOf(k) < 0) g1('$prefix$k', 'unknown key "$k"');
  }

  // Every seat guards null before kind. A missing key and a wrong type are the
  // same refusal shape at the same path — the difference is only which word
  // `found` supplies — so no caller has to null-check ahead of a seat.
  static function obj(v: JsonValue, path: String): JsonObject {
    if (v == null || v.kind != JObject) g1(path, 'expected an object, found ${found(v)}');
    return cast v;
  }

  static function arr(v: JsonValue, path: String): Array<JsonValue> {
    if (v == null || v.kind != JArray) g1(path, 'expected an array, found ${found(v)}');
    return v.aval;
  }

  static function str(v: JsonValue, path: String): String {
    if (v == null || v.kind != JString) g1(path, 'expected a string, found ${found(v)}');
    return v.sval;
  }

  static function int(v: JsonValue, path: String): Int {
    if (v == null || v.kind != JInt) g1(path, 'expected an integer, found ${found(v)}');
    return v.ival;
  }

  static function readTyJson(v: JsonValue, path: String): Ty {
    return readTyDepth(v, path, 0);
  }

  static function readTyDepth(v: JsonValue, path: String, depth: Int): Ty {
    return switch v.kind {
      case JString:
        var t = Ir.readTy(v.sval);
        if (t == null) g1(path, 'unknown ty "${v.sval}"');
        t;
      case JObject:
        if (depth >= Ir.MAX_DEPTH) g1(path, 'type depth ${depth + 1} exceeds MAX_DEPTH=${Ir.MAX_DEPTH}');
        var o: JsonObject = cast v;
        var t = str(o.get("t"), '$path.t');
        switch t {
          case "list": TList(readTyDepth(o.get("of"), '$path.of', depth + 1));
          case "rec": TRec([for (i in 0...arr(o.get("fields"), '$path.fields').length)
            fieldDepth(arr(o.get("fields"), '$path.fields')[i], '$path.fields[$i]', depth + 1)]);
          default: g1(path, 'unknown composite ty "$t"');
        }
      default: g1(path, 'expected a string or object for ty, found ${found(v)}');
    }
  }

  static function fieldJson(v: JsonValue, path: String): Field {
    return fieldDepth(v, path, 0);
  }

  static function fieldDepth(v: JsonValue, path: String, depth: Int): Field {
    var o = obj(v, path);
    keys(o, path, ["name", "ty"]);
    return {name: str(o.get("name"), '$path.name'), ty: readTyDepth(o.get("ty"), '$path.ty', depth)};
  }

  static function val(v: JsonValue, path: String): Val {
    return switch v.kind {
      case JInt: VInt(v.ival);
      case JString: VStr(v.sval);
      case JBool: VBool(v.bval);
      case JObject:
        var o: JsonObject = cast v;
        var t = str(o.get("t"), '$path.t');
        switch t {
          case "list":
            keys(o, path, ["items", "of", "t"]);
            var of = readTyJson(o.get("of"), '$path.of');
            var itemsArr = arr(o.get("items"), '$path.items');
            VList(of, [for (i in 0...itemsArr.length) val(itemsArr[i], '$path.items[$i]')]);
          case "rec":
            keys(o, path, ["fields", "t"]);
            var fieldsArr = arr(o.get("fields"), '$path.fields');
            var m = new Map<String, Val>();
            for (i in 0...fieldsArr.length) {
              var fo = obj(fieldsArr[i], '$path.fields[$i]');
              keys(fo, '$path.fields[$i]', ["k", "v"]);
              m.set(str(fo.get("k"), '$path.fields[$i].k'), val(fo.get("v"), '$path.fields[$i].v'));
            }
            VRec(m);
          default: g1(path, 'unknown val kind "$t"');
        }
      case JNull | JArray: g1(path, 'expected an integer, string, bool or object, found ${found(v)}');
    }
  }

  // An absent key reaches a seat as null, which is not a JSON value and so has
  // no kind. It is named rather than dereferenced: the parser is total, and a
  // document that omits a key must be refused at that key's path, never crash
  // the seat reading it.
  static function found(v: JsonValue): String {
    if (v == null) return "nothing";
    return switch v.kind {
      case JNull: "null";
      case JBool: "a bool";
      case JInt: "an integer";
      case JString: "a string";
      case JArray: "an array";
      case JObject: "an object";
    }
  }

  // [a-z][a-z0-9-]{0,63}
  static function id(s: String, path: String): String {
    var ok = s.length > 0 && s.length <= 64;
    if (ok) {
      var c = StringTools.fastCodeAt(s, 0);
      ok = c >= "a".code && c <= "z".code;
    }
    var i = 1;
    while (ok && i < s.length) {
      var c = StringTools.fastCodeAt(s, i);
      ok = (c >= "a".code && c <= "z".code) || (c >= "0".code && c <= "9".code) || c == "-".code;
      i++;
    }
    if (!ok) g1(path, 'id "$s" is not [a-z][a-z0-9-]{0,63}');
    return s;
  }
}
