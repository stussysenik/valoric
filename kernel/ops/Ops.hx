package kernel.ops;

import kernel.canonical.*;
import kernel.events.Event;

enum PatchVerb { Set; Insert; Remove; }

class PatchItem {
  public var path: String;
  public var verb: PatchVerb;
  public var oldV: Null<JsonValue>;
  public var newV: Null<JsonValue>;

  public function new(path: String, verb: PatchVerb, oldV: Null<JsonValue>, newV: Null<JsonValue>) {
    this.path = path;
    this.verb = verb;
    this.oldV = oldV;
    this.newV = newV;
  }
}

class Op {
  public var id: String;
  public var name: String;
  public var fwd: Array<PatchItem>;
  public var inv: Array<PatchItem>;
  public var from: Int;
  public var to: Int;

  public function new(id: String, name: String, fwd: Array<PatchItem>, inv: Array<PatchItem>, from: Int, to: Int) {
    this.id = id;
    this.name = name;
    this.fwd = fwd;
    this.inv = inv;
    this.from = from;
    this.to = to;
  }
}

class Ops {
  public static function applyOp(state: JsonValue, op: Op): JsonValue {
    var s = deepClone(state);
    if (s.kind == JNull) s = JsonValue.objectV(new Map());
    for (patch in op.fwd) {
      switch patch.verb {
        case Set: navigateSet(s, patch.path, patch.newV);
        case Insert: navigateInsert(s, patch.path, patch.newV);
        case Remove: navigateRemove(s, patch.path);
      }
    }
    return s;
  }

  public static function invert(op: Op): Op {
    return new Op(op.id, "undo:" + op.name, op.inv.copy(), op.fwd.copy(), op.from, op.to);
  }

  public static function opHash(op: Op): String {
    var o: Map<String, JsonValue> = new Map<String, JsonValue>();
    o.set("name", new JsonString(op.name));
    o.set("fwd", patchArrayToJson(op.fwd));
    o.set("inv", patchArrayToJson(op.inv));
    o.set("from", new JsonInt(op.from));
    o.set("to", new JsonInt(op.to));
    o.set("id", new JsonString(""));
    return haxe.crypto.Sha256.encode(Canonical.serialize(new JsonObject(o)));
  }

  public static function coalesce(events: Array<Event>): Array<Op> {
    if (events.length == 0) return [];

    var ops: Array<Op> = [];
    var group: Array<Event> = [events[0]];
    var prev = events[0];

    for (i in 1...events.length) {
      var e = events[i];
      var close = false;
      if (e.k == Mark) close = true;
      else if (e.w != prev.w) close = true;
      else if (e.k != prev.k) close = true;
      else if (eventPath(e) != eventPath(prev)) close = true;
      else if (e.t - prev.t > 12) close = true;

      if (close) {
        ops.push(makeOpFromGroup(group));
        group = [e];
      } else {
        group.push(e);
      }
      prev = e;
    }
    if (group.length > 0) ops.push(makeOpFromGroup(group));
    return ops;
  }

  static function makeOpFromGroup(group: Array<Event>): Op {
    var first = group[0];
    var last = group[group.length - 1];
    var path = eventPath(first);
    var name = switch first.k {
      case Key: 'key:"$path"';
      case Pointer: 'pointer:"$path"';
      case Struct: 'struct:"$path"';
      case Mark: "mark";
      case Accept: "accept";
      case Reject: "reject";
    };

    var fwd: Array<PatchItem> = [];
    var inv: Array<PatchItem> = [];

    if ((first.k == Key || first.k == Struct) && path != null && path != "") {
      var fval = eventField(first, "f");
      var tval = eventField(last, "t");
      if (tval != null) fwd.push(new PatchItem(path, Set, null, tval));
      if (fval != null) inv.push(new PatchItem(path, Set, null, fval));
    } else if (first.k == Mark) {
      fwd.push(new PatchItem("", Set, null, JsonValue.boolV(true)));
      inv.push(new PatchItem("", Set, null, JsonValue.nullV()));
    }

    var op = new Op("", name, fwd, inv, first.i, last.i);
    op.id = opHash(op);
    return op;
  }

  static function eventPath(e: Event): String {
    if (e.p.kind == JObject && e.p.oval.exists("p")) {
      return e.p.oval.get("p").sval;
    }
    return "";
  }

  static function eventField(e: Event, field: String): Null<JsonValue> {
    if (e.p.kind == JObject && e.p.oval.exists(field)) {
      return e.p.oval.get(field);
    }
    return null;
  }

  static function patchArrayToJson(items: Array<PatchItem>): JsonValue {
    var arr: Array<JsonValue> = [];
    for (p in items) {
      var o: Map<String, JsonValue> = new Map<String, JsonValue>();
      o.set("path", new JsonString(p.path));
      o.set("verb", new JsonString(switch p.verb { case Set: "Set"; case Insert: "Insert"; case Remove: "Remove"; }));
      if (p.oldV != null) o.set("oldV", p.oldV);
      else o.set("oldV", JsonValue.nullV());
      if (p.newV != null) o.set("newV", p.newV);
      else o.set("newV", JsonValue.nullV());
      arr.push(new JsonObject(o));
    }
    return new JsonArray(arr);
  }

