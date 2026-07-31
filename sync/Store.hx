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

  public static function packsOf(root: String, c: String): Array<Pack> {
    var led = dir(root, c);
    return pack(kernel.events.Events.load(led + "/events.jsonl").events,
                Ledger.loadVersions(led + "/versions.jsonl"));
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

  public static function setHead(root: String, c: String, h: String): Void {
    var known = byId(versionsOf(root, c));
    if (!known.exists(h)) throw 'head: $h not stored';
    Ledger.saveHead(dir(root, c) + "/HEAD", h);
  }

  // The stored creations, sorted, so two starts over the same directory print
  // the same bytes.
  public static function creations(root: String): Array<String> {
    if (!sys.FileSystem.exists(root)) return [];
    var cs = [
      for (f in sys.FileSystem.readDirectory(root))
        if (sys.FileSystem.exists(dir(root, f) + "/versions.jsonl")) f
    ];
    cs.sort(Reflect.compare);
    return cs;
  }

  // Fold the stored ledger to the head's state. The genesis of every creation
  // is the empty object: a document exists only as the ops that built it, so
  // the three files are self-contained and the server needs no side channel.
  public static function state(root: String, c: String): String {
    var led = dir(root, c);
    var evs = kernel.events.Events.load(led + "/events.jsonl").events;
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    var h = Ledger.loadHead(led + "/HEAD");
    if (h == "") {
      var ls = leaves(versions);
      if (ls.length != 1) throw 'creation $c: no head and ${ls.length} leaves';
      h = ls[0];
    }
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), h);
    return Canonical.serialize(snap.state);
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
