package sync;

import kernel.canonical.*;
import kernel.events.Event;
import kernel.ledger.Ledger;
import kernel.ops.Ops;

// The wire vocabulary: five closed record shapes carrying ledger records.
// Bytes are canonical JSON from kernel/canonical — this module adds no
// serializer. The grammar is closed: an unknown key, a missing key, a wrong
// shape or a non-integer number is a path-qualified refusal, thrown as
// "<path>: <why>". A per-writer counter map has no shape here, so a vector
// clock is unrepresentable by grammar rather than by convention.

interface Rec {
  function json(): JsonValue;
}

class Offer implements Rec {
  public var c: String;
  public var leaves: Array<String>;

  public function new(c: String, leaves: Array<String>) {
    this.c = c;
    this.leaves = leaves;
  }

  public function json(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("c", new JsonString(c));
    m.set("leaves", Wire.strs(leaves));
    return new JsonObject(m);
  }

  public static function of(j: JsonValue, path: String): Offer {
    var m = Wire.obj(j, path, ["c", "leaves"], []);
    return new Offer(Wire.str(m.get("c"), Wire.at(path, "c")),
                     Wire.hashes(m.get("leaves"), Wire.at(path, "leaves")));
  }
}

class OfferAck implements Rec {
  public var need: Array<String>;
  public var have: Array<String>;
  public var head: Null<String>;

  public function new(need: Array<String>, have: Array<String>, head: Null<String>) {
    this.need = need;
    this.have = have;
    this.head = head;
  }

  public function json(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("need", Wire.strs(need));
    m.set("have", Wire.strs(have));
    if (head != null) m.set("head", new JsonString(head));
    return new JsonObject(m);
  }

  public static function of(j: JsonValue, path: String): OfferAck {
    var m = Wire.obj(j, path, ["need", "have"], ["head"]);
    var h = m.get("head");
    return new OfferAck(Wire.hashes(m.get("need"), Wire.at(path, "need")),
                        Wire.hashes(m.get("have"), Wire.at(path, "have")),
                        h == null ? null : Wire.str(h, Wire.at(path, "head")));
  }
}

class Pack implements Rec {
  public var v: Version;
  public var ops: Array<Op>;
  public var ev: Array<Event>;

  public function new(v: Version, ops: Array<Op>, ev: Array<Event>) {
    this.v = v;
    this.ops = ops;
    this.ev = ev;
  }

  public function json(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("v", v.toJson());
    m.set("ops", new JsonArray([for (o in ops) Wire.opJson(o)]));
    m.set("ev", new JsonArray([for (e in ev) e.toJson()]));
    return new JsonObject(m);
  }

  public static function of(j: JsonValue, path: String): Pack {
    var m = Wire.obj(j, path, ["v", "ops", "ev"], []);
    var op = Wire.at(path, "ops");
    var ev = Wire.at(path, "ev");
    return new Pack(Wire.ver(m.get("v"), Wire.at(path, "v")),
                    [for (i => o in Wire.arr(m.get("ops"), op)) Wire.op(o, Wire.ix(op, i))],
                    [for (i => e in Wire.arr(m.get("ev"), ev)) Wire.evt(e, Wire.ix(ev, i))]);
  }
}

class Send implements Rec {
  public var c: String;
  public var head: Null<String>;
  public var packs: Array<Pack>;

  public function new(c: String, head: Null<String>, packs: Array<Pack>) {
    this.c = c;
    this.head = head;
    this.packs = packs;
  }

  public function json(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("c", new JsonString(c));
    if (head != null) m.set("head", new JsonString(head));
    m.set("packs", new JsonArray([for (p in packs) p.json()]));
    return new JsonObject(m);
  }

  public static function of(j: JsonValue, path: String): Send {
    var m = Wire.obj(j, path, ["c", "packs"], ["head"]);
    var h = m.get("head");
    var ps = Wire.at(path, "packs");
    return new Send(Wire.str(m.get("c"), Wire.at(path, "c")),
                    h == null ? null : Wire.str(h, Wire.at(path, "head")),
                    [for (i => p in Wire.arr(m.get("packs"), ps)) Pack.of(p, Wire.ix(ps, i))]);
  }
}

class Refusal implements Rec {
  public var h: String;
  public var reason: String;

  public function new(h: String, reason: String) {
    this.h = h;
    this.reason = reason;
  }

  public function json(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("h", new JsonString(h));
    m.set("reason", new JsonString(reason));
    return new JsonObject(m);
  }

  public static function of(j: JsonValue, path: String): Refusal {
    var m = Wire.obj(j, path, ["h", "reason"], []);
    return new Refusal(Wire.str(m.get("h"), Wire.at(path, "h")),
                       Wire.str(m.get("reason"), Wire.at(path, "reason")));
  }
}

class SendAck implements Rec {
  public var stored: Array<String>;
  public var refused: Array<Refusal>;

  public function new(stored: Array<String>, refused: Array<Refusal>) {
    this.stored = stored;
    this.refused = refused;
  }

  public function json(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("stored", Wire.strs(stored));
    m.set("refused", new JsonArray([for (r in refused) r.json()]));
    return new JsonObject(m);
  }

