package ui;

import kernel.canonical.*;
import kernel.ir.*;
import kernel.ir.Ir;
import kernel.eval.Eval;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import ui.Hist.Doc;

typedef ValoricMeta = {
  name: String,
  created: Float,
  saved: Float
};

typedef ValoricDoc = {
  ir: String,
  ledger: LedgerData
};

typedef ValoricFile = {
  v: String,
  meta: ValoricMeta,
  doc: ValoricDoc
};

typedef LedgerData = {
  genesis: JsonValue,
  versions: Array<Version>,
  ops: Array<Op>,
  head: String,
  tip: String
};

enum Loaded {
  LDoc(rt: Rt, hist: Hist, meta: ValoricMeta);
  LRefusal(r: Refusal);
}

class File {
  public static final VERSION = "1.0.0";

  public static function serialize(rt: Rt, hist: Hist, meta: ValoricMeta): ValoricFile {
    return {
      v: VERSION,
      meta: meta,
      doc: {
        ir: Ser.serializeApp(rt.app),
        ledger: {
          genesis: hist.genesis,
          versions: hist.versions,
          ops: hist.ops,
          head: hist.head,
          tip: hist.tip
        }
      }
    };
  }

  public static function toString(f: ValoricFile): String {
    var doc = fileDoc(f);
    return Canonical.serialize(doc);
  }

  public static function load(s: String): Loaded {
    var doc: JsonValue;
    try {
      doc = Canonical.parse(s);
    } catch (e: String) {
      return LRefusal({gate: G1Shape, path: "$", msg: 'not valid canonical JSON: $e'});
    }

    var v = fieldString(doc, "v");
    if (v == null)
      return LRefusal({gate: G1Shape, path: "v", msg: 'missing field "v"'});
    if (v != VERSION)
      return LRefusal({gate: G1Shape, path: "v", msg: 'unsupported version "$v" (expected $VERSION)'});

    var metaJson = fieldObject(doc, "meta");
    if (metaJson == null)
      return LRefusal({gate: G1Shape, path: "meta", msg: 'missing field "meta"'});
    var meta: ValoricMeta = {
      name: fieldString(metaJson, "name"),
      created: fieldFloat(metaJson, "created"),
      saved: fieldFloat(metaJson, "saved")
    };
    if (meta.name == null)
      return LRefusal({gate: G1Shape, path: "meta.name", msg: 'missing field "meta.name"'});

    var docField = fieldObject(doc, "doc");
    if (docField == null)
      return LRefusal({gate: G1Shape, path: "doc", msg: 'missing field "doc"'});

    var ir = fieldString(docField, "ir");
    if (ir == null)
      return LRefusal({gate: G1Shape, path: "doc.ir", msg: 'missing field "doc.ir"'});

    var ledger = fieldObject(docField, "ledger");
    if (ledger == null)
      return LRefusal({gate: G1Shape, path: "doc.ledger", msg: 'missing field "doc.ledger"'});

    var genesis = fieldValue(ledger, "genesis");
    if (genesis == null)
      return LRefusal({gate: G1Shape, path: "doc.ledger.genesis", msg: 'missing field "doc.ledger.genesis"'});
    var versions = parseVersions(fieldArray(ledger, "versions"));
    if (versions == null)
      return LRefusal({gate: G1Shape, path: "doc.ledger.versions", msg: 'missing or invalid field "doc.ledger.versions"'});
    var ops = parseOps(fieldArray(ledger, "ops"));
    if (ops == null)
      return LRefusal({gate: G1Shape, path: "doc.ledger.ops", msg: 'missing or invalid field "doc.ledger.ops"'});
    var head = fieldString(ledger, "head");
    if (head == null)
      return LRefusal({gate: G1Shape, path: "doc.ledger.head", msg: 'missing field "doc.ledger.head"'});
    var tip = fieldString(ledger, "tip");
    if (tip == null) tip = "";

    switch Parse.parseApp(ir) {
      case PRefusal(r): return LRefusal(r);
      case PApp(app):
        var rt = Eval.init(app);
        var hist: Hist = {
          genesis: genesis,
          versions: versions,
          ops: ops,
          head: head,
          cur: Ledger.state(genesis, versions, ops, head).state,
          tip: tip
        };
        var expected = Ser.serializeApp(rt.app);
        var folded = Ledger.state(genesis, versions, ops, head).state;
        var foldedIr = (folded != null && folded.kind == JObject) ? folded.oval.get("app") : null;
        var foldedStr = (foldedIr != null && foldedIr.kind == JString) ? foldedIr.sval : null;
        if (foldedStr != null && foldedStr != expected)
          return LRefusal({gate: Gate.G2Graph, path: "doc.ledger", msg: 'ledger folds to a document that does not match doc.ir'});
        return LDoc(rt, hist, meta);
    }
  }

  static function parseVersions(a: Null<JsonValue>): Null<Array<Version>> {
    if (a == null || a.kind != JArray) return null;
    var arr: JsonArray = cast a;
    var out = [];
    for (item in arr.items) {
      if (item.kind != JObject) return null;
      var o: JsonObject = cast item;
      var v = strField(o, "v");
      var parents = strArrayField(o, "parents");
      var ops = strArrayField(o, "ops");
      if (v == null || parents == null || ops == null) return null;
      out.push(new Version(v, parents, ops));
    }
    return out;
  }

  static function parseOps(a: Null<JsonValue>): Null<Array<Op>> {
    if (a == null || a.kind != JArray) return null;
    var arr: JsonArray = cast a;
    var out = [];
    for (item in arr.items) {
      var op = parseOp(item);
      if (op == null) return null;
      out.push(op);
    }
    return out;
  }

