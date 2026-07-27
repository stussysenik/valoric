package kernel.ops;

import kernel.canonical.*;
import kernel.ops.Ops;

class TestOps {
  static var passed: Int = 0;
  static var failed: Int = 0;
  static var total: Int = 0;
  static var seed: Int = 99;

  static function assert(cond: Bool, msg: String) {
    total++;
    if (cond) { passed++; } else { failed++; trace('FAIL: $msg'); }
  }

  static function rand(): Int {
    seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return seed;
  }

  static function randInt(max: Int): Int {
    return rand() % max;
  }

  static function randomString(len: Int): String {
    var chars = "abcdefghijklmnopqrstuvwxyz0123456789";
    var buf = new StringBuf();
    for (i in 0...len) buf.addChar(StringTools.fastCodeAt(chars, randInt(chars.length)));
    return buf.toString();
  }

  static function randomJsonValue(depth: Int): kernel.canonical.JsonValue {
    if (depth > 3) {
      var k = randInt(4);
      switch k {
        case 0: return kernel.canonical.JsonValue.nullV();
        case 1: return kernel.canonical.JsonValue.boolV(randInt(2) == 0);
        case 2: return kernel.canonical.JsonValue.intV(randInt(10000));
        case 3: return kernel.canonical.JsonValue.stringV(randomString(randInt(10)));
      }
    }
    var k = randInt(6);
    switch k {
      case 0: return kernel.canonical.JsonValue.nullV();
      case 1: return kernel.canonical.JsonValue.boolV(randInt(2) == 0);
      case 2: return kernel.canonical.JsonValue.intV(randInt(10000) - 5000);
      case 3: return kernel.canonical.JsonValue.stringV(randomString(randInt(10)));
      case 4:
        var a: Array<kernel.canonical.JsonValue> = [];
        var len = randInt(4);
        for (i in 0...len) a.push(randomJsonValue(depth + 1));
        return kernel.canonical.JsonValue.arrayV(a);
      case 5:
        var o: Map<String, kernel.canonical.JsonValue> = new Map<String, kernel.canonical.JsonValue>();
        var count = randInt(3);
        for (i in 0...count) {
          o[randomString(randInt(3) + 1)] = randomJsonValue(depth + 1);
        }
        return kernel.canonical.JsonValue.objectV(o);
    }
    return kernel.canonical.JsonValue.nullV();
  }

  static function testApplyOpThenInvertSpecific() {
    // Set path on empty state: apply then invert restores empty
    var state = JsonValue.objectV(new Map());
    var fwd = [new PatchItem("x", Set, null, JsonValue.intV(42))];
    var inv = [new PatchItem("x", Set, JsonValue.intV(42), JsonValue.nullV())];
    var op = new Op("", "spec", fwd, inv, 0, 0);
    op.id = Ops.opHash(op);

    var applied = Ops.applyOp(state, op);
    assert(applied.oval.get("x").ival == 42, 'set x to 42');

    var restored = Ops.applyOp(applied, Ops.invert(op));
    // After invert, x should be nullV (our undo sets old value back)
    assert(restored.oval.get("x").kind == JNull, 'restored x to null');

    // Set nested path
    var state2 = JsonValue.objectV(new Map());
    state2.oval.set("a", JsonValue.objectV(new Map()));
    state2.oval.get("a").oval.set("b", JsonValue.intV(1));

    var fwd2 = [new PatchItem("a.b", Set, null, JsonValue.intV(99))];
    var inv2 = [new PatchItem("a.b", Set, JsonValue.intV(99), JsonValue.intV(1))];
    var op2 = new Op("", "nested", fwd2, inv2, 0, 0);
    op2.id = Ops.opHash(op2);

    var applied2 = Ops.applyOp(state2, op2);
    assert(applied2.oval.get("a").oval.get("b").ival == 99, 'set a.b to 99');

    var restored2 = Ops.applyOp(applied2, Ops.invert(op2));
    assert(restored2.oval.get("a").oval.get("b").ival == 1, 'restored a.b to 1');
  }

  static function testInvertDouble() {
    var fwd: Array<PatchItem> = [new PatchItem("x", Set, null, kernel.canonical.JsonValue.intV(42))];
    var inv: Array<PatchItem> = [new PatchItem("x", Set, null, kernel.canonical.JsonValue.intV(0))];
    var op = new Op("", "test", fwd, inv, 0, 0);
    op.id = Ops.opHash(op);

    var i1 = Ops.invert(op);
    var i2 = Ops.invert(i1);

    assert(i2.name == "undo:undo:test", 'double invert name: ${i2.name}');
    assert(i2.fwd[0].newV.ival == 42, 'double invert fwd value');
    assert(i2.inv[0].newV.ival == 0, 'double invert inv value');
  }

