package kernel.canonical;

class JsonValue {
  public var kind(default, null): JsonValueKind;
  public function new(kind: JsonValueKind) { this.kind = kind; }
  public function toString(): String { return Canonical.serialize(this); }
  public function equals(other: JsonValue): Bool {
    return Canonical.serialize(this) == Canonical.serialize(other);
  }

  public var bval(get, never): Bool;
  function get_bval(): Bool { return (cast this: JsonBool).b; }

  public var ival(get, never): Int;
  function get_ival(): Int { return (cast this: JsonInt).n; }

  public var sval(get, never): String;
  function get_sval(): String { return (cast this: JsonString).s; }

  public var aval(get, never): Array<JsonValue>;
  function get_aval(): Array<JsonValue> { return (cast this: JsonArray).items; }

  public var oval(get, never): Map<String, JsonValue>;
  function get_oval(): Map<String, JsonValue> { return (cast this: JsonObject).map; }

  public static function nullV(): JsonValue { return new JsonNull(); }
  public static function boolV(b: Bool): JsonValue { return new JsonBool(b); }
  public static function intV(i: Int): JsonValue { return new JsonInt(i); }
  public static function stringV(s: String): JsonValue { return new JsonString(s); }
  public static function arrayV(a: Array<JsonValue>): JsonValue { return new JsonArray(a); }
  public static function objectV(o: Map<String, JsonValue>): JsonValue { return new JsonObject(o); }
}