  static function parseOp(v: JsonValue): Null<Op> {
    if (v.kind != JObject) return null;
    var o: JsonObject = cast v;
    var id = strField(o, "id");
    var name = strField(o, "name");
    var fwd = parsePatches(fieldValue(o, "fwd"));
    var inv = parsePatches(fieldValue(o, "inv"));
    var from = intField(o, "from");
    var to = intField(o, "to");
    if (id == null || name == null || fwd == null || inv == null || from == null || to == null) return null;
    return new Op(id, name, fwd, inv, from, to);
  }

  static function parsePatches(a: Null<JsonValue>): Null<Array<PatchItem>> {
    if (a == null || a.kind != JArray) return null;
    var arr: JsonArray = cast a;
    var out = [];
    for (item in arr.items) {
      if (item.kind != JObject) return null;
      var o: JsonObject = cast item;
      var path = strField(o, "path");
      var verbStr = strField(o, "verb");
      var oldV = fieldValue(o, "oldV");
      var newV = fieldValue(o, "newV");
      if (path == null || verbStr == null) return null;
      var verb = parseVerb(verbStr);
      if (verb == null) return null;
      out.push(new PatchItem(path, verb, oldV, newV));
    }
    return out;
  }

  static function parseVerb(s: String): Null<PatchVerb> {
    return switch s {
      case "Set": Set;
      case "Insert": Insert;
      case "Remove": Remove;
      case _: null;
    };
  }

  // --- serialization of a ValoricFile to JsonValue -------------------------

  static function fileDoc(f: ValoricFile): JsonValue {
    var ledger = new Map<String, JsonValue>();
    ledger.set("genesis", f.doc.ledger.genesis);
    ledger.set("versions", JsonValue.arrayV([for (v in f.doc.ledger.versions) versionJson(v)]));
    ledger.set("ops", JsonValue.arrayV([for (o in f.doc.ledger.ops) opJson(o)]));
    ledger.set("head", JsonValue.stringV(f.doc.ledger.head));
    ledger.set("tip", JsonValue.stringV(f.doc.ledger.tip));

    var doc = new Map<String, JsonValue>();
    doc.set("ir", JsonValue.stringV(f.doc.ir));
    doc.set("ledger", JsonValue.objectV(ledger));

    var meta = new Map<String, JsonValue>();
    meta.set("name", JsonValue.stringV(f.meta.name));
    meta.set("created", JsonValue.intV(Std.int(f.meta.created)));
    meta.set("saved", JsonValue.intV(Std.int(f.meta.saved)));

    var root = new Map<String, JsonValue>();
    root.set("v", JsonValue.stringV(f.v));
    root.set("meta", JsonValue.objectV(meta));
    root.set("doc", JsonValue.objectV(doc));
    return JsonValue.objectV(root);
  }

  static function versionJson(v: Version): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("v", JsonValue.stringV(v.v));
    m.set("parents", JsonValue.arrayV([for (p in v.parents) JsonValue.stringV(p)]));
    m.set("ops", JsonValue.arrayV([for (o in v.ops) JsonValue.stringV(o)]));
    return JsonValue.objectV(m);
  }

  static function opJson(op: Op): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", JsonValue.stringV(op.id));
    m.set("name", JsonValue.stringV(op.name));
    m.set("fwd", JsonValue.arrayV([for (p in op.fwd) patchJson(p)]));
    m.set("inv", JsonValue.arrayV([for (p in op.inv) patchJson(p)]));
    m.set("from", JsonValue.intV(op.from));
    m.set("to", JsonValue.intV(op.to));
    return JsonValue.objectV(m);
  }

  static function patchJson(p: PatchItem): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("path", JsonValue.stringV(p.path));
    m.set("verb", JsonValue.stringV(switch p.verb {
      case Set: "Set"; case Insert: "Insert"; case Remove: "Remove";
    }));
    m.set("oldV", p.oldV == null ? JsonValue.nullV() : p.oldV);
    m.set("newV", p.newV == null ? JsonValue.nullV() : p.newV);
    return JsonValue.objectV(m);
  }

  // --- JSON field accessors ------------------------------------------------

  static function fieldValue(v: JsonValue, key: String): Null<JsonValue> {
    if (v == null || v.kind != JObject) return null;
    var o: JsonObject = cast v;
    var c = o.oval.get(key);
    return c;
  }

  static function fieldString(v: JsonValue, key: String): Null<String> {
    var c = fieldValue(v, key);
    if (c == null || c.kind != JString) return null;
    return c.sval;
  }

  static function fieldObject(v: JsonValue, key: String): Null<JsonValue> {
    var c = fieldValue(v, key);
    if (c == null || c.kind != JObject) return null;
    return c;
  }

  static function fieldArray(v: JsonValue, key: String): Null<JsonValue> {
    var c = fieldValue(v, key);
    if (c == null || c.kind != JArray) return null;
    return c;
  }

  static function fieldFloat(v: JsonValue, key: String): Float {
    var c = fieldValue(v, key);
    if (c == null || c.kind != JInt) return 0.0;
    return c.ival;
  }

  static function strField(o: JsonObject, key: String): Null<String> {
    var c = o.oval.get(key);
    if (c == null || c.kind != JString) return null;
    return c.sval;
  }

  static function intField(o: JsonObject, key: String): Null<Int> {
    var c = o.oval.get(key);
    if (c == null || c.kind != JInt) return null;
    return c.ival;
  }

  static function strArrayField(o: JsonObject, key: String): Null<Array<String>> {
    var c = o.oval.get(key);
    if (c == null || c.kind != JArray) return null;
    var arr: JsonArray = cast c;
    var out = [];
    for (item in arr.items) {
      if (item.kind != JString) return null;
      out.push(item.sval);
    }
    return out;
  }
}
