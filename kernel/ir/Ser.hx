package kernel.ir;

import kernel.canonical.*;
import kernel.ir.Anim;
import kernel.ir.Ir;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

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
    // Emitted iff the document names a clock: absence is the canonical form,
    // so every clockless fixture keeps the bytes it had before the field.
    if (a.clock != null) m.set("clock", new JsonString(a.clock));
    // Emitted iff the document carries provenance: an original creation has
    // none, so it keeps the bytes it had before the field existed.
    if (a.fork != null) m.set("fork", a.fork);
    return new JsonObject(m);
  }

  // Each origin is emitted iff it is present, so a cell stating init keeps the
  // bytes it had before `from` existed. A cell holding both emits both and gate 1
  // refuses it on the way back in: a lossy emission would hide the defect.
  public static function cellJson(c: Cell): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(c.id));
    m.set("ty", tyJson(c.ty));
    if (c.init != null) m.set("init", valJson(c.init));
    if (c.from != null) m.set("from", exprJson(c.from));
    return new JsonObject(m);
  }

  public static function tyJson(ty: Ty): JsonValue {
    return switch ty {
      case TInt | TStr | TBool: new JsonString(Ir.tyName(ty));
      case TList(of): {
        var m = new Map<String, JsonValue>();
        m.set("t", new JsonString("list"));
        m.set("of", tyJson(of));
        new JsonObject(m);
      }
      case TRec(fields): {
        var sorted = fields.copy();
        sorted.sort((a, b) -> Canonical.compareUtf8(a.name, b.name));
        var m = new Map<String, JsonValue>();
        m.set("t", new JsonString("rec"));
        m.set("fields", new JsonArray([for (f in sorted) fieldJson(f)]));
        new JsonObject(m);
      }
    }
  }

  public static function fieldJson(f: Field): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("name", new JsonString(f.name));
    m.set("ty", tyJson(f.ty));
    return new JsonObject(m);
  }

  public static function valJson(v: Val): JsonValue {
    return switch v {
      case VInt(i): new JsonInt(i);
      case VStr(s): new JsonString(s);
      case VBool(b): new JsonBool(b);
      case VList(of, items): {
        var m = new Map<String, JsonValue>();
        m.set("t", new JsonString("list"));
        m.set("of", tyJson(of));
        m.set("items", new JsonArray([for (item in items) valJson(item)]));
        new JsonObject(m);
      }
      case VRec(fields): {
        var sorted = [for (k in fields.keys()) k];
        sorted.sort(Canonical.compareUtf8);
        var m = new Map<String, JsonValue>();
        m.set("t", new JsonString("rec"));
        m.set("fields", new JsonArray([for (k in sorted) {
          var fm = new Map<String, JsonValue>();
          fm.set("k", new JsonString(k));
          fm.set("v", valJson(fields.get(k)));
          new JsonObject(fm);
        }]));
        new JsonObject(m);
      }
    }
  }

  public static function edgeJson(e: EdgeData): JsonValue {
    var m = new Map<String, JsonValue>();
    switch e.src {
      case SCell(id): m.set("src", new JsonString(id));
      case SField(name): m.set("src", new JsonString("." + name));
    }
    m.set("fn", new JsonString(Ir.fnName(e.fn)));
    m.set("dst", new JsonString(e.dst));
    m.set("slot", new JsonString(Ir.slotName(e.slot)));
    // Emitted iff the edge carries motion: a plain edge keeps the bytes it had
    // before the field existed, so clock goldens are byte-identical.
    if (e.anim != null) m.set("anim", animJson(e.anim));
    return new JsonObject(m);
  }

  static function animJson(a: Anim): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("keys", new JsonArray([for (k in a.keys) keyJson(k)]));
    return new JsonObject(m);
  }

  static function keyJson(k: Key): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("t", new JsonInt(k.t));
    m.set("v", valJson(k.v));
    m.set("ease", easeJson(k.ease));
    return new JsonObject(m);
  }

  static function easeJson(e: Ease): JsonValue {
    switch (e) {
      case ELinear: return new JsonString("linear");
      case EaseIn: return new JsonString("in");
      case EaseOut: return new JsonString("out");
      case EaseInOut: return new JsonString("inOut");
      case ESpring(stiffness, damping):
        // The canonical parser refuses float literals ('float unrepresentable
        // in ledger v0'), so the spring's two physical constants ride as a
        // single comma-joined string and parse back through Std.parseFloat.
        return new JsonString('spring($stiffness,$damping)');
      case EBezier(x1, y1, x2, y2):
        // Same comma-joined law: four coordinates ride as one string.
        return new JsonString('bezier($x1,$y1,$x2,$y2)');
    }
  }

  public static function actJson(a: ActionData): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("a", new JsonString(Ir.actName(a)));
    switch a {
      case ASet(cell, to):
        m.set("cell", new JsonString(cell));
        m.set("to", valJson(to));
      // A cell is the degenerate path, and writes as one: a toggle with no
      // steps keeps the wire form it had before paths widened it.
      case AToggle(path):
        if (path.steps.length == 0) m.set("cell", new JsonString(path.root));
        else m.set("path", pathJson(path));
      case AIncr(cell): m.set("cell", new JsonString(cell));
      case AAppend(list, seq, fields):
        m.set("list", new JsonString(list));
        m.set("seq", new JsonString(seq));
        m.set("fields", new JsonArray([for (f in fields) {
          var fm = new Map<String, JsonValue>();
          fm.set("name", new JsonString(f.name));
          fm.set("from", exprJson(f.from));
          new JsonObject(fm);
        }]));
      case ADrop(list, key):
        m.set("list", new JsonString(list));
        m.set("key", exprJson(key));
      case APatch(path, to):
        m.set("path", pathJson(path));
        m.set("to", valJson(to));
      case AMove(from, to, key, before):
        m.set("from", new JsonString(from));
        m.set("to", new JsonString(to));
        m.set("key", new JsonString(key));
        if (before != null) m.set("before", new JsonString(before));
    }
    return new JsonObject(m);
  }

  static function pathJson(p: Path): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("root", new JsonString(p.root));
    m.set("steps", new JsonArray([for (s in p.steps) stepJson(s)]));
    return new JsonObject(m);
  }

  // One recognised tag per object, and the composite shapes carry their
  // sub-expressions under the keys the path grammar names: l and r for an
  // operator, of for a λ. Canonical.serialize sorts, so no key order is stated
  // here.
  public static function exprJson(x: Expr): JsonValue {
    var m = new Map<String, JsonValue>();
    switch x {
      case XLit(v): m.set("lit", valJson(v));
      case XCell(c): m.set("cell", new JsonString(c));
      case XField(name): m.set("field", new JsonString(name));
      case XBin(op, l, r):
        m.set("op", new JsonString(Ir.binName(op)));
        m.set("l", exprJson(l));
        m.set("r", exprJson(r));
      case XFn(f, of):
        m.set("fn", new JsonString(Ir.fnName(f)));
        m.set("of", exprJson(of));
    }
    return new JsonObject(m);
  }

  static function stepJson(s: Step): JsonValue {
    var m = new Map<String, JsonValue>();
    switch s {
      case PKey(k):
        m.set("k", new JsonString("key"));
        m.set("v", new JsonString(k));
      case PField(name):
        m.set("k", new JsonString("field"));
        m.set("v", new JsonString(name));
      case PRow:
        m.set("k", new JsonString("row"));
        m.set("v", new JsonString(""));
    }
    return new JsonObject(m);
  }

  // Token names, never resolved values; an all-None style has no key at all.
  public static function styleJson(s: Style): Null<JsonValue> {
    var m = new Map<String, JsonValue>();
    switch s.bg { case Some(c): m.set("bg", new JsonString(Scale.paintName(c))); case None: }
    switch s.fg { case Some(c): m.set("fg", new JsonString(Scale.paintName(c))); case None: }
    switch s.border {
      case Some(b):
        var bm = new Map<String, JsonValue>();
        bm.set("w", new JsonString(Scale.strokeName(b.w)));
        bm.set("p", new JsonString(Scale.paintName(b.p)));
        m.set("border", new JsonObject(bm));
      case None:
    }
    switch s.shadow { case Some(e): m.set("shadow", new JsonString(Scale.elevName(e))); case None: }
    switch s.measure { case Some(ms): m.set("measure", new JsonString(Scale.measureName(ms))); case None: }
    switch s.align { case Some(a): m.set("align", new JsonString(Scale.alignName(a))); case None: }
    switch s.family { case Some(f): m.set("family", new JsonString(Scale.familyName(f))); case None: }
    switch s.weight { case Some(w): m.set("weight", new JsonString(Scale.weightName(w))); case None: }
    switch s.track { case Some(t): m.set("track", new JsonString(Scale.trackName(t))); case None: }
    switch s.motion { case Some(mo): m.set("motion", new JsonString(Scale.motionName(mo))); case None: }
    switch s.pad { case Some(r): m.set("pad", new JsonString(Ir.rankName(r))); case None: }
    switch s.radius { case Some(r): m.set("radius", new JsonString(Scale.radiusName(r))); case None: }
    switch s.step { case Some(t): m.set("step", new JsonString(Scale.stepName(t))); case None: }
    var any = false;
    for (_ in m.keys()) any = true;
    return any ? new JsonObject(m) : null;
  }

  public static function nodeJson(n: Node): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(n.id));
    m.set("k", new JsonString(Ir.kindName(n.k)));
    // Emitted iff the node names one: absence is the canonical form, so every
    // roleless document keeps the bytes it had before the field.
    if (!n.role.match(RNone)) m.set("role", new JsonString(Ir.roleName(n.role)));
    var sj = styleJson(n.style);
    if (sj != null) m.set("style", sj);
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
      case NEach(src, kids):
        m.set("src", new JsonString(src));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NImg(src, alt):
        m.set("src", new JsonString(src));
        m.set("alt", new JsonString(alt));
      case NGrid(cols, gap, kids):
        m.set("cols", new JsonString(Ir.colsName(cols)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NScreen(at, kids):
        m.set("at", new JsonString(at));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NCheckout(label, list):
        m.set("label", new JsonString(label));
        m.set("list", new JsonString(list));
    }
    return new JsonObject(m);
  }

  public static function childJson(e: ChildEntry): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(e.id));
    m.set("pos", new JsonString(e.pos));
    if (e.x != null) m.set("x", new JsonInt(e.x));
    if (e.y != null) m.set("y", new JsonInt(e.y));
    if (e.w != null) m.set("w", new JsonInt(e.w));
    if (e.h != null) m.set("h", new JsonInt(e.h));
    m.set("k", new JsonString(Ir.kindName(e.k)));
    if (!e.role.match(RNone)) m.set("role", new JsonString(Ir.roleName(e.role)));
    var sj = styleJson(e.style);
    if (sj != null) m.set("style", sj);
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
      case NEach(src, kids):
        m.set("src", new JsonString(src));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NImg(src, alt):
        m.set("src", new JsonString(src));
        m.set("alt", new JsonString(alt));
      case NGrid(cols, gap, kids):
        m.set("cols", new JsonString(Ir.colsName(cols)));
        m.set("gap", new JsonString(Ir.rankName(gap)));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NScreen(at, kids):
        m.set("at", new JsonString(at));
        var sorted = kids.copy();
        sorted.sort(function(a, b) return Reflect.compare(a.pos, b.pos));
        m.set("kids", new JsonArray([for (kid in sorted) childJson(kid)]));
      case NCheckout(label, list):
        m.set("label", new JsonString(label));
        m.set("list", new JsonString(list));
    }
    return new JsonObject(m);
  }
}
