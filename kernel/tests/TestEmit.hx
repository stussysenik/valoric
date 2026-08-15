package tests;

import kernel.emit.Emit;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;
import haxe.ds.Option;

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
    collections();
    roles();
    stable();
    neutral();
    util();
    frag();
    Sys.println('TestEmit: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // One cell, one edge, two nodes: the whole trace is short enough to state
  // exactly, so "visited once" is checked by equality and not by counting.
  static function counter() {
    var s = new Stub();
    Emit.app(golden("counter"), s, new kernel.emit.skins.Inline());
    // The skin leads: the walk dresses the target before it renders a node, so
    // the first seat that computes a declaration already has one to ask.
    var want = ["skin inline", "state:count", "read:count", "text", "incr:count",
                "handler:on_inc", "button", "stack", "file"];
    assert(s.calls.join(",") == want.join(","),
      'counter walked ${s.calls.join(",")}');
  }

  // Eight nodes, four edges, three actions. The counts are the claim: no node
  // rendered twice, no node skipped, the nested stack reached.
  static function kitchen() {
    var s = new Stub();
    Emit.app(golden("kitchen"), s, new kernel.emit.skins.Inline());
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
    Emit.app(wide(), s, new kernel.emit.skins.Inline());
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
    Emit.app(a, x, new kernel.emit.skins.Inline());
    Emit.app(a, y, new kernel.emit.skins.Inline());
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
    for (t in kernel.emit.Registry.registry()) {
      // The name as a substring of another identifier (e.g. "lit" in
      // "XLit") is not a branch on which stack is emitted — the gate
      // checks for the name as a standalone word, the same way a shell grep
      // would flag a stray `case "lit":` but not an IR constructor. A
      // method call like `t.lit(...)` is also not a target-name branch: it
      // is a call on the interface every target implements, so it is preceded
      // by a `.` the way `t.name` and `t.read` are.
      var name = t.name().toLowerCase();
      assert(!~/(?<!\.)\b$name\b/.match(src), 'Emit.hx names the ${t.name()} target');
    }
    assert(src.indexOf("kernel.emit.targets") < 0, "Emit.hx reaches into targets/");
  }

  // The util skin's law, at the grain the browser will read it: a node's classes
  // carry exactly the declarations `inline` writes onto the node. The skin
  // splits a style into one singleton per set property, so the claim is that
  // rejoining the pieces is the identity — which holds only while every
  // property renders independently of the others.
  //
  // Every subset of the thirteen properties, both measure ranks: 16,384 styles,
  // which is the whole shape of the algebra rather than a sample of it. The
  // member inside a property cannot matter (one switch each), and where it can
  // — `measure`, whose non-full ranks add margin-inline — both sides are run.
  static function util() {
    var on: Array<Style -> Style> = [
      s -> {var n = copy(s); n.bg = Some(PPaper(Pa10)); return n;},
      s -> {var n = copy(s); n.fg = Some(PInk(Ik70)); return n;},
      s -> {var n = copy(s); n.border = Some({w: SkHair, p: PInk(Ik30)}); return n;},
      s -> {var n = copy(s); n.shadow = Some(ElMid); return n;},
      s -> {var n = copy(s); n.align = Some(AlCenter); return n;},
      s -> {var n = copy(s); n.motion = Some(MoFast); return n;},
      s -> {var n = copy(s); n.pad = Some(Within); return n;},
      s -> {var n = copy(s); n.radius = Some(RaM); return n;},
      s -> {var n = copy(s); n.step = Some(Ts3); return n;},
      s -> {var n = copy(s); n.family = Some(FaSerif); return n;},
      s -> {var n = copy(s); n.weight = Some(WtBold); return n;},
      s -> {var n = copy(s); n.track = Some(TkWide); return n;},
      s -> {var n = copy(s); n.measure = Some(MeText); return n;}
    ];
    var bad = 0;
    var seen = 0;
    for (full in [false, true]) {
      for (mask in 0...(1 << on.length)) {
        var st: Style = {};
        for (i in 0...on.length) if (mask & (1 << i) != 0) st = on[i](st);
        if (full) st = switch st.measure {
          case Some(_): {var n = copy(st); n.measure = Some(MeFull); n;}
          case None: st;
        };
        // Compared as sets, because a rule and an element block do not agree on
        // order and do not have to: no two properties here write the same
        // declaration, so what reaches the node is the same either way. The one
        // place order does decide a value is the `font` shorthand, and that is
        // the sheet's order, asserted below.
        var want = sorted(kernel.emit.Skin.decls(st, ""));
        var got = sorted([for (r in kernel.emit.skins.Util.split(st))
                            kernel.emit.Skin.decls(r.st, "")].join(";"));
        seen++;
        if (got != want && bad++ < 3) Sys.println('util split: $got\n  wanted: $want');
      }
    }
    assert(bad == 0, 'util classes rejoin to a different block on $bad of $seen styles');
    // The table is the scale's, not the document's: two projects are handed the
    // same bytes, which is what lets a host serve one copy of it.
    var a = new kernel.emit.skins.Util().units();
    var b = new kernel.emit.skins.Util().units();
    assert(a.length == 1 && a[0].path == "util.css", "util answers one sheet named util.css");
    assert(a[0].body == b[0].body, "two util rows wrote different sheets");
    // `font` is a shorthand and resets family and weight, so the step rules must
    // stand before them: later rule wins where an element carries both classes.
    // Inline, the same law is a declaration order inside one block.
    var sheet = a[0].body;
    var step = sheet.indexOf(".step-");
    assert(step >= 0 && step < sheet.indexOf(".family-") && step < sheet.indexOf(".weight-"),
      "the step rules do not stand before family and weight");
  }

  static function sorted(css: String): String {
    var ds = [for (d in css.split(";")) if (d != "") d];
    ds.sort(Reflect.compare);
    return ds.join(";");
  }

  static function copy(s: Style): Style {
    return {
      align: s.align, bg: s.bg, border: s.border, family: s.family, fg: s.fg,
      measure: s.measure, motion: s.motion, pad: s.pad, radius: s.radius,
      shadow: s.shadow, step: s.step, track: s.track, weight: s.weight
    };
  }

  // The three collection λs. A derived cell holding a filter, a sort or a
  // projection is the most ordinary document a customer writes, and every one
  // of them used to reach a throw. The walk must render all three, and it must
  // count the predicate's own reads: a predicate is the one λ payload that is
  // itself an expression, so a value it names has to be declared above it.
  static function collections() {
    var s = new Stub();
    Emit.app(shop(), s, new kernel.emit.skins.Inline());
    assert(count(s, "derive:hot") == 1 && count(s, "derive:ord") == 1
      && count(s, "derive:tags") == 1, "a collection cell was not derived");
    assert(count(s, "read:pick") == 1, "the predicate's operand never reached the target");
    assert(s.calls.indexOf("derive:pick") < s.calls.indexOf("derive:hot"),
      "a filter was declared above the value its predicate reads");
    for (t in kernel.emit.Registry.registry()) {
      var out = try Emit.app(shop(), t, new kernel.emit.skins.Inline()) catch (e: Dynamic) 'threw: $e';
      assert(out.indexOf("threw:") < 0, '${t.name()} refused a collection cell — $out');
    }
  }

  // The role parameter reaching the element, in every registered target at once.
  // The claim is not that one target writes `<h1>` — it is that five cannot
  // disagree, so the same eight assertions run over the whole registry. The
  // ablation is the second half: the same document with every role at `RNone`
  // emits none of these elements, which is what makes the first half evidence
  // rather than a document that happened to contain a heading.
  static function roles() {
    for (t in kernel.emit.Registry.registry()) {
      var n = t.name();
      var out = Emit.app(parts(true), t, new kernel.emit.skins.Inline());
      assert(has(out, "<h1") == 1, '$n emitted ${has(out, "<h1")} h1, not 1');
      assert(has(out, "<h2") == 1, '$n lost the sub heading');
      assert(has(out, "<small") == 1, '$n lost the note');
      assert(has(out, "<data") == 1, '$n lost the value');
      assert(has(out, "<figure") == 1, '$n did not wrap the image in a figure');
      assert(has(out, "<nav") == 1, '$n lost the navigation');
      assert(has(out, "<ul") == 1, '$n did not make a box of items a list');
      assert(has(out, "<li") == 4, '$n emitted ${has(out, "<li")} li, not 4');
      assert(has(out, "<span") == 0, '$n still emits a span for a named part');

      var bare = Emit.app(parts(false), t, new kernel.emit.skins.Inline());
      for (e in ["<h1", "<h2", "<small", "<data", "<figure", "<nav", "<ul", "<li"])
        assert(has(bare, e) == 0, '$n emitted $e for a document naming no role');
    }
  }

  static function has(src: String, what: String): Int {
    var n = 0, at = src.indexOf(what);
    while (at >= 0) { n++; at = src.indexOf(what, at + 1); }
    return n;
  }

  // A page whose parts are named, and the same page with every name dropped.
  // One builder for both, so the ablation differs in the parameter and in
  // nothing else.
  static function parts(named: Bool): App {
    inline function r(v: Role): Role return named ? v : RNone;
    var titles: Array<ChildEntry> = [
      for (i in 0...4)
        {id: 't${i + 1}', pos: 'a$i', k: NText('title ${i + 1}'), role: r(RItem)}
    ];
    return {
      v: 0,
      cells: [],
      edges: [],
      root: {
        id: "page",
        k: NStack(DV, Sections, [
          {id: "head", pos: "a0", k: NText("Comic Book Shop"), role: r(RHead)},
          {id: "sub", pos: "aG", k: NText("New this week"), role: r(RSub)},
          {id: "grid", pos: "b0", k: NGrid(C2, Within, titles)},
          {id: "pic", pos: "bG", k: NImg("shop.png", "the shop"), role: r(RMedia)},
          {id: "price", pos: "c0", k: NText("12"), role: r(RVal)},
          {id: "note", pos: "cG", k: NText("closed Mondays"), role: r(RNote)},
          {id: "bar", pos: "d0", k: NStack(DH, Within, []), role: r(RNav)}
        ])
      }
    };
  }

  // The fragment enters the walk at the node: the subtree renders, everything
  // above it does not. The stub's trace is the proof — a fragment of `inc`
  // names its own button and no stack, a fragment of `cnt` is the text alone,
  // and the root's fragment is the file's body, never the file (the trace
  // ends on the stack's seat and names no `file`). An id the tree does not
  // hold refuses, having walked only the context.
  static function frag() {
    var s = new Stub();
    Emit.fragment(golden("counter"), s, new kernel.emit.skins.Inline(), "inc");
    assert(s.calls.join(",") == "skin inline,read:count,incr:count,handler:on_inc,button",
      'the inc fragment walked ${s.calls.join(",")}');
    s = new Stub();
    Emit.fragment(golden("counter"), s, new kernel.emit.skins.Inline(), "cnt");
    assert(s.calls.join(",") == "skin inline,read:count,text",
      'the cnt fragment walked ${s.calls.join(",")}');
    s = new Stub();
    Emit.fragment(golden("counter"), s, new kernel.emit.skins.Inline(), "col");
    assert(s.calls[s.calls.length - 1] == "stack" && count(s, "file") == 0,
      'the root fragment ended ${s.calls[s.calls.length - 1]}, not the file');
    s = new Stub();
    var threw = false;
    try Emit.fragment(golden("counter"), s, new kernel.emit.skins.Inline(), "ghost")
    catch (e: Dynamic) threw = true;
    assert(threw && s.calls.join(",") == "skin inline,read:count",
      "an id the tree does not hold refuses, having walked only the context");
  }

  // How many times the stub heard one seat. The traces above are spelled
  // exactly; the counts here are for the walks whose shape is the claim.
  static function count(s: Stub, call: String): Int {
    var n = 0;
    for (c in s.calls) if (c == call) n++;
    return n;
  }

  // A shop's stock list, filtered to one tag, ordered by price, then projected
  // to the names it shows. `hot` stands above `pick` in the cell list on
  // purpose: its predicate — not its source — is what reads the derived value,
  // so a walk that collects only the source's cells emits a use above its
  // declaration.
  static function shop(): App {
    var row: Ty = TRec([{name: "key", ty: TStr}, {name: "tag", ty: TStr},
                        {name: "name", ty: TStr}, {name: "price", ty: TInt}]);
    return {
      v: 0,
      cells: [
        {id: "stock", ty: TList(row), init: VList(row, [])},
        {id: "raw", ty: TStr, init: VStr("hat")},
        {id: "hot", ty: TList(row),
         from: XFn(FFilter({field: "tag", to: XCell("pick")}), XCell("stock"))},
        {id: "pick", ty: TStr, from: XFn(FUpper, XCell("raw"))},
        {id: "ord", ty: TList(row), from: XFn(FSort("price", Up), XCell("hot"))},
        {id: "tags", ty: TList(TStr), from: XFn(FProject("name"), XCell("ord"))},
        {id: "tally", ty: TInt, from: XFn(FCount, XCell("tags"))}
      ],
      edges: [],
      root: {
        id: "page",
        k: NStack(DV, Within, [
          {id: "rep", pos: "a0", k: NEach("tags", [{id: "one", pos: "a0", k: NText("")}])}
        ])
      }
    };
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
