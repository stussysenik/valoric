package kernel.ir;

import kernel.ir.Ir;

// One document joined into another. Pure over two documents and an index: the
// result is a document or a named refusal, never a throw and never a partially
// merged App, so every intermediate state of a page under construction is a
// value a face can render.
//
// No type enters here. The result is Parsed and the refusal is Ir.Refusal at
// G2Graph, because a weld that collides is the graph-level fault that enum
// already names.
class Sect {
  // The sequence sections take on a page, declared here rather than inherited
  // from a directory read. Readdir order is the filesystem's and ranks `feat`
  // above `hero`, which is an artifact, not a decision. Bare section names, so
  // one declaration serves the corpus read, the shell and every target.
  public static final RANK = ["hero", "feat", "hours", "foot"];

  // The declared sequence first, in the sequence it states, then whatever the
  // caller holds that it does not name. A name outside `all` ranks nothing —
  // the declaration states rank, it cannot state existence — and a section it
  // never heard of is welded after the ranked ones rather than dropped, since a
  // dropped section is a corpus document that stops being gated.
  public static function rank(all: Array<String>, order: Array<String>): Array<String> {
    var out: Array<String> = [];
    for (n in order) if (all.indexOf(n) >= 0 && out.indexOf(n) < 0) out.push(n);
    for (n in all) if (out.indexOf(n) < 0) out.push(n);
    return out;
  }

  // Cells and edges union, host first and guest in authored order. The guest
  // root becomes one child of the host root at a clamped index, and the result
  // faces the same two gates a typed document faces — there is no weld-only
  // validity, so the gate's own refusal is returned unchanged.
  public static function weld(host: App, guest: App, at: Int): Parsed {
    var no = collision(host, guest);
    if (no != null) return PRefusal(no);

    var out = Ir.copyApp(host);
    for (c in guest.cells) out.cells.push(Ir.copyCell(c));
    for (e in guest.edges) out.edges.push(Ir.copyEdge(e));

    var g = Ir.copyNode(guest.root);
    var k = insert(out.root.k, {id: g.id, pos: "", k: g.k, style: g.style}, at);
    if (k == null) {
      return PRefusal({gate: G2Graph, path: "weld",
        msg: 'host root "${out.root.id}" holds no kids'});
    }
    out.root = {id: out.root.id, k: k, style: out.root.style};
    // The host names the clock while it has one; a section's clock survives
    // only into a host without one, since its cell has already unioned in and
    // dropping the name would leave motion the section authored unreachable.
    if (out.clock == null) out.clock = guest.clock;

    return Parse.parseApp(Ser.serializeApp(out));
  }

  // A name in both documents is refused, never renamed: a rename breaks the
  // person's own names, and a name is a parameter they wrote. Both sides are
  // walked in authored order, so the id reported is a function of the
  // documents and not of a hash table's iteration order.
  static function collision(host: App, guest: App): Null<Refusal> {
    var cells = new Map<String, Bool>();
    for (c in host.cells) cells.set(c.id, true);
    for (c in guest.cells) if (cells.exists(c.id)) return both("cell", c.id);

    var nodes = new Map<String, Bool>();
    for (id in ids(host.root)) nodes.set(id, true);
    for (id in ids(guest.root)) if (nodes.exists(id)) return both("node", id);

    var dsts = new Map<String, Bool>();
    for (e in host.edges) dsts.set(e.dst, true);
    for (e in guest.edges) if (dsts.exists(e.dst)) return both("edge dst", e.dst);

    return null;
  }

  static function both(what: String, id: String): Refusal {
    return {gate: G2Graph, path: "weld", msg: '$what "$id" exists in both'};
  }

  // Every node id a document declares, root first then children in authored
  // order.
  static function ids(n: Node): Array<String> {
    var out: Array<String> = [n.id];
    walk(n.k, out);
    return out;
  }

  static function walk(k: NodeKind, out: Array<String>): Void {
    switch k {
      case NStack(_, _, kids) | NEach(_, kids) | NGrid(_, _, kids) | NScreen(_, kids):
        for (e in kids) {
          out.push(e.id);
          walk(e.k, out);
        }
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _):
    }
  }

  // None when the kind carries no children: a text node has nowhere to hold a
  // section, and answering none keeps weld total instead of throwing.
  static function insert(k: NodeKind, e: ChildEntry, at: Int): Null<NodeKind> {
    return switch k {
      case NStack(dir, gap, kids): NStack(dir, gap, place(kids, e, at));
      case NGrid(cols, gap, kids): NGrid(cols, gap, place(kids, e, at));
      case NEach(src, kids): NEach(src, place(kids, e, at));
      case NScreen(at2, kids): NScreen(at2, place(kids, e, at));
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): null;
    }
  }

  // The index is clamped rather than checked, so no input is out of range. The
  // entry is named so it sorts between its neighbours; when the midpoint comes
  // back an endpoint the digits between them are spent and the whole parent is
  // respread, which is the one case Ir.mid hands to its caller.
  static function place(kids: Array<ChildEntry>, e: ChildEntry, at: Int): Array<ChildEntry> {
    var out = kids.copy();
    out.sort((a, b) -> a.pos < b.pos ? -1 : (a.pos > b.pos ? 1 : 0));
    var i = at < 0 ? 0 : (at > out.length ? out.length : at);
    out.insert(i, e);

    var prev = i > 0 ? out[i - 1].pos : "";
    var next = i < out.length - 1 ? out[i + 1].pos : "";
    var pos = Ir.mid(prev, next);
    if (pos != prev && (next == "" || pos < next)) {
      out[i] = {id: e.id, pos: pos, k: e.k, style: e.style};
      return out;
    }
    var even = Ir.spread(out.length);
    return [for (j in 0...out.length)
      ({id: out[j].id, pos: even[j], k: out[j].k, style: out[j].style} : ChildEntry)];
  }
}
