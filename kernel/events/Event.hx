package kernel.events;

import kernel.canonical.*;

class Event {
  public var i: Int;
  public var t: Int;
  public var w: Writer;
  public var k: EventKind;
  public var p: JsonValue;

  public function new(i: Int, t: Int, w: Writer, k: EventKind, p: JsonValue) {
    this.i = i; this.t = t; this.w = w; this.k = k; this.p = p;
  }

  public function toString(): String {
    return Canonical.serialize(toJson());
  }

  public function toJson(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("i", new JsonInt(i));
    m.set("t", new JsonInt(t));
    m.set("w", new JsonString(writerName(w)));
    m.set("k", new JsonString(kindName(k)));
    m.set("p", p);
    return new JsonObject(m);
  }

  public static function writerName(w: Writer): String {
    return switch w {
      case Human: "human";
      case Golem: "golem";
      case Import: "import";
    }
  }

  public static function kindName(k: EventKind): String {
    return switch k {
      case Key: "key";
      case Pointer: "pointer";
      case Struct: "struct";
      case Mark: "mark";
      case Accept: "accept";
      case Reject: "reject";
    }
  }

  public static function parseWriter(s: String): Writer {
    return switch s {
      case "human": Human;
      case "golem": Golem;
      case "import": Import;
      default: throw 'unknown writer: $s';
    }
  }

  public static function parseKind(s: String): EventKind {
    return switch s {
      case "key": Key;
      case "pointer": Pointer;
      case "struct": Struct;
      case "mark": Mark;
      case "accept": Accept;
      case "reject": Reject;
      default: throw 'unknown event kind: $s';
    }
  }
}
