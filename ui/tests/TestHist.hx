package ui.tests;

import kernel.canonical.*;
import kernel.eval.Eval;
import kernel.ir.Ir;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import ui.Hist;

// The workbench's write path. Every claim here is about the seam between the
// running document and the ledger: a step is one reversible Op, undo is that
// Op's inverse, redo is a walk back down the branch, and the incremental state
// the head carries is byte-identical to folding the same head from genesis.
class TestHist {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    roundTrip();
    oneStepOneOp();
    undoRedo();
    foldAgrees();
    sibling();
    quiet();
    illTyped();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function run(): Rt {
    return Eval.init(Golden.doc());
  }

  static function press(rt: Rt): Rt {
    return switch Eval.press(rt, "inc") {
      case SOk(next): next;
      case SRefusal(r): throw 'press refused: ${r.render()}';
      case SCheckout(_): rt;
    }
  }

  static function count(rt: Rt): Int {
    return switch Eval.cellVal(rt, "count") { case VInt(i): i; case _: -1; }
  }

  static function bytes(v: JsonValue): String {
    return Canonical.serialize(v);
  }

  // The runtime goes to the ledger and back without losing a value.
  static function roundTrip() {
    var rt = press(press(run()));
    var s = Doc.snap(rt);
    var back = switch Doc.restore(Eval.init(Golden.doc()), s) {
      case SOk(next): next;
      case SRefusal(r): throw 'restore refused: ${r.render()}';
      case SCheckout(_): rt;
    };
    assert(count(back) == 2, "a restored runtime reads the value the ledger held");
    assert(bytes(Doc.snap(back)) == bytes(s), "snap(restore(s)) is s, byte for byte");
  }

  static function oneStepOneOp() {
    var rt = run();
    var h = Doc.start(rt);
    assert(!Doc.undoable(h) && !Doc.redoable(h), "a document with no step has no history");

    var next = press(rt);
    h = Doc.step(h, next, "press");
    assert(h.versions.length == 1, "one step writes one version");
    assert(h.ops.length == 1, "one step writes one op");
    assert(h.ops[0].fwd.length == 1, "only the cell that moved carries a patch");
    assert(h.ops[0].id == Ops.opHash(h.ops[0]), "the op names itself by its own hash");
    assert(Doc.undoable(h), "a recorded step can be undone");
  }

  static function undoRedo() {
    var rt = run();
    var h = Doc.start(rt);
    var a = press(rt);        h = Doc.step(h, a, "press");
    var b = press(a);         h = Doc.step(h, b, "press");
    assert(count(b) == 2, "two presses read 2");

    var back = Doc.undo(h);
    assert(read(rt, back) == 1, "undo restores the state before the last step");
    back = Doc.undo(back);
    assert(read(rt, back) == 0, "undo twice reaches genesis");
    assert(!Doc.undoable(back), "genesis has nothing left to undo");
    assert(Doc.redoable(back), "an undone branch can be walked back down");

    var fwd = Doc.redo(back);
    assert(read(rt, fwd) == 1, "redo replays the op it undid");
    fwd = Doc.redo(fwd);
    assert(read(rt, fwd) == 2, "redo twice reaches the branch tip");
    assert(!Doc.redoable(fwd), "at the tip there is nothing to redo");
    assert(fwd.head == h.head, "the walk ends at the head it started from");
    assert(bytes(fwd.cur) == bytes(h.cur), "undo then redo is the identity");
  }

  // The incremental state and the fold from genesis are the same state — the
  // proof that carrying `cur` is an optimisation and not a second truth.
  static function foldAgrees() {
    var rt = run();
    var h = Doc.start(rt);
    for (_ in 0...5) {
      rt = press(rt);
      h = Doc.step(h, rt, "press");
      var folded = Ledger.state(h.genesis, h.versions, h.ops, h.head);
      assert(bytes(folded.state) == bytes(h.cur), "the fold agrees with the head at every step");
    }
    var u = Doc.undo(Doc.undo(h));
    var folded = Ledger.state(u.genesis, u.versions, u.ops, u.head);
    assert(bytes(folded.state) == bytes(u.cur), "the fold agrees with an undone head");
  }

  // A step taken after an undo forks the DAG: the old branch survives in the
  // ledger, and it is no longer reachable by redo.
  static function sibling() {
    var rt = run();
    var h = Doc.start(rt);
    var a = press(rt);  h = Doc.step(h, a, "press");
    var b = press(a);   h = Doc.step(h, b, "press");
    var kept = h.versions[1].v;

    var u = Doc.undo(h);
    var side = switch Eval.pulse(rt, [{cell: "count", val: VInt(9)}]) {
      case SOk(next): next;
      case SRefusal(r): throw r.render();
      case SCheckout(_): rt;
    };
    var f = Doc.step(u, side, "set");
    assert(f.versions.length == 3, "the forked step is a third version, not a rewrite");
    assert(version(f, kept) != null, "the branch that was undone is still in the ledger");
    assert(f.versions[2].parents[0] == u.head, "the fork parents on the undone head");
    assert(!Doc.redoable(f), "after a fork the old branch cannot be redone");
    assert(read(rt, f) == 9, "the fork reads its own value");
  }

  // Nothing moved, so nothing is written: history records steps, not presses.
  static function quiet() {
    var rt = run();
    var h = Doc.start(rt);
    var same = switch Eval.pulse(rt, [{cell: "count", val: VInt(0)}]) {
      case SOk(next): next;
      case SRefusal(r): throw r.render();
      case SCheckout(_): rt;
    };
    h = Doc.step(h, same, "set");
    assert(h.versions.length == 0, "a step that changes no value writes no version");
  }

  // A ledger that disagrees with the document refuses; it never draws.
  static function illTyped() {
    var rt = run();
    var m = new Map<String, JsonValue>();
    m.set("count", JsonValue.stringV("seven"));
    var root = new Map<String, JsonValue>();
    root.set("cells", new JsonObject(m));
    var out = switch Doc.restore(rt, new JsonObject(root)) {
      case SOk(_): false;
      case SRefusal(_): true;
      case SCheckout(_): false;
    };
    assert(out, "a value the cell's type cannot take is refused, not coerced");
    assert(Doc.ofJ(TInt, JsonValue.stringV("7")) == null, "text is not a number");
    assert(Doc.ofJ(TList(TInt), JsonValue.arrayV([JsonValue.stringV("x")])) == null,
      "one bad item refuses the whole list");
  }

  // Read a history's state back through the runtime, so the assertion is what
  // the workbench would draw and not what the JSON happens to hold.
  static function read(base: Rt, h: Hist): Int {
    return switch Doc.restore(base, h.cur) {
      case SOk(next): count(next);
      case SRefusal(r): throw 'restore refused: ${r.render()}';
      case SCheckout(_): count(base);
    };
  }

  static function version(h: Hist, id: String): Null<Version> {
    for (v in h.versions) if (v.v == id) return v;
    return null;
  }
}
