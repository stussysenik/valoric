package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;

class TestParse {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static var base = sys.io.File.getContent("kernel/tests/golden/counter.json");

  static function swap(from: String, to: String): String {
    var out = StringTools.replace(base, from, to);
    if (out == base) throw 'fixture drift: "$from" not found in the golden counter';
    return out;
  }

  // Every refusal is asserted as its exact rendered "path: msg" string.
  static function refuses(bytes: String, gate: Gate, render: String, what: String) {
    switch Parse.parseApp(bytes) {
      case PApp(_): assert(false, '$what: accepted, expected refusal "$render"');
      case PRefusal(r):
        assert(r.gate == gate && r.render() == render,
          '$what\n  got:  ${r.gate} ${r.render()}\n  want: $gate $render');
    }
  }

  static function accepts(bytes: String, what: String): App {
    return switch Parse.parseApp(bytes) {
      case PApp(a): a;
      case PRefusal(r): { assert(false, '$what: refused with ${r.render()}'); Fix.counter(); }
    }
  }

  static function kids(a: App): Array<ChildEntry> {
    return switch a.root.k {
      case NStack(_, _, ks): ks;
      case NEach(_, ks): ks;
      case NText(_) | NButton(_, _) | NInput(_, _): throw "fixture drift: root is not a stack";
      case NImg(_, _): throw "fixture drift: root is an image";
      case NGrid(_, _, ks): ks;
      case NScreen(_, ks): ks;
    }
  }

