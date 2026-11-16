package ui;

import kernel.ir.Ir;
import ui.Project.Hit;

// Two gestures, one class. A released drag is either
//   * an absolute pin — the part is frozen to the point it was let go at, in
//     its parent's local space (x/y on the ChildEntry, honored by layout for
//     every container kind), or
//   * a reorder — the part takes a fractional-index slot among an NStack's
//     siblings (the only kind whose children are ordered, not placed).
// `move`/`coord` are the pin and hold for every container; `drop`/`landing`
// are the reorder and are stack-only by the fractional-index design. Every
// function here is a pure document-to-document transform. The shell decides
// when a gesture ends; this decides what it meant.
class Edit {

  // The stack a drop lands in, or null when the point is over none that may
  // receive it. Hits run innermost first, so the first containing stack is
  // the deepest one — a drop on a leaf lands in the leaf's parent. A stack
  // inside the dragged subtree is skipped: a tree cannot contain itself.
  // NEach is not a target — its children are generated from a cell, not
  // authored, so a node placed there would be overwritten by the next pulse.
  public static function target(app: App, id: NodeId, x: Int, y: Int,
      hits: Array<Hit>): Null<NodeId> {
    var own = subtree(app, id);
    for (h in hits) {
      if (x < h.x || x >= h.x + h.w || y < h.y || y >= h.y + h.h) continue;
      if (own.exists(h.id)) continue;
      switch kindOf(app, h.id) {
        case NStack(_, _, _): return h.id;
        case _:
      }
    }
    return null;
  }

  // The whole move as one new document, or null when the drop says nothing
  // the IR can hold: no receiving stack, or the root itself dragged. A move
  // that lands where the node already stood produces equal bytes, which the
  // ledger's diff reads as no step — so "dropped it back" needs no case here.
  public static function drop(app: App, id: NodeId, x: Int, y: Int,
      hits: Array<Hit>): Null<App> {
    if ((app.root.id : String) == (id : String)) return null;
    var tgt = target(app, id, x, y, hits);
    if (tgt == null) return null;
    var got = pluck(Ir.copyApp(app), id);
    if (got == null) return null;

    var sibs = kidsOf(got.app, tgt);
    if (sibs == null) return null;
    var dir = dirOf(got.app, tgt);
    if (dir == null) return null;

    sibs.sort(function(a, b) return a.pos < b.pos ? -1 : (a.pos > b.pos ? 1 : 0));
    var at = index(sibs, dir, x, y, hits);
    var moved: ChildEntry =
      {id: got.entry.id, pos: "", k: got.entry.k, style: got.entry.style};
    sibs.insert(at, moved);
    rank(sibs, at);
    return put(got.app, tgt, sibs);
  }

  // Where a drop will land, as the bar the eye reads: the gap the part joins,
  // in scene coordinates, carrying the receiving stack's id. Read from the same
  // point, target and index `drop` uses, so the preview and the outcome cannot
  // disagree — a ghost that follows the pointer across open canvas promises a
  // placement the document has no parameter for, and the part snapping back is
  // that promise being refused after the fact instead of before it.
  public static function landing(app: App, id: NodeId, x: Int, y: Int,
      hits: Array<Hit>): Null<Hit> {
    if ((app.root.id : String) == (id : String)) return null;
    var tgt = target(app, id, x, y, hits);
    if (tgt == null) return null;
    var host = box(hits, tgt);
    if (host == null) return null;
    var got = pluck(Ir.copyApp(app), id);
    if (got == null) return null;
    var sibs = kidsOf(got.app, tgt);
    if (sibs == null) return null;
    var dir = dirOf(got.app, tgt);
    if (dir == null) return null;
    sibs.sort(function(a, b) return a.pos < b.pos ? -1 : (a.pos > b.pos ? 1 : 0));
    var e = edge(sibs, index(sibs, dir, x, y, hits), dir, host, hits);
    return dir == DV
      ? {id: tgt, x: host.x, y: e - BAR, w: host.w, h: BAR * 2}
      : {id: tgt, x: e - BAR, y: host.y, w: BAR * 2, h: host.h};
  }

