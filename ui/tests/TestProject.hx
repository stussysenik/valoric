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
    var plain = Project.project(run(), null, VW, VH, m).frame;
    var picked = Project.project(run(), "inc", VW, VH, m).frame;

    // every command the selection added must be a grammar/ring command
    var extra = added(plain.cmds, picked.cmds);
    assert(extra.length > 0, "selection draws something");
    for (c in extra) {
      var roles = rolesOf(c);
      for (r in roles)
        assert(r == CGrammar || r == CGrammarSoft || r == CRing,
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
      for (r in Say.rows(rt, n)) { strings.push(r[0]); strings.push(r[1]); }
    }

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
}
