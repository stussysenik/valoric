package sync.tests;

import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Wire;

class TestWire {
  static var seed = 20260727;

  static function rnd(n: Int): Int {
    seed = (seed * 1103515245 + 12345) & 0x3FFFFFFF;
    return seed % n;
  }

  static function hash(): String {
    var b = new StringBuf();
    for (_ in 0...8) b.addChar("0123456789abcdef".charCodeAt(rnd(16)));
    return b.toString();
  }

  static function word(): String {
    var w = ["a", "b.c", "x[0]", "q\"r", "line\nbreak", "tab\there", "", "path.to.key"];
    return w[rnd(w.length)];
  }

  static function val(d: Int): JsonValue {
    return switch rnd(d > 1 ? 5 : 7) {
      case 0: JsonValue.intV(rnd(1000) - 500);
      case 1: JsonValue.stringV(word());
      case 2: JsonValue.boolV(rnd(2) == 0);
      case 3: JsonValue.nullV();
      case 4: JsonValue.intV(0);
      case 5: JsonValue.arrayV([for (_ in 0...rnd(3)) val(d + 1)]);
      default: {
        var m = new Map<String, JsonValue>();
        for (_ in 0...rnd(3)) m.set(word(), val(d + 1));
        JsonValue.objectV(m);
      }
    }
  }

  static function payload(): JsonValue {
    var m = new Map<String, JsonValue>();
    for (_ in 0...(1 + rnd(3))) m.set(word(), val(1));
    return JsonValue.objectV(m);
  }

  static function item(): PatchItem {
    var v = switch rnd(3) { case 0: Set; case 1: Insert; default: Remove; };
    return new PatchItem(word(), v, rnd(3) == 0 ? null : val(1), rnd(3) == 0 ? null : val(1));
  }

  static function op(): Op {
    var from = rnd(50);
    var o = new Op("", "name:" + rnd(9), [for (_ in 0...rnd(3)) item()], [for (_ in 0...rnd(3)) item()], from, from + rnd(5));
    o.id = Ops.opHash(o);
    return o;
  }

  static function evt(): Event {
    var w = [Human, Golem, Import][rnd(3)];
    var k = [Key, Pointer, Struct, Mark, Accept, Reject][rnd(6)];
    return new Event(rnd(100), rnd(1000), w, k, payload());
  }

  static function ver(): Version {
    return new Version(hash(), [for (_ in 0...rnd(3)) hash()], [for (_ in 0...rnd(3)) hash()]);
  }

  static function pack(): Pack {
    return new Pack(ver(), [for (_ in 0...rnd(3)) op()], [for (_ in 0...rnd(3)) evt()]);
  }

  static function gen(n: Int): Rec {
    return switch n % 5 {
      case 0: new Offer(hash(), [for (_ in 0...rnd(4)) hash()]);
      case 1: new OfferAck([for (_ in 0...rnd(3)) hash()], [for (_ in 0...rnd(3)) hash()], rnd(2) == 0 ? null : hash());
      case 2: new Send(hash(), rnd(2) == 0 ? null : hash(), [for (_ in 0...rnd(3)) pack()]);
      case 3: new SendAck([for (_ in 0...rnd(3)) hash()], [for (_ in 0...rnd(3)) new Refusal(hash(), word())]);
      default: pack();
    }
  }

  // A digest built only from kernel serializers — Version.toString,
  // Event.toString, Ops.opHash — so it cannot agree with a lossy wire
  // serializer by construction. This is the parse(serialize(x)) == x half
  // that byte identity alone cannot see.
  static function dig(n: Int, r: Rec): String {
    return switch n % 5 {
      case 0:
        var x: Offer = cast r;
        'offer ${x.c} ${x.leaves.join(",")}';
      case 1:
        var x: OfferAck = cast r;
        'ack ${x.need.join(",")} ${x.have.join(",")} ${x.head}';
      case 2:
        var x: Send = cast r;
        'send ${x.c} ${x.head} ' + [for (p in x.packs) dig(4, p)].join(" / ");
      case 3:
        var x: SendAck = cast r;
        'sendack ${x.stored.join(",")} ' + [for (f in x.refused) f.h + "=" + f.reason].join(",");
      default:
        var x: Pack = cast r;
        x.v.toString()
          + " | " + [for (o in x.ops) '${o.id}:${Ops.opHash(o)}:${o.name}:${o.from}-${o.to}'].join(",")
          + " | " + [for (e in x.ev) e.toString()].join(",");
    }
  }