  // Half the bar's thickness: it straddles the gap rather than sitting on one
  // side of it, so neither neighbour reads as the one selected.
  static final BAR = 1;

  // The edge the bar stands on: the trailing edge of the sibling it lands
  // after, else the leading edge of the one it lands before. A stack whose
  // siblings have no boxes has neither, so the bar takes the host's own.
  static function edge(sibs: Array<ChildEntry>, at: Int, dir: Dir, host: Hit,
      hits: Array<Hit>): Int {
    if (at > 0) {
      var b = box(hits, sibs[at - 1].id);
      if (b != null) return dir == DV ? b.y + b.h : b.x + b.w;
    }
    for (i in at...sibs.length) {
      var b = box(hits, sibs[i].id);
      if (b != null) return dir == DV ? b.y : b.x;
    }
    return dir == DV ? host.y : host.x;
  }

  // Whether a press has become a move: the pointer has left the lattice cell
  // it started in, measured from the press point rather than from the last
  // frame, so a hand that drifts across a boundary and back is still a press.
  // Below one unit the drop lands where the part already stands, so reading it
  // as a press loses nothing the document could have said.
  public static function moved(sx: Int, sy: Int, x: Int, y: Int, u: Int): Bool {
    return Math.abs(x - sx) >= u || Math.abs(y - sy) >= u;
  }

  // One coordinate on the lattice: the nearest multiple of one unit. The ghost
  // drawn during the drag, the landing bar and the point the release settles
  // from all read this, so a part let go between two multiples sits on the one
  // nearer the hand and a re-run of the same gesture puts it there again —
  // there is no sub-unit remainder left to round the other way. A unit of zero
  // or less is no lattice, so the value passes through.
  public static function snap(v: Int, u: Int): Int {
    return u <= 0 ? v : Math.round(v / u) * u;
  }

  // --- placement -----------------------------------------------------------

  // Where a placed part joins the tree, read off the selection: into it when it
  // can hold children, beside it — the sibling following it — when it cannot,
  // and at the root's end when nothing is selected. Null is a refusal: an id
  // already in the tree, or a selection whose only attachment point does not
  // exist (a leaf root has no parent to place beside).
  //
  // A holder is a stack and nothing else. NEach's children are generated from a
  // cell, so a part placed there is overwritten by the next pulse; NGrid holds
  // children the IR can express but not the tree walk below, so a selected grid
  // takes the beside path. The drop target keeps the same rule, which is why a
  // placed part and a dragged one land in the same set of places.
  public static function place(app: App, sel: Null<NodeId>, id: NodeId,
      k: NodeKind): Null<App> {
    if (kindOf(app, id) != null) return null;
    var work = Ir.copyApp(app);
    var host: NodeId = work.root.id;
    var beside: Null<NodeId> = null;
    if (sel != null) {
      if (holds(kindOf(work, sel))) host = sel;
      else {
        var p = parentOf(work, sel);
        if (p == null) return null;
        host = p;
        beside = sel;
      }
    }
    var sibs = kidsOf(work, host);
    if (sibs == null) return null;
    sibs.sort(function(a, b) return a.pos < b.pos ? -1 : (a.pos > b.pos ? 1 : 0));
    var at = sibs.length;
    if (beside != null)
      for (i in 0...sibs.length)
        if ((sibs[i].id : String) == (beside : String)) at = i + 1;
    sibs.insert(at, ({id: id, pos: "", k: k} : ChildEntry));
    rank(sibs, at);
    return put(work, host, sibs);
  }

  // A node lifted out of the tree, as a new document. Null is a refusal: the
  // root holds the document, so removing it would leave nothing to render, and
  // an id no stack carries is not in the tree to lift. The siblings keep the
  // ranks they had — a gap in a fractional index is the order still, so a
  // removal never re-writes rows it did not touch.
  public static function remove(app: App, id: NodeId): Null<App> {
    var work = Ir.copyApp(app);
    if ((work.root.id : String) == (id : String)) return null;
    var host = parentOf(work, id);
    if (host == null) return null;
    var sibs = kidsOf(work, host);
    if (sibs == null) return null;
    var kept = [for (e in sibs) if ((e.id : String) != (id : String)) e];
    if (kept.length == sibs.length) return null;
    return put(work, host, kept);
  }

