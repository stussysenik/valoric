package ui.tests;

import kernel.ir.Ir;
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
    var pickedOver = Project.overlay(run(), outPicked.hits, "inc", null, VW, VH, m);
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
}