  static function main() {
    valid();
    unknownKeys();
    missingKeys();
    wrongTypes();
    floats();
    badIds();
    unknownEnums();
    malformed();
    documentOrder();
    declarations();
    maxDepth();
    references();
    edgeTypes();
    fieldSources();
    actionTypes();
    compositeTypes();
    keyIdentity();
    dupKeys();
    keyOrder();
    version();
    gateOrder();
    roundTrip();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function valid() {
    var a = accepts(base, "golden counter");
    assert(Ser.serializeApp(a) == base, "counter re-serializes to the golden bytes");
    var k = Ser.serializeApp(Fix.kitchen());
    assert(Ser.serializeApp(accepts(k, "kitchen")) == k, "kitchen round-trips");
  }

  static function unknownKeys() {
    refuses(swap('{"content":"0","id":"cnt"', '{"colour":"red","content":"0","id":"cnt"'),
      G1Shape, 'root.kids[0].colour: unknown key "colour"', "unknown key on a text node");
    refuses(swap('"id":"inc","k":"button"', '"colour":"red","id":"inc","k":"button"'),
      G1Shape, 'root.kids[1].colour: unknown key "colour"', "unknown key on the second kid");
    refuses(swap('{"cells":', '{"caption":"x","cells":'),
      G1Shape, 'caption: unknown key "caption"', "unknown key at the document root");
    refuses(swap('{"id":"count","init":0', '{"got":1,"id":"count","init":0'),
      G1Shape, 'cells[0].got: unknown key "got"', "unknown key on a cell");
    refuses(swap('{"a":"incr","cell":"count"}', '{"a":"incr","cell":"count","to":0}'),
      G1Shape, 'root.kids[1].act.to: unknown key "to"', "incr carries no payload");
  }

  static function missingKeys() {
    refuses(swap('"content":"0",', ''),
      G1Shape, 'root.kids[0]: missing key "content"', "text node without content");
    refuses(swap(',"v":0}', '}'),
      G1Shape, ': missing key "v"', "document without v");
    refuses(swap('"ty":"int"', '"tz":"int"'),
      G1Shape, 'cells[0]: missing key "ty"', "cell without ty");
    refuses(swap('"id":"cnt","k":"text"', '"id":"cnt"'),
      G1Shape, 'root.kids[0]: missing key "k"', "node without k");
    refuses(swap('{"a":"incr","cell":"count"}', '{"cell":"count"}'),
      G1Shape, 'root.kids[1].act: missing key "a"', "action without a");
  }

  static function wrongTypes() {
    refuses(swap('"v":0', '"v":"0"'),
      G1Shape, 'v: expected an integer, found a string', "v as string");
    refuses(swap('"content":"0"', '"content":0'),
      G1Shape, 'root.kids[0].content: expected a string, found an integer', "content as int");
    refuses(swap('"init":0', '"init":null'),
      G1Shape, 'cells[0].init: expected an integer, string, bool or object, found null', "init as null");
    refuses('{"cells":[],"edges":[],"root":{"dir":"v","gap":"micro","id":"col","k":"stack","kids":{}},"v":0}',
      G1Shape, 'root.kids: expected an array, found an object', "kids as object");
    refuses('{"cells":[[]],"edges":[],"root":{"content":"x","id":"t","k":"text"},"v":0}',
      G1Shape, 'cells[0]: expected an object, found an array', "cell as array");
    refuses('{"cells":[],"edges":"none","root":{"content":"x","id":"t","k":"text"},"v":0}',
      G1Shape, 'edges: expected an array, found a string', "edges as string");
    refuses('{"cells":[],"edges":[],"root":"none","v":0}',
      G1Shape, 'root: expected an object, found a string', "root as string");
  }

  static function floats() {
    refuses(swap('"init":0', '"init":1.5'),
      G1Shape, 'cells[0].init: float unrepresentable in ledger v0', "float init");
    refuses(swap('"v":0', '"v":0.0'),
      G1Shape, 'v: float unrepresentable in ledger v0', "float v");
    refuses(swap('"init":0', '"init":1e3'),
      G1Shape, 'cells[0].init: float unrepresentable in ledger v0', "exponent init");
  }

  static function badIds() {
    refuses(swap('"id":"count"', '"id":"Count"'),
      G1Shape, 'cells[0].id: id "Count" is not [a-z][a-z0-9-]{0,63}', "capital in a cell id");
    refuses(swap('"id":"cnt"', '"id":"1st"'),
      G1Shape, 'root.kids[0].id: id "1st" is not [a-z][a-z0-9-]{0,63}', "id starting with a digit");
    refuses(swap('"id":"col"', '"id":"my col"'),
      G1Shape, 'root.id: id "my col" is not [a-z][a-z0-9-]{0,63}', "space in an id");
    refuses(swap('"id":"col"', '"id":""'),
      G1Shape, 'root.id: id "" is not [a-z][a-z0-9-]{0,63}', "empty id");
    refuses(swap('"src":"count"', '"src":"count_1"'),
      G1Shape, 'edges[0].src: id "count_1" is not [a-z][a-z0-9-]{0,63}', "underscore in an id");
    var long = StringTools.rpad("a", "b", 65);
    refuses(swap('"id":"col"', '"id":"$long"'),
      G1Shape, 'root.id: id "$long" is not [a-z][a-z0-9-]{0,63}', "id over 64 chars");
    assert(Parse.parseApp(swap('"id":"col"', '"id":"${StringTools.rpad("a", "b", 64)}"')).match(PApp(_)),
      "64 chars is the boundary and is accepted");
  }

  static function unknownEnums() {
    refuses(swap('"ty":"int"', '"ty":"float"'),
      G1Shape, 'cells[0].ty: unknown ty "float"', "unknown ty");
    refuses(swap('"gap":"within-group"', '"gap":"8"'),
      G1Shape, 'root.gap: "8" is not a space rank; space ranks: micro, inline, within-group, group-pad, between-groups, between-sections, page',
      "a rank name off the closed set lists it");
    refuses(swap('"gap":"within-group"', '"gap":13'),
      G1Shape, 'root.gap: 13 is not a space rank; nearest: group-pad(12), between-groups(16)',
      "a numeric gap teaches the two nearest tokens");
    refuses(swap('"dir":"v"', '"dir":"vertical"'),
      G1Shape, 'root.dir: unknown dir "vertical"', "unknown dir");
    refuses(swap('"fn":"show-int"', '"fn":"eval"'),
      G1Shape, 'edges[0].fn: unknown fn "eval"', "unknown fn");
    refuses(swap('"slot":"text"', '"slot":"content"'),
      G1Shape, 'edges[0].slot: unknown slot "content"', "unknown slot");
    refuses(swap('"k":"text"', '"k":"table"'),
      G1Shape, 'root.kids[0].k: unknown kind "table"', "unknown node kind");
    refuses(swap('"a":"incr"', '"a":"reset"'),
      G1Shape, 'root.kids[1].act.a: unknown action "reset"', "unknown action");
  }

  static function malformed() {
    // the canonical reader's own path survives the translation
    refuses('{"cells":[', G1Shape, 'cells[0]: unexpected end of input', "truncated json");
    refuses("", G1Shape, '$: unexpected end of input', "empty input");
    refuses('{"cells":[],"edges":[],"root":{"content":"x","id":"t","k":"text"},"v":0}trailing',
      G1Shape, '$: unexpected trailing content', "trailing content");
    refuses("[]", G1Shape, '$: expected an object, found an array', "top-level array");
    refuses("42", G1Shape, '$: expected an object, found an integer', "top-level integer");
  }

  // ——— gate 2: meaning ———

  static function declarations() {
    var a = Fix.counter();
    a.cells.push({id: "count", ty: TStr, init: VStr("x")});
    refuses(Ser.serializeApp(a), G2Graph, 'cells[1].id: cell "count" is already declared',
      "duplicate cell id");

    var b = Fix.counter();
    b.cells[0] = {id: "count", ty: TInt, init: VStr("0")};
    refuses(Ser.serializeApp(b), G2Graph, 'cells[0].init: cell "count" is int, init holds str',
      "init does not match ty");

    var c = Fix.counter();
    kids(c)[1] = {id: "cnt", pos: "aG", k: NButton("+1", AIncr("count"))};
    refuses(Ser.serializeApp(c), G2Graph, 'root.kids[1].id: node "cnt" is already declared',
      "duplicate node id");

    // with no edge to resolve, the duplicate itself is the first fault
    var d = Fix.counter();
    d.root.id = "cnt";
    d.edges = [];
    refuses(Ser.serializeApp(d), G2Graph, 'root.kids[0].id: node "cnt" is already declared',
      "a kid may not reuse the root id");

    // and with an edge present, the earlier item in document order wins: the
    // edge resolves "cnt" to the first occurrence, which is the stack
    var e = Fix.counter();
    e.root.id = "cnt";
    refuses(Ser.serializeApp(e), G2Graph,
      'edges[0].slot: slot text belongs to a text node, node "cnt" has kind stack',
      "edges precede root inside gate 2");
  }

  static function references() {
    var a = Fix.counter();
    a.edges[0].src = SCell("missing");
    refuses(Ser.serializeApp(a), G2Graph, 'edges[0].src: no cell named "missing"',
      "dangling edge src");

    var b = Fix.counter();
    b.edges[0].dst = "nope";
    refuses(Ser.serializeApp(b), G2Graph, 'edges[0].dst: no node named "nope"',
      "dangling edge dst");

    var c = Fix.counter();
    kids(c)[1] = {id: "inc", pos: "aG", k: NButton("+1", AIncr("zz"))};
    refuses(Ser.serializeApp(c), G2Graph, 'root.kids[1].act.cell: no cell named "zz"',
      "dangling action cell");

    var d = Fix.kitchen();
    kids(d)[6] = {id: "in", pos: "b0", k: NInput("zz", "type")};
    refuses(Ser.serializeApp(d), G2Graph, 'root.kids[6].cell: no cell named "zz"',
      "dangling input cell");

    var e = Fix.kitchen();
    kids(e)[6] = {id: "in", pos: "b0", k: NInput("n", "type")};
    refuses(Ser.serializeApp(e), G2Graph,
      'root.kids[6].cell: input binds cell "n" which is int, inputs need str',
      "input bound to a non-str cell");
  }

  static function edgeTypes() {
    // the spec's exact rendering
    var a: App = {
      v: 0,
      cells: [{id: "name", ty: TStr, init: VStr("ada")}],
      edges: [{src: SCell("name"), fn: FShowInt, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(a), G2Graph,
      'edges[0].fn: show-int wants an int source, cell "name" holds str',
      "lambda applied to the wrong source type");

    // The output-vs-slot check stops being vacuous the moment a λ yields
    // something other than str: count yields an int and no slot holds one.
    var n: App = {
      v: 0,
      cells: [{id: "list", ty: TList(TStr), init: VList(TStr, [])}],
      edges: [{src: SCell("list"), fn: FCount, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(n), G2Graph,
      'edges[0].slot: count yields int, slot text wants str',
      "a λ whose output no slot can hold");

    var m: App = {
      v: 0,
      cells: [{id: "n", ty: TInt, init: VInt(0)}],
      edges: [{src: SCell("n"), fn: FCount, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(m), G2Graph,
      'edges[0].fn: count wants a list source, cell "n" holds int',
      "count applied to a scalar source");

    var b = Fix.counter();
    b.edges[0].slot = SLabel;
    refuses(Ser.serializeApp(b), G2Graph,
      'edges[0].slot: slot label belongs to a button node, node "cnt" has kind text',
      "slot not owned by the target kind");

    var c = Fix.counter();
    c.edges[0].dst = "col";
    refuses(Ser.serializeApp(c), G2Graph,
      'edges[0].slot: slot text belongs to a text node, node "col" has kind stack',
      "a stack owns no slot");

    var d = Fix.counter();
    d.edges.push({src: SCell("count"), fn: FShowInt, dst: "cnt", slot: SText});
    refuses(Ser.serializeApp(d), G2Graph,
      'edges[1]: slot text of node "cnt" already has a writer',
      "two writers for one slot, second edge named");
  }

  static function fieldSources() {
    var a: App = {
      v: 0,
      cells: [],
      edges: [{src: SField("title"), fn: FIdStr, dst: "t", slot: SText}],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(a), G2Graph,
      'edges[0].src: field source ".title" has no enclosing NEach',
      "field source outside a repeater");
  }

  static function actionTypes() {
    var a = Fix.kitchen();
    kids(a)[4] = {id: "tog", pos: "aGG", k: NButton("T", AToggle({root: "n", steps: []}))};
    refuses(Ser.serializeApp(a), G2Graph,
      'root.kids[3].act.cell: toggle needs a bool cell, "n" is int',
      "toggle on an int cell");

    var b = Fix.kitchen();
    kids(b)[5] = {id: "inc", pos: "aGz", k: NButton("+", AIncr("b"))};
    refuses(Ser.serializeApp(b), G2Graph,
      'root.kids[4].act.cell: incr needs an int cell, "b" is bool',
      "incr on a bool cell");

    var c = Fix.kitchen();
    kids(c)[3] = {id: "put", pos: "aG0", k: NButton("", ASet("s", VInt(1)))};
    refuses(Ser.serializeApp(c), G2Graph,
      'root.kids[2].act.to: cell "s" is str, to holds int',
      "set writes the wrong type");
  }

  static function version() {
    var a = Fix.counter();
    a.v = 1;
    refuses(Ser.serializeApp(a), G2Graph, 'v: schema version must be 0, found 1', "v is not 0");
    var b = Fix.counter();
    b.v = -1;
    refuses(Ser.serializeApp(b), G2Graph, 'v: schema version must be 0, found -1', "negative v");
  }

  // Gate 1 completes before gate 2 begins.
  static function gateOrder() {
    var a = Fix.counter();
    a.edges[0].src = SCell("missing");
    var bytes = StringTools.replace(Ser.serializeApp(a), '{"cells":', '{"caption":"x","cells":');
    refuses(bytes, G1Shape, 'caption: unknown key "caption"', "shape refusal precedes graph refusal");

    var b = Fix.counter();
    b.cells.push({id: "count", ty: TStr, init: VStr("x")});
    b.edges[0].src = SCell("missing");
    refuses(Ser.serializeApp(b), G2Graph, 'cells[1].id: cell "count" is already declared',
      "cells precede edges inside gate 2");
  }

  // Requirement: round-trip byte identity, both directions.
  static function roundTrip() {
    var g = new Gen(12345);
    var bad = 0;
    var edgeCount = 0;
    var kinds = new Map<String, Bool>();
    for (i in 0...1000) {
      var a = g.app();
      var bytes = Ser.serializeApp(a);
      switch Parse.parseApp(bytes) {
        case PRefusal(r):
          if (bad++ == 0) assert(false, 'generated app $i refused: ${r.gate} ${r.render()}\n  $bytes');
        case PApp(b):
          var again = Ser.serializeApp(b);
          if (again != bytes && bad++ == 0) {
            assert(false, 'app $i not byte-identical\n  in:  $bytes\n  out: $again');
          }
          // bytes -> app -> bytes is the same fixed point
          switch Parse.parseApp(again) {
            case PRefusal(r): if (bad++ == 0) assert(false, 'reparse of app $i refused: ${r.render()}');
            case PApp(c): if (Ser.serializeApp(c) != bytes && bad++ == 0) {
              assert(false, 'app $i drifts on the second round-trip');
            }
          }
          edgeCount += b.edges.length;
          walk(b.root, kinds);
      }
    }
    assert(bad == 0, '$bad of 1000 generated apps failed round-trip');
    assert(edgeCount > 500, 'the corpus exercises edges, got $edgeCount');
    for (k in ["stack", "text", "button", "input"]) {
      assert(kinds.exists(k), 'the corpus covers node kind $k');
    }
  }

  static function walk(n: Node, kinds: Map<String, Bool>) {
    kinds.set(Ir.kindName(n.k), true);
    switch n.k {
      case NStack(_, _, ks): for (k in ks) walkEntry(k, kinds);
      case NEach(_, ks): for (k in ks) walkEntry(k, kinds);
      case NGrid(_, _, ks): for (k in ks) walkEntry(k, kinds);
      case NScreen(_, ks): for (k in ks) walkEntry(k, kinds);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _):
    }
  }

  static function walkEntry(e: ChildEntry, kinds: Map<String, Bool>) {
    kinds.set(Ir.kindName(e.k), true);
    switch e.k {
      case NStack(_, _, ks): for (k in ks) walkEntry(k, kinds);
      case NEach(_, ks): for (k in ks) walkEntry(k, kinds);
      case NGrid(_, _, ks): for (k in ks) walkEntry(k, kinds);
      case NScreen(_, ks): for (k in ks) walkEntry(k, kinds);
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _):
    }
  }

  static function maxDepth() {
    // depth 4: TList(TList(TList(TList(TInt)))) — serialized then parsed
    var ty4: Ty = TList(TList(TList(TList(TInt))));
    var init4: Val = VList(TList(TList(TList(TInt))), []);
    var cell4: Cell = {id:"c", ty:ty4, init:init4};
    var a4: App = {v:0, cells:[cell4], edges:[], root:{id:"t", k:NText("x")}};
    switch Parse.parseApp(Ser.serializeApp(a4)) {
      case PApp(a): switch a.cells[0].ty {
        case TList(TList(TList(TList(TInt)))):
        case _: assert(false, "depth 4 type structure not preserved");
      }
      case PRefusal(r): assert(false, 'depth 4 refused: ${r.render()}');
    }
    // depth 5 refuses
    var ty5: Ty = TList(TList(TList(TList(TList(TInt)))));
    var init5: Val = VList(TList(TList(TList(TList(TInt)))), []);
    var cell5: Cell = {id:"c", ty:ty5, init:init5};
    var a5: App = {v:0, cells:[cell5], edges:[], root:{id:"t", k:NText("x")}};
    refuses(Ser.serializeApp(a5), G1Shape,
      'cells[0].ty.of.of.of.of: type depth 5 exceeds MAX_DEPTH=4', "depth 5 refuses");
  }

  static function compositeTypes() {
    // VStr inside VList(of: TInt) in cell init refuses at gate 2
    var a: App = {
      v: 0,
      cells: [{id: "c", ty: TList(TInt), init: VList(TInt, [VInt(0), VStr("x")])}],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(a), G2Graph,
      'cells[0].init.items[1]: expected int, found str',
      "list item type mismatch in cell init");

    // Wrong-type item in ASet value
    var b = Fix.counter();
    b.cells.push({id: "list", ty: TList(TInt), init: VList(TInt, [])});
    kids(b)[1] = {id: "set", pos: "aG", k: NButton("set", ASet("list", VList(TInt, [VStr("bad")])))};
    refuses(Ser.serializeApp(b), G2Graph,
      'root.kids[1].act.to.items[0]: expected int, found str',
      "list item type mismatch in ASet to");
  }

  static function keyIdentity() {
    // A record used as a list element carries the reserved field "key": TStr.
    var keyless: Ty = TList(TRec([{name: "done", ty: TBool}, {name: "title", ty: TStr}]));
    var a: App = {
      v: 0,
      cells: [{id: "c", ty: keyless, init: VList(elem(keyless), [])}],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(a), G2Graph,
      'cells[0].ty: list elements are records without the reserved field "key"',
      "keyless element record");

    var mistyped: Ty = TList(TRec([{name: "key", ty: TInt}, {name: "title", ty: TStr}]));
    var b: App = {
      v: 0,
      cells: [{id: "c", ty: mistyped, init: VList(elem(mistyped), [])}],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    refuses(Ser.serializeApp(b), G2Graph,
      'cells[0].ty: reserved field "key" is str, found int',
      "mistyped reserved key");

    var keyed: Ty = TList(TRec([{name: "key", ty: TStr}, {name: "title", ty: TStr}]));
    var fs = new Map<String, Val>();
    fs.set("key", VStr("a7"));
    fs.set("title", VStr("write"));
    var c: App = {
      v: 0,
      cells: [{id: "c", ty: keyed, init: VList(elem(keyed), [VRec(fs)])}],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    accepts(Ser.serializeApp(c), "keyed element record");

    // A record outside a list needs no key.
    var plain: Ty = TRec([{name: "title", ty: TStr}]);
    var pf = new Map<String, Val>();
    pf.set("title", VStr("x"));
    var d: App = {
      v: 0,
      cells: [{id: "c", ty: plain, init: VRec(pf)}],
      edges: [],
      root: {id: "t", k: NText("")}
    };
    accepts(Ser.serializeApp(d), "record outside a list needs no key");
  }

  static final KEYED: Ty = TList(TRec([{name: "key", ty: TStr}, {name: "title", ty: TStr}]));

  static function item(k: String, title: String): Val {
    var m = new Map<String, Val>();
    m.set("key", VStr(k));
    m.set("title", VStr(title));
    return VRec(m);
  }

  static function listCells(inits: Array<Array<Val>>): App {
    return {
      v: 0,
      cells: [for (i in 0...inits.length)
        ({id: 'c$i', ty: KEYED, init: VList(elem(KEYED), inits[i])} : Cell)],
      edges: [],
      root: {id: "t", k: NText("")}
    };
  }

  static function dupKeys() {
    refuses(Ser.serializeApp(listCells([[item("a7", "x"), item("b", "y"), item("a7", "z")]])),
      G2Graph, 'cells[0].init: duplicate key "a7" at items[0] and items[2]',
      "duplicate key within one list");

    accepts(Ser.serializeApp(listCells([[item("a7", "x")], [item("a7", "y")]])),
      "equal keys in different lists");
  }

  // Order is meaning: the authored order survives, keys are never sorted.
  static function keyOrder() {
    var bytes = Ser.serializeApp(listCells([[item("c", "1"), item("a", "2"), item("b", "3")]]));
    var back = accepts(bytes, "keyed list round-trips");
    assert(Ser.serializeApp(back) == bytes, "keyed list re-serializes byte-identically");
    var got = switch back.cells[0].init {
      case VList(_, items): [for (it in items) switch it {
        case VRec(f): switch f.get("key") { case VStr(s): s; case _: "?"; }
        case _: "?";
      }];
      case _: [];
    };
    assert(got.join(",") == "c,a,b", 'authored order survives, got ${got.join(",")}');
  }

  static function elem(t: Ty): Ty {
    return switch t {
      case TList(of): of;
      case TInt | TStr | TBool | TRec(_): throw "not a list";
    }
  }

  // Two faults in one document: the earlier one in canonical order wins.
  static function documentOrder() {
    var bytes = swap('"id":"count"', '"id":"Count"');
    bytes = StringTools.replace(bytes, '"id":"col"', '"id":"Col"');
    refuses(bytes, G1Shape, 'cells[0].id: id "Count" is not [a-z][a-z0-9-]{0,63}',
      "cells precede root");
    var both = swap('{"cells":', '{"caption":"x","cells":');
    both = StringTools.replace(both, '"v":0', '"v":"0"');
    refuses(both, G1Shape, 'caption: unknown key "caption"', "unknown key precedes a wrong type");
  }
}
