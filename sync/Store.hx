package sync;

import kernel.canonical.*;
import kernel.events.Event;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Wire;

// The store: creation identity, reachability, and verified append. Pure
// derivation above the #if, three-file ledger I/O below it — no HTTP anywhere.
// Content addressing is recomputed on arrival, never trusted.

class Store {
  // The creation id is the genesis hash. Zero roots or two roots is not a
  // creation — the DAG has no single origin to name.
  public static function creation(versions: Array<Version>): String {
    var roots = [for (i => v in versions) if (v.parents.length == 0) {i: i, v: v}];
    if (roots.length == 0) throw 'versions: no root version — not a creation';
    if (roots.length > 1) throw 'versions: ${roots.length} root versions — not a creation';
    var r = roots[0];
    var h = Ledger.vhash(r.v);
    if (h != r.v.v) throw 'versions[${r.i}].v: hash mismatch';
    return h;
  }

  public static function byId(versions: Array<Version>): Map<String, Version> {
    var m = new Map<String, Version>();
    for (v in versions) m.set(v.v, v);
    return m;
  }

  // Leaves in file order: versions no other version names as a parent.
  public static function leaves(versions: Array<Version>): Array<String> {
    var parent = new Map<String, Bool>();
    for (v in versions) for (p in v.parents) parent.set(p, true);
    return [for (v in versions) if (!parent.exists(v.v)) v.v];
  }

  // Reachability by parent walk. An id absent from the map is in the set but
  // opens no branch — the caller may legitimately name versions it lacks.
  public static function reach(ids: Array<String>, map: Map<String, Version>): Map<String, Bool> {
    var seen = new Map<String, Bool>();
    var stack = ids.copy();
    while (stack.length > 0) {
      var h = stack.pop();
      if (seen.exists(h)) continue;
      seen.set(h, true);
      var v = map.get(h);
      if (v == null) continue;
      for (p in v.parents) if (!seen.exists(p)) stack.push(p);
    }
    return seen;
  }

  // What must travel: reachable(mine) − reachable(theirs), in file order,
  // which the closure invariant makes a topological order.
  public static function need(mine: Array<String>, have: Array<String>, versions: Array<Version>): Array<String> {
    var map = byId(versions);
    var want = reach(mine, map);
    var got = reach(have, map);
    return [for (v in versions) if (want.exists(v.v) && !got.exists(v.v)) v.v];
  }

  // The packs for a want list, in that order: each version carrying the ops it
  // names that are present here, and exactly the events those ops span. The
  // server's pull and the client's push send the same bytes for the same want
  // because this is the one construction — a second copy would let a pulled
  // creation and a pushed one disagree while both gates stayed green.
  public static function packs(want: Array<String>, versions: Array<Version>, evs: Array<Event>): Array<Pack> {
    var map = byId(versions);
    var ops = new Map<String, Op>();
    for (o in Ops.coalesce(evs)) ops.set(o.id, o);
    var out: Array<Pack> = [];
    for (h in want) {
      var v = map.get(h);
      if (v == null) continue;
      var mine = [for (id in v.ops) if (ops.exists(id)) ops.get(id)];
      var keep = new Map<Int, Bool>();
      for (o in mine) { var i = o.from; while (i <= o.to) { keep.set(i, true); i++; } }
      out.push(new Pack(v, mine, [for (e in evs) if (keep.exists(e.i)) e]));
    }
    return out;
  }

  #if !js
  public static function dir(root: String, c: String): String {
    return root + "/" + c + "/ledger";
  }

  // Per-creation text overrides (lang pack), keyed by node id. A customer edits
  // these instead of the IR: the page folds them through Eval.fold(rt, lang.txt),
  // so the served page shows the edited text without the emitter changing. A
  // missing file means no overrides — the document's own text shows.
  public static function langPath(root: String, c: String): String {
    return root + "/" + c + "/lang.json";
  }

  public static function loadLang(root: String, c: String): Null<String> {
    var p = langPath(root, c);
    return sys.FileSystem.exists(p) ? sys.io.File.getContent(p) : null;
  }

