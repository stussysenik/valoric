package tests;

import kernel.eval.Eval;
import kernel.ir.Ir;

// The runtime execution proof — the load-bearing core of D86. A served page is
// a "running creation" only if a button press actually mutates state and an
// input edit actually writes a cell. Eval.press and Eval.edit are pure
// functions of (Rt, id) -> Stepped, so this proves execution under --interp
// with no DOM: press increments, edit writes, refusals are honest, and the
// old snapshot is never mutated (immutability is the law that makes undo,
// replay and hypertime one mechanism).
class TestRuntime {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++;
    else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function okStep(s: Stepped, what: String): Rt {
    return switch s {
      case SOk(rt): rt;
      case SRefusal(r): assert(false, '$what: refused "${r.render()}"'); throw "stop";
      case SCheckout(_): assert(false, '$what: unexpected checkout'); throw "stop";
    }
  }

  // The golden path: one press increments the counter and the display follows.
  static function pressIncrements() {
    var rt0 = Eval.init(Fix.counter());
    assert(Ir.eqVal(Eval.cellVal(rt0, "count"), VInt(0)), "counter starts at 0");
    assert(Eval.slotVal(rt0, "cnt", SText) == "0", "display shows 0");

    var rt1 = okStep(Eval.press(rt0, "inc"), "first press");
    assert(Ir.eqVal(Eval.cellVal(rt1, "count"), VInt(1)), "press increments to 1");
    assert(Eval.slotVal(rt1, "cnt", SText) == "1", "display follows to 1");

    var rt2 = okStep(Eval.press(rt1, "inc"), "second press");
    assert(Ir.eqVal(Eval.cellVal(rt2, "count"), VInt(2)), "second press reaches 2");
    assert(Eval.slotVal(rt2, "cnt", SText) == "2", "display follows to 2");
  }

  // Immutability: the old snapshot keeps answering with its own value. This is
  // the law that makes undo a replay of the ledger rather than a mutate-back.
  static function pressIsPure() {
    var rt0 = Eval.init(Fix.counter());
    var rt1 = okStep(Eval.press(rt0, "inc"), "press");
    assert(Ir.eqVal(Eval.cellVal(rt0, "count"), VInt(0)), "rt0 untouched after press");
    assert(Ir.eqVal(Eval.cellVal(rt1, "count"), VInt(1)), "rt1 holds the new value");
    // Branching from the same past yields independent futures.
    var rt1b = okStep(Eval.press(rt0, "inc"), "branch press");
    assert(Ir.eqVal(Eval.cellVal(rt1b, "count"), VInt(1)), "branch matches linear");
  }

  // Honest refusal: pressing a non-button names the node and what it is.
  static function pressRefusesNonButton() {
    var rt = Eval.init(Fix.counter());
    switch Eval.press(rt, "cnt") {
      case SOk(_): assert(false, "pressing a text node was accepted");
      case SCheckout(_): assert(false, "a text node stepped to checkout");
      case SRefusal(r): assert(r.msg.indexOf("text") > 0, 'refusal names "text", got "${r.msg}"');
    }
    switch Eval.press(rt, "nope") {
      case SRefusal(r): assert(r.msg.indexOf("no node") >= 0, 'unknown id refused, got "${r.msg}"');
      case _: assert(false, "unknown id was not refused");
    }
  }

  // Edit writes a cell and the typed value survives a subsequent read. The
  // kitchen input `in` is bound to cell "s", so editing it writes "s".
  static function editWrites() {
    var rt0 = Eval.init(Fix.kitchen());
    assert(Ir.eqVal(Eval.cellVal(rt0, "s"), VStr("hi")), "s starts at fixture value");
    var rt1 = okStep(Eval.edit(rt0, "in", "hello"), "edit");
    assert(Ir.eqVal(Eval.cellVal(rt1, "s"), VStr("hello")), "edit wrote the cell");
    assert(Ir.eqVal(Eval.cellVal(rt0, "s"), VStr("hi")), "rt0 unchanged (immutability)");
    var rt2 = okStep(Eval.edit(rt1, "in", "world"), "overwrite");
    assert(Ir.eqVal(Eval.cellVal(rt2, "s"), VStr("world")), "edit overwrites");
  }

  // Edit refuses to write anything but an input. Kitchen `put` is a button.
  static function editRefusesNonInput() {
    var rt = Eval.init(Fix.kitchen());
    switch Eval.edit(rt, "put", "x") {
      case SRefusal(r): assert(r.msg.indexOf("button") > 0,
        'refusal names "button", got "${r.msg}"');
      case _: assert(false, "editing a button was not refused");
    }
  }

  // The checkout seam: a checkout button steps to SCheckout naming its list,
  // it does not mutate. The served page reads this and POSTs the cart.
  static function checkoutSteps() {
    var rt = Eval.init(Fix.counter());
    // counter has no checkout; use a doc that does. A minimal stack with a
    // checkout node is built inline. App is @:structInit, so annotate.
    var app: App = {
      v: 0,
      cells: [{id: "cart", ty: TList(TInt), init: VList(TInt, [])}],
      edges: [],
      root: {
        id: "col",
        k: NStack(DV, Within, [
          {id: "buy", pos: "a0", k: NCheckout("Buy", "cart")}
        ])
      }
    };
    var rt2 = Eval.init(app);
    switch Eval.press(rt2, "buy") {
      case SCheckout(list): assert(list == "cart", "checkout names its cart cell");
      case _: assert(false, "checkout button did not step to checkout");
    }
  }

  public static function main() {
    pressIncrements();
    pressIsPure();
    pressRefusesNonButton();
    editWrites();
    editRefusesNonInput();
    checkoutSteps();
    Sys.println('TestRuntime: $passed passed, $failed failed');
    if (failed > 0) Sys.exit(1);
  }
}