  public static function of(j: JsonValue, path: String): SendAck {
    var m = Wire.obj(j, path, ["stored", "refused"], []);
    var rs = Wire.at(path, "refused");
    return new SendAck(Wire.hashes(m.get("stored"), Wire.at(path, "stored")),
                       [for (i => r in Wire.arr(m.get("refused"), rs)) Refusal.of(r, Wire.ix(rs, i))]);
  }
}

class Wire {
  public static function ser(r: Rec): String {
    return Canonical.serialize(r.json());
  }

  // Paths read as the spec's refusal reasons: packs[3].v.parents[0].
  public static function at(path: String, k: String): String {
    return path == "" ? k : path + "." + k;
  }

  public static function ix(path: String, i: Int): String {
    return path + "[" + i + "]";
  }

  public static function obj(j: JsonValue, path: String, req: Array<String>, opt: Array<String>): Map<String, JsonValue> {
    if (j.kind != JObject) throw '$path: expected object';
    var m = j.oval;
    for (k in m.keys()) {
      if (req.indexOf(k) < 0 && opt.indexOf(k) < 0) throw '${at(path, k)}: unknown key';
    }
    for (k in req) if (!m.exists(k)) throw '$path: missing key "$k"';
    return m;
  }

  public static function arr(j: JsonValue, path: String): Array<JsonValue> {
    if (j.kind != JArray) throw '$path: expected array';
    return j.aval;
  }

  public static function str(j: JsonValue, path: String): String {
    if (j.kind != JString) throw '$path: expected string';
    return j.sval;
  }

  public static function num(j: JsonValue, path: String): Int {
    if (j.kind != JInt) throw '$path: expected integer';
    return j.ival;
  }

  public static function strs(a: Array<String>): JsonValue {
    return new JsonArray([for (s in a) new JsonString(s)]);
  }

  public static function hashes(j: JsonValue, path: String): Array<String> {
    return [for (i => x in arr(j, path)) str(x, ix(path, i))];
  }

  public static function ver(j: JsonValue, path: String): Version {
    var m = obj(j, path, ["v", "parents", "ops"], []);
    return new Version(str(m.get("v"), at(path, "v")),
                       hashes(m.get("parents"), at(path, "parents")),
                       hashes(m.get("ops"), at(path, "ops")));
  }

  public static function evt(j: JsonValue, path: String): Event {
    var m = obj(j, path, ["i", "t", "w", "k", "p"], []);
    var w = str(m.get("w"), at(path, "w"));
    var k = str(m.get("k"), at(path, "k"));
    if (["human", "golem", "import"].indexOf(w) < 0) throw '${at(path, "w")}: unknown writer "$w"';
    if (["key", "pointer", "struct", "mark", "accept", "reject"].indexOf(k) < 0) throw '${at(path, "k")}: unknown kind "$k"';
    var p = m.get("p");
    if (p.kind != JObject) throw '${at(path, "p")}: expected object';
    return new Event(num(m.get("i"), at(path, "i")), num(m.get("t"), at(path, "t")),
                     Event.parseWriter(w), Event.parseKind(k), p);
  }

  // The op's wire shape is the shape Ops.opHash hashes, with the real id in
  // place of the empty one — so a receiver re-hashes what it parsed.
  public static function opJson(o: Op): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("id", new JsonString(o.id));
    m.set("name", new JsonString(o.name));
    m.set("from", new JsonInt(o.from));
    m.set("to", new JsonInt(o.to));
    m.set("fwd", patches(o.fwd));
    m.set("inv", patches(o.inv));
    return new JsonObject(m);
  }

  public static function op(j: JsonValue, path: String): Op {
    var m = obj(j, path, ["id", "name", "from", "to", "fwd", "inv"], []);
    return new Op(str(m.get("id"), at(path, "id")), str(m.get("name"), at(path, "name")),
                  items(m.get("fwd"), at(path, "fwd")), items(m.get("inv"), at(path, "inv")),
                  num(m.get("from"), at(path, "from")), num(m.get("to"), at(path, "to")));
  }

  static function patches(a: Array<PatchItem>): JsonValue {
    return new JsonArray([for (p in a) {
      var m = new Map<String, JsonValue>();
      m.set("path", new JsonString(p.path));
      m.set("verb", new JsonString(verbName(p.verb)));
      m.set("oldV", p.oldV == null ? JsonValue.nullV() : p.oldV);
      m.set("newV", p.newV == null ? JsonValue.nullV() : p.newV);
      (new JsonObject(m) : JsonValue);
    }]);
  }

  static function items(j: JsonValue, path: String): Array<PatchItem> {
    return [for (i => x in arr(j, path)) {
      var p = ix(path, i);
      var m = obj(x, p, ["path", "verb", "oldV", "newV"], []);
      new PatchItem(str(m.get("path"), at(p, "path")),
                    verbOf(str(m.get("verb"), at(p, "verb")), at(p, "verb")),
                    m.get("oldV"), m.get("newV"));
    }];
  }

  static function verbName(v: PatchVerb): String {
    return switch v { case Set: "Set"; case Insert: "Insert"; case Remove: "Remove"; };
  }

  static function verbOf(s: String, path: String): PatchVerb {
    return switch s {
      case "Set": Set;
      case "Insert": Insert;
      case "Remove": Remove;
      default: throw '$path: unknown verb "$s"';
    };
  }
}
