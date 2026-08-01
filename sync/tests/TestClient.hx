package sync.tests;

import haxe.io.Bytes;
import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Events;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Client;
import sync.Store;
import sync.Valoricd;
import sync.Wire;

// push and clone driven end to end with no socket, no port and no sleep: the
// transport is Client's `Call` argument, and the one passed here reaches
// Valoricd.handle with the same method, target and bytes the socket would
// carry. What the shell gate adds over this is the socket itself.
//
// Every store here is an ordinary three-file ledger written by Store.append, so
// a byte comparison between two stores is a comparison of ledgers rather than
// of anything the sync layer invented.
class TestClient {
  static var root = "bin/sync/client";
  static var pass = 0;
  static var fail = 0;

  static function wipe(p: String): Void {
    if (!sys.FileSystem.exists(p)) return;
    if (sys.FileSystem.isDirectory(p)) {
      for (f in sys.FileSystem.readDirectory(p)) wipe(p + "/" + f);
      sys.FileSystem.deleteDirectory(p);
    } else sys.FileSystem.deleteFile(p);
  }

  static function assert(cond: Bool, msg: String) {
    if (cond) { pass++; trace('  ok   $msg'); }
    else { fail++; trace('  FAIL $msg'); }
  }

  static function ledgerBytes(dir: String): String {
    var s = "";
    for (f in ["events.jsonl", "versions.jsonl", "HEAD"]) {
      var p = dir + "/" + f;
      s += f + ":" + (sys.FileSystem.exists(p) ? sys.io.File.getContent(p) : "") + "\n";
    }
    return s;
  }

  // The transport under test: the target is split exactly as Http.read splits
  // it, so a query the client writes is a query the server reads.
  static function wire(srv: String): Call {
    return function(method: String, target: String, body: String): String {
      var t = sync.Http.split(target);
      var r = Valoricd.handle(srv, null, method, t.path, t.query, Bytes.ofString(body));
      if (r.code != 200) throw '$method $target: ${r.code} ${r.body.toString()}';
      return r.body.toString();
    };
  }

  static function ev(i: Int, path: String, to: JsonValue): Event {
    var p = new Map<String, JsonValue>();
    p.set("p", JsonValue.stringV(path));
    p.set("t", to);
    return new Event(i, 100 + i, Human, Key, JsonValue.objectV(p));
  }

  // One local edit: a new version over `parent`, appended to this store and made
  // its head. The path is distinct per call, which is what keeps the op a group
  // of its own whether it is coalesced alone here or beside every other event on
  // the server (Ops.coalesce closes a group on a path change).
  static function grow(store: String, c: String, parent: String, i: Int, path: String): String {
    var e = ev(i, path, JsonValue.stringV(path));
    var ops = Ops.coalesce([e]);
    var cm = Ledger.commit(parent, ops);
    var ack = Store.append(store, c, [new Pack(cm.version, ops, [e])]);
    if (ack.refused.length > 0) throw Wire.ser(ack);
    Ledger.saveHead(Store.dir(store, c) + "/HEAD", cm.head);
    return cm.head;
  }

  static function seed(store: String): String {
    var m = new Map<String, JsonValue>();
    m.set("a", JsonValue.stringV("x"));
    m.set("b", JsonValue.stringV("y"));
    var b = Seed.build(JsonValue.objectV(m));
    var ack = Store.append(store, b.c, [b.pack]);
    if (ack.refused.length > 0) throw Wire.ser(ack);
    Ledger.saveHead(Store.dir(store, b.c) + "/HEAD", b.c);
    return b.c;
  }