  public static function saveLang(root: String, c: String, json: String): Void {
    var dir = root + "/" + c;
    if (!sys.FileSystem.exists(dir)) sys.FileSystem.createDirectory(dir);
    sys.io.File.saveContent(langPath(root, c), json);
  }

  // The index: every creation the root holds, ascending by id. Derived at read
  // time from the stored ledgers — a manifest file would be a second source of
  // truth for which projects exist, and it would drift from the ledgers that
  // are the projects. A directory with no readable versions.jsonl is omitted,
  // because a listing that invents projects from stray directories is worse
  // than one that omits them.
  public static function list(root: String): Array<Proj> {
    if (!sys.FileSystem.exists(root)) return [];
    var ids = [for (c in sys.FileSystem.readDirectory(root))
                 if (sys.FileSystem.exists(dir(root, c) + "/versions.jsonl")) c];
    // Explicit byte order: directory enumeration order is not a contract, and
    // the served bytes must be identical on every platform.
    ids.sort(bytewise);
    return [for (c in ids) {
      var vs = versionsOf(root, c);
      // A creation mid-push has versions and no HEAD yet. It lists with an
      // empty head rather than throwing and hiding the whole index.
      new Proj(c, try head(root, c) catch (_) "", vs.length);
    }];
  }

  public static function bytewise(a: String, b: String): Int {
    var n = a.length < b.length ? a.length : b.length;
    for (i in 0...n) {
      var x = a.charCodeAt(i), y = b.charCodeAt(i);
      if (x != y) return x < y ? -1 : 1;
    }
    return a.length == b.length ? 0 : (a.length < b.length ? -1 : 1);
  }

