package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.eval.Eval;
import ui.Backend;
import ui.Project;

// The projection's laws: it is deterministic, it never writes, it marks
// selection in grammar blue and nothing else, every node it draws is a node
// you can point at, the app it draws actually runs, and nothing it says to a
// person is written in the compiler's vocabulary.
class TestProject {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static final VW = 960;
  static final VH = 600;

  static function main() {
    determinism();
    neverWrites();
    grammarOnly();
    hitOrder();
    integers();
    counts();
    plain();
    logic();
    repeater();
    extent();
    motion();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function doc(): App {
    return Golden.doc();
  }

  static function run(): Rt {
    return Eval.init(doc());
  }

  static function determinism() {
    var m = Project.stub();
    var a = Frame.ser(Project.project(run(), null, VW, VH, m).frame);
    var b = Frame.ser(Project.project(run(), null, VW, VH, m).frame);
    assert(a == b, "same inputs, same bytes");

    // a fresh document value must project to the same bytes as the first one:
    // the projection reads the document, it does not carry state between runs
    var c = Frame.ser(Project.project(run(), null, VW, VH, m).frame);
    assert(a == c, "projection holds no state between calls");

    var sel = Frame.ser(Project.project(run(), "inc", VW, VH, m).frame);
    assert(sel != a, "selection changes the frame");
    var sel2 = Frame.ser(Project.project(run(), "inc", VW, VH, m).frame);
    assert(sel == sel2, "selected projection is deterministic too");
  }

  // The read-only law of M11, asserted on bytes rather than on intent.
  static function neverWrites() {
    var d = doc();
    var before = Ser.serializeApp(d);
    var m = Project.stub();
    Project.project(Eval.init(d), null, VW, VH, m);
    Project.project(Eval.init(d), "cnt", VW, VH, m);
    Project.project(Eval.init(d), "inc", VW, VH, m);
    Project.project(Eval.init(d), null, VW, VH, m);
    assert(Ser.serializeApp(d) == before, "selecting and clearing never touches the document");
  }

  static function grammarOnly() {
    var m = Project.stub();
    var outPlain = Project.project(run(), null, VW, VH, m);
    var plain = outPlain.frame;
    var outPicked = Project.project(run(), "inc", VW, VH, m);
    var pickedOver = Project.overlay(run(), outPicked.hits, "inc", null, null, VW, VH, m);
    var picked = {w: VW, h: VH, cmds: outPicked.frame.cmds.concat(pickedOver.cmds)};

    // every command the selection added must be a grammar/ring command
    var extra = added(plain.cmds, picked.cmds);
    assert(extra.length > 0, "selection draws something");
    for (c in extra) {
      var roles = rolesOf(c);
      for (r in roles)
        assert(r == CGrammar || r == CGrammarSoft || r == CRing || r == CDesk,
          'selection used ${Tok.colorName(r)} — only grammar roles may mark selection');
    }
    var names = [for (c in extra) for (r in rolesOf(c)) Tok.colorName(r)];
    assert(names.indexOf("grammar") >= 0, "selection strokes grammar");
    assert(names.indexOf("grammar-soft") >= 0, "selection washes grammar-soft");
    assert(names.indexOf("focus") >= 0, "selection rings with the focus token");
  }

  static function added(a: Array<DrawCmd>, b: Array<DrawCmd>): Array<DrawCmd> {
    var have = [for (c in a) Std.string(c)];
    return [for (c in b) if (have.indexOf(Std.string(c)) < 0) c];
  }

  static function rolesOf(c: DrawCmd): Array<ColorRole> {
    return switch c {
      case DRect(_, _, _, _, fill, stroke, _):
        var out = [];
        if (fill != null) out.push(fill);
        if (stroke != null) out.push(stroke);
        out;
      case DText(_, _, _, _, color): [color];
      case DLine(_, _, _, _, color): [color];
      case DCubic(_, _, _, _, _, _, _, _, color): [color];
      case DAlpha(_): [];
    }
  }

  static function hitOrder() {
    var out = Project.project(run(), null, VW, VH, Project.stub());
    var nodes = Project.order(doc());
    assert(out.hits.length == nodes.length, "every node is pointable");

    // children before parents: the root stack is last, so an inner node wins
    var last = out.hits[out.hits.length - 1];
    assert((last.id : String) == (doc().root.id : String), "the root is the last hit, not the first");

    // pointing inside the button must find the button, not the stack under it
    var btn = null;
    for (h in out.hits) if ((h.id : String) == "inc") btn = h;
    assert(btn != null, "the button has a region");
    var got = Project.at(out.hits, btn.x + Std.int(btn.w / 2), btn.y + Std.int(btn.h / 2));
    assert(got != null && (got : String) == "inc", "the innermost node under the pointer wins");

    // empty desk is empty: outside every region, nothing is hit
    assert(Project.at(out.hits, VW - 1, VH - 1) == null, "empty space hits nothing");
  }

  // Integer geometry is a type-level law here; this asserts the frame is also
  // *inside* the viewport it was asked for, which types cannot say.
  static function integers() {
    var f = Project.project(run(), null, VW, VH, Project.stub()).frame;
    assert(f.w == VW && f.h == VH, "the frame is the viewport it was given");
    var desk = f.cmds[0];
    switch desk {
      case DRect(x, y, w, h, fill, _, _):
        assert(x == 0 && y == 0 && w == VW && h == VH, "the desk covers the viewport");
        assert(fill == CDesk, "the desk is the desk surface token");
      case _:
        assert(false, "the first command paints the desk");
    }
  }

  static function node(rt: Rt, id: String): Node {
    for (n in Project.order(rt.app)) if ((n.id : String) == id) return n;
    throw 'no such part: $id';
  }

  // A drawn button that cannot be pressed is a false affordance. This is the
  // test that the stage shows the app *running*, not a picture of it.
  static function counts() {
    var d = doc();
    var before = Ser.serializeApp(d);
    var rt = Eval.init(d);
    assert(Project.textOf(rt, node(rt, "cnt")) == "0", "the counter starts at zero");

    for (i in 0...3)
      switch Eval.press(rt, "inc") {
        case SOk(next): rt = next;
        case SRefusal(r): assert(false, "the button refused: " + r.render());
        case SCheckout(_): {};
      }
    assert(Project.textOf(rt, node(rt, "cnt")) == "3", "three presses count to three");

    // and the drawn frame carries the new value, not just the runtime
    var f = Frame.ser(Project.project(rt, null, VW, VH, Project.stub()).frame);
    assert(f.indexOf('"s":"3"') > 0, "the stage draws what the app now says");

    // the read-only law survives every press: state moved, the artifact did not
    assert(Ser.serializeApp(d) == before, "a press is not an edit — the source document is untouched");
    assert(Ser.serializeApp(rt.app) == before, "the running app carries the same document bytes");
  }

  // The grammar's words are the compiler's, and the surface speaks in nouns,
  // values and property labels — never in sentences about them.
  static function plain() {
    var rt = run();
    var strings: Array<String> = [];
    for (n in Project.order(rt.app)) {
      strings.push(Say.kind(n));
      strings.push(Say.val(rt, n));
      for (r in Say.rows(rt, n)) { strings.push(r.name); strings.push(r.val); }
    }
    // the graph's words are the same vocabulary, walked by the same law
    for (h in Project.flow(rt).vals) { strings.push(h.name); strings.push(h.v); }

    for (s in strings) {
      assert(s.length <= 32, 'surface string "$s" is over the 32-character ceiling');
      assert(s.indexOf(".") < 0, 'surface string "$s" is punctuated like prose');
      for (w in ["cell", "edge", "node", "slot", "stack"])
        assert(s.toLowerCase().indexOf(w) < 0, 'the surface leaked the word "$w": $s');
      for (w in ["you", "your", "press the", "error"])
        assert(s.toLowerCase().indexOf(w) < 0, 'the surface instructs the reader: $s');
    }

    // and the vocabulary is about *this* document, not a placeholder set
    var all = strings.join(" ");
    assert(all.indexOf("Button") >= 0, "the parts are named by what they are");
    assert(all.indexOf("Number") >= 0, "a value is named by its type");
    assert(all.indexOf("Number + 1") >= 0, "the button's action is stated as a value");
  }

  // The logic page's scene is the document read a second way: the values the
  // inspector names, the parts that touch them, and the relations between the
  // two. A document that carries nothing draws its lattice and no word — the
  // region's structure with zero rows.
  static function logic() {
    var m = Project.stub();
    var a = Frame.ser(Project.graph(run(), null, VW, VH, m).frame);
    assert(a == Frame.ser(Project.graph(run(), null, VW, VH, m).frame), "same document, same graph bytes");

    var d = doc();
    var before = Ser.serializeApp(d);
    Project.graph(Eval.init(d), null, VW, VH, m);
    assert(Ser.serializeApp(d) == before, "drawing the logic is not an edit");

    var rt = run();
    var f = Project.flow(rt);
    assert(f.vals.length == rt.app.cells.length, "every value the document carries stands in the graph");
    assert(f.parts.length > 0 && f.wires.length >= 2, "the document's relations are drawn");
    var ids = [for (n in Project.order(rt.app)) (n.id : String)];
    for (w in f.wires) {
      assert(w.v >= 0 && w.v < f.vals.length, "a wire ends at a value the document carries");
      assert(w.p >= 0 && w.p < f.parts.length, "a wire ends at a part the document holds");
    }
    for (n in f.parts)
      assert(ids.indexOf((n.id : String)) >= 0, 'the graph drew a part the document does not hold: ${(n.id : String)}');

    // both directions come off the grammar: the counter is written by the
    // button that increments it and read by the label that shows it
    var read = 0, writ = 0;
    for (w in f.wires) if (w.into) read++ else writ++;
    assert(read > 0 && writ > 0, "a value is both written and read");

    // the empty document: the lattice stands, and nothing states it in words
    var bare = Eval.init(({v: 0, cells: [], edges: [],
      root: ({id: "root", k: NStack(DV, Between, [])} : Node)} : App));
    var g = Project.graph(bare, null, VW, VH, m).frame;
    var words = 0, lattice = 0;
    for (c in g.cmds) switch c {
      case DText(_, _, _, _, _): words++;
      case DRect(_, _, _, _, fill, _, _): if (fill == CDot) lattice++;
      case DLine(_, _, _, _, _):
      case DCubic(_, _, _, _, _, _, _, _, _):
      case DAlpha(_):
    }
    assert(words == 0, "an empty document draws no word in the graph");
    assert(lattice > 0, "an empty document draws the lattice it is built on");
    assert(g.w == VW && g.h == VH, "the graph is the viewport it was given");

    // The graph is picked, not pictured: every part it drew stands in the hit
    // list at the rect it was drawn at, resolved by the same `at` the artboard
    // uses, and the lattice between the boxes resolves to nothing.
    var out = Project.graph(rt, null, VW, VH, m);
    assert(out.hits.length == f.parts.length,
      "one hit rect per part the graph drew");
    for (h in out.hits) {
      var mid = Project.at(out.hits, h.x + Std.int(h.w / 2), h.y + Std.int(h.h / 2));
      assert(mid != null && (mid : String) == (h.id : String),
        'a point inside ${(h.id : String)} resolves to it');
    }
    var named = [for (n in f.parts) (n.id : String)];
    for (h in out.hits)
      assert(named.indexOf((h.id : String)) >= 0,
        "a hit rect names a part the graph drew");
    var first = out.hits[0];
    assert(Project.at(out.hits, first.x - 1, first.y + Std.int(first.h / 2)) == null,
      "the span the wires cross resolves to nothing");
    if (out.hits.length > 1)
      assert(Project.at(out.hits, first.x + 1, first.y + first.h + 1) == null,
        "the lattice between two parts resolves to nothing");
    assert(Project.at(out.hits, VW - 1, VH - 1) == null,
      "empty lattice hits nothing");
    assert(Project.at(out.hits, 0, 0) == null,
      "the region's own corner takes no selection");

    // The selection's third rendering: the same scene, marked, in the grammar
    // roles the artboard marks with and no others.
    var marked = Project.graph(rt, out.hits[0].id, VW, VH, m).frame;
    assert(Frame.ser(marked) != Frame.ser(out.frame), "the graph marks the selection");
    for (c in added(out.frame.cmds, marked.cmds))
      for (r in rolesOf(c))
        assert(r == CGrammar || r == CGrammarSoft || r == CRing || r == CDesk,
          'the graph marked in ${Tok.colorName(r)} — only grammar roles mark selection');
  }

  static function item(k: String, title: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(k));
    m.set("title", VStr(title));
    return VRec(m);
  }

