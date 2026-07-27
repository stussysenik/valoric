package kernel.ledger;

import kernel.canonical.*;
import kernel.events.*;
import kernel.ops.Ops;

class TestPerf {
  static function main() {
    var count = 36000;
    trace('Generating $count synthetic events...');

    var events: Array<Event> = [];
    for (i in 0...count) {
      var tick = i;
      var path = if (i % 2 == 0) "pointer.x" else "key.text";
      var o: Map<String, JsonValue> = new Map();
      o.set("p", JsonValue.stringV(path));
      o.set("f", JsonValue.intV(i));
      o.set("t", JsonValue.intV(i + 1));
      var payload = new JsonObject(o);
      events.push(new Event(i, tick, Human, Key, payload));
    }

    var t0 = haxe.Timer.stamp();
    var ops = Ops.coalesce(events);
    var genesis = JsonValue.objectV(new Map());
    var snap = Ledger.fold(genesis, ops);
    var t1 = haxe.Timer.stamp();

    var elapsedMs = Math.round((t1 - t0) * 1000);
    var bound = 6000;

    if (elapsedMs < bound) {
      trace('PASS: $count events in ${elapsedMs}ms (bound: ${bound}ms)');
    } else {
      trace('FAIL: $count events in ${elapsedMs}ms (exceeds ${bound}ms bound)');
      throw 'PERFORMANCE TEST FAILED';
    }
  }
}