  // A new part's id: the kind's own short word, numbered only when the word is
  // already taken. An id is a handle and the kind carries the type, so `btn`
  // and then `btn2` — never a description of what the part is for.
  public static function mint(app: App, k: NodeKind): NodeId {
    var stem = switch k {
      case NStack(dir, _, _): dir == DV ? "col" : "row";
      case NText(_): "txt";
      case NButton(_, _): "btn";
      case NInput(_, _): "in";
      case NEach(_, _): "list";
      case NImg(_, _): "img";
      case NGrid(_, _, _): "grid";
      case NScreen(_, _): "nav";
      case NCheckout(_, _): "chk";
    };
    if (kindOf(app, stem) == null) return stem;
    var i = 2;
    while (kindOf(app, stem + i) != null) i++;
    return stem + i;
  }

  static function holds(k: Null<NodeKind>): Bool {
    return k == null ? false : switch k {
      case NStack(_, _, _): true;
      case _: false;
    };
  }

  // The id of the node holding `id` as a child, or null when none does — the
  // root, or a node that is not in the tree.
  static function parentOf(app: App, id: NodeId): Null<NodeId> {
    function walk(owner: NodeId, k: NodeKind): Null<NodeId> {
      switch k {
        case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids):
          for (e in kids) {
            if ((e.id : String) == (id : String)) return owner;
            var deeper = walk(e.id, e.k);
            if (deeper != null) return deeper;
          }
        case _:
      }
      return null;
    }
    return walk(app.root.id, app.root.k);
  }

  // --- the wire ------------------------------------------------------------

  // The edge a drag from one node to another proposes. The IR carries no
  // node-to-node edge and never will: a part writes a value and a part reads
  // one, so the value between them is the whole content of the connection.
  // A drag from `from` to `to` is therefore the cell `from` writes, feeding the
  // slot `to` owns.
  //
  // Nothing here judges legality. The slot and the function are read off the
  // grammar, and when the grammar names neither the proposal is still built and
  // gate 2 refuses it in its own words — a surface that pre-refuses invents a
  // second rule and can only disagree with the kernel. Null is not a refusal:
  // it is the absence of a proposal — the same node twice, an id no node
  // carries, or a part that writes no value at all.
  public static function wire(app: App, from: NodeId, to: NodeId): Null<App> {
    if ((from : String) == (to : String)) return null;
    var fk = kindOf(app, from);
    var tk = kindOf(app, to);
    if (fk == null || tk == null) return null;
    var c = writes(fk);
    if (c == null) return null;
    var held: Null<Ty> = null;
    for (cell in app.cells) if ((cell.id : String) == (c : String)) held = cell.ty;
    if (held == null) return null;
    var slot = seat(tk);
    var work = Ir.copyApp(app);
    work.edges.push(({src: SCell(c), fn: carry(held, slot), dst: to,
                      slot: slot} : EdgeData));
    return work;
  }

  // The cell a part writes when it is pressed or typed into, or null when it
  // writes none. A wire runs from a writer, so this is what makes a node a
  // source; the same read the logic graph draws its outbound wires from.
  static function writes(k: NodeKind): Null<CellId> {
    return switch k {
      case NButton(_, ASet(c, _)) | NButton(_, AIncr(c)): c;
      case NButton(_, AToggle(p)): p.root;
      case NInput(c, _): c;
      case _: null;
    }
  }

  // The slot a node receives on: the first one it owns. A node that owns none
  // still names one, so the refusal that comes back says which slot the kind
  // cannot hold rather than nothing at all.
  static function seat(k: NodeKind): Slot {
    for (s in Ir.slots) if (Ir.ownsSlot(k, s)) return s;
    return Ir.slots[0];
  }

  // The function that carries a value of this type into this slot: the first
  // one in the grammar that types. When none does, the identity is proposed and
  // gate 2 names the two types it could not join — the grammar decides, and a
  // wire it cannot type is one it refuses rather than one this silently drops.
  static final fns: Array<Fn> = [FIdStr, FShowInt, FShowBool, FReadInt, FUpper, FCount];

  static function carry(held: Ty, slot: Slot): Fn {
    for (f in fns) switch Ir.check(f, held) {
      case COk(t) if (Ir.eqTy(t, Ir.slotTy(slot))): return f;
      case _:
    }
    return FIdStr;
  }

  // --- properties ----------------------------------------------------------

  // One property of one node, set by the word the inspector names it with, as
  // a new document. Null is a refusal, not a default: a word this kind does
  // not carry, a word it carries but cannot be told, or a value outside the
  // property's closed scale all mean the document cannot say it. The panel and
  // this speak one vocabulary — Say names the rows, `set` answers those names.
  public static function prop(app: App, id: NodeId, name: String,
      val: String): Null<App> {
    var k = kindOf(app, id);
    if (k == null) return null;
    // A style row is a write to the node's style; a kind row rebuilds the
    // kind. The two never collide because the style names come from the one
    // vocabulary table rather than from a list kept here.
    for (p in kernel.scale.Scale.props) if (p.name == name) return styled(app, id, p, val);
    if (name == "X" || name == "Y") return coord(app, id, name, val);
    var next = set(app, id, k, name, val);
    if (next == null) return null;
    var root: Node = (app.root.id : String) == (id : String)
      ? {id: app.root.id, k: next, style: app.root.style}
      : {id: app.root.id, k: deep(app.root.k, id, next), style: app.root.style};
    return Ir.withRoot(app, root);
  }

  // The kind it becomes. A scale word is read back through the kernel's own
  // reader, so a value the IR cannot name refuses here rather than reaching
  // the document. Rows Say marks read-only appear in no case and refuse.
  static function set(app: App, id: NodeId, k: NodeKind, name: String,
      val: String): Null<NodeKind> {
    return switch [k, name] {
      case [NStack(_, gap, kids), "Axis"]:
        var d = axis(val);
        d == null ? null : NStack(d, gap, kids);
      case [NStack(dir, _, kids), "Gap"]:
        var r = Ir.readRank(val);
        r == null ? null : NStack(dir, r, kids);
      case [NText(_), "Text"]: fed(app, id, SText) ? null : NText(val);
      case [NButton(_, act), "Text"]: fed(app, id, SLabel) ? null : NButton(val, act);
      case [NInput(cell, _), "Hint"]: NInput(cell, val);
      case _: null;
    }
  }

  // A slot an edge writes is not the node's to be told: the next pulse puts
  // the cell's value back over anything committed here, so the field would
  // undo itself. Say shows those rows as values; this refuses them.
  static function fed(app: App, id: NodeId, s: Slot): Bool {
    for (e in app.edges)
      if ((e.dst : String) == (id : String) && e.slot == s) return true;
    return false;
  }

  static function axis(v: String): Null<Dir> {
    return v == "Vertical" ? DV : (v == "Horizontal" ? DH : null);
  }

  // The subtree with one node's kind replaced. The replacement already holds
  // that node's own children, so the walk stops where it lands.
  // The same walk as `deep`, carrying a style instead of a kind. A word the
  // scale does not carry comes back null from the prop's own reader, so the
  // refusal is the vocabulary's and no document is written.
  static function styled(app: App, id: NodeId, p: kernel.scale.Scale.Prop,
      val: String): Null<App> {
    if ((app.root.id : String) == (id : String)) {
      var s = p.set(app.root.style, val);
      if (s == null) return null;
      var root: Node = {id: app.root.id, k: app.root.k, style: s};
      return Ir.withRoot(app, root);
    }
    var hit = false;
    function walk(cur: NodeKind): NodeKind {
      function subs(kids: Array<ChildEntry>): Array<ChildEntry> {
        return [for (e in kids) {
          if ((e.id : String) == (id : String)) {
            var s = p.set(e.style, val);
            if (s == null) return kids;
            hit = true;
            {id: e.id, pos: e.pos, style: s, k: e.k};
          } else {id: e.id, pos: e.pos, style: e.style, k: walk(e.k)};
        }];
      }
      return switch cur {
        case NStack(dir, gap, kids): NStack(dir, gap, subs(kids));
        case NEach(src, kids): NEach(src, subs(kids));
        case other: other;
      }
    }
    var k = walk(app.root.k);
    if (!hit) return null;
    var root: Node = {id: app.root.id, k: k, style: app.root.style};
    return Ir.withRoot(app, root);
  }

  static function deep(cur: NodeKind, id: NodeId, k: NodeKind): NodeKind {
    return switch cur {
      case NStack(dir, gap, kids): NStack(dir, gap, sub(kids, id, k));
      case NEach(src, kids): NEach(src, sub(kids, id, k));
      case other: other;
    }
  }

  static function sub(kids: Array<ChildEntry>, id: NodeId,
      k: NodeKind): Array<ChildEntry> {
    return [for (e in kids) {
      id: e.id, pos: e.pos, style: e.style,
      k: (e.id : String) == (id : String) ? k : deep(e.k, id, k)
    }];
  }

  // --- absolute position ---------------------------------------------------

  // A released drag is a spatial move: the part is pinned to the point it was
  // let go at, in its parent's local space. x/y on a ChildEntry is parent-local,
  // but the release point is scene-absolute, so the parent's scene origin (read
  // off the same `hits` the drop is) is subtracted before the lattice snaps it.
  // Writing both coords makes the child absolute; the layout predicate reads the
  // pair for every container kind, so a part let go between two cells sits on
  // the one nearer the hand and a re-run of the same gesture lands it there
  // again. Null is a refusal: the root has no parent, or no parent's box is in
  // `hits` (so there is no local frame to pin into).
  public static function move(app: App, id: NodeId, x: Int, y: Int,
      hits: Array<Hit>): Null<App> {
    if ((app.root.id : String) == (id : String)) return null;
    var pid = parentOf(app, id);
    if (pid == null) return null;
    var host = box(hits, pid);
    if (host == null) return null;
    var lx = Snap.cell(x - host.x);
    var ly = Snap.cell(y - host.y);
    return pinChild(app, id, lx, ly);
  }

  // Rewrite one child's absolute coords, whatever container holds it. Walks the
  // whole tree; the matching entry's x/y are set, every other node is copied.
  // Returns null when the id is not a child in the tree (the root, or absent).
  // Holding a child id is independent of its parent's kind — NStack, NEach,
  // NGrid and NScreen all carry optional x/y on ChildEntry, and layout honors
  // the pair for each — so the recursion carries every container at once.
  static function pinChild(app: App, id: NodeId, x: Int, y: Int): Null<App> {
    if ((app.root.id : String) == (id : String)) return null;
    var hit = false;
    // One recursive rewrite: a container's kids are mapped, each child either
    // pinned (the match) or recursed into; a leaf is copied. `hit` latches true
    // the moment the id is seen, so a miss returns null and the shell reads it
    // as a refusal.
    function go(k: NodeKind): NodeKind {
      function map(kids: Array<ChildEntry>): Array<ChildEntry> {
        var out: Array<ChildEntry> = [];
        for (e in kids) {
          if ((e.id : String) == (id : String)) {
            hit = true;
            out.push({id: e.id, pos: e.pos, k: e.k, style: e.style, role: e.role, x: x, y: y, w: e.w, h: e.h});
          } else {
            out.push({id: e.id, pos: e.pos, k: go(e.k), style: e.style, role: e.role, x: e.x, y: e.y, w: e.w, h: e.h});
          }
        }
        return out;
      }
      return switch k {
        case NStack(dir, gap, kids): NStack(dir, gap, map(kids));
        case NEach(src, kids): NEach(src, map(kids));
        case NGrid(cols, gap, kids): NGrid(cols, gap, map(kids));
        case NScreen(at, kids): NScreen(at, map(kids));
        case other: other;
      }
    }
    var root: Node = {id: app.root.id, k: go(app.root.k), style: app.root.style};
    return hit ? Ir.withRoot(app, root) : null;
  }

  // A released draw is a size commit: the part the drag minted is an empty
  // stack (0×0, invisible), so the drawn width/height are written as absolute
  // w/h on its ChildEntry — the same floor a resize handle's drag will later
  // land on, because both funnel through one lattice. The size is parent-local
  // already (the rect the tool measured is the part's own box), so no host
  // origin is subtracted. Null is a refusal: the root, or not a child.
  public static function resize(app: App, id: NodeId, w: Int, h: Int): Null<App> {
    if ((app.root.id : String) == (id : String)) return null;
    var hit = false;
    function go(k: NodeKind): NodeKind {
      function map(kids: Array<ChildEntry>): Array<ChildEntry> {
        var out: Array<ChildEntry> = [];
        for (e in kids) {
          if ((e.id : String) == (id : String)) {
            hit = true;
            out.push({id: e.id, pos: e.pos, k: e.k, style: e.style, role: e.role, x: e.x, y: e.y, w: w, h: h});
          } else {
            out.push({id: e.id, pos: e.pos, k: go(e.k), style: e.style, role: e.role, x: e.x, y: e.y, w: e.w, h: e.h});
          }
        }
        return out;
      }
      return switch k {
        case NStack(dir, gap, kids): NStack(dir, gap, map(kids));
        case NEach(src, kids): NEach(src, map(kids));
        case NGrid(cols, gap, kids): NGrid(cols, gap, map(kids));
        case NScreen(at, kids): NScreen(at, map(kids));
        case other: other;
      }
    }
    var root: Node = {id: app.root.id, k: go(app.root.k), style: app.root.style};
    return hit ? Ir.withRoot(app, root) : null;
  }

  // One coordinate of an absolute child, set by the word the inspector names it
  // with ("X" or "Y"), as a new document. The other coord is read off the entry
  // that already stands, so a typed number moves the part along one axis and
  // the value is quantised through the same `Snap.cell` a drag funnels through —
  // a number between two cells commits to the nearer one instead of refusing.
  // Null is a refusal: no parent, not a stack, the child is not absolute, or the
  // value parses to no number.
  static function coord(app: App, id: NodeId, name: String, val: String): Null<App> {
    var cur = childOf(app, id);
    if (cur == null || cur.x == null || cur.y == null) return null;
    var parsed = Std.parseInt(val);
    if (parsed == null) return null;
    var v = Snap.cell(parsed);
    return pinChild(app, id, name == "X" ? v : cur.x, name == "Y" ? v : cur.y);
  }

  // The ChildEntry for a child id, read off whatever container holds it. Null
  // when the id is the root or absent — a one-way walk, not a rebuild.
  static function childOf(app: App, id: NodeId): Null<ChildEntry> {
    var found: Null<ChildEntry> = null;
    function go(k: NodeKind): Void {
      if (found != null) return;
      switch k {
        case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
          for (e in kids) {
            if ((e.id : String) == (id : String)) { found = e; return; }
            go(e.k);
          }
        case _:
      }
    }
    go(app.root.k);
    return found;
  }

  // Name the entry standing at `at` so it sorts between its neighbours. When
  // the midpoint comes back an endpoint the digits between them are spent, so
  // the whole parent is respread — the one case Ir.mid hands to its caller.
  static function rank(sibs: Array<ChildEntry>, at: Int): Void {
    var prev = at > 0 ? sibs[at - 1].pos : "";
    var next = at < sibs.length - 1 ? sibs[at + 1].pos : "";
    var pos = Ir.mid(prev, next);
    if (pos != prev && (next == "" || pos < next)) {
      sibs[at].pos = pos;
      return;
    }
    var even = Ir.spread(sibs.length);
    for (i in 0...sibs.length) sibs[i].pos = even[i];
  }

  // Where the drop point falls among siblings, counted along the stack's own
  // axis: one index per sibling whose midline the pointer has passed.
  static function index(sibs: Array<ChildEntry>, dir: Dir, x: Int, y: Int,
      hits: Array<Hit>): Int {
    var at = 0;
    for (s in sibs) {
      var h = box(hits, s.id);
      if (h == null) continue;
      var mid = dir == DV ? h.y + Std.int(h.h / 2) : h.x + Std.int(h.w / 2);
      if ((dir == DV ? y : x) > mid) at++;
    }
    return at;
  }

  static function box(hits: Array<Hit>, id: NodeId): Null<Hit> {
    for (h in hits) if ((h.id : String) == (id : String)) return h;
    return null;
  }

  // --- the tree ------------------------------------------------------------

  // The entry lifted out of its parent, and the document without it. Null
  // when no parent holds the id — the root, or a node that is not there.
  static function pluck(app: App, id: NodeId): Null<{app: App, entry: ChildEntry}> {
    var found: Array<ChildEntry> = [];
    var root: Node = {id: app.root.id, k: strip(app.root.k, id, found),
                      style: app.root.style};
    if (found.length == 0) return null;
    return {app: Ir.withRoot(app, root), entry: found[0]};
  }

  static function strip(k: NodeKind, id: NodeId, found: Array<ChildEntry>): NodeKind {
    return switch k {
      case NStack(dir, gap, kids): NStack(dir, gap, sift(kids, id, found));
      case NEach(src, kids): NEach(src, sift(kids, id, found));
      case other: other;
    }
  }

  static function sift(kids: Array<ChildEntry>, id: NodeId,
      found: Array<ChildEntry>): Array<ChildEntry> {
    var out: Array<ChildEntry> = [];
    for (e in kids) {
      if ((e.id : String) == (id : String)) { found.push(e); continue; }
      out.push({id: e.id, pos: e.pos, k: strip(e.k, id, found), style: e.style});
    }
    return out;
  }

  // The document with one stack's children replaced.
  static function put(app: App, sid: NodeId, kids: Array<ChildEntry>): App {
    function set(id: NodeId, k: NodeKind): NodeKind {
      return switch k {
        case NStack(dir, gap, old):
          NStack(dir, gap, (id : String) == (sid : String)
            ? kids : [for (e in old) {id: e.id, pos: e.pos, k: set(e.id, e.k), style: e.style, role: e.role, x: e.x, y: e.y}]);
        case NEach(src, old):
          NEach(src, [for (e in old) {id: e.id, pos: e.pos, k: set(e.id, e.k), style: e.style, role: e.role, x: e.x, y: e.y}]);
        case other: other;
      }
    }
    var root: Node = {id: app.root.id, k: set(app.root.id, app.root.k),
                      style: app.root.style};
    return Ir.withRoot(app, root);
  }

  static function kidsOf(app: App, id: NodeId): Null<Array<ChildEntry>> {
    return switch kindOf(app, id) {
      case NStack(_, _, kids): [for (e in kids) e];
      case _: null;
    }
  }

  static function dirOf(app: App, id: NodeId): Null<Dir> {
    return switch kindOf(app, id) {
      case NStack(dir, _, _): dir;
      case _: null;
    }
  }

  public static function kindOf(app: App, id: NodeId): Null<NodeKind> {
    for (n in Project.order(app)) if ((n.id : String) == (id : String)) return n.k;
    return null;
  }

  // Every id at or under `id`, so a drop into the dragged node's own subtree
  // is refused before it can build a cycle.
  static function subtree(app: App, id: NodeId): Map<String, Bool> {
    var out = new Map<String, Bool>();
    var k = kindOf(app, id);
    if (k == null) return out;
    out.set(id, true);
    function mark(k: NodeKind): Void {
      switch k {
        case NStack(_, _, kids) | NEach(_, kids):
          for (e in kids) { out.set(e.id, true); mark(e.k); }
        case _:
      }
    }
    mark(k);
    return out;
  }
}
