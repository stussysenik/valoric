package tasks;
import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.ops.Ops;
import kernel.ledger.Ledger;
import sync.Store;
import sync.Wire;

// Seeds kernel/corpus/commerce.json into ./store and prints the creation id.
class SeedCommerce {
  static function key(i: Int, t: Int, path: String, to: JsonValue): Event {
    var p = new Map<String, JsonValue>();
    p.set("p", JsonValue.stringV(path));
    p.set("t", to);
    return new Event(i, t, Human, Key, JsonValue.objectV(p));
  }
  static function main() {
    var store = "./store";
    var doc = Canonical.parse(sys.io.File.getContent("kernel/corpus/commerce.json"));
    var keys = [for (k in doc.oval.keys()) k];
    keys.sort(Reflect.compare);
    var ev = [for (i => k in keys) key(i, 100 + i, k, doc.oval.get(k))];
    var ops = Ops.coalesce(ev);
    var v = Ledger.commit("", [for (o in ops) o]).version;
    var c = v.v;
    var ack = Store.append(store, c, [new Pack(v, ops, ev)]);
    if (ack.stored.length != 1 || ack.refused.length != 0) {
      Sys.println('refused: ${Wire.ser(ack)}');
      Sys.exit(1);
    }
    Ledger.saveHead(Store.dir(store, c) + "/HEAD", c);
    Sys.println('stored commerce as creation $c');
  }
}
