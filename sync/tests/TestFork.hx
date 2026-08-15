package sync.tests;

import kernel.canonical.*;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Store;
import sync.Wire;

// Layer 4 — the fork/remix economy. A creation is fully reconstructable from
// its event log (Ledger.state folds an empty object through the ops), so a fork
// is a pure transformation: fold the parent's ledger to a version, stamp a
// provenance pointer onto the resulting document, and re-seed that document as
// a fresh genesis. These legs prove that primitive end to end.
//
//   haxe -cp kernel -cp . --main sync.tests.TestFork --interp
class TestFork {
  static var root = "bin/sync/fork";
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

  // A string field off a provenance object, or throw — keeps the legs reading
  // the pointer terse without smuggling null past Wire.str's non-null contract.
  static function field(o: JsonObject, k: String): String {
    var v = o.get(k);
    if (v == null) throw 'provenance.$k: missing';
    return Wire.str(v, 'provenance.$k');
  }

  // Fold a stored creation to its serving head and return the parsed App — the
  // same bytes the served page is rendered from, so an assertion on the App is
  // an assertion on what the operator sees.
  static function appAt(root: String, c: String): App {
    var led = Store.dir(root, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    var head = Ledger.loadHead(led + "/HEAD");
    var evs = kernel.events.Events.load(led + "/events.jsonl").events;
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head);
    return switch Parse.parseApp(Canonical.serialize(snap.state)) {
      case PApp(a): a;
      case PRefusal(r): throw 'render refusal at $c: ${r.gate} ${r.path} ${r.msg}';
    }
  }

  // The body of the served page — what proves a forked creation is servable
  // rather than a refusal page.
  static function render(root: String, c: String): String {
    return Thread.render(root, c);
  }

  static function main() {
    wipe(root);
    sys.FileSystem.createDirectory(root);

    var doc = Canonical.parse(sys.io.File.getContent("kernel/corpus/field.json"));
    var seed = Seed.build(doc);
    var parent = seed.c;

    trace("=== seed a parent creation with two versions of history ===");
    var ack = Store.append(root, parent, [seed.pack]);
    assert(ack.stored.length == 1 && ack.refused.length == 0, 'parent genesis lands');
    Store.setHead(root, parent, seed.pack.v.v);
    var v1 = Store.head(root, parent);
    var v2 = Thread.edit(root, parent, "root.kids[0].content", "second");
    assert(v1 != v2, 'edit produces a distinct second version');
    assert(Store.head(root, parent) == v2, 'parent head advances to v2');

    trace("=== fork to the parent's first version: new id, same content ===");
    var fork = Store.fork(root, parent, v1);
    assert(fork != parent, 'fork id differs from parent');
    assert(fork != v1 && fork != v2, 'fork id differs from every parent version');
    assert(fork.length > 0, 'fork id is non-empty');

    var parentApp = appAt(root, parent);
    var forkApp = appAt(root, fork);
    assert(forkApp.cells.length == parentApp.cells.length,
      'fork carries the same cell count as parent-at-v1');
    assert(Ser.serializeApp(forkApp) != Ser.serializeApp(parentApp),
      'fork document is not byte-identical to parent (provenance is baked in)');

    trace("=== provenance is baked in: {parent, version} and round-trips ===");
    assert(forkApp.fork != null, 'fork document carries a fork pointer');
    var prov: JsonObject = cast forkApp.fork;
    assert(field(prov, "parent") == parent, 'provenance.parent == parent id');
    assert(field(prov, "version") == v1, 'provenance.version == folded version');
    assert(parentApp.fork == null, 'the parent itself carries no fork pointer');
    // Round-trip: serialize then parse again and the pointer survives verbatim.
    var reparsed = switch Parse.parseApp(Ser.serializeApp(forkApp)) {
      case PApp(a): a;
      case PRefusal(r): throw 'fork refused on reparse: ${r.msg}';
    };
    var prov2: JsonObject = cast reparsed.fork;
    assert(field(prov2, "parent") == parent, 'provenance survives serialize/parse');

    trace("=== fork is independently mutable: editing it does not touch parent ===");
    var forkV2 = Thread.edit(root, fork, "root.kids[0].content", "fork-only");
    assert(Store.head(root, fork) == forkV2, 'fork head advances on its own edit');
    assert(Store.head(root, parent) == v2, 'parent head is unchanged by the fork edit');

    trace("=== fork-of-fork chains carry the immediate parent, not the root ===");
    var fork2 = Store.fork(root, fork, null);
    var fork2App = appAt(root, fork2);
    var provF2: JsonObject = cast fork2App.fork;
    assert(field(provF2, "parent") == fork, 'grandchild provenance points at the fork');
    assert(field(provF2, "version") == forkV2, 'grandchild version is the fork head');

    trace("=== a forked creation is served, not refused ===");
    // A real page carries the doctype and the creation marker; a refusal page
    // does not. (We do not grep for the literal "refusal" -- the stylesheet
    // names a semantic-refusal token, which a passing page legitimately has.)
    var page = render(root, fork);
    assert(page.length > 0, 'the forked creation serves a non-empty page');
    assert(page.indexOf("<!doctype html>") >= 0, 'the forked page is a real document, not a refusal');
    assert(page.indexOf('data-valoric-creation="$fork"') >= 0, 'the page names the fork as its creation');
    // The grandchild serves too — provenance nesting never breaks rendering.
    var page2 = render(root, fork2);
    assert(page2.indexOf("<!doctype html>") >= 0, 'a grandchild fork also serves a real document');

    trace("=== an original creation still has no provenance ===");
    assert(appAt(root, parent).fork == null, 'parent fork field stays null');

    trace("");
    trace('$pass passed, $fail failed');
    if (fail > 0) Sys.exit(1);
  }
}
