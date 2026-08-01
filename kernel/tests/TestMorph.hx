package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.eval.Eval;
import kernel.eval.Morph;

class TestMorph {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    mountIsClean();
    keptSurvives();
    addedOpensAtInit();
    droppedIsGone();
    retypedResets();
    fieldOrderSurvives();
    fateIsAPartition();
    refusedChangesNothing();
    corpusGolden();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // --- helpers -------------------------------------------------------------

  static function rtOf(a: App): Rt { return Morph.mount(a); }

  static function ok(s: Stepped, where: String): Rt {
    return switch s {
      case SOk(rt): rt;
      case SRefusal(r): throw '$where: ${r.render()}';
    };
  }

  static function intAt(rt: Rt, id: CellId): Null<Int> {
    return switch Eval.cellVal(rt, id) {
      case VInt(n): n;
      case _: null;
    };
  }

  static function strAt(rt: Rt, id: CellId): Null<String> {
    return switch Eval.cellVal(rt, id) {
      case VStr(s): s;
      case _: null;
    };
  }

  // The counter with its two children in the other order: the same cells, a
  // different tree, which is exactly the structural edit a morph must survive.
  static function moved(): App {
    var a = Fix.counter();
    a.root = {
      id: "col",
      k: NStack(DV, Within, [
        {id: "inc", pos: "a0", k: NButton("+1", AIncr("count"))},
        {id: "cnt", pos: "aG", k: NText("0")}
      ])
    };
    return a;
  }

  // --- scenarios -----------------------------------------------------------

  // "First generation is a clean mount": no prior state is consulted.
  static function mountIsClean() {
    var rt = rtOf(Fix.counter());
    assert(intAt(rt, "count") == 0, 'a mounted cell holds its init, got ${intAt(rt, "count")}');
  }

  // "Overlapping state survives": a counter standing at three stays at three
  // across a move of the tree that displays it.
  static function keptSurvives() {
    var live = ok(Eval.pulse(rtOf(Fix.counter()), [{cell: "count", val: VInt(3)}]), "pulse");
    assert(intAt(live, "count") == 3, "the fixture stands at three before the morph");

    var next = ok(Morph.remount(live, moved()), "remount");
    assert(intAt(next, "count") == 3, 'the counter survives the move, got ${intAt(next, "count")}');
    // The document really did change: survival is not a no-op masquerading as one.
    assert(Ser.serializeApp(next.app) != Ser.serializeApp(live.app),
      "the morph installed the new document");
  }

  // "A new cell starts at init."
  static function addedOpensAtInit() {
    var live = ok(Eval.pulse(rtOf(Fix.counter()), [{cell: "count", val: VInt(3)}]), "pulse");
    var doc = Fix.counter();
    doc.cells.push({id: "notes", ty: TStr, init: VStr("")});

    var next = ok(Morph.remount(live, doc), "remount");
    assert(strAt(next, "notes") == "", 'an added cell opens at init, got ${strAt(next, "notes")}');
    assert(intAt(next, "count") == 3, "adding a cell does not disturb its neighbours");
  }

  // "A dropped cell is gone": no value for it remains in state.
  static function droppedIsGone() {
    var doc = Fix.counter();
    doc.cells.push({id: "draft", ty: TStr, init: VStr("")});
    var live = ok(Eval.pulse(rtOf(doc), [{cell: "draft", val: VStr("half a thought")}]), "pulse");
    assert(strAt(live, "draft") == "half a thought", "the fixture holds a draft before the morph");

    // Fix.counter() does not declare `draft`.
    var next = ok(Morph.remount(live, Fix.counter()), "remount");
    assert(Eval.cellVal(next, "draft") == null, "a dropped cell leaves no value behind");
    assert(!next.cellTy.exists("draft"), "a dropped cell leaves no type behind");
  }

  // "A retyped cell resets rather than coerces": count is 7 as TInt and "" —
  // never "7" — as TStr.
  static function retypedResets() {
    var live = ok(Eval.pulse(rtOf(Fix.counter()), [{cell: "count", val: VInt(7)}]), "pulse");
    var doc = Fix.counter();
    doc.cells = [{id: "count", ty: TStr, init: VStr("")}];
    doc.edges = [];

    var next = ok(Morph.remount(live, doc), "remount");
    assert(strAt(next, "count") == "", 'a retyped cell opens at init, got ${strAt(next, "count")}');
    assert(strAt(next, "count") != "7", "a retyped cell is never coerced");
  }

  // "Structural type identity, not reference identity": the same record type
  // declared in another field order is the same type, so its value survives.
  static function fieldOrderSurvives() {
    var one: Ty = TRec([{name: "key", ty: TStr}, {name: "txt", ty: TStr}]);
    var other: Ty = TRec([{name: "txt", ty: TStr}, {name: "key", ty: TStr}]);
    var m = new Map<String, Val>();
    m.set("key", VStr("a"));
    m.set("txt", VStr("buy milk"));

    var was: App = {v: 0, cells: [{id: "row", ty: one, init: VRec(new Map())}],
      edges: [], root: {id: "col", k: NStack(DV, Within, [])}};
    var live = ok(Eval.pulse(rtOf(was), [{cell: "row", val: VRec(m)}]), "pulse");

    var doc: App = {v: 0, cells: [{id: "row", ty: other, init: VRec(new Map())}],
      edges: [], root: {id: "col", k: NStack(DV, Within, [])}};
    var fate = Morph.survive(was, doc);
    assert(fate.kept.length == 1, 'field order is not meaning: kept ${fate.kept.length}');

    var next = ok(Morph.remount(live, doc), "remount");
    var got = switch Eval.cellVal(next, "row") {
      case VRec(f): f.get("txt");
      case _: null;
    };
    assert(Ir.eqVal(got, VStr("buy milk")), "the record survives a field reorder");
  }

