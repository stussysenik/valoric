package;

import kernel.ir.Ir;
import kernel.eval.*;
import kernel.ledger.*;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import kernel.canonical.*;
import kernel.corpus.Corpus as Archetype;
import kernel.events.Event;
import kernel.events.EventKind;

#if !js
import kernel.golem.*;
import kernel.golem.Provider;
import kernel.golem.Provider.Reg;
import kernel.golem.Wire.Wires;
import sync.Wire.Pack;
import sync.Store;
#end

// Generate — pure logic for the /api/generate endpoint.
//
// This class is compiled to JS by Haxe and imported by the thin
// api/generate.js wrapper. The wrapper handles the Vercel HTTP
// protocol; this class handles the product logic.
//
// Two paths:
//   1. Template: load a corpus archetype, seed it, serve. No LLM call.
//      This is the free tier — zero COGS.
//   2. LLM: relay the prompt to the golem provider (native target only).

typedef SeedResult = {c: String, pack: sync.Wire.Pack, ops: Array<kernel.ops.Op>, ev: Array<kernel.events.Event>};

class Generate {
  static var STORE = "/tmp/valoric-store";

  public static function handle(bodyJson: String): String {
    var o = try haxe.Json.parse(bodyJson)
      catch(e) return haxe.Json.stringify({ok:false, msg:"not JSON"});

    var prompt = Reflect.field(o, "prompt");
    var template = Reflect.field(o, "template");

    // Template path — free tier, no LLM
    if (template != null) {
      var j = Archetype.load(Std.string(template));
      if (j == null)
        return haxe.Json.stringify({ok:false, msg:'no template "$template"'});
      return seedAndRespond(j);
    }

    if (prompt == null)
      return haxe.Json.stringify({ok:false, msg:"missing prompt or template"});

    #if js
    // Free tier, zero COGS: map the prompt to the nearest corpus archetype
    // by keyword, then personalize it — the business name from the prompt
    // replaces the archetype's placeholder, so the served page says *their*
    // name, not "Acme". The refusal is a refusal of the *archetype*,
    // never a half page. The native target's LLM path is unchanged.
    var t = pickTemplate(prompt);
    var j = Archetype.load(t);
    if (j == null)
      return haxe.Json.stringify({ok:false, msg:'no template "$t" for prompt'});
    return seedAndRespond(personalize(j, prompt));
    #else
    var key = Std.string(Reflect.field(o, "key") ?? "");
    if (key == "")
      return haxe.Json.stringify({ok:false, msg:"no key — set GOLEM_KEY or send key in body"});

    var g = Reg.pick(read(key));
    if (g == null)
      return haxe.Json.stringify({ok:false, msg:"no provider for key"});

    var wire = Wires.live(key);
    var bytes = Golem.create(g, wire, Std.string(prompt));
    if (bytes == "")
      return haxe.Json.stringify({ok:false, msg:"provider answered nothing"});

    switch Repair.parseWithRepair(bytes, g, wire) {
      case Ok(doc):
        return seedAndRespond(doc);
      case Fail(why):
        return haxe.Json.stringify({ok:false, gate:why.gate, path:why.path, msg:why.msg});
    }
    #end
  }

  // Build a creation from a document and seed it into the store.
  static function seedAndRespond(doc: String): String {
    var parsed = Canonical.parse(doc);
    var seed = buildSeed(parsed);
    #if js
    JStore.append(STORE, seed.c, [seed.pack]);
    #else
    if (!sys.FileSystem.exists(STORE)) sys.FileSystem.createDirectory(STORE);
    Store.append(STORE, seed.c, [seed.pack]);
    Ledger.saveHead(sync.Store.dir(STORE, seed.c) + "/HEAD", seed.c);
    #end
    return haxe.Json.stringify({ok:true, creation:seed.c});
  }

  // Pure seed construction: events from document keys, ops from events,
  // version from commit. The same logic as sync.tests.Seed.build but
  // inlined so the JS target doesn't pull in Sys calls.
  static function buildSeed(doc: JsonValue): SeedResult {
    var keys = [for (k in doc.oval.keys()) k];
    keys.sort(Reflect.compare);
    var ev = [for (i => k in keys) makeKey(i, 100 + i, k, doc.oval.get(k))];
    var ops = Ops.coalesce(ev);
    var v = Ledger.commit("", [for (o in ops) o]).version;
    return {c: v.v, pack: makePack(v, ops, ev), ops: ops, ev: ev};
  }

  static function makePack(v: Ledger.Version, ops: Array<Op>, ev: Array<Event>): sync.Wire.Pack {
    return new sync.Wire.Pack(v, ops, ev);
  }