  static function foldable(dir: String, head: String): Bool {
    var versions = Ledger.loadVersions(dir + "/versions.jsonl");
    var evs = Events.load(dir + "/events.jsonl").events;
    return try {
      Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head) != null;
    } catch (_: Dynamic) false;
  }

  static function threw(f: Void -> Void): String {
    return try { f(); ""; } catch (e: Dynamic) Std.string(e);
  }

  static function main() {
    wipe(root);
    sys.FileSystem.createDirectory(root);
    var srv = root + "/server";
    var devA = root + "/a";
    sys.FileSystem.createDirectory(srv);
    sys.FileSystem.createDirectory(devA);
    var call = wire(srv);

    var c = seed(devA);

    trace("=== a push carries the creation to a server that had nothing ===");
    var stored = Client.push(devA, c, call);
    assert(stored.length == 1 && stored[0] == c, 'the root version is stored, and nothing else');
    assert(ledgerBytes(Store.dir(srv, c)) == ledgerBytes(Store.dir(devA, c)),
      'the server ledger is byte-identical to the pushed one');

    trace("=== a re-push changes zero server bytes ===");
    var before = ledgerBytes(Store.dir(srv, c));
    var again = Client.push(devA, c, call);
    assert(again.length == 0, 'a second push sends no version — the frontier already reaches ours');
    assert(ledgerBytes(Store.dir(srv, c)) == before, 'the server ledger is unchanged, byte for byte');

    trace("=== an edit travels, and the serving head moves with it ===");
    var child = grow(devA, c, c, 200, "dev1");
    var sent = Client.push(devA, c, call);
    assert(sent.length == 1 && sent[0] == child, 'only the new version travels');
    assert(Ledger.loadHead(Store.dir(srv, c) + "/HEAD") == child, 'the serving head is the pushed head');
    assert(ledgerBytes(Store.dir(srv, c)) == ledgerBytes(Store.dir(devA, c)),
      'both ledgers are byte-identical after the edit');

    trace("=== a push carries the span between the frontiers, not only the leaf ===");
    var mid = grow(devA, c, child, 400, "dev3");
    var tip = grow(devA, c, mid, 401, "dev4");
    var span = Client.push(devA, c, call);
    assert(span.length == 2 && span[0] == mid && span[1] == tip,
      'both versions travel, parent before child — the ack names the leaf alone');
    assert(ledgerBytes(Store.dir(srv, c)) == ledgerBytes(Store.dir(devA, c)),
      'a two-version push leaves the ledgers byte-identical');

    trace("=== a clone reproduces the source file by file ===");
    var devC = root + "/c";
    sys.FileSystem.createDirectory(devC);
    var got = Client.clone(devC, c, call);
    assert(got == Store.dir(devC, c), 'the clone names the ledger it wrote');
    for (f in ["events.jsonl", "versions.jsonl", "HEAD"]) {
      var mine = sys.io.File.getContent(Store.dir(devC, c) + "/" + f);
      var theirs = sys.io.File.getContent(Store.dir(devA, c) + "/" + f);
      assert(mine == theirs, '$f is byte-identical to the source');
    }
    assert(foldable(Store.dir(devC, c), tip), 'the cloned ledger folds to its head');

    trace("=== a head the server does not store is surfaced, not swallowed ===");
    var real = Ledger.loadHead(Store.dir(devA, c) + "/HEAD");
    Ledger.saveHead(Store.dir(devA, c) + "/HEAD", haxe.crypto.Sha256.encode("no such version"));
    var why = threw(() -> Client.push(devA, c, call));
    assert(why.indexOf("head: not stored") >= 0, 'the refusal names the head and reaches the caller');
    assert(Ledger.loadHead(Store.dir(srv, c) + "/HEAD") == real, 'the serving head did not move');
    Ledger.saveHead(Store.dir(devA, c) + "/HEAD", real);

    trace("=== a second device pushes a sibling branch, and both fold ===");
    var devB = root + "/b";
    sys.FileSystem.createDirectory(devB);
    Client.clone(devB, c, call);
    Ledger.saveHead(Store.dir(devB, c) + "/HEAD", c);
    var sib = grow(devB, c, c, 300, "dev2");
    var two = Client.push(devB, c, call);
    assert(two.length == 1 && two[0] == sib, 'only the sibling version travels');
    var leaves = Store.leaves(Ledger.loadVersions(Store.dir(srv, c) + "/versions.jsonl"));
    assert(leaves.length == 2 && leaves.indexOf(tip) >= 0 && leaves.indexOf(sib) >= 0,
      'the server holds two leaves — the branches did not overwrite each other');
    assert(Ledger.loadHead(Store.dir(srv, c) + "/HEAD") == sib, 'the second device moved the serving head');
    assert(foldable(Store.dir(srv, c), tip), 'the first branch still folds');
    assert(foldable(Store.dir(srv, c), sib), 'the second branch folds');

    trace("=== the client refuses what it cannot honestly claim ===");
    var empty = root + "/empty";
    sys.FileSystem.createDirectory(empty);
    assert(threw(() -> Client.push(empty, c, call)).indexOf("not in") >= 0,
      'a push of a creation this store lacks names the store');
    var headless = root + "/headless";
    sys.FileSystem.createDirectory(headless);
    Store.append(headless, c, Client.unpack(call("GET", '/v0/pull/$c?have=', "")));
    assert(threw(() -> Client.push(headless, c, call)).indexOf("no local HEAD") >= 0,
      'a push with no local head refuses rather than printing a URL');
    assert(threw(() -> Client.clone(root + "/none", haxe.crypto.Sha256.encode("absent"), call)) != "",
      'a clone of an unstored creation fails at the pull');

    trace("=== list names what the server holds, over the same seam ===");
    var bare = root + "/bare";
    sys.FileSystem.createDirectory(bare);
    assert(Client.list(wire(bare)).length == 0, 'an empty server lists nothing and does not throw');
    var idx = Client.list(call);
    assert(idx.length == Store.list(srv).length, 'the client sees what the server stores');
    assert(idx.length > 0 && idx[0].c == c, 'the pushed creation is listed by its id');
    assert(idx[0].n == Store.versionsOf(srv, c).length, 'the entry carries the served version count');
    assert(idx[0].head == Store.head(srv, c), 'the entry carries the served head');
    var asc = true;
    for (i in 1...idx.length) if (Store.bytewise(idx[i - 1].c, idx[i].c) > 0) asc = false;
    assert(asc, 'the client receives the index ascending by c');

    trace("");
    trace("NOT PROVEN: the socket — connect, framing over the wire and a second");
    trace("            process are shell-level (sync/verify_ship.sh).");
    trace('client: $pass passed, $fail failed');
    if (fail > 0) Sys.exit(1);
  }
}