  // Every pack a stored creation holds, in file order — which the closure
  // invariant makes topological, so a receiver appending them never meets a
  // parent it lacks. One construction with `packs`: a whole-creation pull and
  // a divergent-suffix push must send identical bytes for the same version.
  public static function packsOf(root: String, c: String): Array<Pack> {
    var led = dir(root, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    return packs([for (v in versions) v.v], versions,
                 kernel.events.Events.load(led + "/events.jsonl").events);
  }

  // The resume query, read from the creation's own trail. One fold — Step's —
  // never a second implementation. The store supplies the query and no
  // scheduler: re-running the unfinished tail is the caller's act.
  public static function steps(root: String, c: String): Array<Step> {
    return Step.trail(kernel.events.Events.load(dir(root, c) + "/events.jsonl").events);
  }

  public static function openStep(root: String, c: String): Int {
    return Step.open(kernel.events.Events.load(dir(root, c) + "/events.jsonl").events);
  }

  public static function versionsOf(root: String, c: String): Array<Version> {
    return Ledger.loadVersions(dir(root, c) + "/versions.jsonl");
  }

  // HEAD is advisory: it names which leaf a reader should fold to. A head the
  // store does not hold is refused rather than written, so a served page can
  // never name a version no one can replay.
  public static function head(root: String, c: String): String {
    return Ledger.loadHead(dir(root, c) + "/HEAD");
  }

  // Fork: a creation is fully reconstructable from its event log (Ledger.state
  // folds an empty object through the ops), so a fork is a pure transformation —
  // fold the parent's ledger to a version, stamp a provenance pointer onto the
  // resulting document, and re-seed that document as a fresh genesis. The new
  // creation is independent (its own id, its own head, its own events) and
  // servable. The provenance is baked into the document, not a sidecar: it
  // travels with clone/pull, and it guarantees the fork's genesis hash differs
  // from every version the parent ever had (no parent version carries `fork`).
  // `version` nulls to the parent's serving head. Returns the new creation id.
  public static function fork(root: String, parent: String, ?version: String): String {
    var led = dir(root, parent);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0) throw 'fork: creation $parent not stored';
    var target = version == null ? head(root, parent) : version;
    var evs = kernel.events.Events.load(led + "/events.jsonl").events;
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), target);
    var prov = new Map<String, JsonValue>();
    prov.set("parent", JsonValue.stringV(parent));
    prov.set("version", JsonValue.stringV(target));
    var m = new Map<String, JsonValue>();
    for (k in snap.state.oval.keys()) m.set(k, snap.state.oval.get(k));
    m.set("fork", JsonValue.objectV(prov));
    var doc = JsonValue.objectV(m);
    var b = sync.tests.Seed.build(doc);
    var ack = append(root, b.c, [b.pack]);
    if (ack.refused.length > 0) throw 'fork: append refused ${Wire.ser(ack)}';
    Ledger.saveHead(dir(root, b.c) + "/HEAD", b.c);
    return b.c;
  }

  // A creation's human-readable name: the name.json file in the creation dir,
  // or "" if unset. A name is not a secret — it labels the site in the manage
  // list. The file is written by the client after generation; until then a
  // creation lists with the empty string.
  public static function name(root: String, c: String): String {
    var p = root + "/" + c + "/name.json";
    if (!sys.FileSystem.exists(p)) return "";
    var s = sys.io.File.getContent(p);
    var o = try haxe.Json.parse(s) catch (e) "";
    var n = Reflect.field(o, "name");
    return n == null ? "" : Std.string(n);
  }

  // Write the name.json file for a creation. A missing creation is refused.
  public static function saveName(root: String, c: String, name: String): Void {
    if (!sys.FileSystem.exists(dir(root, c))) throw 'saveName: creation $c not stored';
    var d = root + "/" + c;
    sys.io.File.saveContent(d + "/name.json", haxe.Json.stringify({name: name}));
  }

  // The hosts this creation is published to: reads links.json in the creation
  // dir, returns the array of hosts. A missing file returns [].
  public static function links(root: String, c: String): Array<String> {
    var p = root + "/" + c + "/links.json";
    if (!sys.FileSystem.exists(p)) return [];
    var s = sys.io.File.getContent(p);
    var o = try haxe.Json.parse(s) catch (e) return [];
    var a = Reflect.field(o, "hosts");
    if (a == null) return [];
    return try cast a catch (e) [];
  }

  // Publish: map a bare host to a creation by writing links.json. One host maps
  // to one creation; a second publish of the same host overwrites (the operator
  // is renaming, not multihoming). A missing creation is refused.
  public static function link(root: String, host: String, c: String): Void {
    if (!sys.FileSystem.exists(dir(root, c))) throw 'link: creation $c not stored';
    var hosts = [host];
    for (h in links(root, c)) if (h != host) hosts.push(h);
    var d = root + "/" + c;
    sys.io.File.saveContent(d + "/links.json", haxe.Json.stringify({hosts: hosts}));
  }

  // Erase a creation: remove the entire <root>/<c> directory tree. A missing
  // creation is a no-op (idempotent delete).
  public static function erase(root: String, c: String): Void {
    var d = root + "/" + c;
    if (!sys.FileSystem.exists(d)) return;
    var walk = null;
    walk = function(p: String) {
      for (e in sys.FileSystem.readDirectory(p)) {
        var f = p + "/" + e;
        if (sys.FileSystem.isDirectory(f)) walk(f);
        else sys.FileSystem.deleteFile(f);
      }
      sys.FileSystem.deleteDirectory(p);
    };
    walk(d);
  }

  public static function setHead(root: String, c: String, h: String): Void {
    var known = byId(versionsOf(root, c));
    if (!known.exists(h)) throw 'head: $h not stored';
    Ledger.saveHead(dir(root, c) + "/HEAD", h);
  }

  // Verified append in arrival order. Every op id and version hash is
  // recomputed; the closure invariant (parents, ops, event ranges) is checked
  // per pack. A refused pack stores none of its records; a pack already
  // present is a byte no-op that still counts as stored.
  public static function append(root: String, c: String, packs: Array<Pack>): SendAck {
    var led = dir(root, c);
    if (!sys.FileSystem.exists(led)) sys.FileSystem.createDirectory(led);
    var evPath = led + "/events.jsonl";
    var vPath = led + "/versions.jsonl";

    var evs = kernel.events.Events.load(evPath).events;
    var map = byId(Ledger.loadVersions(vPath));
    var bytes = new Map<Int, String>();
    for (e in evs) bytes.set(e.i, e.toString());
    var opIds = new Map<String, Bool>();
    for (o in Ops.coalesce(evs)) opIds.set(o.id, true);

    var stored: Array<String> = [];
    var refused: Array<Refusal> = [];
    for (k => p in packs) {
      var why = check(p, 'packs[$k]', c, map, bytes, opIds);
      if (why != "") {
        refused.push(new Refusal(p.v.v, why));
        continue;
      }
      if (!map.exists(p.v.v)) {
        for (e in p.ev) if (!bytes.exists(e.i)) {
          kernel.events.Events.append(evPath, e);
          bytes.set(e.i, e.toString());
        }
        Ledger.saveVersion(vPath, p.v);
        map.set(p.v.v, p.v);
        for (o in p.ops) opIds.set(o.id, true);
      }
      stored.push(p.v.v);
    }
    return new SendAck(stored, refused);
  }

  static function check(p: Pack, path: String, c: String, map: Map<String, Version>,
                        bytes: Map<Int, String>, opIds: Map<String, Bool>): String {
    for (j => o in p.ops) if (Ops.opHash(o) != o.id) return '$path.ops[$j].id: hash mismatch';
    if (Ledger.vhash(p.v) != p.v.v) return '$path.v: hash mismatch';
    if (p.v.parents.length == 0 && p.v.v != c) return '$path.v: root ${p.v.v} is not creation $c';
    for (i => par in p.v.parents) if (!map.exists(par)) return '$path.v.parents[$i]: $par not stored';

    var here = new Map<String, Bool>();
    for (o in p.ops) here.set(o.id, true);
    for (i => id in p.v.ops) if (!here.exists(id) && !opIds.exists(id)) return '$path.v.ops[$i]: $id not present';

    var idx = new Map<Int, Bool>();
    var last = -1;
    for (j => e in p.ev) {
      if (e.i <= last) return '$path.ev[$j]: index ${e.i} out of order';
      last = e.i;
      var was = bytes.get(e.i);
      if (was != null && was != e.toString()) return '$path.ev[$j]: index ${e.i} conflicts with stored event';
      idx.set(e.i, true);
    }
    for (j => o in p.ops) {
      var i = o.from;
      while (i <= o.to) {
        if (!idx.exists(i) && !bytes.exists(i)) return '$path.ops[$j]: event $i not present';
        i++;
      }
    }
    return "";
  }
  #end
}