  static function testOpHashStable() {
    var op = new Op(
      "", "test", 
      [new PatchItem("x", Set, null, kernel.canonical.JsonValue.intV(42))],
      [new PatchItem("x", Set, null, kernel.canonical.JsonValue.intV(0))],
      0, 0
    );

    var h1 = Ops.opHash(op);
    var h2 = Ops.opHash(op);
    var h3 = Ops.opHash(op);

    assert(h1 == h2, 'same op same hash: $h1 == $h2');
    assert(h1 == h3, 'same op same hash 2: $h1 == $h3');
    assert(h1.length > 0, 'hash is non-empty');
  }

  static function testApplyOpOnNullState() {
    var state = kernel.canonical.JsonValue.nullV();
    var fwd: Array<PatchItem> = [new PatchItem("a.b.c", Set, null, kernel.canonical.JsonValue.intV(42))];
    var inv: Array<PatchItem> = [new PatchItem("a.b.c", Set, kernel.canonical.JsonValue.intV(42), kernel.canonical.JsonValue.nullV())];
    var op = new Op("", "nested_set", fwd, inv, 0, 0);
    op.id = Ops.opHash(op);

    var result = Ops.applyOp(state, op);
    assert(result.kind == kernel.canonical.JsonValueKind.JObject, 'result is object');
    assert(result.oval.exists("a"), 'has a');
    assert(result.oval["a"].oval.exists("b"), 'has b');
    assert(result.oval["a"].oval["b"].oval.exists("c"), 'has c');
    assert(result.oval["a"].oval["b"].oval["c"].ival == 42, 'c == 42');
  }

  static function testInsertInArray() {
    var state = kernel.canonical.JsonValue.objectV(new Map<String, kernel.canonical.JsonValue>());
    state.oval["items"] = kernel.canonical.JsonValue.arrayV([
      kernel.canonical.JsonValue.stringV("a"),
      kernel.canonical.JsonValue.stringV("b"),
    ]);

    var fwd: Array<PatchItem> = [new PatchItem("items[1]", Insert, null, kernel.canonical.JsonValue.stringV("x"))];
    var inv: Array<PatchItem> = [new PatchItem("items[1]", Remove, kernel.canonical.JsonValue.stringV("x"), null)];
    var op = new Op("", "insert_test", fwd, inv, 0, 0);
    op.id = Ops.opHash(op);

    var result = Ops.applyOp(state, op);
    var arr = result.oval["items"].aval;
    assert(arr.length == 3, 'length is 3');
    assert(arr[0].sval == "a", 'arr[0] == a');
    assert(arr[1].sval == "x", 'arr[1] == x');
    assert(arr[2].sval == "b", 'arr[2] == b');

    var restored = Ops.applyOp(result, Ops.invert(op));
    var rarr = restored.oval["items"].aval;
    assert(rarr.length == 2, 'restored length 2');
    assert(rarr[0].sval == "a", 'restored[0] == a');
    assert(rarr[1].sval == "b", 'restored[1] == b');
  }

  static function testRemoveFromArray() {
    var state = kernel.canonical.JsonValue.objectV(new Map<String, kernel.canonical.JsonValue>());
    state.oval["items"] = kernel.canonical.JsonValue.arrayV([
      kernel.canonical.JsonValue.stringV("a"),
      kernel.canonical.JsonValue.stringV("b"),
      kernel.canonical.JsonValue.stringV("c"),
    ]);

    var fwd: Array<PatchItem> = [new PatchItem("items[1]", Remove, kernel.canonical.JsonValue.stringV("b"), null)];
    var inv: Array<PatchItem> = [new PatchItem("items[1]", Insert, null, kernel.canonical.JsonValue.stringV("b"))];
    var op = new Op("", "remove_test", fwd, inv, 0, 0);
    op.id = Ops.opHash(op);

    var result = Ops.applyOp(state, op);
    var arr = result.oval["items"].aval;
    assert(arr.length == 2, 'length is 2');
    assert(arr[0].sval == "a", 'arr[0] == a');
    assert(arr[1].sval == "c", 'arr[1] == c');

    var restored = Ops.applyOp(result, Ops.invert(op));
    var rarr = restored.oval["items"].aval;
    assert(rarr.length == 3, 'restored length 3');
    assert(rarr[0].sval == "a", 'restored[0] == a');
    assert(rarr[1].sval == "b", 'restored[1] == b');
    assert(rarr[2].sval == "c", 'restored[2] == c');
  }

  static function testOpHashDifferentOps() {
    var op1 = new Op("", "a", [new PatchItem("x", Set, null, kernel.canonical.JsonValue.intV(1))], [], 0, 0);
    var op2 = new Op("", "b", [new PatchItem("x", Set, null, kernel.canonical.JsonValue.intV(2))], [], 0, 0);

    var h1 = Ops.opHash(op1);
    var h2 = Ops.opHash(op2);

    assert(h1 != h2, 'different ops have different hashes');
  }

  public static function main() {
    testApplyOpThenInvertSpecific();
    testInvertDouble();
    testOpHashStable();
    testApplyOpOnNullState();
    testInsertInArray();
    testRemoveFromArray();
    testOpHashDifferentOps();
    trace('Results: $passed passed, $failed failed out of $total');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
