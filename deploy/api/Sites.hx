package;

import kernel.canonical.*;
import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.*;
import kernel.corpus.Corpus as Archetype;

#if !js
import sync.Store;
#end

// Sites — list stored creations.

class Sites {
  static var STORE = "/tmp/valoric-store";

  public static function handle(): String {
    #if js
    var ps = JStore.list(STORE);
    var out = [];
    for (p in ps) {
      var name = p.c.substr(0, 8);
      try {
        if (JStore.exists(STORE, p.c)) {
          var versions = JStore.versionsOf(STORE, p.c);
          if (versions.length > 0) {
            var head = JStore.headOf(STORE, p.c);
            var evs = JStore.eventsOf(STORE, p.c);
            var snap = kernel.ledger.Ledger.state(
              JsonValue.objectV(new Map()), versions, kernel.ops.Ops.coalesce(evs), head);
            var doc = Canonical.serialize(snap.state);
            name = extractName(doc);
          }
        }
      } catch (e) {}
      out.push({c: p.c, name: name, n: p.n});
    }
    return haxe.Json.stringify({ok: true, sites: out});
    #else
    if (!sys.FileSystem.exists(STORE))
      return haxe.Json.stringify({ok: true, sites: []});

    var ps = sync.Store.list(STORE);
    var out = [];
    for (p in ps) {
      var name = p.c.substr(0, 8);
      try {
        var led = sync.Store.dir(STORE, p.c);
        var head = kernel.ledger.Ledger.loadHead(led + "/HEAD");
        var versions = kernel.ledger.Ledger.loadVersions(led + "/versions.jsonl");
        if (versions.length > 0) {
          var evs = kernel.events.Events.load(led + "/events.jsonl").events;
          var snap = kernel.ledger.Ledger.state(
            JsonValue.objectV(new Map()), versions, kernel.ops.Ops.coalesce(evs), head);
          var doc = Canonical.serialize(snap.state);
          name = extractName(doc);
        }
      } catch (e) {}
      out.push({c: p.c, name: name, n: p.n});
    }
    return haxe.Json.stringify({ok: true, sites: out});
    #end
  }

  static function extractName(doc: String): String {
    return switch Parse.parseApp(doc) {
      case PApp(app):
        findHead(app.root);
      case PRefusal(_):
        doc.substr(0, 20);
    }
  }

  static function findHead(n: Node): String {
    if (n.role == RHead) {
      return switch n.k {
        case NText(content): content;
        case _: findHeadInKids(n);
      }
    }
    return findHeadInKids(n);
  }

  static function findHeadInKids(n: Node): String {
    var kids = ui.Eval.kids(n);
    for (k in kids) {
      var child: Node = {id: k.id, k: k.k, style: {}, role: k.role};
      var h = findHead(child);
      if (h != "") return h;
    }
    return "Untitled";
  }
}
