package tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.eval.Eval.Stepped;

// The corpus document driven as an application: typed, added, toggled, dropped.
// Every assert here is a thing a person does, so a green run means the todo app
// works and not merely that its bytes parse.
class TestTodos {
  static var fails = 0;
  static var count = 0;

  static function assert(c: Bool, why: String) {
    count++;
    if (!c) { fails++; Sys.println('FAIL: $why'); }
  }

  static function ok(s: Stepped, why: String): Rt {
    return switch s {
      case SOk(rt): rt;
      case SCheckout(_): { assert(false, '$why stepped to checkout'); null; }
      case SRefusal(r): { assert(false, '$why refused: ${r.render()}'); null; }
    }
  }

  static function refused(s: Stepped, why: String): String {
    return switch s {
      case SOk(_): { assert(false, '$why was admitted'); ""; }
      case SCheckout(_): { assert(false, '$why stepped to checkout'); ""; }
      case SRefusal(r): r.render();
    }
  }

  static function items(rt: Rt): Array<Val> {
    return switch Eval.cellVal(rt, "todos") {
      case VList(_, its): its;
      case _: { assert(false, "todos is a list"); []; }
    }
  }

  static function field(v: Val, name: String): String {
    var f = Ir.resolve(v, [PField(name)]);
    return switch f {
      case VStr(s): s;
      case VBool(b): b ? "true" : "false";
      case _: "?";
    }
  }

  static function main() {
    var bytes = sys.io.File.getContent("kernel/corpus/todos.json");

    // The document is what it says it is.
    var app = switch Parse.parseApp(bytes) {
      case PApp(a): a;
      case PRefusal(r): { Sys.println('FAIL: corpus refused: ${r.render()}'); Sys.exit(1); null; }
    }
    assert(Ser.serializeApp(app) == bytes, "todos.json round-trips byte-identically");

    var rt = Eval.init(app);
    assert(items(rt).length == 0, "an empty list starts with zero rows and no placeholder");

    // Type a task and add it: the row carries what was typed, not a literal.
    rt = ok(Eval.edit(rt, "new", "milk"), "typing into the field");
    rt = ok(Eval.press(rt, "add"), "add");
    var its = items(rt);
    assert(its.length == 1, 'add appended one row, got ${its.length}');
    assert(field(its[0], "txt") == "milk", 'the row carries what was typed, got "${field(its[0], "txt")}"');
    assert(field(its[0], "key") == "i0", 'the kernel issued key i0, got "${field(its[0], "key")}"');
    assert(field(its[0], "done") == "false", "a new row starts undone");
    assert(switch Eval.cellVal(rt, "draft") { case VStr(s): s == ""; case _: false; },
      "add consumes the draft it read");

    // The row's own text reaches the row's own node.
    assert(Eval.renderView(rt).indexOf("milk") >= 0, "the rendered view shows the row's text");

    // A second add cannot collide with the first, whatever happened between.
    rt = ok(Eval.edit(rt, "new", "eggs"), "typing again");
    rt = ok(Eval.press(rt, "add"), "second add");
    its = items(rt);
    assert(its.length == 2, 'two rows stand, got ${its.length}');
    assert(field(its[1], "key") == "i1", 'the second key is i1, got "${field(its[1], "key")}"');
    assert(field(its[0], "txt") == "milk" && field(its[1], "txt") == "eggs",
      "rows keep the order they were added");

    // Toggle marks THIS row, and only this row.
    rt = ok(Eval.press(rt, "mark__i0"), "toggling the first row");
    its = items(rt);
    assert(field(its[0], "done") == "true", "the pressed row is done");
    assert(field(its[1], "done") == "false", "the row beside it is untouched");
    rt = ok(Eval.press(rt, "mark__i0"), "toggling back");
    assert(field(items(rt)[0], "done") == "false", "toggle is its own inverse");

    // Drop removes THIS row, and only this row.
    rt = ok(Eval.press(rt, "del__i0"), "dropping the first row");
    its = items(rt);
    assert(its.length == 1, 'one row survives the drop, got ${its.length}');
    assert(field(its[0], "key") == "i1", "the row that was not pressed is the one that stayed");

    // Refusals are named, and leave the document alone.
    var before = Ser.serializeApp(app);
    var why = refused(Eval.press(rt, "del__i9"), "dropping a row that is not there");
    assert(why.indexOf("i9") >= 0, 'the refusal names the missing row, said "$why"');
    assert(items(rt).length == 1, "a refused press writes nothing");
    why = refused(Eval.press(rt, "del"), "dropping with no row pressed");
    assert(why.indexOf("no row") >= 0, 'pressing a row button outside a row refuses, said "$why"');
    assert(Ser.serializeApp(app) == before, "no press edited the document");

    // A key is never reused, so a row added after a drop is its own row.
    rt = ok(Eval.edit(rt, "new", "bread"), "typing a third");
    rt = ok(Eval.press(rt, "add"), "third add");
    its = items(rt);
    assert(field(its[1], "key") == "i2", 'the third key is i2, got "${field(its[1], "key")}"');

    Sys.println(fails == 0 ? 'todos: $count/0' : 'todos: $count/$fails');
    if (fails > 0) Sys.exit(1);
  }
}