  static function makeKey(i: Int, t: Int, path: String, to: JsonValue): Event {
    var p = new Map<String, JsonValue>();
    p.set("p", JsonValue.stringV(path));
    p.set("t", to);
    return new Event(i, t, Human, Key, JsonValue.objectV(p));
  }

  #if !js
  static function read(key: String): Map<String, String> {
    var m = new Map();
    m.set("CEREBRAS_API_KEY", key);
    return m;
  }
  #end

  #if js
  // Keyword → archetype. The closed ladder the landing page's free tier
  // speaks; anything unmapped lands on the generic landing document.
  static function pickTemplate(prompt: String): String {
    var p = prompt.toLowerCase();
    if (p.indexOf("restaurant") >= 0 || p.indexOf("food") >= 0 || p.indexOf("menu") >= 0
      || p.indexOf("cafe") >= 0 || p.indexOf("coffee") >= 0 || p.indexOf("taco") >= 0
      || p.indexOf("bar") >= 0 || p.indexOf("pizza") >= 0)
      return "restaurant";
    if (p.indexOf("shop") >= 0 || p.indexOf("store") >= 0 || p.indexOf("product") >= 0
      || p.indexOf("ecommerce") >= 0 || p.indexOf("cart") >= 0 || p.indexOf("buy") >= 0)
      return "shop";
    if (p.indexOf("portfolio") >= 0 || p.indexOf("designer") >= 0 || p.indexOf("photographer") >= 0
      || p.indexOf("resume") >= 0 || p.indexOf("cv") >= 0)
      return "portfolio";
    if (p.indexOf("blog") >= 0 || p.indexOf("newsletter") >= 0 || p.indexOf("writing") >= 0
      || p.indexOf("essay") >= 0 || p.indexOf("posts") >= 0)
      return "blog";
    return "landing";
  }

  // Personalize a seeded document: replace the archetype's placeholder business
  // name with the one the user actually typed — *everywhere* it appears, not
  // just the headline. The about-section and quotes bake the name in too; a
  // page that says "Noodle Nirvana" up top but "Sol y Luna" in the body loses
  // trust. No-op when the prompt carries no recognizable name.
  public static function personalize(doc: String, prompt: String): String {
    var name = extractName(prompt);
    if (name == null) return doc;
    var orig = archetypeName(doc);
    if (orig == null || orig == name) return doc;
    return StringTools.replace(doc, orig, name);
  }

  // The archetype's own business name — the content of its `id":"name"` node.
  public static function archetypeName(doc: String): Null<String> {
    var re = ~/"id":"name","k":"text","content":"([^"]*)"/;
    return re.match(doc) ? re.matched(1) : null;
  }

  // Pull a business name out of a prompt. Recognizes "called/named X" and
  // "X in <city>"; strips trailing location suffixes ("in Brooklyn") so the
  // name stays a name. Returns null when nothing looks name-y, so the caller
  // keeps the archetype default.
  public static function extractName(prompt: String): Null<String> {
    var p = prompt.toLowerCase();
    for (prefix in ["called ", "named ", "name is "]) {
      var i = p.indexOf(prefix);
      if (i >= 0) {
        return cap(clean(prompt.substr(i + prefix.length)));
      }
    }
    // "X in <city>" — a run before " in ". Reject descriptions that open
    // with an article or a common descriptor ("a nice restaurant" is not a
    // name); only a proper-looking noun phrase qualifies.
    var inIdx = p.indexOf(" in ");
    if (inIdx > 0) {
      var cand = clean(prompt.substr(0, inIdx));
      if (cand.length > 0 && cand.length < 40 && !isDescriptor(cand)) return cap(cand);
    }
    return null;
  }

  static function isDescriptor(s: String): Bool {
    var lower = StringTools.trim(s).toLowerCase();
    for (prefix in ["a ", "an ", "the ", "my ", "some "])
      if (lower.indexOf(prefix) == 0) return true;
    return false;
  }

  // Strip everything from the first ", in / near / on / with / for" onward —
  // those are location or clause suffixes, not part of the name.
  static function clean(s: String): String {
    var lower = s.toLowerCase();
    var cut = s.length;
    for (suffix in [" in ", " near ", " on ", " with ", " for ", ",", "."]) {
      var i = lower.indexOf(suffix);
      if (i >= 0 && i < cut) cut = i;
    }
    return StringTools.trim(s.substr(0, cut));
  }

  static function cap(s: String): String {
    if (s.length == 0) return s;
    return s.charAt(0).toUpperCase() + s.substr(1);
  }
  #end
}