  static function repeated(items: Array<Val>): App {
    var elem = TRec([{name: "key", ty: TStr}, {name: "title", ty: TStr}]);
    return {
      v: 0,
      cells: [{id: "todos", ty: TList(elem), init: VList(elem, items)}],
      edges: [{src: SField("title"), fn: FIdStr, dst: "row", slot: SText}],
      root: {id: "each", k: NEach("todos", [{id: "row", pos: "a0", k: NText("")}])}
    };
  }

  static function repeater() {
    var rt = Eval.init(repeated([item("a", "one"), item("b", "two"), item("c", "three")]));
    var out = Project.project(rt, null, VW, VH, Project.stub());
    var ids = [for (h in out.hits) (h.id : String)];
    assert(ids.indexOf("row__a") >= 0 && ids.indexOf("row__b") >= 0 && ids.indexOf("row__c") >= 0,
      "repeater hit ids are scoped by item key");
    var frame = Frame.ser(out.frame);
    assert(frame.indexOf('"s":"one"') > 0 && frame.indexOf('"s":"two"') > 0 && frame.indexOf('"s":"three"') > 0,
      "repeater projects each field-fed child");

    var empty = Project.project(Eval.init(repeated([])), null, VW, VH, Project.stub());
    assert(empty.hits.length == 1, "empty repeater exposes only the repeater itself");
  }