  static function parsePath(path: String): Array<{key: String, idx: Null<Int>}> {
    var segs: Array<{key: String, idx: Null<Int>}> = [];
    var parts = path.split(".");
    for (part in parts) {
      var lb = part.indexOf("[");
      if (lb == -1) {
        segs.push({key: part, idx: null});
      } else {
        var rb = part.indexOf("]", lb);
        segs.push({key: part.substr(0, lb), idx: Std.parseInt(part.substr(lb + 1, rb - lb - 1))});
      }
    }
    return segs;
  }

  static function ensureObject(v: JsonValue): JsonValue {
    if (v.kind == JNull) return JsonValue.objectV(new Map());
    return v;
  }

  static function navigateSet(root: JsonValue, path: String, val: JsonValue): Void {
    var segs = parsePath(path);
    var cur = ensureObject(root);
    for (i in 0...segs.length) {
      var seg = segs[i];
      var last = (i == segs.length - 1);
      if (cur.kind != JObject) throw 'cannot navigate through non-object at "${seg.key}"';
      if (last) {
        cur.oval.set(seg.key, val);
        return;
      }
      if (seg.idx != null) {
        if (!cur.oval.exists(seg.key)) cur.oval.set(seg.key, JsonValue.arrayV([]));
        var arr = cur.oval.get(seg.key);
        if (arr.kind != JArray) throw 'expected array at "${seg.key}"';
        while (arr.aval.length <= seg.idx) arr.aval.push(JsonValue.nullV());
        cur = arr.aval[seg.idx];
      } else {
        if (!cur.oval.exists(seg.key)) cur.oval.set(seg.key, JsonValue.objectV(new Map()));
        cur = cur.oval.get(seg.key);
      }
    }
  }

  static function navigateInsert(root: JsonValue, path: String, val: JsonValue): Void {
    var segs = parsePath(path);
    if (segs.length < 1) throw 'empty insert path';
    var cur = ensureObject(root);
    for (i in 0...segs.length) {
      var seg = segs[i];
      var last = (i == segs.length - 1);
      if (cur.kind != JObject) throw 'cannot navigate through non-object';
      if (last) {
        if (seg.idx == null) throw 'insert requires array index';
        if (!cur.oval.exists(seg.key)) cur.oval.set(seg.key, JsonValue.arrayV([]));
        var arr = cur.oval.get(seg.key);
        if (arr.kind != JArray) throw 'expected array at "${seg.key}"';
        if (seg.idx >= arr.aval.length) arr.aval.push(val);
        else arr.aval.insert(seg.idx, val);
        return;
      }
      if (!cur.oval.exists(seg.key)) cur.oval.set(seg.key, JsonValue.arrayV([]));
      var child = cur.oval.get(seg.key);
      if (seg.idx != null) {
        if (child.kind != JArray) throw 'expected array at "${seg.key}"';
        while (child.aval.length <= seg.idx) child.aval.push(JsonValue.nullV());
        cur = child.aval[seg.idx];
      } else {
        cur = child;
      }
    }
  }

  static function navigateRemove(root: JsonValue, path: String): Void {
    var segs = parsePath(path);
    if (segs.length < 1) throw 'empty remove path';
    var parentSegs = segs.slice(0, segs.length - 1);
    var lastSeg = segs[segs.length - 1];
    var cur = ensureObject(root);
    for (i in 0...parentSegs.length) {
      var seg = parentSegs[i];
      if (cur.kind != JObject) throw 'cannot navigate through non-object';
      if (!cur.oval.exists(seg.key)) throw 'key not found: "${seg.key}"';
      var child = cur.oval.get(seg.key);
      if (seg.idx != null) {
        if (child.kind != JArray) throw 'expected array at "${seg.key}"';
        cur = child.aval[seg.idx];
      } else {
        cur = child;
      }
    }
    if (cur.kind != JObject) throw 'expected object for remove';
    if (lastSeg.idx != null) {
      if (!cur.oval.exists(lastSeg.key)) throw 'key not found: "${lastSeg.key}"';
      var arr = cur.oval.get(lastSeg.key);
      if (arr.kind != JArray) throw 'expected array at "${lastSeg.key}"';
      arr.aval.splice(lastSeg.idx, 1);
    } else {
      cur.oval.remove(lastSeg.key);
    }
  }

  static function deepClone(v: JsonValue): JsonValue {
    return switch (v.kind) {
      case JNull: JsonValue.nullV();
      case JBool: JsonValue.boolV(v.bval);
      case JInt: JsonValue.intV(v.ival);
      case JString: JsonValue.stringV(v.sval);
      case JArray: {
        var a: Array<JsonValue> = [];
        for (item in v.aval) a.push(deepClone(item));
        JsonValue.arrayV(a);
      }
      case JObject: {
        var o: Map<String, JsonValue> = new Map<String, JsonValue>();
        for (k in v.oval.keys()) o.set(k, deepClone(v.oval.get(k)));
        JsonValue.objectV(o);
      }
    }
  }
}
