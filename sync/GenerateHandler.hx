package sync;

import haxe.io.Bytes;
import kernel.canonical.Canonical;
import kernel.golem.*;
import kernel.golem.Provider;
import kernel.golem.Provider.Reg;
import kernel.ledger.Ledger;
import sync.Http.Res;
import sync.Store.Proj;

// The generate seam: a thin shell over the golem wire. Pure derivation above
// the #if, three new routes' worth of handlers below it. No socket in this file;
// the wire is injected so every gate leg runs against a recorded transcript.
class GenerateHandler {
  // POST /v0/generate — generate a document from a sentence. Picks the first
  // provider whose key is present (PNone if none), builds the wire, runs
  // Golem.spawn + Repair.parseWithRepair. Returns the canonical IR bytes or a
  // pathed refusal. The key lives in valoricd's environment, never in a served
  // byte, so the face posts here with no Authorization header of its own.
  public static function apply(store: String, prompt: String, key: String, up: String -> kernel.golem.Wire): Res {
    var g = kernel.golem.Provider.Reg.pick(read(key));
    if (g == null)
      return json(400, {ok: false, gate: "G1Shape", path: "golem/provider",
        msg: "No LLM key. Set CEREBRAS_API_KEY or GROQ_API_KEY."});
    var w = up(key);
    var bytes = Golem.create(g, w, prompt);
    if (bytes == "")
      return json(400, {ok: false, gate: "G1Shape", path: "golem/provider",
        msg: "the provider answered nothing"});
    switch Repair.parseWithRepair(bytes, g, w) {
      case Ok(doc):
        // Store the new creation so it can be served and published.
        var b = sync.tests.Seed.build(Canonical.parse(doc));
        Store.append(store, b.c, [b.pack]);
        kernel.ledger.Ledger.saveHead(Store.dir(store, b.c) + "/HEAD", b.c);
        return json(200, {ok: true, creation: b.c, doc: doc});
      case Fail(why):
        return json(400, {ok: false, gate: gateName(why.gate), path: why.path, msg: why.msg});
    }
  }

  // GET /v0/sites — the stored-creation index augmented with link info.
  public static function sites(store: String): Res {
    var ps = Store.list(store);
    var out = [for (p in ps) {
      c: p.c, name: Store.name(store, p.c), n: p.n,
      links: Store.links(store, p.c)
    }];
    return json(200, {ok: true, sites: out});
  }

  // DELETE /c/<creation> — erase a creation. Idempotent: a missing creation
  // returns {ok:true}.
  public static function erase(store: String, c: String): Res {
    if (!sys.FileSystem.exists(Store.dir(store, c)))
      return json(200, {ok: true});
    Store.erase(store, c);
    return json(200, {ok: true});
  }

  // POST /v0/publish — assign a URL to a creation. Validates the creation
  // exists and the host is a bare host (no scheme, no path), writes the link,
  // returns the live URL.
  public static function publish(store: String, c: String, host: String): Res {
    if (!sys.FileSystem.exists(Store.dir(store, c)))
      return json(400, {ok: false, msg: "creation not stored"});
    if (host.indexOf("://") >= 0 || host.indexOf("/") >= 0)
      return json(400, {ok: false, msg: "host must be bare: example.com"});
    if (host.indexOf(".") < 0)
      return json(400, {ok: false, msg: "host must be a domain: example.com"});
    Store.link(store, host, c);
    return json(200, {ok: true, url: 'https://$host/c/$c'});
  }

  // The key as a map of env vars, read once per request. Reg.pick reads this
  // shape; building it here keeps the env-var names in one place.
  static function read(key: String): Map<String, String> {
    var m = new Map<String, String>();
    if (key != "")
      for (k in Reg.order()) m.set(Reg.env(k), key);
    return m;
  }

  static function gateName(g: kernel.ir.Ir.Gate): String {
    return switch g {
      case G1Shape: "G1Shape";
      case G2Graph: "G2Graph";
    }
  }

  // A JSON response with a status code. application/json; charset=utf-8.
  static function json(code: Int, body: Dynamic): Res {
    return new Res(code, Bytes.ofString(haxe.Json.stringify(body)),
      "application/json; charset=utf-8");
  }
}