  // What `Fit` frames. Integer arithmetic over the projection's own hits, so
  // the value is the same on every target the projection is byte-stable on —
  // and the empty case is a distinct value rather than a box at the origin,
  // because a camera asked to frame a zero box zooms to the end of its range on
  // nothing.
  static function extent() {
    var hits = Project.project(run(), null, VW, VH, Project.stub()).hits;
    var e = Project.extent(hits, 390, 844);
    assert(e != null, "the golden document has an extent");
    // The frame is one of the boxes unioned, so the extent covers it whatever
    // the parts do — a fit that frames the parts and clips the device is the
    // defect this catches.
    assert(e.x <= 0 && e.y <= 0, 'the extent starts at or before the frame origin, got ${e.x},${e.y}');
    assert(e.x + e.w >= 390 && e.y + e.h >= 844,
      'the extent covers the 390x844 frame, got ${e.w}x${e.h} at ${e.x},${e.y}');
    for (h in hits) {
      if (h.w <= 0 || h.h <= 0) continue;
      assert(h.x >= e.x && h.y >= e.y && h.x + h.w <= e.x + e.w && h.y + h.h <= e.y + e.h,
        'part ${(h.id : String)} (${h.x},${h.y} ${h.w}x${h.h}) is inside the extent');
    }
    // Same inputs, same value: the extent carries no state between calls.
    var again = Project.extent(hits, 390, 844);
    assert(again != null && again.x == e.x && again.y == e.y && again.w == e.w && again.h == e.h,
      "the extent is a pure function of its inputs");

    // Representably empty: no parts and no frame is nothing to frame.
    assert(Project.extent([], 0, 0) == null, "an empty document has no extent");
    assert(Project.extent([{id: cast "a", x: 8, y: 8, w: 0, h: 0}], 0, 0) == null,
      "a part with no area is not an extent");
    // A frame alone still is one.
    var f = Project.extent([], 390, 844);
    assert(f != null && f.x == 0 && f.y == 0 && f.w == 390 && f.h == 844,
      "the device frame alone is the extent of a document with no parts");
    // Negative coordinates are inside the union, not clamped to the origin.
    var neg = Project.extent([{id: cast "a", x: -100, y: -40, w: 20, h: 10}], 390, 844);
    assert(neg != null && neg.x == -100 && neg.y == -40 && neg.w == 490 && neg.h == 884,
      'a part left of the frame widens the extent, got $neg');
  }

