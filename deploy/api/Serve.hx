package;

import kernel.ir.Ir;
import kernel.eval.*;
import kernel.ledger.*;
import kernel.canonical.*;
import kernel.corpus.Corpus as Archetype;
import kernel.ops.Ops;
import kernel.ir.Parse;

import kernel.eval.Eval.Rt;
#if !js
import sync.Store;
#end

// Serve — fold a stored creation and render the live page.
//
// Three modes:
//   1. /c/<id> — the running page (HTML with embedded runtime)
//   2. /edit/<id> — the editor (HTML with embedded IR + cohesion layer)
//   3. /api/serve/<id> — JSON {ok, html} for the serverless wrapper
//
// The running page and the editor both fold the same ledger through the
// same evaluator. The only difference is what gets embedded: the runtime
// for the running page, the IR for the editor.

class Serve {
  static var STORE = "/tmp/valoric-store";
  static var TOKENS = "";

  static function init() {
    if (TOKENS == "") {
      try {
        #if js
        TOKENS = loadTokens();
        #else
        TOKENS = sys.io.File.getContent("ds/tokens.json");
        #end
      } catch (e) {
        TOKENS = "{}";
      }
    }
  }

  #if js
  // Load tokens from the ds/tokens.json resource embedded at compile time
  static function loadTokens(): String {
    // For JS target, we embed a minimal token set
    return haxe.Resource.getString("tokens") != null ? haxe.Resource.getString("tokens") : "{}";
  }
  #end

  // Fold the ledger to the serving head's snapshot.
  public static function foldCreation(id: String): Null<Rt> {
    init();
    #if js
    if (!JStore.exists(STORE, id)) return null;
    var versions = JStore.versionsOf(STORE, id);
    if (versions.length == 0) return null;
    var head = JStore.headOf(STORE, id);
    if (head == "") return null;
    var evs = JStore.eventsOf(STORE, id);
    #else
    var led = sync.Store.dir(STORE, id);
    if (!sys.FileSystem.exists(led + "/versions.jsonl")) return null;
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0) return null;
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "") return null;
    var evs = kernel.events.Events.load(led + "/events.jsonl").events;
    #end
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head);
    return switch Parse.parseApp(Canonical.serialize(snap.state)) {
      case PApp(app): Eval.init(app);
      case PRefusal(_): null;
    }
  }

  // Render the running page (for /c/<id>).
  public static function renderPage(id: String): String {
    init();
    #if js
    if (!JStore.exists(STORE, id)) return "Not found";
    var versions = JStore.versionsOf(STORE, id);
    if (versions.length == 0) return "Not found";
    var head = JStore.headOf(STORE, id);
    if (head == "") return "Not found";
    var evs = JStore.eventsOf(STORE, id);
    #else
    var led = sync.Store.dir(STORE, id);
    if (!sys.FileSystem.exists(led + "/versions.jsonl"))
      return "Not found";
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0) return "Not found";
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "") return "Not found";
    var evs = kernel.events.Events.load(led + "/events.jsonl").events;
    #end
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head);
    var lang = #if js null #else sync.Store.loadLang(STORE, id) #end;
    // runtime=true: the page carries the evaluator, so a control has
    // something to press against — a served creation runs (D44).
    return Eval.renderPage(Canonical.serialize(snap.state), TOKENS, null, lang, id, null, true);
  }

  // Render the editor page (for /edit/<id>). Embeds the IR as JSON so
  // the frontend Cohesion layer can mount four views from one state.
  public static function renderEditor(id: String): String {
    init();
    #if js
    if (!JStore.exists(STORE, id)) return "Not found";
    var versions = JStore.versionsOf(STORE, id);
    if (versions.length == 0) return "Not found";
    var head = JStore.headOf(STORE, id);
    if (head == "") return "Not found";
    var evs = JStore.eventsOf(STORE, id);
    #else
    var led = sync.Store.dir(STORE, id);
    if (!sys.FileSystem.exists(led + "/versions.jsonl"))
      return "Not found";
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0) return "Not found";
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "") return "Not found";
    var evs = kernel.events.Events.load(led + "/events.jsonl").events;
    #end
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head);
    var doc = Canonical.serialize(snap.state);

    // Read the editor template and embed the IR
    var template = "";
    try {
      #if js
      template = loadEditorTemplate();
      #else
      template = sys.io.File.getContent("public/editor.html");
      #end
    } catch (e) {
      return "editor template not found";
    }

    // Embed the IR and id as JS globals the cohesion layer reads
    var embedded = StringTools.replace(template,
      "// The document JSON is embedded by the serve endpoint",
      'window.__VALORIC_DOC__ = $doc;\n  window.__VALORIC_ID__ = "$id";');

    return embedded;
  }

  #if js
  static function loadEditorTemplate(): String {
    return haxe.Resource.getString("editor") != null ? haxe.Resource.getString("editor") : "";
  }
  #end

  public static function handle(id: String): String {
    var html = renderPage(id);
    if (html == "Not found")
      return haxe.Json.stringify({ok: false, msg: "creation not found"});
    return haxe.Json.stringify({ok: true, html: html});
  }

  public static function handleEdit(id: String): String {
    var html = renderEditor(id);
    if (html == "Not found")
      return haxe.Json.stringify({ok: false, msg: "creation not found"});
    return haxe.Json.stringify({ok: true, html: html});
  }
}
