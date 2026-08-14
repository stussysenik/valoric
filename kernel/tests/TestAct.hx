package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.ir.*;

class TestAct {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function ok(s: Stepped, what: String): Rt {
    return switch s {
      case SOk(rt): rt;
      case SCheckout(_): { assert(false, '$what: unexpected checkout'); Eval.init(Fix.counter()); }
      case SRefusal(r): { assert(false, '$what: refused with ${r.render()}'); Eval.init(Fix.counter()); }
    }
  }

  static function refuses(s: Stepped, render: String, what: String) {
    switch s {
      case SOk(_): assert(false, '$what: accepted, expected "$render"');
      case SCheckout(_): assert(false, '$what: stepped to checkout, expected "$render"');
      case SRefusal(r):
        assert(r.gate == G2Graph && r.render() == render,
          '$what\n  got:  ${r.render()}\n  want: $render');
    }
  }

  static function main() {
    counter();
    toggleAndSet();
    editing();
    wrongKinds();
    render();
    collectionActions();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // The scenario: three presses on the counter read 3.
  static function counter() {
    var rt = Eval.init(Fix.counter());
    assert(Eval.slotVal(rt, "cnt", SText) == "0", "the counter starts at 0");
    for (i in 0...3) rt = ok(Eval.press(rt, "inc"), 'press $i');
    assert(Eval.slotVal(rt, "cnt", SText) == "3", 'three presses read 3, got ${Eval.slotVal(rt, "cnt", SText)}');
    assert(Ir.eqVal(Eval.cellVal(rt, "count"), VInt(3)), "the cell holds 3");

    // pressing the text node refuses in plain language
    refuses(Eval.press(rt, "cnt"), 'root.kids[0]: "cnt" is a text node; only buttons press',
      "only buttons press");
    // and the refusal changed nothing
    assert(Eval.slotVal(rt, "cnt", SText) == "3", "a refused press is not a mutation");
  }

  static function toggleAndSet() {
    var rt = Eval.init(Fix.kitchen());
    assert(Eval.slotVal(rt, "t3", SText) == "true", "the bool cell starts true");
    var rt2 = ok(Eval.press(rt, "tog"), "toggle");
    assert(Ir.eqVal(Eval.cellVal(rt2, "b"), VBool(false)), "toggle negated the bool");
    assert(Eval.slotVal(rt2, "t3", SText) == "false", "the dependent slot followed the toggle");
    var rt3 = ok(Eval.press(rt2, "tog"), "toggle back");
    assert(Eval.slotVal(rt3, "t3", SText) == "true", "toggling twice returns");

    var rt4 = ok(Eval.press(rt, "inc"), "incr");
    assert(Ir.eqVal(Eval.cellVal(rt4, "n"), VInt(8)), "incr added 1");
    assert(Eval.slotVal(rt4, "t2", SText) == "8", "the dependent slot followed incr");

    var rt5 = ok(Eval.press(rt, "put"), "set");
    assert(Ir.eqVal(Eval.cellVal(rt5, "s"), VStr("x")), "set wrote its value");
    assert(Eval.slotVal(rt5, "t1", SText) == "x", "id-str followed the set");
    assert(Eval.slotVal(rt5, "put", SLabel) == "X", "upper followed the set, into a label slot");
    assert(Eval.slotVal(rt, "t1", SText) == "hi", "the pre-press snapshot is intact");
  }

  static function editing() {
    var rt = Eval.init(Fix.kitchen());
    var rt2 = ok(Eval.edit(rt, "in", "typed"), "edit");
    assert(Ir.eqVal(Eval.cellVal(rt2, "s"), VStr("typed")), "edit wrote the bound cell");
    assert(Eval.slotVal(rt2, "t1", SText) == "typed", "the bound cell's dependents followed");
    assert(Eval.slotVal(rt2, "put", SLabel) == "TYPED", "every dependent of the cell followed");
    var rt3 = ok(Eval.edit(rt2, "in", ""), "edit to empty");
    assert(Ir.eqVal(Eval.cellVal(rt3, "s"), VStr("")), "an empty edit is a value, not a no-op");
  }

  static function wrongKinds() {
    var rt = Eval.init(Fix.kitchen());
    refuses(Eval.press(rt, "in"), 'root.kids[6]: "in" is an input node; only buttons press',
      "an input does not press");
    refuses(Eval.press(rt, "col"), 'root: "col" is a stack node; only buttons press',
      "the root stack does not press");
    refuses(Eval.press(rt, "row"), 'root.kids[7]: "row" is a stack node; only buttons press',
      "a nested stack refuses at its own path");
    refuses(Eval.press(rt, "zz"), 'press.id: no node named "zz"', "unknown press id");
    refuses(Eval.edit(rt, "t1", "x"), 'root.kids[0]: "t1" is a text node; only inputs edit',
      "a text node does not edit");
    refuses(Eval.edit(rt, "tog", "x"), 'root.kids[4]: "tog" is a button node; only inputs edit',
      "a button does not edit");
    refuses(Eval.edit(rt, "zz", "x"), 'edit.id: no node named "zz"', "unknown edit id");
  }

  static function collectionActions() {
    // AAppend
    var rt = Eval.init(Fix.withList());
    switch Eval.cellVal(rt, "todos") {
      case VList(_, items): assert(items.length == 3, 'append start has 3 items, got ${items.length}');
      case _: assert(false, "todos is a list");
    }
    var rt2 = ok(Eval.press(rt, "add"), "append");
    switch Eval.cellVal(rt2, "todos") {
      case VList(_, items):
        assert(items.length == 4, 'append added 1 item, got ${items.length}');
        switch Ir.resolve(items[3], [PField("key")]) {
          case VStr(k): assert(k == "i4", 'appended item has the issued key "i4", got "$k"');
          case _: assert(false, "appended item has a key field");
        }
      case _: assert(false, "todos is a list after append");
    }

    // ADrop
    var rt3 = ok(Eval.press(rt, "del"), "drop");
    switch Eval.cellVal(rt3, "todos") {
      case VList(_, items):
        assert(items.length == 2, 'drop removed 1 item, got ${items.length}');
        var keys = [for (v in items) switch Ir.resolve(v, [PField("key")]) { case VStr(k): k; case _: "?"; }];
        assert(keys.indexOf("a") < 0, 'drop removed key "a", got [${keys.join(",")}]');
      case _: assert(false, "todos is a list after drop");
    }

    // AMove
    var rt4 = ok(Eval.press(rt, "mv"), "move");
    switch Eval.cellVal(rt4, "todos") {
      case VList(_, items):
        assert(items.length == 3, 'move kept 3 items, got ${items.length}');
        var keys = [for (v in items) switch Ir.resolve(v, [PField("key")]) { case VStr(k): k; case _: "?"; }];
        assert(keys.join(",") == "c,a,b", 'move reordered to c,a,b, got [${keys.join(",")}]');
      case _: assert(false, "todos is a list after move");
    }

    // APatch
    var rt5 = ok(Eval.press(rt, "add"), "append for patch");
    switch Eval.cellVal(rt5, "todos") {
      case VList(_, items): assert(items.length == 4, 'append for patch has 4 items');
      case _: assert(false, "todos is a list before patch");
    }
  }

  static function render() {
    var rt = Eval.init(Fix.counter());
    var once = Eval.renderView(rt);
    assert(once == Eval.renderView(rt), "same Rt, same bytes");
    assert(once == Eval.renderView(Eval.init(Ir.copyApp(Fix.counter()))),
      "a structural copy renders identical bytes");
    assert(once.indexOf('{"content":"0","id":"cnt","k":"text","pos":"a0"}') > 0, "text carries its resolved slot");

    var rt3 = ok(Eval.press(ok(Eval.press(rt, "inc"), "p1"), "inc"), "p2");
    assert(Eval.renderView(rt3).indexOf('{"content":"2","id":"cnt","k":"text","pos":"a0"}') > 0,
      "the view shows the resolved value, not the authored content");
    assert(Eval.renderView(rt) == once, "the old snapshot still renders its own bytes");

    // inputs carry the bound cell's current string under "value"
    var k = Eval.init(Fix.kitchen());
    var view = Eval.renderView(k);
    assert(view.indexOf('{"cell":"s","id":"in","k":"input","placeholder":"type","pos":"b0","value":"hi"}') > 0,
      'input carries value, got $view');
    var k2 = ok(Eval.edit(k, "in", "now"), "edit for render");
    assert(Eval.renderView(k2).indexOf('"placeholder":"type","pos":"b0","value":"now"}') > 0,
      "the value follows the edit");
    assert(Eval.renderView(k2).indexOf('{"content":"now","id":"t1","k":"text","pos":"a0"}') > 0,
      "resolved slots follow the edit");

    // the view is the app's shape plus resolution: same node ids, same nesting
    assert(view.indexOf('"dir":"v","gap":"between-sections","id":"col","k":"stack"') > 0,
      "the stack keys survive the projection");
    assert(view.indexOf('"act":{"a":"toggle","cell":"b"}') > 0, "actions survive the projection");
  }
}
