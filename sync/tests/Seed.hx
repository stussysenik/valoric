package sync.tests;

import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Store;
import sync.Wire;

// A creation built from a document, as events. One top-level key per Key event,
// so Ops.coalesce derives the ops and the fold reproduces the document — which
// is what the serving path reads back. Nothing here is hand-authored: an op the
// events do not imply would be invisible to Ledger.state.
//
// `build` is the construction; `main` writes it into a store and prints the
// creation id, which is how the gate gets a servable store before `valoric push`
// exists (ship task 7 replaces the writing half, never the construction).
//
// Run: haxe -cp kernel -cp . --main sync.tests.Seed --interp -- <store> <doc.json>
class Seed {
  public static function build(doc: JsonValue): {c: String, pack: Pack, ops: Array<Op>, ev: Array<Event>} {
    var keys = [for (k in doc.oval.keys()) k];
    keys.sort(Reflect.compare);
    var ev = [for (i => k in keys) key(i, 100 + i, k, doc.oval.get(k))];
    var ops = Ops.coalesce(ev);
    var v = Ledger.commit("", [for (o in ops) o]).version;
    return {c: v.v, pack: new Pack(v, ops, ev), ops: ops, ev: ev};
  }

  static function key(i: Int, t: Int, path: String, to: JsonValue): Event {
    var p = new Map<String, JsonValue>();
    p.set("p", JsonValue.stringV(path));
    p.set("t", to);
    return new Event(i, t, Human, Key, JsonValue.objectV(p));
  }

  static function main() {
    var a = Sys.args();
    if (a.length < 2) {
      Sys.println("usage: Seed <store> <doc.json>");
      Sys.exit(2);
    }
    var b = build(Canonical.parse(sys.io.File.getContent(a[1])));
    var ack = Store.append(a[0], b.c, [b.pack]);
    if (ack.stored.length != 1 || ack.refused.length != 0) {
      Sys.println('refused: ${Wire.ser(ack)}');
      Sys.exit(1);
    }
    Ledger.saveHead(Store.dir(a[0], b.c) + "/HEAD", b.c);
    Sys.println(b.c);
  }
}