  static function back(n: Int, s: String): Rec {
    var j = Canonical.parse(s);
    return switch n % 5 {
      case 0: Offer.of(j, "");
      case 1: OfferAck.of(j, "");
      case 2: Send.of(j, "");
      case 3: SendAck.of(j, "");
      default: Pack.of(j, "");
    }
  }

  static function main() {
    var passed = 0;
    var failed = 0;

    function assert(cond: Bool, msg: String) {
      if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
    }

    function refuses(f: Void -> Dynamic, want: String, msg: String) {
      try {
        f();
        trace('FAIL: $msg — no refusal');
        failed++;
      } catch (e: String) {
        if (e.indexOf(want) >= 0) passed++
        else { trace('FAIL: $msg — refusal was "$e", wanted "$want"'); failed++; }
      }
    }

    trace("=== round-trip byte identity (1200 cases) ===");
    var bad = 0;
    var lossy = 0;
    for (n in 0...1200) {
      var r = gen(n);
      var a = Wire.ser(r);
      var p = back(n, a);
      if (a != Wire.ser(p)) {
        if (bad == 0) trace('FAIL case $n:\n  $a\n  ${Wire.ser(p)}');
        bad++;
      }
      if (dig(n, r) != dig(n, p)) {
        if (lossy == 0) trace('FAIL case $n:\n  ${dig(n, r)}\n  ${dig(n, p)}');
        lossy++;
      }
    }
    assert(bad == 0, '$bad of 1200 wire records failed serialize(parse(bytes)) == bytes');
    assert(lossy == 0, '$lossy of 1200 wire records failed parse(serialize(x)) == x');

    trace("=== the op wire shape is the shape the kernel hashes ===");
    for (_ in 0...50) {
      var o = op();
      var raw = new Op("", o.name, o.fwd, o.inv, o.from, o.to);
      var re = haxe.crypto.Sha256.encode(Canonical.serialize(Wire.opJson(raw)));
      assert(re == o.id, 'op wire bytes rehash to the kernel op id');
    }

    trace("=== unknown key ===");
    refuses(() -> Offer.of(Canonical.parse('{"c":"a","extra":1,"leaves":[]}'), ""),
            'extra: unknown key', 'offer with an extra key');
    refuses(() -> Pack.of(Canonical.parse('{"ev":[],"ops":[],"v":{"extra":1,"ops":[],"parents":[],"v":"a"}}'), ""),
            'v.extra: unknown key', 'nested unknown key is path-qualified');

    trace("=== no vector clock is representable ===");
    refuses(() -> Offer.of(Canonical.parse('{"c":"a","clock":{"w1":3,"w2":7},"leaves":[]}'), ""),
            'clock: unknown key', 'per-writer counter map');
    refuses(() -> OfferAck.of(Canonical.parse('{"have":[],"need":[],"vc":{"w1":3}}'), ""),
            'vc: unknown key', 'vector clock on an ack');

    trace("=== float refusal ===");
    refuses(() -> Offer.of(Canonical.parse('{"c":"a","leaves":[],"n":1.5}'), ""),
            'float unrepresentable', 'float anywhere in the bytes');
    refuses(() -> Pack.of(Canonical.parse('{"ev":[{"i":0,"k":"key","p":{},"t":1.5,"w":"human"}],"ops":[],"v":{"ops":[],"parents":[],"v":"a"}}'), ""),
            'float unrepresentable', 'float in an event tick');

    trace("=== missing key and wrong shape ===");
    refuses(() -> Offer.of(Canonical.parse('{"c":"a"}'), ""), 'missing key "leaves"', 'offer without leaves');
    refuses(() -> Offer.of(Canonical.parse('{"c":1,"leaves":[]}'), ""), 'c: expected string', 'non-string creation id');
    refuses(() -> Offer.of(Canonical.parse('{"c":"a","leaves":[1]}'), ""), 'leaves[0]: expected string', 'non-string leaf');
    refuses(() -> Pack.of(Canonical.parse('{"ev":[{"i":0,"k":"merge","p":{},"t":1,"w":"human"}],"ops":[],"v":{"ops":[],"parents":[],"v":"a"}}'), ""),
            'ev[0].k: unknown kind', 'event kind outside the closed set');

    trace("=== omitted optional head is omitted, never null ===");
    assert(Wire.ser(new OfferAck([], [], null)) == '{"have":[],"need":[]}', 'absent head is an omitted key');
    assert(Wire.ser(new OfferAck([], [], "ab")) == '{"have":[],"head":"ab","need":[]}', 'present head is a key');

    trace('');
    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
