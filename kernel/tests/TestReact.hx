package tests;

import kernel.emit.Emit;
import kernel.emit.targets.React;
import kernel.ir.Ir;
import kernel.ir.Parse;

// The first real target's gate. The walk's own claims are TestEmit's; the claims
// here are about the source that comes out: one state unit per state cell named
// after it, no setter for a derived cell, and the same bytes every time.
class TestReact {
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

  static function emit(n: String): String {
    return Emit.app(golden(n), new React(), new kernel.emit.skins.Inline());
  }

  static function main() {
    if (Sys.args()[0] == "show") {
      Sys.println(emit(Sys.args()[1]));
      return;
    }
    cells();
    derived();
    stable();
    shape();
    rows();
    tally();
    collections();
    registered();
    Sys.println('TestReact: $passed passed, $failed failed');
    Sys.exit(failed == 0 ? 0 : 1);
  }

  // One useState per state cell, named by the cell, in cell-list order. The
  // document's own list is the expectation, so a document with more cells is a
  // stronger test of the same claim and never a second one to write.
  static function cells() {
    for (name in ["counter", "kitchen", "styled", "tip"]) {
      var a = golden(name);
      var src = emit(name);
      var want = [for (c in a.cells) if (c.from == null) c.id];
      var got = states(src);
      assert(got.join(",") == want.join(","),
        '$name declared ${got.join(",")}, the document holds ${want.join(",")}');
    }
  }