  // "Survival record is complete": four ids under four outcomes, and their
  // union is the union of both documents' cell ids.
  static function fateIsAPartition() {
    var was: App = {v: 0, cells: [
      {id: "items", ty: TStr, init: VStr("")},
      {id: "draft", ty: TStr, init: VStr("")},
      {id: "count", ty: TInt, init: VInt(0)}
    ], edges: [], root: {id: "col", k: NStack(DV, Within, [])}};
    var doc: App = {v: 0, cells: [
      {id: "items", ty: TStr, init: VStr("")},
      {id: "notes", ty: TStr, init: VStr("")},
      {id: "count", ty: TStr, init: VStr("")}
    ], edges: [], root: {id: "col", k: NStack(DV, Within, [])}};

    var f = Morph.survive(was, doc);
    assert(f.kept.join(",") == "items", 'kept is items, got ${f.kept.join(",")}');
    assert(f.added.join(",") == "notes", 'added is notes, got ${f.added.join(",")}');
    assert(f.gone.join(",") == "draft", 'gone is draft, got ${f.gone.join(",")}');
    assert(f.retyped.join(",") == "count", 'retyped is count, got ${f.retyped.join(",")}');

    var union = new Map<String, Bool>();
    for (id in f.kept) union.set(id, true);
    for (id in f.added) union.set(id, true);
    for (id in f.gone) union.set(id, true);
    for (id in f.retyped) union.set(id, true);
    var both = new Map<String, Bool>();
    for (c in was.cells) both.set(c.id, true);
    for (c in doc.cells) both.set(c.id, true);
    var n = 0;
    for (k in both.keys()) { assert(union.exists(k), 'the record names $k'); n++; }
    var m = 0;
    for (_ in union.keys()) m++;
    assert(m == n, 'the record names nothing outside the two documents ($m vs $n)');
    // Four lists, no id in two of them.
    assert(f.kept.length + f.added.length + f.gone.length + f.retyped.length == n,
      "the four lists partition the union");
  }

  // "Invalid candidate changes nothing": the candidate faces gate 1 and gate 2
  // before any state is carried.
  static function refusedChangesNothing() {
    var live = ok(Eval.pulse(rtOf(Fix.counter()), [{cell: "count", val: VInt(5)}]), "pulse");
    var before = Ser.serializeApp(live.app);

    // An edge that targets a node the document does not declare: shape is fine,
    // the graph is not.
    var bad = Fix.counter();
    bad.edges = [{src: SCell("count"), fn: FShowInt, dst: "nope", slot: SText}];

    switch Morph.morph(live, Ser.serializeApp(bad)) {
      case SOk(_): assert(false, "a candidate that fails a gate was admitted");
      case SRefusal(r):
        assert(r.gate == G2Graph, 'the refusal names gate 2, got ${r.gate}');
        assert(r.path != "" && r.path != null, "the refusal is path-qualified");
    }
    assert(Ser.serializeApp(live.app) == before, "the running document is byte-identical");
    assert(intAt(live, "count") == 5, "every cell holds the value it held");
  }

  // Every corpus app morphed into every other, against a frozen golden. This is
  // the survival policy measured over real documents rather than fixtures.
  static function corpusGolden() {
    // One home for the corpus list, and it is the directory (tests.Parity).
    // A hand-written copy here read ten names while the directory held twelve,
    // and the missing-file guard beside it made that drift silent: a document
    // nobody morphs is a document this gate proves nothing about.
    var apps: Array<{name: String, app: App}> = [];
    for (n in Parity.corpus()) {
      var path = '${Parity.DIR}/$n.json';
      switch Parse.parseApp(sys.io.File.getContent(path)) {
        case PApp(a): apps.push({name: n, app: a});
        case PRefusal(r): assert(false, 'corpus $n is morphable: ${r.render()}');
      }
    }
    assert(apps.length == Parity.corpus().length,
      'every corpus document is morphed, got ${apps.length} of ${Parity.corpus().length}');

    var lines = [];
    for (from in apps) for (to in apps) {
      if (from.name == to.name) continue;
      var f = Morph.survive(from.app, to.app);
      lines.push('${from.name}->${to.name} kept=${f.kept.length} added=${f.added.length} '
        + 'gone=${f.gone.length} retyped=${f.retyped.length}');
    }
    var got = lines.join("\n") + "\n";

    var golden = "kernel/tests/golden/morph.txt";
    if (!sys.FileSystem.exists(golden)) {
      sys.io.File.saveContent(golden, got);
      assert(false, 'golden written to $golden — re-run to prove it holds');
      return;
    }
    var want = sys.io.File.getContent(golden);
    assert(got == want, "the corpus survival records match the golden");
  }
}