// One index entry. Not a sixth wire record: the index is served the way the
// boundary is, as a canonical JsonValue, so the closed five stay five. `head`
// is an omitted key when absent, never a sentinel — the ledger's law.
class Proj {
  public var c: String;
  public var head: String;
  public var n: Int;

  public function new(c: String, head: String, n: Int) {
    this.c = c; this.head = head; this.n = n;
  }

  public function toJson(): JsonValue {
    var m = new Map<String, JsonValue>();
    m.set("c", JsonValue.stringV(c));
    if (head != "") m.set("head", JsonValue.stringV(head));
    m.set("n", JsonValue.intV(n));
    return JsonValue.objectV(m);
  }

  // One reader, the same path-qualified refusals the wire records use — Wire's
  // helpers are the only place a shape is checked in this subsystem.
  public static function of(j: JsonValue, path: String): Proj {
    var m = Wire.obj(j, path, ["c", "n"], ["head"]);
    return new Proj(Wire.str(m.get("c"), Wire.at(path, "c")),
                    m.exists("head") ? Wire.str(m.get("head"), Wire.at(path, "head")) : "",
                    Wire.num(m.get("n"), Wire.at(path, "n")));
  }

  public static function list(j: JsonValue, path: String): Array<Proj> {
    return [for (i => e in Wire.arr(j, path)) of(e, Wire.ix(path, i))];
  }

  public static function json(ps: Array<Proj>): JsonValue {
    return JsonValue.arrayV([for (p in ps) p.toJson()]);
  }
}
