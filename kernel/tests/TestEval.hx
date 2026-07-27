package tests;

import kernel.ir.Ir;
import kernel.eval.Eval;

class TestEval {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  // One source, two sinks — the representable diamond: a node owns exactly one
  // slot, so the shared vertex is the cell, not the sink node.
  static function diamond(): App {
    return {
      v: 0,
      cells: [{id: "s", ty: TStr, init: VStr("hi")}, {id: "o", ty: TInt, init: VInt(1)}],
      edges: [
        {src: "s", fn: FIdStr, dst: "t1", slot: SText},
        {src: "s", fn: FUpper, dst: "t2", slot: SText}
      ],
      root: {id: "col", k: NStack(DV, Micro, [
        {id: "t1", pos: "a0", k: NText("")},
        {id: "t2", pos: "aG", k: NText("")},
        {id: "t3", pos: "az", k: NText("static")}
      ])}
    };
  }

  static function ok(s: Stepped, what: String): Rt {
    return switch s {
      case SOk(rt): rt;
      case SRefusal(r): { assert(false, '$what: refused with ${r.render()}'); Eval.init(diamond()); }
    }
  }

  static function main() {
    genesis();
    unwritten();
    glitchFreedom();
    snapshots();
    badWrites();
    multiCell();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // init runs the genesis pulse: no slot is stale at t0.
  static function genesis() {
    var a = Fix.counter();
    switch a.root.k {
      case NStack(d, g, kids): a.root.k = NStack(d, g, [{id: "cnt", pos: "a0", k: NText("stale")}, kids[1]]);
      case NText(_) | NButton(_, _) | NInput(_, _): assert(false, "counter root is a stack");
    }
    Eval.evals = 0;
    var rt = Eval.init(a);
    assert(Eval.evals == 1, 'genesis evaluates every edge once, got ${Eval.evals}');
    assert(Eval.slotVal(rt, "cnt", SText) == "0", 'genesis resolved the slot, got ${Eval.slotVal(rt, "cnt", SText)}');
    assert(Type.enumEq(Eval.cellVal(rt, "count"), VInt(0)), "cell holds its init");
    assert(Eval.cellVal(rt, "nope") == null, "unknown cell reads null");
  }

  static function unwritten() {
    var rt = Eval.init(Fix.kitchen());
    assert(Eval.slotVal(rt, "t4", SText) == "deep", "a slot with no writer keeps the node's own content");
    assert(Eval.slotVal(rt, "tog", SLabel) == "T", "an unwritten label keeps the button's own label");
    assert(Eval.slotVal(rt, "put", SLabel) == "HI", 'a written label shows the λ result, got ${Eval.slotVal(rt, "put", SLabel)}');
    assert(Eval.slotVal(rt, "t2", SText) == "7", "show-int resolved at genesis");
    assert(Eval.slotVal(rt, "t3", SText) == "true", "show-bool resolved at genesis");
    assert(Eval.slotVal(rt, "cnt", SText) == null, "a node that does not exist has no slot value");
    assert(Eval.slotVal(rt, "t4", SLabel) == null, "a text node owns no label slot");
    assert(Eval.slotVal(rt, "in", SText) == null, "an input owns no slot");
    assert(Eval.slotVal(rt, "col", SText) == null, "a stack owns no slot");
  }

  // Each affected edge fires exactly once per pulse, after every write lands.
  static function glitchFreedom() {
    var rt = Eval.init(diamond());
    Eval.evals = 0;
    var rt2 = ok(Eval.pulse(rt, [{cell: "s", val: VStr("ok")}]), "single write");
    assert(Eval.evals == 2, 'one write, two dependent edges, ${Eval.evals} evaluations');
    assert(Eval.slotVal(rt2, "t1", SText) == "ok", "first sink updated");
    assert(Eval.slotVal(rt2, "t2", SText) == "OK", "second sink updated");

    // two writes to the same cell in one pulse still evaluate each edge once
    Eval.evals = 0;
    var rt3 = ok(Eval.pulse(rt2, [{cell: "s", val: VStr("a")}, {cell: "s", val: VStr("b")}]), "repeat write");
    assert(Eval.evals == 2, 'repeated writes do not re-fire edges, got ${Eval.evals}');
    assert(Eval.slotVal(rt3, "t1", SText) == "b", "the last write wins");

    // a write to a cell nothing depends on evaluates nothing
    Eval.evals = 0;
    var rt4 = ok(Eval.pulse(rt3, [{cell: "o", val: VInt(9)}]), "unrelated write");
    assert(Eval.evals == 0, 'no dependents, no evaluation, got ${Eval.evals}');
    assert(Type.enumEq(Eval.cellVal(rt4, "o"), VInt(9)), "the unrelated cell still updated");

    Eval.evals = 0;
    ok(Eval.pulse(rt4, []), "empty pulse");
    assert(Eval.evals == 0, "an empty pulse evaluates nothing");
  }

  // pulse is pure: the old snapshot answers with its pre-pulse values.
  static function snapshots() {
    var rt1 = Eval.init(diamond());
    var rt2 = ok(Eval.pulse(rt1, [{cell: "s", val: VStr("new")}]), "write");
    assert(Eval.slotVal(rt1, "t1", SText) == "hi", 'rt1 keeps its slot, got ${Eval.slotVal(rt1, "t1", SText)}');
    assert(Eval.slotVal(rt2, "t1", SText) == "new", "rt2 shows the new slot");
    assert(Type.enumEq(Eval.cellVal(rt1, "s"), VStr("hi")), "rt1 keeps its cell");
    assert(Type.enumEq(Eval.cellVal(rt2, "s"), VStr("new")), "rt2 shows the new cell");

    var rt3 = ok(Eval.pulse(rt1, [{cell: "s", val: VStr("other")}]), "branch write");
    assert(Eval.slotVal(rt2, "t1", SText) == "new", "branching does not disturb the sibling snapshot");
    assert(Eval.slotVal(rt3, "t1", SText) == "other", "the branch has its own value");
    assert(Eval.slotVal(rt1, "t1", SText) == "hi", "the parent is untouched by either branch");
  }

  static function refuses(s: Stepped, render: String, what: String) {
    switch s {
      case SOk(_): assert(false, '$what: accepted, expected "$render"');
      case SRefusal(r):
        assert(r.gate == G2Graph && r.render() == render,
          '$what\n  got:  ${r.render()}\n  want: $render');
    }
  }

  static function badWrites() {
    var rt = Eval.init(diamond());
    refuses(Eval.pulse(rt, [{cell: "zz", val: VInt(1)}]),
      'writes[0].cell: no cell named "zz"', "write to an unknown cell");
    refuses(Eval.pulse(rt, [{cell: "s", val: VInt(1)}]),
      'writes[0].val: cell "s" is str, the write holds int', "type-mismatched write");
    refuses(Eval.pulse(rt, [{cell: "o", val: VInt(1)}, {cell: "s", val: VBool(true)}]),
      'writes[1].val: cell "s" is str, the write holds bool', "the refusal names the offending write");

    // a refused pulse changes nothing at all
    Eval.evals = 0;
    Eval.pulse(rt, [{cell: "o", val: VInt(5)}, {cell: "s", val: VInt(5)}]);
    assert(Eval.evals == 0, "a refused pulse evaluates no edge");
    assert(Type.enumEq(Eval.cellVal(rt, "o"), VInt(1)), "a refused pulse writes no cell");
  }

  // Writes across several cells land before any edge runs: no stale mix.
  static function multiCell() {
    var a: App = {
      v: 0,
      cells: [{id: "x", ty: TStr, init: VStr("1")}, {id: "y", ty: TInt, init: VInt(2)}],
      edges: [
        {src: "x", fn: FIdStr, dst: "t1", slot: SText},
        {src: "y", fn: FShowInt, dst: "t2", slot: SText}
      ],
      root: {id: "col", k: NStack(DH, Between, [{id: "t1", pos: "a0", k: NText("")}, {id: "t2", pos: "b0", k: NText("")}])}
    };
    var rt = Eval.init(a);
    Eval.evals = 0;
    var rt2 = ok(Eval.pulse(rt, [{cell: "x", val: VStr("9")}, {cell: "y", val: VInt(8)}]), "two writes");
    assert(Eval.evals == 2, 'two dependents fired, got ${Eval.evals}');
    assert(Eval.slotVal(rt2, "t1", SText) == "9" && Eval.slotVal(rt2, "t2", SText) == "8",
      "both slots reflect the same instant");
  }
}
