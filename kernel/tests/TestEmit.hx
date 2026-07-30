package tests;

import kernel.emit.Emit;
import kernel.ir.Ir;
import kernel.ir.Parse;

// The walk's gate. The stub records every call it receives, so the trace IS the
// assertion: a document's nodes appear once each, in document order, and every
// constructor the grammar carries reaches a target method. The walk holds no
// target name, which is the property that makes a stack an entry.
class TestEmit {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function golden(n: String): App {
    return switch Parse.parseApp(sys.io.File.getContent('kernel/tests/golden/$n.json')) {
      case PApp(a): a;
      case PRefusal(r): throw 'golden $n refused: ${r.render()}';
    };
  }

  static function main() {
    counter();
    kitchen();
    every();
    stable();
    neutral();
    Sys.println('TestEmit: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // One cell, one edge, two nodes: the whole trace is short enough to state
  // exactly, so "visited once" is checked by equality and not by counting.
  static function counter() {
    var s = new Stub();
    Emit.app(golden("counter"), s);
    var want = ["state:count", "read:count", "text", "incr:count", "handler:on_inc",
                "button", "stack", "file"];
    assert(s.calls.join(",") == want.join(","),
      'counter walked ${s.calls.join(",")}');
  }

  // Eight nodes, four edges, three actions. The counts are the claim: no node
  // rendered twice, no node skipped, the nested stack reached.
  static function kitchen() {
    var s = new Stub();
    Emit.app(golden("kitchen"), s);
    assert(count(s, "text") == 4, 'kitchen rendered ${count(s, "text")} texts, not 4');
    assert(count(s, "stack") == 2, "kitchen lost its nested stack");
    assert(count(s, "button") == 3, "kitchen lost a button");
    assert(count(s, "input") == 1, "kitchen lost its input");
    assert(count(s, "handler:on_put") == 1, "kitchen named no handler for put");
    assert(count(s, "set:s") == 1 && count(s, "toggle") == 1 && count(s, "incr:n") == 1,
      "kitchen lost an action body");
    assert(count(s, "read:s") == 2, "kitchen lost an edge read");
    assert(count(s, "file") == 1, "kitchen emitted more than one unit");
  }

  // Built, not parsed: the repeater, the image, the grid and four of the seven
  // actions have no wire spelling yet, and the walk must reach them all.
  static function every() {
    var s = new Stub();
    Emit.app(wide(), s);
    for (call in ["each", "img", "grid", "append", "drop", "patch", "move", "field:name"])
      assert(count(s, call) > 0, 'the walk never reached $call');
    // Declared out of document order on purpose: `sum` reads `half`, so a
    // walk that emitted the cell list as written would read a value the
    // output has not declared.
    assert(s.calls.indexOf("derive:half") < s.calls.indexOf("derive:sum"),
      "a derived value was declared after the value it reads");
  }

  // The walk's share of byte stability: the same document produces the same
  // calls in the same order. What the target then writes is its own claim, and
  // the gate (task 4) makes it against committed goldens.
  static function stable() {
    var a = golden("kitchen"), x = new Stub(), y = new Stub();
    Emit.app(a, x);
    Emit.app(a, y);
    assert(x.calls.join(",") == y.calls.join(","), "two walks of one document differ");
  }

  // The walk reaches a target only through the interface. A name here would be
  // a branch on which stack is being emitted, which is the shape a registry
  // exists to remove. The gate (task 4) runs the same read as a shell grep.
  static function neutral() {
    // Case-insensitive: the gate reads the same file with `grep -i`, and a
    // name that only appears capitalised in prose is the same collision D53
    // forbids. The two renderings of this law must read identically.
    var src = sys.io.File.getContent("kernel/emit/Emit.hx").toLowerCase();
    for (t in kernel.emit.Target.registry())
      assert(src.indexOf(t.name().toLowerCase()) < 0, 'Emit.hx names the ${t.name()} target');
    assert(src.indexOf("kernel.emit.targets") < 0, "Emit.hx reaches into targets/");
  }

  static function count(s: Stub, call: String): Int {
    var n = 0;
    for (c in s.calls) if (c == call) n++;
    return n;
  }

  // A document holding what the goldens cannot: a repeater over a list of
  // records, an image, a grid, and the four actions with no wire form.
  static function wide(): App {
    var row: Ty = TRec([{name: "key", ty: TStr}, {name: "name", ty: TStr}]);
    var kids: Array<ChildEntry> = [
      {id: "label", pos: "a0", k: NText("")},
      {id: "pic", pos: "aG", k: NImg("logo.png", "logo")},
      {id: "add", pos: "b0", k: NButton("add", AAppend("rows", "seq", [{name: "name", from: XField("name")}]))},
      {id: "cut", pos: "bG", k: NButton("cut", ADrop("rows", XField("key")))},
      {id: "fix", pos: "c0", k: NButton("fix", APatch({root: "rows", steps: [PRow, PField("name")]}, VStr("x")))},
      {id: "mv", pos: "cG", k: NButton("mv", AMove("rows", "rows", "k1", "k2"))}
    ];
    return {
      v: 0,
      cells: [
        {id: "rows", ty: TList(row), init: VList(row, [])},
        {id: "n", ty: TInt, init: VInt(2)},
        {id: "sum", ty: TInt, from: XBin(BAdd, XCell("half"), XCell("n"))},
        {id: "half", ty: TInt, from: XBin(BDiv, XCell("n"), XLit(VInt(2)))}
      ],
      edges: [{src: SField("name"), fn: FIdStr, dst: "label", slot: SText}],
      root: {
        id: "page",
        k: NGrid(C2, Within, [
          {id: "rep", pos: "a0", k: NEach("rows", kids)}
        ])
      }
    };
  }
}
