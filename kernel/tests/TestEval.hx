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
        {src: SCell("s"), fn: FIdStr, dst: "t1", slot: SText},
        {src: SCell("s"), fn: FUpper, dst: "t2", slot: SText}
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
      case SCheckout(_): { assert(false, '$what: stepped to checkout'); Eval.init(diamond()); }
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
    repeater();
    clocks();
    oneMeaning();
    derivedInit();
    derivedUnchanged();
    derivedWriteRefusal();
    predicateDependency();
    tipCalculator();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // The tip calculator, driven. Fix.tip() composes what the golem change
  // recorded as unreachable: a str cell read to int, multiplied by a second
  // cell, divided by a literal, then shown and concatenated. One write to bill
  // moves both derived cells and both slots, so the document computes rather
  // than merely parsing.
  static function tipCalculator() {
    var rt = Eval.init(Fix.tip());
    assert(Ir.eqVal(Eval.cellVal(rt, "tip"), VInt(0)),
      'tip at t0 is 0, got ${Eval.cellVal(rt, "tip")}');
    assert(Eval.slotVal(rt, "tip-label", SText) == "0 (15%)",
      'label at t0, got ${Eval.slotVal(rt, "tip-label", SText)}');

    var rt2 = ok(Eval.pulse(rt, [{cell: "bill", val: VStr("100")}]), "type 100 into bill");
    assert(Ir.eqVal(Eval.cellVal(rt2, "tip"), VInt(15)),
      '100 at 15% tips 15, got ${Eval.cellVal(rt2, "tip")}');
    assert(Eval.slotVal(rt2, "tip-val", SText) == "15",
      'the value slot reads 15, got ${Eval.slotVal(rt2, "tip-val", SText)}');
    assert(Eval.slotVal(rt2, "tip-label", SText) == "15 (15%)",
      'the label slot reads the composed str, got ${Eval.slotVal(rt2, "tip-label", SText)}');

    // The second source is live too: rate is a cell, not a constant folded in.
    var rt3 = ok(Eval.pulse(rt2, [{cell: "rate", val: VInt(20)}]), "raise rate to 20");
    assert(Ir.eqVal(Eval.cellVal(rt3, "tip"), VInt(20)),
      'the same bill at 20% tips 20, got ${Eval.cellVal(rt3, "tip")}');

    // Truncation is the int semantics, not a rounding accident.
    var rt4 = ok(Eval.pulse(rt3, [{cell: "bill", val: VStr("7")}]), "bill of 7");
    assert(Ir.eqVal(Eval.cellVal(rt4, "tip"), VInt(1)),
      '7 at 20% truncates to 1, got ${Eval.cellVal(rt4, "tip")}');
  }

  static function intOf(v: Null<Val>): Int {
    return switch v { case VInt(n): n; case _: -1; }
  }

  // One λ, one meaning: the evaluator's lam is Ir.apply projected to str, over
  // every wire λ and every value gate 2 would let reach it. A λ yielding
  // anything but a str cannot land in a slot, and says so rather than defaulting.
  static function oneMeaning() {
    var vals: Array<Val> = [
      VStr(""), VStr("a"), VStr("AB"), VStr("007"), VStr("-12"), VStr("x1"),
      VInt(0), VInt(-3), VInt(2147483647), VBool(true), VBool(false)
    ];
    var pairs = 0;
    for (f in Ir.fns) for (v in vals) {
      switch Ir.check(f, Ir.tyOf(v)) {
        case CRefusal(_): continue;
        case COk(_):
      }
      pairs++;
      switch Ir.apply(f, v) {
        case VStr(s): assert(Eval.lam(f, v) == s, 'lam == apply: ${Ir.fnName(f)} on ${Ir.tyName(Ir.tyOf(v))}');
        case _: {
          var threw = try { Eval.lam(f, v); false; } catch (e: Dynamic) true;
          assert(threw, 'a λ yielding no str cannot reach a slot: ${Ir.fnName(f)}');
        }
      }
    }
    // 6 strs x 3 str-taking λs (id-str, upper, read-int), 3 ints x show-int,
    // 2 bools x show-bool. count takes a list, which no value here is.
    assert(pairs == 23, 'every typed λ/value pair is projected, got $pairs');
  }

  // Time is the caller's delta and nothing else: the same recorded sequence
  // replayed from a fresh runtime gives the same bytes, the clock holds the
  // sum, the node reading it shows that sum, and the unrelated int is
  // untouched by the passage of time.
  static function clocks() {
    assert(Fix.replay() == Fix.replay(), "a replayed delta sequence gives the same state");

    var rt = Eval.init(Fix.clock());
    var before = intOf(Eval.cellVal(rt, "count"));
    var sum = 0;
    for (dt in Fix.deltas) { rt = Fix.tick(rt, dt); sum += dt; }
    assert(intOf(Eval.cellVal(rt, "t")) == sum, 'the clock holds $sum, found ${intOf(Eval.cellVal(rt, "t"))}');
    assert(intOf(Eval.cellVal(rt, "count")) == before, "only the clock moves");
    assert(Eval.slotVal(rt, "ms", SText) == '$sum', "the node sourced from the clock shows its value");
  }

  // init runs the genesis pulse: no slot is stale at t0.
  static function genesis() {
    var a = Fix.counter();
    switch a.root.k {
      case NStack(d, g, kids): a.root.k = NStack(d, g, [{id: "cnt", pos: "a0", k: NText("stale")}, kids[1]]);
      case NEach(_, _):
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): assert(false, "counter root is a stack");
      case NGrid(_, _, _) | NScreen(_, _): assert(false, "counter root is a stack");
    }
    Eval.evals = 0;
    var rt = Eval.init(a);
    assert(Eval.evals == 1, 'genesis evaluates every edge once, got ${Eval.evals}');
    assert(Eval.slotVal(rt, "cnt", SText) == "0", 'genesis resolved the slot, got ${Eval.slotVal(rt, "cnt", SText)}');
    assert(Ir.eqVal(Eval.cellVal(rt, "count"), VInt(0)), "cell holds its init");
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
    assert(Ir.eqVal(Eval.cellVal(rt4, "o"), VInt(9)), "the unrelated cell still updated");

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
    assert(Ir.eqVal(Eval.cellVal(rt1, "s"), VStr("hi")), "rt1 keeps its cell");
    assert(Ir.eqVal(Eval.cellVal(rt2, "s"), VStr("new")), "rt2 shows the new cell");

    var rt3 = ok(Eval.pulse(rt1, [{cell: "s", val: VStr("other")}]), "branch write");
    assert(Eval.slotVal(rt2, "t1", SText) == "new", "branching does not disturb the sibling snapshot");
    assert(Eval.slotVal(rt3, "t1", SText) == "other", "the branch has its own value");
    assert(Eval.slotVal(rt1, "t1", SText) == "hi", "the parent is untouched by either branch");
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
    assert(Ir.eqVal(Eval.cellVal(rt, "o"), VInt(1)), "a refused pulse writes no cell");
  }

  // Writes across several cells land before any edge runs: no stale mix.
  static function multiCell() {
    var a: App = {
      v: 0,
      cells: [{id: "x", ty: TStr, init: VStr("1")}, {id: "y", ty: TInt, init: VInt(2)}],
      edges: [
        {src: SCell("x"), fn: FIdStr, dst: "t1", slot: SText},
        {src: SCell("y"), fn: FShowInt, dst: "t2", slot: SText}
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
    var view = Eval.renderView(rt);
    assert(view.indexOf('"id":"row__a"') > 0 && view.indexOf('"id":"row__b"') > 0 && view.indexOf('"id":"row__c"') > 0,
      "rendered child ids are scoped by key");
    assert(view.indexOf('"content":"one"') > 0 && view.indexOf('"content":"two"') > 0 && view.indexOf('"content":"three"') > 0,
      "field source feeds each item into its own child");

    var reordered = Eval.renderView(Eval.init(repeated([item("c", "three"), item("a", "one"), item("b", "two")])));
    assert(reordered.indexOf('"id":"row__c"') < reordered.indexOf('"id":"row__a"')
      && reordered.indexOf('"id":"row__a"') < reordered.indexOf('"id":"row__b"'),
      "reorder changes order, not scoped identity");

    var empty = Eval.renderView(Eval.init(repeated([])));
    assert(empty.indexOf('"kids":[]') > 0 && empty.indexOf("row__") < 0,
      "empty repeater renders zero children");
  }

  // A derived diamond: d = a + b, where a and b are authored int cells.
  static function derivedDiamond(): App {
    return {
      v: 0,
      cells: [
        {id: "a", ty: TInt, init: VInt(2)},
        {id: "b", ty: TInt, init: VInt(3)},
        {id: "d", ty: TInt, from: XBin(BAdd, XCell("a"), XCell("b"))}
      ],
      edges: [{src: SCell("d"), fn: FShowInt, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
  }

  // t0 consistency: derived cells are computed before the genesis pulse, so no
  // slot ever reads a zero placeholder.
  static function derivedInit() {
    Eval.evals = 0;
    var rt = Eval.init(derivedDiamond());
    // The derived cell should be computed at init, before the edge fires.
    assert(Ir.eqVal(Eval.cellVal(rt, "d"), VInt(5)),
      'derived cell at t0: want 5, got ${Eval.cellVal(rt, "d")}');
    assert(Eval.slotVal(rt, "t", SText) == "5",
      'slot reads 5 at t0, got ${Eval.slotVal(rt, "t", SText)}');
    assert(Eval.evals == 1, 'genesis evaluates one edge, got ${Eval.evals}');

    // A write to a source re-evaluates the derived cell and fires dependent edges
    Eval.evals = 0;
    var rt2 = ok(Eval.pulse(rt, [{cell: "a", val: VInt(10)}]), "write to a");
    assert(Ir.eqVal(Eval.cellVal(rt2, "d"), VInt(13)),
      'derived cell after write: want 13, got ${Eval.cellVal(rt2, "d")}');
    assert(Eval.slotVal(rt2, "t", SText) == "13",
      'slot reads 13, got ${Eval.slotVal(rt2, "t", SText)}');
    assert(Eval.evals == 1, 'one edge fires through derived cell, got ${Eval.evals}');
  }

  // A write to a cell a derived cell depends on, where the derived value does
  // not change, fires no edge.
  static function derivedUnchanged() {
    var a: App = {
      v: 0,
      cells: [
        {id: "x", ty: TInt, init: VInt(5)},
        {id: "d", ty: TInt, from: XBin(BMul, XCell("x"), XLit(VInt(0)))}
      ],
      edges: [{src: SCell("d"), fn: FShowInt, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
    Eval.evals = 0;
    var rt = Eval.init(a);
    assert(Eval.evals == 1, 'genesis fires one edge, got ${Eval.evals}');
    Eval.evals = 0;
    var rt2 = ok(Eval.pulse(rt, [{cell: "x", val: VInt(100)}]), "x*0 is still 0");
    assert(Ir.eqVal(Eval.cellVal(rt2, "d"), VInt(0)), 'derived cell unchanged: 0');
    assert(Eval.evals == 0, 'unchanged derived value fires nothing, got ${Eval.evals}');
  }

  // A write to a derived cell is refused by pulse.
  static function derivedWriteRefusal() {
    var a: App = {
      v: 0,
      cells: [
        {id: "x", ty: TInt, init: VInt(5)},
        {id: "d", ty: TInt, from: XCell("x")}
      ],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    var rt = Eval.init(a);
    refuses(Eval.pulse(rt, [{cell: "d", val: VInt(99)}]),
      'writes[0].cell: cell "d" is derived, only its sources may be written',
      "pulse refuses a write to a derived cell");
  }

  static function row(key: String, tag: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(key));
    m.set("tag", VStr(tag));
    return VRec(m);
  }

  static final ELEM = TRec([{name: "key", ty: TStr}, {name: "tag", ty: TStr}]);

  // A filtered view whose predicate is a derived cell: the view reads the list
  // through its source and the predicate through the λ's payload, so both are
  // its dependencies. Chain: sel -> p, (list, p) -> view -> n -> shown -> slot.
  static function filtered(items: Array<Val>): App {
    return {
      v: 0,
      cells: [
        {id: "list", ty: TList(ELEM), init: VList(ELEM, items)},
        {id: "sel", ty: TStr, init: VStr("a")},
        {id: "p", ty: TStr, from: XCell("sel")},
        {id: "view", ty: TList(ELEM),
          from: XFn(FFilter({field: "tag", to: XCell("p")}), XCell("list"))},
        {id: "n", ty: TInt, from: XFn(FCount, XCell("view"))},
        {id: "shown", ty: TStr, from: XFn(FShowInt, XCell("n"))}
      ],
      edges: [{src: SCell("shown"), fn: FIdStr, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
  }

  // 7.4 — the predicate cell joins the dependency set and the topological order
  // consumes the full set. A pulse writing the list and the predicate's source
  // together renders once, from post-write values; a pulse writing only the
  // predicate's source still renders, because the view depends on it.
  static function predicateDependency() {
    var three = [row("x", "a"), row("y", "b"), row("z", "a")];
    Eval.evals = 0;
    var rt = Eval.init(filtered(three));
    assert(Eval.slotVal(rt, "t", SText) == "2",
      'genesis filters on the derived predicate: want 2, got ${Eval.slotVal(rt, "t", SText)}');
    assert(Eval.evals == 1, 'genesis evaluates one edge, got ${Eval.evals}');

    // One action, both cells: the frame is rendered once and from post-write
    // values — never once from the stale predicate and again from the new one.
    Eval.evals = 0;
    var both = ok(Eval.pulse(rt, [
      {cell: "list", val: VList(ELEM, three.concat([row("w", "b"), row("v", "b")]))},
      {cell: "sel", val: VStr("b")}
    ]), "write list and predicate together");
    assert(Eval.evals == 1, 'one action renders the view once, got ${Eval.evals}');
    assert(Eval.slotVal(both, "t", SText) == "3",
      'the view reads post-write list and predicate: want 3, got ${Eval.slotVal(both, "t", SText)}');

    // The predicate alone: the list did not move, so only membership in the
    // dependency set can carry this write to the view.
    Eval.evals = 0;
    var only = ok(Eval.pulse(rt, [{cell: "sel", val: VStr("b")}]), "write the predicate alone");
    assert(Eval.slotVal(only, "t", SText) == "1",
      'the predicate alone re-filters: want 1, got ${Eval.slotVal(only, "t", SText)}');
    assert(Eval.evals == 1, 'the predicate write renders once, got ${Eval.evals}');
  }
}
