package tests;

import kernel.ir.Ir;
import kernel.ir.Sect;
import kernel.ir.Ser;
import kernel.ir.Parse;

// Welding, held to bytes. Every assertion here is over serialized documents
// rather than over object identity, because the claim is that two documents
// join into one a person could have typed.
class TestSect {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    clean();
    untouched();
    clamped();
    collisions();
    gateOwnRefusal();
    noKids();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // --- fixtures ------------------------------------------------------------

  // A page: one cell, one edge, three kids in fractional order.
  static function host(): App {
    return {
      v: 0,
      cells: [{id: "n", ty: TInt, init: VInt(0)}],
      edges: [{src: SCell("n"), fn: FShowInt, dst: "a", slot: SText}],
      root: {id: "page", k: NStack(DV, Sections, [
        {id: "a", pos: "20", k: NText("0")},
        {id: "b", pos: "40", k: NText("b")},
        {id: "c", pos: "60", k: NText("c")}
      ])}
    };
  }

  // A section: two cells, two edges, one stack root.
  static function sect(): App {
    return {
      v: 0,
      cells: [
        {id: "head", ty: TStr, init: VStr("Studio")},
        {id: "note", ty: TStr, init: VStr("Open Monday")}
      ],
      edges: [
        {src: SCell("head"), fn: FIdStr, dst: "top", slot: SText},
        {src: SCell("note"), fn: FIdStr, dst: "sub", slot: SText}
      ],
      root: {id: "hero", k: NStack(DV, Within, [
        {id: "top", pos: "20", k: NText("")},
        {id: "sub", pos: "40", k: NText("")}
      ])}
    };
  }

  static function app(p: Parsed, why: String): App {
    return switch p {
      case PApp(a): a;
      case PRefusal(r): { assert(false, '$why: ${r.render()}'); host(); }
    }
  }

  static function refusal(p: Parsed, why: String): Refusal {
    return switch p {
      case PApp(_): { assert(false, '$why: accepted'); {gate: G2Graph, path: "", msg: ""}; }
      case PRefusal(r): r;
    }
  }

  // Kid ids of the root in canonical (pos) order.
  static function kids(a: App): String {
    return switch a.root.k {
      case NStack(_, _, es) | NEach(_, es) | NGrid(_, _, es) | NScreen(_, es): {
        var s = es.copy();
        s.sort((x, y) -> x.pos < y.pos ? -1 : (x.pos > y.pos ? 1 : 0));
        [for (e in s) (e.id : String)].join(",");
      }
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): "";
    }
  }

  // --- the laws ------------------------------------------------------------

  static function clean() {
    var a = app(Sect.weld(host(), sect(), 1), "a clean weld is refused");
    assert(kids(a) == "a,hero,b,c", 'the section lands second, got ${kids(a)}');
    assert(a.cells.length == 3, 'cells union to three, got ${a.cells.length}');
    assert(a.edges.length == 3, 'edges union to three, got ${a.edges.length}');
    assert((a.cells[0].id : String) == "n" && (a.cells[1].id : String) == "head"
      && (a.cells[2].id : String) == "note",
      'host cells come first and guest cells keep authored order, got '
      + [for (c in a.cells) (c.id : String)].join(","));
    assert((a.edges[0].dst : String) == "a" && (a.edges[1].dst : String) == "top"
      && (a.edges[2].dst : String) == "sub",
      'host edges come first and guest edges keep authored order, got '
      + [for (e in a.edges) (e.dst : String)].join(","));
    // The result is a document the two gates would admit if it were typed by
    // hand, which is the whole of "there is no weld-only validity".
    switch Parse.parseApp(Ser.serializeApp(a)) {
      case PApp(_): passed++;
      case PRefusal(r): assert(false, 'the welded document does not re-parse: ${r.render()}');
    }
  }

  static function untouched() {
    var h = host();
    var s = sect();
    var hb = Ser.serializeApp(h);
    var sb = Ser.serializeApp(s);
    Sect.weld(h, s, 1);
    assert(Ser.serializeApp(h) == hb, "the host is mutated by a weld");
    assert(Ser.serializeApp(s) == sb, "the section is mutated by a weld");
  }

  static function clamped() {
    var lo = app(Sect.weld(host(), sect(), -1), "an index below the range throws or refuses");
    assert(kids(lo) == "hero,a,b,c", 'at -1 lands first, got ${kids(lo)}');
    var hi = app(Sect.weld(host(), sect(), 99), "an index above the range throws or refuses");
    assert(kids(hi) == "a,b,c,hero", 'at 99 lands last, got ${kids(hi)}');
  }

  static function collisions() {
    var s = sect();
    s.cells.push({id: "n", ty: TInt, init: VInt(1)});
    var r = refusal(Sect.weld(host(), s, 1), "a cell in both documents");
    assert(r.gate == G2Graph && r.render() == 'weld: cell "n" exists in both',
      'a colliding cell is refused by name, got ${r.render()}');

    var s2 = sect();
    switch s2.root.k {
      case NStack(d, g, es): s2.root.k = NStack(d, g, es.concat([
        ({id: "a", pos: "60", k: NText("")} : ChildEntry)]));
      case _:
    }
    var r2 = refusal(Sect.weld(host(), s2, 1), "a node in both documents");
    assert(r2.gate == G2Graph && r2.render() == 'weld: node "a" exists in both',
      'a colliding node is refused by name, got ${r2.render()}');

    // An edge destination naming no node of its own document is not a node
    // collision, so this is the leg that reaches the third check.
    var s3 = sect();
    s3.edges.push({src: SCell("head"), fn: FIdStr, dst: "a", slot: SText});
    var r3 = refusal(Sect.weld(host(), s3, 1), "an edge destination in both documents");
    assert(r3.gate == G2Graph && r3.render() == 'weld: edge dst "a" exists in both',
      'a colliding edge destination is refused by name, got ${r3.render()}');
  }

  static function gateOwnRefusal() {
    // A field read outside a repeater: the section is well-formed on its own
    // terms and the graph gate is the only thing that can catch it.
    var s = sect();
    s.edges[0] = {src: SField("txt"), fn: FIdStr, dst: "top", slot: SText};
    var r = refusal(Sect.weld(host(), s, 1), "an edge that cannot bind");
    assert(r.gate == G2Graph, 'an unbindable edge refuses at gate 2, got ${r.gate}');
    assert(r.path != "weld" && r.path.substr(0, 6) == "edges[",
      'the refusal path is the gate\'s own, got "${r.path}"');
  }

  static function noKids() {
    var h: App = {v: 0, cells: [], edges: [], root: {id: "t", k: NText("x")}};
    var r = refusal(Sect.weld(h, sect(), 0), "a host root that holds no kids");
    assert(r.render() == 'weld: host root "t" holds no kids',
      'a leaf host root is refused by name, got ${r.render()}');
  }
}