  // The clock document, through the kernel's own two gates like the golden
  // one: `t` is the clock at 114, `ms` reads it, `count` is an unrelated int.
  static function clocked(): App {
    return switch Parse.parseApp(haxe.Resource.getString("clock")) {
      case PApp(a): a;
      case PRefusal(r): throw 'the clock document refused: ${r.render()}';
    }
  }

  static function retie(a: App, edges: Array<EdgeData>, clock: Null<CellId>): App {
    return {v: a.v, cells: a.cells, edges: edges, root: a.root, clock: clock};
  }

  // Does the inspector call this part motion-carrying? Read the way the panel
  // reads it — off the rows it would draw, never off the derivation under
  // them, or the two-surfaces property would be asserting a value against
  // itself. The row is `Clock`: `Motion` is the style algebra's duration axis
  // and one word names one concept.
  static function inspected(rt: Rt, n: Node): Bool {
    for (r in Say.rows(rt, n)) if (r.name == "Clock") return true;
    return false;
  }

  static function named(rt: Rt): Array<String> {
    return [for (t in Project.tracks(rt)) (t.id : String)];
  }

  // Motion is the one-hop edge read: a part moves iff an edge sources one of
  // its slots from the clock cell. The Timeline's rows and the inspector's
  // motion rows are that one list, and the ruler's numbers are the clock
  // cell's own value — not a scale drawn beside it.
  static function motion() {
    var a = clocked();
    var rt = Eval.init(a);

    // one edge, one row, named for the part it moves
    var one = Project.tracks(rt);
    assert(one.length == 1, 'one edge from the clock draws one row, got ${one.length}');
    assert((one[0].id : String) == "ms", 'the row names the part the edge feeds, got ${(one[0].id : String)}');
    assert(one[0].name == "Label", 'the row is named by what the part is, got ${one[0].name}');

    // the ruler leads with the value in the cell, in its own unit
    var r = Project.ruler(rt);
    assert(r.length == 5, 'the ruler draws five marks, got ${r.length}');
    assert(r[0] == "114 ms", 'the ruler leads with the clock value, got ${r[0]}');
    var stepped = switch Eval.pulse(rt, [{cell: "t", val: VInt(500)}]) {
      case SOk(next): next;
      case SRefusal(x): { assert(false, "the clock refused a write: " + x.render()); rt; }
      case SCheckout(_): rt;
    };
    assert(Project.ruler(stepped)[0] == "500 ms",
      'the ruler follows the cell, got ${Project.ruler(stepped)[0]}');
    // and the marks after it are the value, not a scale that ignores it
    assert(Project.ruler(stepped)[1] == "740 ms",
      'the marks after the lead carry the value, got ${Project.ruler(stepped)[1]}');

    // the edge removed: zero rows, ruler and its structure intact
    var cut = Eval.init(retie(a, [], a.clock));
    assert(Project.tracks(cut).length == 0, "removing the edge removes the row");
    assert(!Project.moves(cut, "ms"), "the part is no longer motion-carrying");
    var cr = Project.ruler(cut);
    assert(cr.length == 5 && cr[0] == "114 ms", 'the ruler stands with the rows gone, got $cr');

    // no clock named: no rows, and the ruler draws its marks carrying nothing
    var none = Eval.init(retie(a, a.edges, null));
    assert(Project.tracks(none).length == 0, "a document with no clock has no rows");
    var nr = Project.ruler(none);
    assert(nr.length == 5, 'the ruler keeps its structure with no clock, got ${nr.length}');
    for (s in nr) assert(s == "", 'a clockless ruler carries no value, got "$s"');

    // Two edges onto one part is still one row: the row is the part, not the
    // binding, so a Timeline cannot double-count what the inspector counts once.
    var two = Eval.init(retie(a, a.edges.concat([
      ({src: SCell("t"), fn: FShowInt, dst: "ms", slot: SLabel} : EdgeData)]), a.clock));
    assert(Project.tracks(two).length == 1, "two bindings onto one part draw one row");

    // The two surfaces cannot disagree, over every document the clock, the
    // unrelated cell and the two parts can generate: 3 edges, 8 subsets, both
    // with and without the clock named.
    var pool: Array<EdgeData> = [
      {src: SCell("t"), fn: FShowInt, dst: "ms", slot: SText},
      {src: SCell("t"), fn: FShowInt, dst: "inc", slot: SLabel},
      {src: SCell("count"), fn: FShowInt, dst: "ms", slot: SText}
    ];
    var seen = 0;
    for (bits in 0...8) for (c in [(a.clock : Null<CellId>), null]) {
      var es: Array<EdgeData> = [for (i in 0...3) if (bits & (1 << i) != 0) pool[i]];
      var g = Eval.init(retie(a, es, c));
      var rows = named(g);
      var panel = [for (n in Project.order(g.app)) if (inspected(g, n)) (n.id : String)];
      assert(rows.join(",") == panel.join(","),
        'the two surfaces disagree on [$bits/$c]: timeline $rows, inspector $panel');
      // and the derivation is the edges, so a clockless document moves nothing
      if (c == null) assert(rows.length == 0, 'no clock, no motion, got $rows');
      seen += rows.length;
    }
    assert(seen > 0, "the generated documents cover a moving part");
  }
}
