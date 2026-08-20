package;

// JStore — store for the JS (Vercel serverless) target.
//
// On Vercel, /tmp is ephemeral per instance and sys.io.File does not exist
// on the JS target, so the ledger is persisted through node's fs as a
// write-through cache: every append lands on disk (same JSONL layout as
// sync.Store) and a fresh module — a dev worker, a cold instance — rebuilds
// its in-memory view from /tmp on first use. A creation written by one
// request is visible to the next within an instance, which is the
// warm-instance guarantee the demo/MVP tier needs (levelsio loop).

import kernel.canonical.*;
import kernel.events.Event;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Wire.Pack;

class JStore {
  static var store = new Map<String, {versions: Array<Version>, evs: Array<Event>, head: String}>();
  static var fs: Dynamic = null;
  static var loaded = false;

  static function fsInit(): Dynamic {
    if (fs == null) fs = untyped __js__('require("fs")');
    return fs;
  }

  // Read every stored creation into the cache once. Write-through keeps the
  // cache current afterwards; a second process's writes are picked up on the
  // next reload, which only ever happens once per module.
  static function reload(root: String): Void {
    if (loaded) return;
    loaded = true;
    var f = fsInit();
    if (f == null) return;
    try {
      var names: Array<String> = untyped f.readdirSync(root);
      for (n in names) {
        try {
          if (untyped !f.existsSync(root + "/" + n + "/versions.jsonl")) continue;
          readCreation(root, n);
        } catch (e: Dynamic) {}
      }
    } catch (e: Dynamic) {}
  }

  static function readCreation(root: String, c: String): Void {
    var f = fsInit();
    try {
      var versions = readVersions(untyped f.readFileSync(root + "/" + c + "/versions.jsonl", "utf8"));
      var evs = readEvents(untyped f.readFileSync(root + "/" + c + "/events.jsonl", "utf8"));
      var head = "";
      try {
        head = StringTools.trim(untyped f.readFileSync(root + "/" + c + "/HEAD", "utf8"));
      } catch (e: Dynamic) {}
      store.set(c, {versions: versions, evs: evs, head: head});
    } catch (e: Dynamic) {}
  }

  static function readVersions(content: String): Array<Version> {
    var out = [];
    for (line in content.split("\n")) {
      if (StringTools.trim(line) == "") continue;
      try {
        out.push(Version.fromJson(Canonical.parse(line)));
      } catch (e: Dynamic) {}
    }
    return out;
  }

  static function readEvents(content: String): Array<Event> {
    var out = [];
    for (line in content.split("\n")) {
      if (StringTools.trim(line) == "") continue;
      try {
        var v = Canonical.parse(line);
        var o: JsonObject = cast v;
        var i = (cast o.map.get("i"): JsonInt).n;
        var t = (cast o.map.get("t"): JsonInt).n;
        var w = Event.parseWriter((cast o.map.get("w"): JsonString).s);
        var k = Event.parseKind((cast o.map.get("k"): JsonString).s);
        var p = o.map.get("p");
        out.push(new Event(i, t, w, k, p));
      } catch (e: Dynamic) {}
    }
    return out;
  }

  static function appendLine(path: String, line: String): Void {
    var f = fsInit();
    if (f == null) return;
    try {
      untyped f.appendFileSync(path, line + "\n");
    } catch (e: Dynamic) {}
  }

  public static function dir(root: String, c: String): String {
    return root + "/" + c;
  }

  public static function append(root: String, c: String, packs: Array<Pack>): Dynamic {
    reload(root);
    if (!store.exists(c)) {
      store.set(c, {versions: [], evs: [], head: ""});
    }
    var entry = store.get(c);
    var f = fsInit();
    var led = dir(root, c);
    if (f != null) {
      try {
        untyped f.mkdirSync(led, {recursive: true});
      } catch (e: Dynamic) {}
    }
    var stored = [];
    for (p in packs) {
      var exists = false;
      for (v in entry.versions) {
        if (v.v == p.v.v) { exists = true; break; }
      }
      if (!exists) {
        for (e in p.ev) {
          entry.evs.push(e);
          appendLine(led + "/events.jsonl", e.toString());
        }
        entry.versions.push(p.v);
        appendLine(led + "/versions.jsonl", p.v.toString());
        entry.head = p.v.v;
        if (f != null) {
          try {
            untyped f.writeFileSync(led + "/HEAD", entry.head);
          } catch (e: Dynamic) {}
        }
      }
      stored.push(p.v.v);
    }
    return {stored: stored, refused: []};
  }

  public static function list(root: String): Array<Dynamic> {
    reload(root);
    var out = [];
    for (c in store.keys()) {
      var entry = store.get(c);
      out.push({c: c, head: entry.head, n: entry.versions.length});
    }
    return out;
  }

  public static function versionsOf(root: String, c: String): Array<Version> {
    reload(root);
    if (!store.exists(c)) return [];
    return store.get(c).versions;
  }

  public static function headOf(root: String, c: String): String {
    reload(root);
    if (!store.exists(c)) return "";
    return store.get(c).head;
  }

  public static function eventsOf(root: String, c: String): Array<Event> {
    reload(root);
    if (!store.exists(c)) return [];
    return store.get(c).evs;
  }

  public static function exists(root: String, c: String): Bool {
    reload(root);
    return store.exists(c);
  }
}
