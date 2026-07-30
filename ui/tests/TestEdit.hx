package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.eval.Eval;
import ui.Edit;
import ui.Backend;
import ui.Project;
import ui.Hist;

// What a released drag means. The IR gives no node a coordinate, so a drop
// says one thing only: which stack holds the part now and where it stands
// among its siblings. These are the laws of that move — it is one reversible
// step, it keeps the running state, and it refuses what the tree cannot hold.
class TestEdit {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static final VW = 960;
  static final VH = 600;

  static function main() {
    reorders();
    reparents();
    refuses();
    oneStep();
    keepsState();
    fields();
    flips();
    scale();
    relabels();
    morphs();
    threshold();
    places();
    mints();
    gated();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function doc(): App return Golden.doc();
  static function run(): Rt return Eval.init(doc());

  static function hits(rt: Rt): Array<Hit>
    return Project.project(rt, null, VW, VH, Project.stub()).hits;

  static function box(hs: Array<Hit>, id: String): Hit {
    for (h in hs) if ((h.id : String) == id) return h;
    throw 'no hit for $id';
  }

  // The children of the root stack, in the order the document sorts them.
  static function kids(a: App): Array<String> {
    return switch a.root.k {
      case NStack(_, _, ks):
        var es = [for (e in ks) e];
        es.sort(function(x, y) return x.pos < y.pos ? -1 : (x.pos > y.pos ? 1 : 0));
        [for (e in es) (e.id : String)];
      case _: [];
    }
  }

  // --- the move ------------------------------------------------------------

  // A part dropped past its neighbour's midline changes places with it, and
  // nothing else about the document moves.
  static function reorders() {
    var rt = run();
    var hs = hits(rt);
    var before = kids(rt.app);
    assert(before.length >= 2, "the golden document has siblings to reorder");

    var first = before[0];
    var last = before[before.length - 1];
    var lb = box(hs, last);

    // Dropped below the last sibling's midline: it lands at the end.
    var moved = Edit.drop(rt.app, first, lb.x, lb.y + lb.h - 1, hs);
    assert(moved != null, "a part dropped over its own stack lands");
    var after = kids(moved);
    assert(after.length == before.length, "a move adds and removes no part");
    assert(after[after.length - 1] == first, "the part stands where it was let go");
    assert(after.indexOf(first) != before.indexOf(first), "the order actually changed");

    // Every other sibling keeps its order.
    var wasRest = before.filter(function(k) return k != first);
    var isRest = after.filter(function(k) return k != first);
    assert(wasRest.join(",") == isRest.join(","), "the parts it passed keep their order");

    // The move is sayable: the document it produced parses back.
    switch kernel.ir.Parse.parseApp(Ser.serializeApp(moved)) {
      case PApp(_): assert(true, "the moved document parses");
      case PRefusal(r): assert(false, 'the moved document is refused: ${r.render()}');
    }
  }

  // The same rule reads a reparent: the innermost stack under the pointer
  // receives the part, whether or not it is the one that held it.
  static function reparents() {
    var rt = run();
    var hs = hits(rt);
    var inner = null;
    for (n in Project.order(rt.app))
      switch n.k {
        case NStack(_, _, _):
          if ((n.id : String) != (rt.app.root.id : String)) { inner = n.id; break; }
        case _:
      }
    if (inner == null) { assert(true, "no nested stack in the golden document"); return; }

    var out = [for (k in kids(rt.app)) k].filter(
      function(k) return k != (inner : String));
    if (out.length == 0) { assert(true, "no sibling to move inward"); return; }

    var b = box(hs, inner);
    var moved = Edit.drop(rt.app, out[0], b.x + Std.int(b.w / 2),
      b.y + Std.int(b.h / 2), hs);
    assert(moved != null, "a part dropped inside a nested stack lands");
    assert(kids(moved).indexOf(out[0]) < 0, "the part left the stack that held it");
    assert(Edit.kindOf(moved, out[0]) != null, "the part is still in the document");
  }

  // --- refusals ------------------------------------------------------------

  static function refuses() {
    var rt = run();
    var hs = hits(rt);
    var kid = kids(rt.app)[0];

    assert(Edit.drop(rt.app, rt.app.root.id, 10, 10, hs) == null,
      "the root is not a part that can be moved");
    assert(Edit.drop(rt.app, kid, VW - 1, VH - 1, hs) == null,
      "a drop over no stack moves nothing");

    // A stack cannot come to hold itself.
    var rb = box(hs, rt.app.root.id);
    assert(Edit.target(rt.app, rt.app.root.id, rb.x + 1, rb.y + 1, hs) == null,
      "a part is never dropped into its own subtree");
  }

  // --- the ledger ----------------------------------------------------------

  // One gesture, one op, and the inverse puts the document back byte for byte.
  static function oneStep() {
    var rt = run();
    var hs = hits(rt);
    var was = Ser.serializeApp(rt.app);
    var kid = kids(rt.app)[0];
    var lb = box(hs, kids(rt.app)[kids(rt.app).length - 1]);

    var moved = Edit.drop(rt.app, kid, lb.x, lb.y + lb.h - 1, hs);
    assert(moved != null, "the gesture produced a document");

    var h = Doc.start(rt);
    var next = switch Doc.morph(rt, moved) {
      case SOk(r): r;
      case SRefusal(r): throw 'morph refused: ${r.render()}';
    }
    assert(Ser.serializeApp(next.app) != was, "the move changed the document");

    var h2 = Doc.step(h, next, "move");
    assert(h2.ops.length == 1, "a drag is one op");
    assert(h2.versions.length == 1, "a drag is one version");
    assert(Doc.undoable(h2), "the move can be taken back");

    var h3 = Doc.undo(h2);
    switch Doc.restore(next, h3.cur) {
      case SOk(back):
        assert(Ser.serializeApp(back.app) == was,
          "undo restores the document byte for byte");
      case SRefusal(r): assert(false, 'undo refused: ${r.render()}');
    }

    var h4 = Doc.redo(h3);
    switch Doc.restore(rt, h4.cur) {
      case SOk(fwd):
        assert(Ser.serializeApp(fwd.app) == Ser.serializeApp(moved),
          "redo puts the move back");
      case SRefusal(r): assert(false, 'redo refused: ${r.render()}');
    }
  }

  // The morph law: a structural edit does not restart the app.
  static function keepsState() {
    var rt = run();
    var cell = rt.app.cells.length > 0 ? rt.app.cells[0].id : null;
    if (cell == null) { assert(true, "the golden document holds no cell"); return; }

    var ticked = switch Eval.pulse(rt, [{cell: cell, val: VInt(7)}]) {
      case SOk(r): r;
      case SRefusal(r): throw 'pulse refused: ${r.render()}';
    }
    assert(Type.enumEq(Eval.cellVal(ticked, cell), VInt(7)), "the cell stands at seven");

    var hs = hits(ticked);
    var kid = kids(ticked.app)[0];
    var lb = box(hs, kids(ticked.app)[kids(ticked.app).length - 1]);
    var moved = Edit.drop(ticked.app, kid, lb.x, lb.y + lb.h - 1, hs);
    assert(moved != null, "the gesture produced a document");

    switch Doc.morph(ticked, moved) {
      case SOk(after):
        assert(Type.enumEq(Eval.cellVal(after, cell), VInt(7)),
          "the cell still stands at seven after the move");
        assert(Ser.serializeApp(after.app) == Ser.serializeApp(moved),
          "the moved document is the one now running");
      case SRefusal(r): assert(false, 'morph refused: ${r.render()}');
    }
  }

  // A press is not a move until the pointer leaves the lattice cell it began
  // in. Without this a hand holding still on a button moves the part instead
  // of pressing it — the one thing the live review named against the drag.
  static function threshold() {
    var u = Tok.unit();
    assert(!Edit.moved(100, 100, 100, 100, u), "a pointer that never moved is a press");
    assert(!Edit.moved(100, 100, 100 + u - 1, 100, u), "a tremor across is a press");
    assert(!Edit.moved(100, 100, 100, 100 - (u - 1), u), "a tremor up is a press");
    assert(Edit.moved(100, 100, 100 + u, 100, u), "a unit across is a move");
    assert(Edit.moved(100, 100, 100, 100 - u, u), "a unit up is a move");
    assert(u > 1, "the threshold is the lattice, not a pixel");
  }

  // --- properties ----------------------------------------------------------

  static function row(rt: Rt, n: Node, name: String) {
    for (r in Say.rows(rt, n)) if (r.name == name) return r;
    return null;
  }

  static function node(rt: Rt, id: NodeId): Null<Node> {
    for (n in Project.order(rt.app)) if ((n.id : String) == (id : String)) return n;
    return null;
  }

  // The first part offering `name` as a field rather than as a value.
  static function fieldOf(rt: Rt, name: String): Null<Node> {
    for (n in Project.order(rt.app)) {
      var r = row(rt, n, name);
      if (r != null && r.kind != "readonly") return n;
    }
    return null;
  }

  // Every row the inspector offers as a field can be told, and every row it
  // shows as a value refuses. The panel's own vocabulary drives this, so a row
  // Say adds without a case in Edit fails here rather than on screen — and a
  // field told exactly what it already holds must leave the bytes alone, which
  // is what proves the two speak one vocabulary rather than two that resemble
  // each other.
  static function fields() {
    var rt = run();
    var was = Ser.serializeApp(rt.app);
    var offered = 0;
    for (n in Project.order(rt.app))
      for (r in Say.rows(rt, n)) {
        var got = Edit.prop(rt.app, n.id, r.name, r.val);
        if (r.kind == "readonly") {
          assert(got == null, 'a value is not a field: ${Say.kind(n)} ${r.name}');
          continue;
        }
        offered++;
        assert(got != null, 'the field can be told: ${Say.kind(n)} ${r.name}');
        assert(got != null && Ser.serializeApp(got) == was,
          'a field told what it holds changes nothing: ${Say.kind(n)} ${r.name}');
      }
    assert(offered > 0, "the inspector offers at least one field");
  }

  // A property edit is one reversible step, like every other move.
  static function flips() {
    var rt = run();
    var was = Ser.serializeApp(rt.app);
    var now = row(rt, rt.app.root, "Axis");
    assert(now != null, "the root stack is inspected by its axis");
    var to = now.val == "Vertical" ? "Horizontal" : "Vertical";

    var doc = Edit.prop(rt.app, rt.app.root.id, "Axis", to);
    assert(doc != null, "the axis can be flipped");

    var h = Doc.start(rt);
    var next = switch Doc.morph(rt, doc) {
      case SOk(r): r;
      case SRefusal(r): throw 'morph refused: ${r.render()}';
    }
    assert(Ser.serializeApp(next.app) != was, "the edit changed the document");
    assert(row(next, next.app.root, "Axis").val == to,
      "the panel reads back the axis it was told");

    var h2 = Doc.step(h, next, "prop");
    assert(h2.ops.length == 1, "a property edit is one op");
    assert(h2.versions.length == 1, "a property edit is one version");

    var h3 = Doc.undo(h2);
    switch Doc.restore(next, h3.cur) {
      case SOk(back):
        assert(Ser.serializeApp(back.app) == was,
          "undo restores the document byte for byte");
      case SRefusal(r): assert(false, 'undo refused: ${r.render()}');
    }
  }

  // A value outside the property's closed scale writes nothing at all.
  static function scale() {
    var rt = run();
    var root = rt.app.root.id;
    assert(Edit.prop(rt.app, root, "Gap", "roomy") == null,
      "a gap outside the scale refuses");
    assert(Edit.prop(rt.app, root, "Gap", "") == null,
      "an empty gap refuses");
    assert(Edit.prop(rt.app, root, "Axis", "Sideways") == null,
      "an axis outside the scale refuses");
    assert(Edit.prop(rt.app, root, "Items", "9") == null,
      "a count is not a field");
    assert(Edit.prop(rt.app, root, "Hint", "x") == null,
      "a word this kind does not carry refuses");
  }

  // The morph law at a property edit, which is the scenario the spec names:
  // relabelling a button leaves the counter beside it exactly where it stood.
  // The new word is carried whole — a field commits what it holds, so a value
  // the panel had clipped to the chrome ceiling would commit the ellipsis.
  static function relabels() {
    var rt = run();
    var cell = rt.app.cells.length > 0 ? rt.app.cells[0].id : null;
    var n = fieldOf(rt, "Text");
    if (cell == null || n == null) {
      assert(false, "the golden document holds a cell and a part with a text field");
      return;
    }

    var ticked = switch Eval.pulse(rt, [{cell: cell, val: VInt(7)}]) {
      case SOk(r): r;
      case SRefusal(r): throw 'pulse refused: ${r.render()}';
    }

    var long = "A word longer than the two and thirty a chrome string may hold";
    var doc = Edit.prop(ticked.app, n.id, "Text", long);
    assert(doc != null, "the part can be told a new word");

    switch Doc.morph(ticked, doc) {
      case SOk(after):
        assert(Type.enumEq(Eval.cellVal(after, cell), VInt(7)),
          "the cell still stands at seven after the relabel");
        assert(row(after, node(after, n.id), "Text").val == long,
          "the part wears the whole word it was told");
      case SRefusal(r): assert(false, 'morph refused: ${r.render()}');
    }
  }

  // The morph law across undo/redo: a cell value that survived a property edit
  // must also survive undoing that edit and redoing it — the runtime is keyed
  // by stable NodeId, which the ledger's patches walk, not the shell's snaps.
  static function morphs() {
    var rt = run();
    var cell = rt.app.cells.length > 0 ? rt.app.cells[0].id : null;
    var n = fieldOf(rt, "Text");
    if (cell == null || n == null) {
      assert(false, "the golden document holds a cell and an editable text field");
      return;
    }

    var ticked = switch Eval.pulse(rt, [{cell: cell, val: VInt(7)}]) {
      case SOk(r): r;
      case SRefusal(r): throw 'pulse refused: ${r.render()}';
    }
    assert(Type.enumEq(Eval.cellVal(ticked, cell), VInt(7)),
      "the cell stands at seven before the edit");

    var was = row(ticked, node(ticked, n.id), "Text").val;
    assert(was != "Changed label", "the label before the edit is not the new one");

    var doc = Edit.prop(ticked.app, n.id, "Text", "Changed label");
    assert(doc != null, "the text field can be told a new value");

    var edited = switch Doc.morph(ticked, doc) {
      case SOk(r): r;
      case SRefusal(r): throw 'morph refused: ${r.render()}';
    }
    assert(Type.enumEq(Eval.cellVal(edited, cell), VInt(7)),
      "the cell still stands at seven after the edit");
    assert(row(edited, node(edited, n.id), "Text").val == "Changed label",
      "the label changed after the edit");

    var h = Doc.start(ticked);
    h = Doc.step(h, edited, "prop");
    assert(h.versions.length == 1, "a property edit is one version");

    var u = Doc.undo(h);
    assert(u.head != h.head, "undo moved the head");
    switch Doc.restore(ticked, u.cur) {
      case SOk(back):
        assert(Type.enumEq(Eval.cellVal(back, cell), VInt(7)),
          "the cell still stands at seven after undo");
        assert(row(back, node(back, n.id), "Text").val == was,
          "the label is restored after undo");
      case SRefusal(r): assert(false, 'restore after undo refused: ${r.render()}');
    }

    var f = Doc.redo(u);
    assert(f.head == h.head, "redo returned to the original head");
    switch Doc.restore(ticked, f.cur) {
      case SOk(fwd):
        assert(Type.enumEq(Eval.cellVal(fwd, cell), VInt(7)),
          "the cell still stands at seven after redo");
        assert(row(fwd, node(fwd, n.id), "Text").val == "Changed label",
          "the label changed again after redo");
      case SRefusal(r): assert(false, 'restore after redo refused: ${r.render()}');
    }
  }

  // Where a placed part joins the tree: into the selection when it can hold
  // children, beside it when it cannot, at the root's end when nothing is
  // selected. Every case is a document-to-document move, so a refusal leaves the
  // document the caller held exactly as it was.
  static function places() {
    var a = doc();
    var was = Project.order(a).length;
    var root = a.root.id;

    var host = Edit.place(a, root, "txt", NText(""));
    assert(host != null, "a selected stack takes the placed part");
    assert(Project.order(host).length == was + 1, "the part count rises by one");
    var hk = kids(host);
    assert(hk[hk.length - 1] == "txt", 'into a container it stands last, got ${hk.join(",")}');

    // The placed document is a document the kernel admits: both gates run over
    // its bytes, so a minted id or a fractional index the grammar refuses fails
    // here rather than at the surface.
    switch kernel.ir.Parse.parseApp(Ser.serializeApp(host)) {
      case PApp(_): assert(true, "the placed document passes both gates");
      case PRefusal(r): assert(false, 'the placed document was refused: ${r.render()}');
    }

    var leaf = "cnt";
    assert(!stack(a, leaf), "the fixture's first child is a leaf");
    var side = Edit.place(a, leaf, "txt", NText(""));
    assert(side != null, "a selected leaf takes a sibling");
    var sk = kids(side);
    assert(sk.indexOf("txt") == sk.indexOf(leaf) + 1,
      'beside a leaf it follows it, got ${sk.join(",")}');

    var none = Edit.place(a, null, "txt", NText(""));
    assert(none != null, "no selection places at the root");
    var nk = kids(none);
    assert(nk[nk.length - 1] == "txt", 'with no selection it lands last, got ${nk.join(",")}');

    assert(Edit.place(a, null, root, NText("")) == null, "an id already in the tree is refused");
    assert(Edit.place(a, leaf, leaf, NText("")) == null, "a taken id is refused at any seat");
    assert(Project.order(a).length == was, "the given document is left as it was");

    var bare: App = {v: 0, cells: [], edges: [], root: {id: "solo", k: NText("")}};
    assert(Edit.place(bare, null, "txt", NText("")) == null,
      "a root that holds nothing refuses the placement");
    assert(Edit.place(bare, "solo", "txt", NText("")) == null,
      "a leaf root has no parent to place beside");
  }

  // The write seam gates: a document the grammar refuses never becomes state,
  // and the sentence that comes back is the kernel's own rather than one a
  // surface invented. Two nodes cannot share an id in one tree, and a document
  // built in memory has been through no parse — so the seam parses it.
  static function gated() {
    var dup: App = {v: 0, cells: [], edges: [], root: {id: "col", k: NStack(DV, Within, [
      {id: "txt", pos: "a0", k: NText("")}, {id: "txt", pos: "aG", k: NText("")}
    ])}};
    switch Hist.Doc.morph(run(), dup) {
      case SOk(_): assert(false, "a tree holding one id twice became state");
      case SRefusal(r):
        assert(r.render() != "", "the refusal carries a sentence");
        assert(r.path != "", "the refusal names the path it pinched");
    }
  }

  static function stack(a: App, id: String): Bool {
    return switch Edit.kindOf(a, id) {
      case NStack(_, _, _): true;
      case _: false;
    };
  }

  // An id is a handle, not a description: the kind's own short word, numbered
  // only when that word is taken.
  static function mints() {
    var a = doc();
    assert((Edit.mint(a, NText("")) : String) == "txt", "a free word is the id");
    assert((Edit.mint(a, NStack(DV, Within, [])) : String) == "col2",
      "the fixture's root holds `col`, so a column is numbered");

    var one = Edit.place(a, null, Edit.mint(a, NText("")), NText(""));
    assert((Edit.mint(one, NText("")) : String) == "txt2", "a taken word is numbered");
    var two = Edit.place(one, null, Edit.mint(one, NText("")), NText(""));
    assert((Edit.mint(two, NText("")) : String) == "txt3",
      "numbering walks past every taken id");

    // One word per kind: two kinds minting one id would make the second part
    // placed unaddressable by name.
    var bare: App = {v: 0, cells: [], edges: [], root: {id: "solo", k: NText("")}};
    var seen = new Map<String, Bool>();
    for (k in ui.Shell.samples) seen.set(Edit.mint(bare, k), true);
    assert(Lambda.count(seen) == ui.Shell.samples.length,
      "no two placeable kinds mint the same id");
  }
}
