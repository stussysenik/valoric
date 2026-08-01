package sync.tests;

import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Store;
import sync.Wire;

class TestStore {
  static var root = "bin/sync/store";

  static function wipe(p: String): Void {
    if (!sys.FileSystem.exists(p)) return;
    if (sys.FileSystem.isDirectory(p)) {
      for (f in sys.FileSystem.readDirectory(p)) wipe(p + "/" + f);
      sys.FileSystem.deleteDirectory(p);
    } else sys.FileSystem.deleteFile(p);
  }

  // One keystroke: payload carries the path, the old value and the new one,
  // which is what the kernel's coalescer reads.
  static function ev(i: Int, t: Int, path: String, from: String, to: String): Event {
    var p = new Map<String, JsonValue>();
    p.set("p", JsonValue.stringV(path));
    p.set("f", JsonValue.stringV(from));
    p.set("t", JsonValue.stringV(to));
    return new Event(i, t, Human, Key, JsonValue.objectV(p));
  }

  static function mk(parents: Array<String>, ops: Array<String>): Version {
    var v = new Version("", parents, ops);
    return new Version(Ledger.vhash(v), parents, ops);
  }

  static function bytes(dir: String): String {
    var s = "";
    for (f in ["events.jsonl", "versions.jsonl"]) {
      var p = dir + "/" + f;
      s += f + ":" + (sys.FileSystem.exists(p) ? sys.io.File.getContent(p) : "") + "\n";
    }
    return s;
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

    // Five groups of two keystrokes, each on its own path and 20 ticks apart,
    // so the coalescer closes one op per group whether it sees the groups
    // together or one pack at a time.
    var names = ["a", "b", "c", "d", "e"];
    var evs: Array<Event> = [];
    for (g in 0...5) {
      evs.push(ev(g * 2, g * 20, names[g], "", "x"));
      evs.push(ev(g * 2 + 1, g * 20 + 1, names[g], "x", "xy"));
    }
    var ops = Ops.coalesce(evs);
    assert(ops.length == 5, 'five keystroke groups coalesce to five ops (got ${ops.length})');

    var vs: Array<Version> = [];
    for (g in 0...5) {
      vs.push(mk(g == 0 ? [] : [vs[g - 1].v], [ops[g].id]));
    }
    var packs = [for (g in 0...5) new Pack(vs[g], [ops[g]], [evs[g * 2], evs[g * 2 + 1]])];

    trace("=== creation id is the genesis hash ===");
    var c = Store.creation(vs);
    assert(c == vs[0].v, 'creation id is the root version hash');
    assert(c == Store.creation(vs.copy()), 'id is stable across calls');
    assert(c == Store.creation([vs[3], vs[0], vs[1]]), 'id does not depend on file order');
    assert(c == Ledger.vhash(new Version("zzz", [], [ops[0].id])), 'id ignores the carried v field');
    assert(c.length == 64, 'id is a sha-256 hex digest');

    trace("=== zero or many roots is not a creation ===");
    refuses(() -> Store.creation([vs[1], vs[2]]), 'no root version', 'a rootless slice');
    refuses(() -> Store.creation([vs[0], mk([], [ops[1].id])]), '2 root versions', 'two genesis versions');
    refuses(() -> Store.creation([new Version("beef", [], [])]), 'versions[0].v: hash mismatch', 'a forged root hash');

    trace("=== need-set is the reachable difference ===");
    assert(Store.leaves(vs).join(",") == vs[4].v, 'the chain has one leaf');
    var suffix = Store.need([vs[4].v], [vs[2].v], vs);
    assert(suffix.length == 2 && suffix[0] == vs[3].v && suffix[1] == vs[4].v,
           'only the divergent suffix travels (got ${suffix.length})');
    assert(Store.need([vs[4].v], [], vs).length == 5, 'an empty have needs the whole creation');
    assert(Store.need([vs[4].v], [vs[4].v], vs).length == 0, 'nothing travels to a peer at the same leaf');
    assert(Store.need([vs[2].v], [vs[4].v], vs).length == 0, 'nothing travels to a peer that is ahead');
    // Sibling branch: two children of the same parent, neither reachable from
    // the other, so each side needs exactly the other's tip.
    var sib = mk([vs[3].v], [ops[3].id]);
    var both = vs.concat([sib]);
    assert(Store.need([sib.v], [vs[4].v], both).join(",") == sib.v, 'a sibling tip is the whole difference');
    assert(Store.need([vs[4].v], [sib.v], both).join(",") == vs[4].v, 'the difference is symmetric');

    trace("=== verified append ===");
    wipe(root);
    var dir = Store.dir(root, c);
    var ack = Store.append(root, c, packs);
    assert(ack.stored.length == 5 && ack.refused.length == 0, 'five packs stored, none refused');
    assert(Ledger.loadVersions(dir + "/versions.jsonl").length == 5, 'five versions on disk');
    var loaded = kernel.events.Events.load(dir + "/events.jsonl");
    assert(loaded.events.length == 10 && loaded.skipped == null, 'ten events on disk, no torn tail');

    trace("=== re-append is a byte no-op ===");
    var before = bytes(dir);
    var again = Store.append(root, c, packs);
    assert(again.stored.length == 5 && again.refused.length == 0, 're-append stores every hash again');
    assert(bytes(dir) == before, 'the store bytes are identical before and after');

    trace("=== orphan refused ===");
    var lost = mk(["f00d"], [ops[4].id]);
    var orphan = Store.append(root, c, [new Pack(lost, [ops[4]], [])]);
    assert(orphan.stored.length == 0 && orphan.refused.length == 1, 'the orphan pack stores nothing');
    assert(orphan.refused[0].reason == 'packs[0].v.parents[0]: f00d not stored',
           'orphan reason is path-qualified (got "${orphan.refused[0].reason}")');
    assert(bytes(dir) == before, 'a refused pack writes no bytes');

    trace("=== tamper refused ===");
    var forged = new Op(ops[4].id, "name:forged", ops[4].fwd, ops[4].inv, ops[4].from, ops[4].to);
    var tampered = mk([vs[4].v], [forged.id]);
    var tamper = Store.append(root, c, [new Pack(tampered, [forged], [])]);
    assert(tamper.refused.length == 1 && tamper.refused[0].reason == 'packs[0].ops[0].id: hash mismatch',
           'altered op bytes are caught by re-hashing (got "${tamper.refused[0].reason}")');
    assert(bytes(dir) == before, 'a tampered pack writes no bytes');

    trace("=== forged version hash refused ===");
    var lie = new Version("beef", [vs[4].v], [ops[4].id]);
    var forgedV = Store.append(root, c, [new Pack(lie, [ops[4]], [])]);
    assert(forgedV.refused.length == 1 && forgedV.refused[0].reason == 'packs[0].v: hash mismatch',
           'a version whose hash does not match its bytes is refused');

    trace("=== wrong root refused ===");
    var alien = mk([], [ops[1].id]);
    var wrong = Store.append(root, c, [new Pack(alien, [ops[1]], [evs[2], evs[3]])]);
    assert(wrong.refused.length == 1 && wrong.refused[0].reason == 'packs[0].v: root ${alien.v} is not creation $c',
           'a second genesis is not this creation (got "${wrong.refused[0].reason}")');

    trace("=== closure invariant: named ops and their events ===");
    var noOp = mk([vs[4].v], ["cafe"]);
    var missing = Store.append(root, c, [new Pack(noOp, [], [])]);
    assert(missing.refused.length == 1 && missing.refused[0].reason == 'packs[0].v.ops[0]: cafe not present',
           'a version naming an absent op is refused (got "${missing.refused[0].reason}")');

    var far = new Op("", "name:far", [], [], 40, 41);
    far.id = Ops.opHash(far);
    var uncovered = mk([vs[4].v], [far.id]);
    var gap = Store.append(root, c, [new Pack(uncovered, [far], [])]);
    assert(gap.refused.length == 1 && gap.refused[0].reason == 'packs[0].ops[0]: event 40 not present',
           'an op whose event range is not covered is refused (got "${gap.refused[0].reason}")');
    assert(bytes(dir) == before, 'no refusal above wrote a byte');

    trace("=== a valid extension still appends after all those refusals ===");
    var e10 = ev(10, 100, "f", "", "x");
    var next = Ops.coalesce([e10])[0];
    var tip = mk([vs[4].v], [next.id]);
    var grow = Store.append(root, c, [new Pack(tip, [next], [e10])]);
    assert(grow.stored.length == 1 && grow.refused.length == 0, 'the honest pack lands');
    assert(Ledger.loadVersions(dir + "/versions.jsonl").length == 6, 'six versions on disk');

    trace("=== the store is a plain three-file ledger ===");
    Ledger.saveHead(dir + "/HEAD", tip.v);
    var all = kernel.events.Events.load(dir + "/events.jsonl").events;
    var state = Ledger.state(JsonValue.objectV(new Map()), Ledger.loadVersions(dir + "/versions.jsonl"),
                             Ops.coalesce(all), tip.v);
    sys.io.File.saveContent("bin/sync/expect.txt", Canonical.serialize(state.state));
    assert(state.state.oval.exists("a") && state.state.oval.get("f").sval == "x",
           'the folded state carries the first and last keystroke groups');
    trace('  ledger dir: $dir');
    trace('  state:      ${Canonical.serialize(state.state)}');

    trace("=== a kernel-written ledger travels ===");
    // The kernel names every version it commits; the store recomputes that
    // name on arrival. If the two recipes disagree, nothing this kernel
    // writes can be pushed at all.
    var kroot = root + "/kernel";
    wipe(kroot);
    var kpacks: Array<Pack> = [];
    var khead = "";
    for (g in 0...5) {
      var w = Ledger.commit(khead, [ops[g]]);
      kpacks.push(new Pack(w.version, [ops[g]], [evs[g * 2], evs[g * 2 + 1]]));
      khead = w.head;
    }
    var kc = Store.creation([for (p in kpacks) p.v]);
    var kack = Store.append(kroot, kc, kpacks);
    assert(kack.refused.length == 0,
           'a kernel-written ledger is pushed without refusal (got "${kack.refused.length > 0 ? kack.refused[0].reason : ""}")');
    assert(kack.stored.length == 5, 'five kernel-written versions land');
    var counter = ~/^v[0-9]+$/;
    var named = [for (p in kpacks) if (counter.match(p.v.v)) p.v.v];
    assert(named.length == 0, 'no version carries a counter name (got ${named})');

    trace("=== packing is the inverse of appending ===");
    // What `pack` emits is what `append` consumed: the same three files come
    // back. If these two disagree, a clone is not its source and the push
    // protocol is carrying something other than the ledger.
    var again = root + "/again";
    wipe(again);
    var re = Store.append(again, kc, Store.packsOf(kroot, kc));
    assert(re.refused.length == 0 && re.stored.length == 5, 'repacked ledger lands whole');
    assert(bytes(Store.dir(kroot, kc)) == bytes(Store.dir(again, kc)),
           'a repacked ledger is byte-identical to its source');

    trace("=== a head names a stored version, or it is refused ===");
    refuses(() -> { Store.setHead(kroot, kc, "0"); 0; }, "not stored",
            'a head no reader could fold to is refused');
    Store.setHead(kroot, kc, khead);
    assert(Store.head(kroot, kc) == khead, 'a stored head is written');

    trace("=== two devices, one parent: both branches fold ===");
    // Device 2 commits off the same parent device 1 did. Neither branch is
    // the winner — the store holds both leaves, and each folds on its own.
    var forkParent = kpacks[3].v.v;
    var e11 = ev(11, 400, "g", "", "z");
    var side = Ops.coalesce([e11])[0];
    var sideV = Ledger.commit(forkParent, [side]).version;
    var sack = Store.append(kroot, kc, [new Pack(sideV, [side], [e11])]);
    assert(sack.refused.length == 0, 'the sibling lands beside its brother');
    var ls = Store.leaves(Store.versionsOf(kroot, kc));
    assert(ls.length == 2, 'the store holds two leaves (got ${ls.length})');
    var kevs = kernel.events.Events.load(Store.dir(kroot, kc) + "/events.jsonl").events;
    var kvs = Store.versionsOf(kroot, kc);
    for (leaf in ls) {
      var s = Ledger.state(JsonValue.objectV(new Map()), kvs, Ops.coalesce(kevs), leaf);
      assert(s.state.oval.exists("a"), 'branch $leaf folds from genesis');
    }
    // A push that re-offers everything after the fork must travel nothing.
    assert(Store.need(ls, ls, kvs).length == 0, 're-pushing a forked store sends zero versions');

    trace("=== the index names every stored project once, ascending ===");
    // Seeded out of alphabetical order on purpose: directory enumeration
    // order is not a contract, and two reads must serve identical bytes.
    var iroot = root + "/index";
    wipe(iroot);
    // Each project is a real ledger under its own id: the same packed ledger
    // written under three names, so the ids are the only difference.
    var ids = ["cc", "aa", "bb"];
    for (id in ids) {
      var led = iroot + "/" + id + "/ledger";
      sys.FileSystem.createDirectory(iroot + "/" + id);
      sys.FileSystem.createDirectory(led);
      for (f in ["events.jsonl", "versions.jsonl"])
        sys.io.File.saveContent(led + "/" + f, sys.io.File.getContent(Store.dir(kroot, kc) + "/" + f));
    }
    var idx = Store.list(iroot);
    assert(idx.length == 3, 'three projects listed (got ${idx.length})');
    assert(idx[0].c == "aa" && idx[1].c == "bb" && idx[2].c == "cc",
           'the index is ascending by c (got ${[for (p in idx) p.c]})');
    assert(idx[0].n == 6, 'each entry carries its version count (got ${idx[0].n})');
    assert(idx[0].head == "", 'a creation with no HEAD lists with an empty head');

    trace("=== an omitted head is an absent key, never a sentinel ===");
    assert(Canonical.serialize(new Proj("aa", "", 2).toJson()) == '{"c":"aa","n":2}',
           'an empty head is an omitted key');
    assert(Canonical.serialize(new Proj("aa", "zz", 2).toJson()) == '{"c":"aa","head":"zz","n":2}',
           'a present head is a key');
    var back = Proj.list(Canonical.parse(Canonical.serialize(Proj.json(idx))), "");
    assert(back.length == 3 && back[0].c == "aa" && back[2].n == 6, 'the index round-trips through canonical bytes');
    refuses(() -> Proj.of(Canonical.parse('{"c":"a","n":1,"owner":"me"}'), ""), "unknown key",
            'an owner field with no auth behind it is not representable');

    trace("=== a non-project directory is omitted, not invented ===");
    sys.FileSystem.createDirectory(iroot + "/notaproject");
    assert(Store.list(iroot).length == 3, 'a stray directory is omitted');
    assert(Store.list("bin/sync/nosuchroot").length == 0, 'a missing root is an empty index, not a throw');

    trace("=== the index is a derivation, not a file ===");
    var kinds = sys.FileSystem.readDirectory(iroot + "/aa");
    assert(kinds.length == 1 && kinds[0] == "ledger", 'the store still holds ledgers only (got ${kinds})');
    var one = Canonical.serialize(Proj.json(Store.list(iroot)));
    var two = Canonical.serialize(Proj.json(Store.list(iroot)));
    assert(one == two, 'two reads of an unchanged root are byte-identical');

    trace("=== a stored project answers what is unfinished ===");
    var groot = root + "/gen";
    wipe(groot);
    var gled = groot + "/g/ledger";
    sys.FileSystem.createDirectory(groot + "/g");
    sys.FileSystem.createDirectory(gled);
    var empty = JsonValue.objectV(new Map<String, JsonValue>());
    function golemEv(i: Int, k: EventKind) return new Event(i, i, Writer.Golem, k, empty);
    for (e in [ev(0, 0, "a", "", "1"), golemEv(1, EventKind.Struct), golemEv(2, EventKind.Accept)])
      kernel.events.Events.append(gled + "/events.jsonl", e);
    assert(Store.steps(groot, "g").length == 1, 'the settled attempt is in the trail');
    assert(Store.openStep(groot, "g") == -1, 'a settled project has nothing to resume');
    kernel.events.Events.append(gled + "/events.jsonl", golemEv(3, EventKind.Struct));
    assert(Store.openStep(groot, "g") == 3, 'an interrupted generation is named by its opening index');
    assert(Store.steps(groot, "g").length == 2, 'the dead attempt is in the trail');

    trace('');
    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