  static final STATE = ~/const \[([a-zA-Z0-9]+), set[a-zA-Z0-9]+\] = useState\(/;

  static function states(src: String): Array<String> {
    var out: Array<String> = [];
    for (line in src.split("\n")) if (STATE.match(line)) out.push(STATE.matched(1));
    return out;
  }

  // A derived cell is a const with no setter: the evaluator refuses a write to
  // one, and the output cannot spell what does not exist.
  static function derived() {
    var a = golden("tip");
    var src = emit("tip");
    var any = false;
    for (c in a.cells) if (c.from != null) {
      any = true;
      assert(src.indexOf('const ${c.id} = ') >= 0, 'tip never declared derived ${c.id}');
      assert(src.indexOf('set${up(c.id)}(') < 0, 'derived ${c.id} carries a setter');
      assert(src.indexOf('const [${c.id},') < 0, 'derived ${c.id} was emitted as state');
    }
    assert(any, "tip holds no derived cell, so this proves nothing");
    // Declared before it is read: label reads tip, and a const cannot be read
    // above its own line.
    assert(src.indexOf("const tip") < src.indexOf("const label"),
      "a derived value was declared after the value it reads");
    // Int division is the kernel's, not the host's: 50 at 15% is 7, never 7.5.
    assert(src.indexOf("Math.trunc(") >= 0, "int division emitted the host's answer");
  }

  static function up(s: String): String {
    return s.charAt(0).toUpperCase() + s.substr(1);
  }

  // Byte-identical across two emissions. Map iteration order is the thing this
  // catches: a record literal or a style object written from a Map's keys would
  // pass once and differ on a run with a different hash order.
  static function stable() {
    for (name in ["counter", "kitchen", "styled", "tip"])
      assert(emit(name) == emit(name), '$name emitted two different files');
  }

  // The document's shape reaches the source: the edge is the span's value, the
  // press is the button's handler, and the paint is on the element that wears it.
  static function shape() {
    var src = emit("counter");
    assert(src.indexOf("<span>{String(count)}</span>") >= 0, "the edge is not the span's value");
    assert(src.indexOf('onClick={on_inc}') >= 0, "the button presses no handler");
    assert(src.indexOf("function on_inc() {\n    setCount(count + 1);\n  }") >= 0,
      "the press is not the cell's increment");
    assert(src.indexOf('import { useState } from "react";') == 0, "the unit imports nothing");
    var styled = emit("styled");
    assert(styled.indexOf("style={{") >= 0, "a styled document emitted no paint");
    assert(styled.indexOf('"var(--') >= 0, "paint was written as a value, not a token");
  }

  // The repeater, from the corpus document the demo runs: a press inside a row
  // is a function of that row, the append writes the whole record the element
  // type declares, and what the press consumed goes back to its zero.
  static function rows() {
    var src = switch Parse.parseApp(sys.io.File.getContent("kernel/corpus/todos.json")) {
      case PApp(a): Emit.app(a, new React(), new kernel.emit.skins.Inline());
      case PRefusal(r): throw 'todos refused: ${r.render()}';
    };
    assert(src.indexOf("function on_mark(item) {") >= 0, "a row press takes no row");
    assert(src.indexOf("onClick={() => on_mark(item)}") >= 0, "a row press is handed no row");
    assert(src.indexOf("function on_add() {") >= 0, "a press outside a repeater took a row");
    assert(src.indexOf("<div key={item.key}>") >= 0, "the rows carry no identity");
    // done is declared by the element type and named by no field of the press:
    // the row still carries it, at the type's zero.
    assert(src.indexOf('{done: false, key: ("i" + String(seq)), txt: draft}') >= 0,
      "the appended row is not the element type's record");
    assert(src.indexOf('setSeq(seq + 1);') >= 0, "the key counter did not move");
    assert(src.indexOf('setDraft("");') >= 0, "the append did not consume what it read");
    assert(src.indexOf("r.key === item.key") >= 0, "a row path was not bound to its row");
  }

  // count is wire-form and Eval computes it, so the walk must render it rather
  // than throw: a document that pulses in the editor and crashes on export is
  // the same document. stock.json carries the item tally beside its listing.
  static function tally() {
    var src = switch Parse.parseApp(sys.io.File.getContent("kernel/corpus/stock.json")) {
      case PApp(a): Emit.app(a, new React(), new kernel.emit.skins.Inline());
      case PRefusal(r): throw 'stock refused: ${r.render()}';
    };
    assert(src.indexOf("const n = items.length;") >= 0, "count did not render as the source length");
    assert(src.indexOf("{String(n)}") >= 0, "the tally reaches no slot");
  }

  // The three collection λs, in the source that comes out. The walk composes
  // them from the three seats a target owns, so this is the one place their JS
  // is read: an order that is a function of the data rather than of Array.sort,
  // a field name written as a subscript so a document string needs no identifier
  // rule, and a predicate operand evaluated once at the call.
  static function collections() {
    var src = Emit.app(shop(), new React(), new kernel.emit.skins.Inline());
    assert(src.indexOf("_x[0] - _y[0]") >= 0, "the sort breaks no tie by authored index");
    assert(src.indexOf(": _d; }") >= 0 && src.indexOf(": -_d; }") >= 0,
      "up and down emitted the same comparator");
    assert(src.indexOf('_x[1]["unit price"]') >= 0 && src.indexOf(".unit") < 0,
      "a field name that is no identifier was written as a member");
    assert(src.indexOf("})(stock, pick)") >= 0,
      "the predicate operand is not passed once at the call");
    assert(line(src, "hot").indexOf("item") < 0, 'a filter names the row binding — ${line(src, "hot")}');
    assert(line(src, "names").indexOf(".sort(") < 0, "a projection reordered its source");
  }

  static function line(src: String, id: String): String {
    for (l in src.split("\n")) if (l.indexOf('const $id = ') >= 0) return l;
    return "";
  }

  // A stock list ordered both ways, filtered against a state cell, and projected
  // to one field. The price is spelled with a space on purpose: a field name is
  // a document string, not an identifier.
  static function shop(): App {
    var row: Ty = TRec([{name: "key", ty: TStr}, {name: "tag", ty: TStr},
                        {name: "unit price", ty: TInt}]);
    return {
      v: 0,
      cells: [
        {id: "stock", ty: TList(row), init: VList(row, [])},
        {id: "pick", ty: TStr, init: VStr("hat")},
        {id: "up", ty: TList(row), from: XFn(FSort("unit price", Up), XCell("stock"))},
        {id: "dn", ty: TList(row), from: XFn(FSort("unit price", Down), XCell("stock"))},
        {id: "hot", ty: TList(row),
         from: XFn(FFilter({field: "tag", to: XCell("pick")}), XCell("stock"))},
        {id: "names", ty: TList(TStr), from: XFn(FProject("tag"), XCell("hot"))}
      ],
      edges: [],
      root: {
        id: "page",
        k: NStack(DV, Within, [
          {id: "rep", pos: "a0", k: NEach("names", [{id: "one", pos: "a0", k: NText("")}])}
        ])
      }
    };
  }

  // A target is an entry: the registry answers for it by name, and the walk that
  // produced the source above holds no branch on which target it was.
  static function registered() {
    var t = kernel.emit.Registry.find("react");
    assert(t != null, "the registry does not hold react");
    assert(t != null && t.ext() == ".jsx", "react emits the wrong extension");
  }
}
