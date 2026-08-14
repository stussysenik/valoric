package tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;

class TestSer {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  // The golden files hold the canonical bytes exactly: no trailing newline.
  static function golden(name: String): String {
    return sys.io.File.getContent('kernel/tests/golden/$name.json');
  }

  static function main() {
    goldens();
    stability();
    copyLaw();
    escaping();
    posRoundTrip();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function goldens() {
    var counter = Ser.serializeApp(Fix.counter());
    assert(counter == golden("counter"), 'counter matches golden\n  got: $counter\n  want: ${golden("counter")}');
    var kitchen = Ser.serializeApp(Fix.kitchen());
    assert(kitchen == golden("kitchen"), 'kitchen matches golden\n  got: $kitchen');

    // the spec's key shapes, asserted on the emitted bytes
    assert(counter.indexOf('{"cells":[{"id":"count","init":0,"ty":"int"}]') == 0, "app + cell shape, keys sorted");
    assert(counter.indexOf('{"dst":"cnt","fn":"show-int","slot":"text","src":"count"}') > 0, "edge shape");
    assert(counter.indexOf('{"content":"0","id":"cnt","k":"text","pos":"a0"}') > 0, "text node with pos");
    assert(counter.indexOf('"k":"stack","kids":[') > 0, "stack node shape");
    assert(counter.indexOf('{"a":"incr","cell":"count"}') > 0, "incr action shape");
    assert(kitchen.indexOf('{"a":"set","cell":"s","to":"x"}') > 0, "set action shape");
    assert(kitchen.indexOf('{"a":"toggle","cell":"b"}') > 0, "toggle action shape");
    assert(kitchen.indexOf('{"cell":"s","id":"in","k":"input","placeholder":"type","pos":"b0"}') > 0, "input node shape");
    assert(counter.substr(counter.length - 6) == '"v":0}', "v sorts last and is 0");
  }

  static function stability() {
    var a = Fix.kitchen();
    assert(Ser.serializeApp(a) == Ser.serializeApp(a), "two runs, identical bytes");
    assert(Ser.serializeApp(a) == Ser.serializeApp(Ir.copyApp(a)), "structural copy, identical bytes");
    // a distinct build of the same app emits the same bytes
    assert(Ser.serializeApp(Fix.kitchen()) == Ser.serializeApp(Fix.kitchen()), "rebuild, identical bytes");
  }

  // Requirement: deep copy by law — mutating a copy leaves the original's
  // canonical serialization byte-unchanged.
  static function copyLaw() {
    var a = Fix.counter();
    var before = Ser.serializeApp(a);
    var b = Ir.copyApp(a);
    switch b.root.k {
      case NStack(_, _, kids): kids.push({id: "extra", pos: "zz", k: NText("x")});
      case NEach(_, _):
      case NText(_) | NButton(_, _) | NInput(_, _) | NImg(_, _) | NCheckout(_, _): assert(false, "counter root is a stack");
      case NGrid(_, _, _) | NScreen(_, _): assert(false, "counter root is a stack");
    }
    b.cells[0].init = VInt(99);
    b.edges[0].fn = FIdStr;
    assert(Ser.serializeApp(a) == before, "original bytes unchanged after copy mutation");
    assert(Ser.serializeApp(b) != before, "the copy did change");
  }

  static function escaping() {
    var a: App = {
      v: 0,
      cells: [{id: "s", ty: TStr, init: VStr('quote " tab \t')}],
      edges: [],
      root: {id: "t", k: NText('line\nbreak')}
    };
    var bytes = Ser.serializeApp(a);
    assert(bytes.indexOf('\\n') > 0, "newline escaped");
    assert(bytes.indexOf('\\"') > 0, "quote escaped");
    assert(bytes.indexOf('\\t') > 0, "tab escaped");
    assert(bytes.indexOf("\n") == -1, "no raw control byte in output");
    assert(bytes == Ser.serializeApp(a), "escaped bytes stable");
  }

  // Requirement: optional absolute x/y serde round-trips byte-stable and the
  // value survives a parse. A child with x/y emits the fields; one without
  // omits them (backward-compatible — the golden counter stays byte-identical).
  static function posRoundTrip() {
    var a = Fix.counter();
    switch a.root.k {
      case NStack(_, _, kids):
        kids.push({id: "abs", pos: "aZ", k: NText("pinned"), x: 16, y: 24});
      case _:
    }
    var bytes = Ser.serializeApp(a);
    assert(bytes.indexOf('"x":16') > 0, "serialized child carries x");
    assert(bytes.indexOf('"y":24') > 0, "serialized child carries y");

    var back = Parse.parseApp(bytes);
    switch back {
      case PApp(b):
        switch b.root.k {
          case NStack(_, _, kids):
            var abs = kids[kids.length - 1];
            assert(abs.id == "abs", "absolute child id survives parse");
            assert(abs.x == 16, 'x survives parse, got ${abs.x}');
            assert(abs.y == 24, 'y survives parse, got ${abs.y}');
          case _: { assert(false, "counter root is a stack"); }
        }
      case PRefusal(r): { assert(false, 'refused: ${r.render()}'); }
    }

    // Stability: serialize the parsed output again — must be byte-identical.
    var reparsed = Parse.parseApp(bytes);
    switch reparsed {
      case PApp(rb): assert(Ser.serializeApp(rb) == bytes, "x/y bytes stable across re-serialize");
      case PRefusal(r): assert(false, 'reparse refused: ${r.render()}');
    }

    // A child WITHOUT x/y omits both fields (no null, no 0 — absent).
    var plain: App = {
      v: 0, cells: [], edges: [],
      root: {id: "s", k: NStack(DV, Within, [{id: "c", pos: "a0", k: NText("x")}])}
    };
    var plainBytes = Ser.serializeApp(plain);
    assert(plainBytes.indexOf('"x":') == -1, "child without x omits x");
    assert(plainBytes.indexOf('"y":') == -1, "child without y omits y");
  }
}
