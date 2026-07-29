// A ledger reader with no `sync` on its classpath: the proof that a pushed
// store is an ordinary three-file ledger, not a sync-flavoured one.
// Run: haxe -cp kernel -cp sync/tests --main Read --interp -- <ledgerDir> <expectFile>

import kernel.canonical.*;
import kernel.events.Events;
import kernel.ledger.Ledger;
import kernel.ops.Ops;

class Read {
  static function main() {
    var a = Sys.args();
    if (a.length < 2) {
      Sys.println("usage: Read <ledgerDir> <expectFile>");
      Sys.exit(2);
    }
    var dir = a[0];
    var loaded = Events.load(dir + "/events.jsonl");
    var versions = Ledger.loadVersions(dir + "/versions.jsonl");
    var head = Ledger.loadHead(dir + "/HEAD");
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(loaded.events), head);
    var got = Canonical.serialize(snap.state);
    var want = StringTools.trim(sys.io.File.getContent(a[1]));

    Sys.println('events ${loaded.events.length}  versions ${versions.length}  head ${head.substr(0, 12)}');
    Sys.println('state  $got');
    if (loaded.skipped != null) { Sys.println("torn tail"); Sys.exit(1); }
    if (head == "") { Sys.println("no HEAD"); Sys.exit(1); }
    if (got != want) { Sys.println('MISMATCH: wanted $want'); Sys.exit(1); }
    Sys.println("ok: the store folds to the same canonical state with no sync module present");
  }
}
