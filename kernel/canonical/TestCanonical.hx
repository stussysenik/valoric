package kernel.canonical;

import kernel.canonical.*;

class TestCanonical {
  static function main() {
    var passed = 0;
    var failed = 0;

    function assert(cond: Bool, msg: String) {
      if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
    }

    function done() {
      trace('');
      trace('$passed passed, $failed failed');
      if (failed > 0) throw 'TESTS FAILED ($failed failures)';
    }

    function valuesEqual(a: JsonValue, b: JsonValue): Bool {
      return Canonical.serialize(a) == Canonical.serialize(b);
    }

    function obj(): JsonObject {
      var m = new Map<String, JsonValue>();
      m.set("name", new JsonString("test"));
      m.set("count", new JsonInt(42));
      m.set("active", new JsonBool(true));
      m.set("nothing", new JsonNull());
      return new JsonObject(m);
    }

    function arr(): JsonArray {
      return new JsonArray([
        new JsonInt(1),
        new JsonInt(2),
        new JsonInt(3)
      ]);
    }

    function nested(): JsonObject {
      var inner = new Map<String, JsonValue>();
      inner.set("x", new JsonInt(10));
      inner.set("y", new JsonInt(20));
      var m = new Map<String, JsonValue>();
      m.set("pos", new JsonObject(inner));
      m.set("items", new JsonArray([new JsonString("a"), new JsonString("b")]));
      return new JsonObject(m);
    }

    function randValue(depth: Int): JsonValue {
      if (depth <= 0) {
        var r = Std.random(5);
        return switch r {
          case 0: new JsonInt(Std.random(10000) - 5000);
          case 1: new JsonString("str" + Std.string(Std.random(1000)));
          case 2: new JsonBool(Std.random(2) == 0);
          case 3: new JsonNull();
          default: new JsonInt(Std.random(1000));
        }
      }
      var r = Std.random(3);
      if (r == 0) {
        var m = new Map<String, JsonValue>();
        var keyCount = Std.random(5) + 1;
        for (i in 0...keyCount) {
          m.set("k" + i, randValue(depth - 1));
        }
        return new JsonObject(m);
      } else if (r == 1) {
        var items: Array<JsonValue> = [];
        var itemCount = Std.random(5);
        for (i in 0...itemCount) {
          items.push(randValue(depth - 1));
        }
        return new JsonArray(items);
      } else {
        return randValue(0);
      }
    }

    trace("=== canonical round-trip byte identity ===");
    var simple = new JsonString("hello world");
    var serialized = Canonical.serialize(simple);
    var parsed = Canonical.parse(serialized);
    var reserialized = Canonical.serialize(parsed);
    assert(serialized == reserialized, 'simple string round-trip');

    var complete = obj();
    var s2 = Canonical.serialize(complete);
    var p2 = Canonical.parse(s2);
    var r2 = Canonical.serialize(p2);
    assert(s2 == r2, 'object round-trip');

    var arrVal = arr();
    var s3 = Canonical.serialize(arrVal);
    var p3 = Canonical.parse(s3);
    var r3 = Canonical.serialize(p3);
    assert(s3 == r3, 'array round-trip');

    var nestedVal = nested();
    var s4 = Canonical.serialize(nestedVal);
    var p4 = Canonical.parse(s4);
    var r4 = Canonical.serialize(p4);
    assert(s4 == r4, 'nested round-trip');

    trace("=== property-based round-trip (1000 cases) ===");
    for (i in 0...1000) {
      var v = randValue(4);
      var s = Canonical.serialize(v);
      var p = Canonical.parse(s);
      var r = Canonical.serialize(p);
      if (s != r) {
        trace('FAIL: round-trip failure at case $i');
        trace('  original serialized: $s');
        trace('  after parse+serialize: $r');
        failed++;
        break;
      }
      passed++;
    }

    trace("=== float refusal ===");
    try {
      Canonical.parse('{"x": 3.14}');
      trace('FAIL: should have rejected float');
      failed++;
    } catch (ex: String) {
      assert(ex.indexOf("float") >= 0 || ex.indexOf("unrepresentable") >= 0 || ex.indexOf(".") >= 0, 'float refusal message: $ex');
      passed++;
    }

    trace("=== empty values ===");
    var emptyObj = new JsonObject();
    assert(Canonical.serialize(emptyObj) == "{}", 'empty object');
    var emptyArr = new JsonArray();
    assert(Canonical.serialize(emptyArr) == "[]", 'empty array');

    trace("=== key sorting ===");
    var m = new Map<String, JsonValue>();
    m.set("z", new JsonInt(1));
    m.set("a", new JsonInt(2));
    m.set("m", new JsonInt(3));
    var unsortedObj = new JsonObject(m);
    var sorted = Canonical.serialize(unsortedObj);
    assert(sorted == '{"a":2,"m":3,"z":1}', 'key sorting: $sorted');

    trace("=== integers serialize without decimal ===");
    var negInt = new JsonInt(-42);
    assert(Canonical.serialize(negInt) == "-42", 'negative int: ' + Canonical.serialize(negInt));
    var zero = new JsonInt(0);
    assert(Canonical.serialize(zero) == "0", 'zero');
    var bigInt = new JsonInt(123456789);
    assert(Canonical.serialize(bigInt) == "123456789", 'big int');

    done();
  }
}
