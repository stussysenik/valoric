package kernel.ledger;

import kernel.canonical.*;
import kernel.events.*;
import kernel.ops.Ops;

class TestJsParity {
  static function main() {
    // Build a simple event log and fold it
    var genesis = JsonValue.objectV(new Map());
    var events: Array<Event> = [];
    for (i in 0...10) {
      var o: Map<String, JsonValue> = new Map();
      o.set("p", JsonValue.stringV("count"));
      o.set("f", JsonValue.intV(i));
      o.set("t", JsonValue.intV(i + 1));
      events.push(new Event(i, i, Human, Key, new JsonObject(o)));
    }
    var ops = Ops.coalesce(events);
    var snap = Ledger.fold(genesis, ops);
    var hash = haxe.crypto.Sha256.encode(Canonical.serialize(snap.state));
    trace('STATE_HASH: $hash');
  }
}
