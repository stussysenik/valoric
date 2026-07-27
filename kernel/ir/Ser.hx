package kernel.ir;

import kernel.canonical.*;
import kernel.ir.Ir;

// Canonical emission. Key order is irrelevant here: Canonical.serialize sorts.
class Ser {
  public static function serializeApp(a: App): String {
    return Canonical.serialize(appJson(a));
  }

  public static function appJson(a: App): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("v", new JsonInt(a.v));
    m.set("cells", new JsonArray([for (c in a.cells) cellJson(c)]));
    m.set("edges", new JsonArray([for (e in a.edges) edgeJson(e)]));
    m.set("root", nodeJson(a.root));
    return new JsonObject(m);
  }

  public static function cellJson(c: Cell): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(c.id));
    m.set("ty", new JsonString(Ir.tyName(c.ty)));
    m.set("init", valJson(c.init));
    return new JsonObject(m);
  }

  public static function valJson(v: Val): JsonValue {
    return switch v {
      case VInt(i): new JsonInt(i);
      case VStr(s): new JsonString(s);
      case VBool(b): new JsonBool(b);
    }
  }

  public static function edgeJson(e: EdgeData): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("src", new JsonString(e.src));
    m.set("fn", new JsonString(Ir.fnName(e.fn)));
    m.set("dst", new JsonString(e.dst));
    m.set("slot", new JsonString(Ir.slotName(e.slot)));
    return new JsonObject(m);
  }

  public static function actJson(a: ActionData): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("a", new JsonString(Ir.actName(a)));
    switch a {
      case ASet(cell, to):
        m.set("cell", new JsonString(cell));
        m.set("to", valJson(to));
      case AToggle(cell): m.set("cell", new JsonString(cell));
      case AIncr(cell): m.set("cell", new JsonString(cell));
    }
    return new JsonObject(m);
  }

  public static function nodeJson(n: Node): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(n.id));
    m.set("k", new JsonString(Ir.kindName(n.k)));
    switch n.k {
      case NStack(dir, gap, kids):
        m.set("dir", new JsonString(Ir.dirName(dir)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NText(content):
        m.set("content", new JsonString(content));
      case NButton(label, act):
        m.set("label", new JsonString(label));
        m.set("act", actJson(act));
      case NInput(cell, placeholder):
        m.set("cell", new JsonString(cell));
        m.set("placeholder", new JsonString(placeholder));
    }
    return new JsonObject(m);
  }

  public static function childJson(e: ChildEntry): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(e.id));
    m.set("pos", new JsonString(e.pos));
    m.set("k", new JsonString(Ir.kindName(e.k)));
    switch e.k {
      case NStack(dir, gap, kids):
        m.set("dir", new JsonString(Ir.dirName(dir)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NText(content):
        m.set("content", new JsonString(content));
      case NButton(label, act):
        m.set("label", new JsonString(label));
        m.set("act", actJson(act));
      case NInput(cell, placeholder):
        m.set("cell", new JsonString(cell));
        m.set("placeholder", new JsonString(placeholder));
    }
    return new JsonObject(m);
  }
}
