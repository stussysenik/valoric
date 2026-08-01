package sync.tests;

import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Events;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Store;
import sync.Wire;

// The steel thread's two halves that no existing module owns: the edit, and the
// independent render the served bytes are compared against.
//
// `edit` writes a second version through the real op path — an authored Key
// event, ops derived by `Ops.coalesce` over the whole event log, a version whose
// parent is the current head. Nothing is hand-built: an op the events do not
// imply is invisible to `Ledger.state` and would serve genesis (NOTES N7).
//
// `render` folds a stored ledger and renders it exactly as `Valoricd.page` does,
// so the gate can assert the bytes that crossed the socket are the bytes the
// kernel produces. A marker check cannot separate a served page from a refusal
// page — that hole is what this mode closes.
//
// Run: haxe -cp kernel -cp . --main sync.tests.Thread --interp -- <mode> <args>
class Thread {
  // The edit an operator would make: one named key set to one value. The value
  // is an argument so the gate can assert the edit reached the far end by
  // looking for something only this call could have put there.
  public static function edit(root: String, c: String, path: String, to: String): String {
    var led = Store.dir(root, c);
    var evs = Events.load(led + "/events.jsonl").events;
    if (evs.length == 0) throw 'creation $c: no events to edit';
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "") throw 'creation $c: no head to edit from';

    var i = 0;
    var t = 0;
    for (e in evs) {
      if (e.i > i) i = e.i;
      if (e.t > t) t = e.t;
    }
    var p = new Map<String, JsonValue>();
    p.set("p", JsonValue.stringV(path));
    p.set("t", JsonValue.stringV(to));
    var ev = new Event(i + 1, t + 1, Human, Key, JsonValue.objectV(p));

    // Coalesced over the whole log, not over the new event alone: the ops a
    // version names are a function of every event before it.
    var ops = Ops.coalesce(evs.concat([ev]));
    var v = Ledger.commit(head, ops).version;
    var ack = Store.append(root, c, [new Pack(v, ops, [ev])]);
    if (ack.stored.length != 1 || ack.refused.length != 0)
      throw 'edit refused: ${Wire.ser(ack)}';
    Store.setHead(root, c, v.v);
    return v.v;
  }

  // The same fold and the same seam `Valoricd.page` serves through. Kept beside
  // it deliberately: if the server's rendering path changes and this does not,
  // the gate's identity leg goes red, which is the drift it exists to catch.
  public static function render(root: String, c: String): String {
    var led = Store.dir(root, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0) throw 'creation $c: not stored';
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "") throw 'creation $c: no serving head';
    var evs = Events.load(led + "/events.jsonl").events;
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head);
    var tokens = sys.FileSystem.exists("ds/tokens.json")
      ? sys.io.File.getContent("ds/tokens.json") : null;
    return kernel.eval.Eval.renderPage(Canonical.serialize(snap.state), tokens, null, null, c, true);
  }

  static function main() {
    var a = Sys.args();
    if (a.length < 3) {
      Sys.println("usage: Thread edit <store> <c> <path> <value> | Thread render <store> <c>");
      Sys.exit(2);
    }
    switch (a[0]) {
      case "edit":
        if (a.length < 5) { Sys.println("usage: Thread edit <store> <c> <path> <value>"); Sys.exit(2); }
        Sys.println(edit(a[1], a[2], a[3], a[4]));
      case "render":
        Sys.print(render(a[1], a[2]));
      case _:
        Sys.println('unknown mode: ${a[0]}');
        Sys.exit(2);
    }
  }
}
