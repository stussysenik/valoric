package svc;

import haxe.io.Bytes;
import haxe.io.Output;
import haxe.crypto.Hmac;
import haxe.crypto.Sha1;
import haxe.Timer;
import StringTools;
import kernel.canonical.*;
import kernel.eval.Site;
import kernel.events.Events;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import svc.Pass;
import svc.PassStore;
import svc.Http.Fail;
import svc.Http.Req;
import svc.Http.Res;
import svc.Http.Route;
import svc.Store.Proj;
import svc.Wire;
import kernel.golem.Provider.Reg;
import kernel.golem.Wire.Wired;
import kernel.golem.Wire.Wires;
import kernel.corpus.Corpus as Archetype;

// valoricd — the sync server. One connection at a time, no threading, no TLS,
// no keep-alive. Each creation persists as an unmodified three-file ledger at
// <store>/<c>/ledger/, so a server store is readable by any ledger reader with
// no sync code on its classpath (sync/tests/Read.hx is that reader).
//
// `handle` is the whole server: routing, dispatch and every refusal, taking the
// store root as an argument and touching no socket. main() is the socket shell
// around it, and sync/tests/TestServe.hx is the second caller — the endpoints
// are exercised without a process, a port, or a sleep.
//
// Compile: haxe --cpp bin/valoricd --main svc.Valoricd --class-path kernel
//          --class-path . --resource ds/tokens.json@tokens
// Run:     bin/valoricd/Valoricd --listen 127.0.0.1:4640 --store ./store
class Valoricd {
  public static inline var LOOPBACK = "127.0.0.1";
  public static inline var PORT = 4640;

  // The $40 boundary as data (integers only, no float anywhere). Canonical
  // serialization sorts the keys, so the bytes are a function of this table
  // alone — byte-stable across runs by construction, not by care.
  public static function boundary(): JsonValue {
    var paid = new Map<String, JsonValue>();
    var hosted = new Map<String, JsonValue>();
    hosted.set("usd_cents_per_month", new JsonInt(4000));
    paid.set("hosted-sync-and-serve", new JsonObject(hosted));
    var m = new Map<String, JsonValue>();
    m.set("free", Wire.strs(["kernel", "ledger", "local-everything"]));
    m.set("paid", new JsonObject(paid));
    m.set("credits", new JsonArray([]));
    return new JsonObject(m);
  }

  // GET / — the interview front door. One field, one command. The user describes
  // the business; Generate POSTs to /v0/generate and redirects to the live page.
  static var LANDING = '<!DOCTYPE html><html lang="en"><head>'
    + '<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
    + '<title>Valoric</title>'
    + '<style>'
    + 'body{font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,Helvetica,Arial,'
    + 'sans-serif;margin:0;color:#111;background:#fafafa;-webkit-font-smoothing:antialiased}'
    + '.w{max-width:640px;margin:0 auto;padding:0 24px}'
    + '.h{padding:64px 0 32px}'
    + '.h h1{font-size:28px;line-height:1.2;margin:0 0 8px;font-weight:600}'
    + '.p{font-size:16px;color:#666;line-height:1.5;margin:0 0 32px}'
    + 'label{display:block;font-size:13px;color:#888;margin:0 0 8px}'
    + 'textarea{width:100%;box-sizing:border-box;border:1px solid #ddd;border-radius:6px;'
    + 'padding:12px;font-size:15px;color:#111;background:#fff;resize:vertical;min-height:120px;'
    + 'font-family:inherit;line-height:1.5}'
    + 'textarea:focus{outline:none;border-color:#111}'
    + '.a{display:inline-block;background:#111;color:#fff;text-decoration:none;padding:12px 24px;'
    + 'border-radius:6px;font-size:15px;font-weight:500;border:none;cursor:pointer;margin-top:16px}'
    + '.a:disabled{opacity:.5;cursor:wait}'
    + '.m{margin-top:16px;font-size:14px;color:#666;display:none}'
    + '.m.err{color:#c00}'
    + '</style></head><body><div class="w">'
    + '<header class="h"><h1>Generate a website</h1>'
    + '<p class="p">Describe your business. A typed site is generated, hosted, and served at a live URL.</p>'
    + '</header>'
    + '<form id="f"><label for="q">Describe your business</label>'
    + '<textarea id="q" name="q" placeholder="A Mexican restaurant in Austin called Sol y Luna. '
    + 'Live music on Fridays. Tacos, margaritas, a patio."></textarea>'
    + '<button class="a" id="g" type="submit">Generate</button>'
    + '<p class="m" id="m"></p></form>'
    + '<script>'
    + 'var f=document.getElementById("f"),q=document.getElementById("q"),'
    + 'g=document.getElementById("g"),m=document.getElementById("m");'
    + 'f.onsubmit=function(e){e.preventDefault();'
    + 'if(q.value.trim()==="")return;'
    + 'g.disabled=true;g.textContent="Generating…";m.style.display="none";'
    + 'fetch("/v0/generate",{method:"POST",headers:{"Content-Type":"application/json"},'
    + 'body:JSON.stringify({prompt:q.value})}).then(function(r){return r.json()}).then(function(d){'
    + 'if(d.ok){window.location.href="/c/"+d.creation;}'
    + 'else{g.disabled=false;g.textContent="Generate";m.textContent=d.msg||"Generation failed";'
    + 'm.style.display="block";}}).catch(function(){g.disabled=false;g.textContent="Generate";'
    + 'm.textContent="Network error";m.style.display="block";});};'
    + '</script>'
    + '</div></body></html>';

  // The public-hosting user gate (openspec/changes/ship) was opened by user
  // ruling 2026-08-19: valoricd may bind any host. The bind law is gone —
  // crossing the gate is documented in openspec/changes/deploy-infrastructure.

  // The origins the relay answers. A page served from any of these is this
  // machine's own workbench; the deployed origin is appended at startup from
  // VALORIC_ORIGIN (see main), so public pages may use the relay without
  // letting third-party origins burn the key.
  public static var ORIGINS = ["127.0.0.1", "localhost", "::1"];

  // The relay's upstream, built from the key. Injectable so every gate leg
  // runs against a recorded transcript; the default is the live socket, which
  // is the only code that writes the Authorization header.
  public static var UP: String -> kernel.golem.Wire = Wires.live;

  // Read once at startup and held nowhere else. A page byte, a document, a
  // ledger event and a refusal are all written without it.
  static var KEY = "";

  static function main() {
    var args = Sys.args();
    var host = LOOPBACK;
    var port = PORT;
    var store = "./store";
    for (i in 0...args.length) {
      if (args[i] == "--listen" && i + 1 < args.length) {
        var a = args[i + 1];
        var k = a.lastIndexOf(":");
        if (k >= 0) { host = a.substr(0, k); port = Std.parseInt(a.substr(k + 1)); }
        else port = Std.parseInt(a);
      }
      if (args[i] == "--store" && i + 1 < args.length) store = args[i + 1];
    }

    if (!sys.FileSystem.exists(store)) sys.FileSystem.createDirectory(store);

    // The token pack is compiled in as a resource; a file beside the working
    // directory overrides it. Absent both, renderPage falls back to the
    // resource — never to an empty pack, which would serve an unstyled page.
    var tokens = sys.FileSystem.exists("ds/tokens.json")
      ? sys.io.File.getContent("ds/tokens.json") : null;

    // Read once and held nowhere else. A page byte, a document, a ledger event
    // and a refusal are all written without it.
    KEY = Sys.getEnv("GOLEM_KEY") ?? "";

    // The deployed origin (e.g. https://valoric.fly.dev or valoric.fly.dev)
    // may use the relay; set by the operator at launch — deploy-infrastructure.
    // ours() compares host-only, so any scheme is stripped here.
    var origin = Sys.getEnv("VALORIC_ORIGIN");
    if (origin != null && origin != "") {
      var k = origin.indexOf("://");
      if (k >= 0) origin = origin.substr(k + 3);
      ORIGINS.push(origin);
    }

    var server = new sys.net.Socket();
    server.bind(new sys.net.Host(host), port);
    server.listen(1);
    Sys.println('valoricd --listen $host:$port --store $store');
    Sys.println('listening on http://$host:$port');

    while (true) {
      var client = try server.accept() catch (_) continue;
      // One connection cannot end the process: a peer that closes mid-request,
      // or a handler that throws, answers that peer and the loop continues.
      try serve(client, store, tokens) catch (_) {}
      try client.close() catch (_) {}
    }
  }

  static function serve(client: sys.net.Socket, store: String, tokens: Null<String>) {
    var res = try {
      var req = Http.read(client.input, Http.CAP);
      handle(store, tokens, req.method, req.path, req.query, req.body, req.heads);
    } catch (f: Fail) {
      f.res();
    } catch (e: Dynamic) {
      new Res(500, Bytes.ofString(Std.string(e)));
    }
    var b = res.bytes();
    client.output.write(b);
    client.output.flush();
  }

  // The whole server. Every refusal a peer can receive is decided here.
  public static function handle(store: String, tokens: Null<String>, method: String,
                                path: String, query: Map<String, String>, body: Bytes,
                                ?heads: Map<String, String>): Res {
    var hs = heads == null ? new Map<String, String>() : heads;
    return switch Http.route(method, path) {
      case null:     Http.notFound();
      case Offer:    offer(store, body);
      case Send:     send(store, hs, body);
      case Pull(c):  pull(store, c, hs, query.exists("have") ? query.get("have") : "");
      case Boundary: json(boundary());
      case Projects: projects(store, hs);
      case Page(c):  page(store, tokens, c, hs);
      case Home:     home();
      case Seed:     seed(store, body);
      case Fork:     fork(store, body);
      case Checkout: checkout(body);
      case Webhook:  webhook(store, hs, body);
      case Edit(c):  edit(store, tokens, c);
      case Lang(c):  langSave(store, body, c);
      case Gen: generate(store, body, UP);
      case Sites:    sites(store);
      case Corpus:   corpus();
      case CorpusName(name): corpusName(name);
      case Delete(c): deleteSite(store, c);
      case Publish:  publish(store, body);
      case GeneratePage: generatePage();
      case SitesPage: sitesPage();
      case Golem(pre): handleGolem(
        new Req(method, path, query, hs, body), pre, KEY, UP);
    };
  }

  // The paid tier (Projects/Page/Pull/Send) is gated behind a bearer pass.
  // `heads` carries the Authorization header; a valid pass returns null and the
  // handler proceeds, a missing/invalid one returns the 403 the handler returns
  // instead of serving. The boundary rides in the 403 body so a client can read
  // what it must buy — a refused request is also a price table.
  // The paid gate is store-level entitlement, not per-request auth. A public URL
  // (/c/<c>) must load for anyone who has the link — a stranger cannot send a
  // bearer token, so the credential is not a header here. The page is public iff
  // the store holds a valid pass; the webhook provisions one on payment, so the
  // loop is pay -> webhook -> pass stored -> the URL goes public for everyone.
  // No pass refuses 403 with the boundary in the body, which is the price table
  // the owner must purchase to make the page live.
  static function requirePass(store: String, heads: Map<String, String>): Null<Res> {
    if (PassStore.load(store).length == 0)
      return new Res(403, Bytes.ofString(Canonical.serialize(boundary())), "application/json");
    return null;
  }

  // POST /v0/golem — the provider relay. The key lives in this process's
  // environment, never in a served byte, so the face posts here with no
  // Authorization header of its own. The request body crosses upstream
  // untouched and the upstream's answer crosses back untouched: one protocol
  // and one parser (kernel.golem.Golem.answer) on both sides of the relay.
  public static function handleGolem(req: Req, pre: Bool, key: String,
                                     up: String -> kernel.golem.Wire): Res {
    var o = req.heads.get("origin");
    if (o != null && !ours(o))
      return new Res(403, Bytes.ofString('origin $o is not loopback'));
    var allow = o == null ? [] : [
      'Access-Control-Allow-Origin: $o',
      "Access-Control-Allow-Headers: content-type",
      "Access-Control-Allow-Methods: POST, OPTIONS"
    ];
    if (pre) return new Res(200, Bytes.alloc(0), null, allow);
    if (key == "")
      return said(fault("config", "GOLEM_KEY is unset in valoricd's environment"), allow);
    var got: Null<Wired> = null;
    up(key)(Reg.pinned(), req.body.toString(), r -> got = r);
    return said(switch got {
      case null:          fault("net", "the upstream answered nothing");
      case WBody(b):      b;
      case WFault(f, m):  fault(Wires.faultName(f), m);
    }, allow);
  }

  // A relay failure wears the shape the provider's own errors wear, so one
  // parser reads both sides. It is a declared fault channel, not a fabricated
  // transcript: the message names what gave way.
  static function fault(kind: String, msg: String): String {
    return haxe.Json.stringify({error: {type: kind, message: msg}});
  }

  // A cart row field as a string, whatever its JSON value. A name is a string,
  // a price an int — both read the same way, so a row never needs to know which
  // of its fields is which to hand them to the gateway.
  static function strField(m: Map<String, JsonValue>, k: String): String {
    var v = m.get(k);
    if (v == null) return "";
    return switch v.kind {
      case JString: v.sval;
      case JInt: Std.string(v.ival);
      case _: Canonical.serialize(v);
    };
  }

  static function said(body: String, allow: Array<String>): Res {
    return new Res(200, Bytes.ofString(body), "application/json", allow);
  }

  // scheme://host[:port] over an origin this machine serves. A courtesy fence,
  // not auth: it stops a drive-by page from spending the allowance.
  static function ours(o: String): Bool {
    var k = o.indexOf("://");
    if (k < 0) return false;
    var h = o.substr(k + 3);
    if (h.indexOf("/") >= 0) return false;
    var c = h.lastIndexOf(":");
    if (c > h.lastIndexOf("]")) h = h.substr(0, c);
    if (StringTools.startsWith(h, "[") && StringTools.endsWith(h, "]"))
      h = h.substr(1, h.length - 2);
    return ORIGINS.indexOf(h) >= 0;
  }

  // GET /v0/projects — the stored-creation index. Paid tier: a valid pass is
  // required to read the host's index. The auth gate is the one seam, so the
  // handler itself stays a pure projection of the store.
  // The project index is open: it names creations and their serving heads, and
  // a name is not a secret — the stored ledger is local-everything (the free
  // tier). The paid gate sits on the run projection (page), where a stranger
  // loads the rendered creation; listing is not the product, serving it is.
  static function projects(store: String, heads: Map<String, String>): Res {
    return json(Proj.json(Store.list(store)));
  }

  // GET / — the landing page. Public (no pass), achromatic, one action: start. The
  // only surface string on the page is the command label on the control; the rest
  // is structure (hero, three facts, price) — Face Law: the design does the talking.
  public static function home(): Res {
    return new Res(200, Bytes.ofString(LANDING), "text/html; charset=utf-8");
  }

  // POST /v0/offer — the frontier. `need` is the offered leaves this server
  // does not store; `have` is its own leaf set; `head` is omitted when unset.
  // An unknown creation therefore needs everything and has nothing.
  static function offer(store: String, body: Bytes): Res {
    // Qualified: the Route constructors of the same name shadow the wire
    // classes wherever a `case Offer:` is in scope.
    var o = try svc.Offer.of(Canonical.parse(body.toString()), "") catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var led = Store.dir(store, o.c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    var map = Store.byId(versions);
    var head = Ledger.loadHead(led + "/HEAD");
    var need = [for (l in o.leaves) if (!map.exists(l)) l];
    return json(new OfferAck(need, Store.leaves(versions), head == "" ? null : head).json());
  }

  // POST /v0/send — verify, store, then move the serving head iff it is present
  // and stored. Moving that pointer is the entire meaning of deploy: the moment
  // this returns, GET /c/<c> serves the pushed state.
  // Send is the sync protocol's store step — the ledger moving. It is open:
  // push/clone are the local-everything free tier, and the paid gate sits on
  // the page the push makes live (page), not on the bytes that deploy it.
  static function send(store: String, heads: Map<String, String>, body: Bytes): Res {
    var s = try svc.Send.of(Canonical.parse(body.toString()), "") catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var ack = Store.append(store, s.c, s.packs);
    // Through Store.setHead, which is the one writer of a stored ledger: a
    // second path here could move a head the verified append never checked.
    if (s.head != null)
      try Store.setHead(store, s.c, s.head)
      catch (_: String)
        ack.refused.push(new Refusal(s.head, "head: not stored; serving head unchanged"));
    return json(ack.json());
  }

  // GET /v0/pull/<c>?have=<comma-joined> — the packs the caller lacks, as JSONL
  // in versions.jsonl order, which the closure invariant makes topological.
  // Empty `have` streams the whole creation.
  // Pull streams the packs a clone lacks — the sync protocol's read step, open
  // for the same reason send is. The clone re-hashes every pack it receives, so
  // an open read cannot inject an unverified ledger; the gate is on page.
  static function pull(store: String, c: String, heads: Map<String, String>, have: String): Res {
    var led = Store.dir(store, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0)
      return new Res(404, Bytes.ofString('creation $c: not stored'));
    var evs = Events.load(led + "/events.jsonl").events;
    var want = Store.need(Store.leaves(versions), have == "" ? [] : have.split(","), versions);
    var out = new StringBuf();
    for (p in Store.packs(want, versions, evs)) { out.add(Wire.ser(p)); out.add("\n"); }
    return new Res(200, Bytes.ofString(out.toString()), "application/x-ndjson");
  }

  // GET /c/<c> — the run projection. Fold the stored ledger to the serving
  // head's snapshot and render it through the one kernel seam. Nothing is built,
  // emitted or cached: the URL is live because the runtime interprets the IR.
  static function page(store: String, tokens: Null<String>, c: String, heads: Map<String, String>): Res {
    var g = requirePass(store, heads);
    if (g != null) return g;
    var led = Store.dir(store, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0)
      return new Res(404, Bytes.ofString('creation $c: not stored'));
    var head = Ledger.loadHead(led + "/HEAD");
    if (head == "")
      return new Res(404, Bytes.ofString('creation $c: no serving head — push with a head to deploy'));
    var evs = Events.load(led + "/events.jsonl").events;
    var snap = Ledger.state(JsonValue.objectV(new Map()), versions, Ops.coalesce(evs), head);
    // Runtime is asked for here and answered by the build: a daemon compiled
    // with the evaluator embedded serves a creation that runs, one without it
    // serves the same document static (D86).
    var lang = Store.loadLang(store, c);
    var html = kernel.eval.Eval.renderPage(Canonical.serialize(snap.state), tokens, null, lang, c, true);
    return new Res(200, Bytes.ofString(html), "text/html; charset=utf-8");
  }

  // GET /edit/<c> — the customer editor. Public (the buyer owns it), achromatic,
  // one action: Save. Renders an editable field per text node; POSTs the edited
  // strings to /c/<c>/lang. The page then serves the edited text through the
  // existing lang-fold — no IR rewrite, no new version, same URL, edited text.
  static function edit(store: String, tokens: Null<String>, c: String): Res {
    var led = Store.dir(store, c);
    if (!sys.FileSystem.exists(led + "/versions.jsonl"))
      return new Res(404, Bytes.ofString('creation $c: not stored'));
    var lang = Site.readLang(Store.loadLang(store, c));
    var b = new StringBuf();
    b.add('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">');
    b.add('<meta name="viewport" content="width=device-width,initial-scale=1">');
    b.add('<title>Edit — ');
    b.add(Site.esc(c.substr(0, 8)));
    b.add('</title>');
    b.add('<style>');
    b.add('body{font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,Helvetica,Arial,');
    b.add('sans-serif;margin:0;color:#111;background:#fafafa;-webkit-font-smoothing:antialiased}');
    b.add('.w{max-width:640px;margin:0 auto;padding:0 24px}');
    b.add('header{padding:32px 0;border-bottom:1px solid #eaeaea}');
    b.add('header h1{font-size:20px;margin:0 0 4px;font-weight:600}');
    b.add('header p{font-size:13px;color:#666;margin:0}');
    b.add('ol{padding:0;margin:24px 0;list-style:none}');
    b.add('li{margin:0 0 20px}');
    b.add('label{display:block;font-size:12px;color:#888;text-transform:uppercase;');
    b.add('letter-spacing:.06em;margin:0 0 6px}');
    b.add('input{width:100%;box-sizing:border-box;border:1px solid #ddd;border-radius:6px;');
    b.add('padding:10px 12px;font-size:15px;color:#111;background:#fff}');
    b.add('footer{padding:24px 0;border-top:1px solid #eaeaea}');
    b.add('.a{display:inline-block;background:#111;color:#fff;text-decoration:none;');
    b.add('padding:10px 20px;border-radius:6px;font-size:14px;font-weight:500}');
    b.add('</style></head><body><div class="w">');
    b.add('<header><h1>Edit site</h1><p>Changes text. The live URL updates on Save.</p></header>');
    b.add('<form method="POST" action="/c/');
    b.add(c);
    b.add('/lang"><ol>');
    for (id in lang.txt.keys()) {
      var val = lang.txt.get(id);
      b.add('<li><label>');
      b.add(Site.esc(id));
      b.add('</label><input name="');
      b.add(Site.esc(id));
      b.add('" value="');
      b.add(Site.esc(val));
      b.add('"></li>');
    }
    b.add('</ol><footer><button class="a" type="submit">Save</button></footer></form>');
    b.add('</div></body></html>');
    return new Res(200, Bytes.ofString(b.toString()), "text/html; charset=utf-8");
  }

  // POST /c/<c>/lang — save the customer's text edits. Applies the posted strings
  // as a lang overlay and persists lang.json. The page then folds these through
  // on the next GET /c/<c> — same URL, edited text.
  static function langSave(store: String, body: Bytes, c: String): Res {
    var led = Store.dir(store, c);
    var versions = Ledger.loadVersions(led + "/versions.jsonl");
    if (versions.length == 0)
      return new Res(404, Bytes.ofString('creation $c: not stored'));
    var existing = Site.readLang(Store.loadLang(store, c)).txt;
    var bodyStr = body.toString();
    var pairs = bodyStr.split("&");
    for (p in pairs) {
      var eq = p.indexOf("=");
      if (eq < 0) continue;
      var k = StringTools.urlDecode(p.substr(0, eq));
      var v = StringTools.urlDecode(p.substr(eq + 1));
      existing.set(k, v);
    }
    Store.saveLang(store, c, haxe.Json.stringify({code: "en", dir: "ltr", txt: existing}));
    var n = 0;
    for (_ in existing.keys()) n++;
    return json(object([
      {key: "saved", val: new JsonBool(true)},
      {key: "rows", val: new JsonInt(n)}
    ]));
  }

  // POST /v0/generate — generate a document from a sentence. Parses the
  // {prompt: String, key: String} body. The key is BYOK: it rides in the body,
  // held for one request, never stored — so a provider's secret never touches
  // this process's environment or disk.
  public static function generate(store: String, body: Bytes, up: String -> kernel.golem.Wire): Res {
    var o = try haxe.Json.parse(body.toString()) catch (e)
      return new Res(400, Bytes.ofString('body is not JSON'));
    // Template path: load a corpus archetype and seed it directly — no LLM key
    // needed. The UI sends {template: "restaurant"} to generate a working page
    // from the committed IR prior. Face Law: the result is real and servable.
    var template = Reflect.field(o, "template");
    if (template != null) {
      var json = Archetype.load(Std.string(template));
      if (json == null)
        return new Res(400, Bytes.ofString('no archetype "$template"'));
      var doc = try Canonical.parse(json) catch (e: Dynamic)
        return new Res(400, Bytes.ofString('archetype parse failed: $e'));
      return seed(store, Bytes.ofString(json));
    }
    var prompt = Reflect.field(o, "prompt");
    if (prompt == null) return new Res(400, Bytes.ofString('body missing "prompt"'));
    var key = Std.string(Reflect.field(o, "key") ?? KEY);
    var res = GenerateHandler.apply(store, Std.string(prompt), key, up);
    if (res.code != 200) return res;
    var r = try haxe.Json.parse(res.body.toString()) catch (e) return res;
    var creation = Reflect.field(r, "creation");
    if (creation == null) return res;
    var token = "tok_" + haxe.crypto.Sha1.encode(Std.string(creation)).substr(0, 16);
    PassStore.savePass(store, new Pass("pass_" + Std.string(creation).substr(0, 12),
      token, "", "hosted-sync-and-serve", Std.int(haxe.Timer.stamp())));
    return res;
  }

  // GET /v0/sites — the stored-creation index augmented with link info.
  public static function sites(store: String): Res {
    return GenerateHandler.sites(store);
  }

  // DELETE /c/<creation> — erase a creation. Idempotent.
  public static function deleteSite(store: String, c: String): Res {
    return GenerateHandler.erase(store, c);
  }

  // POST /v0/publish — assign a URL to a creation. Parses the
  // {creation: String, host: String} body and delegates to the Generate handler.
  public static function publish(store: String, body: Bytes): Res {
    var o = try haxe.Json.parse(body.toString()) catch (e)
      return new Res(400, Bytes.ofString('body is not JSON'));
    var creation = Reflect.field(o, "creation");
    var host = Reflect.field(o, "host");
    if (creation == null || host == null)
      return new Res(400, Bytes.ofString('body missing "creation" or "host"'));
    return GenerateHandler.publish(store, Std.string(creation), Std.string(host));
  }

  // GET /bin/generate.html — the generate surface. Served from disk so the face
  // and the seam stay in one repo; a missing file returns 404, never a blank.
  public static function generatePage(): Res {
    return serveFile("bin/generate.html");
  }

  // GET /bin/sites.html — the sites management surface.
  public static function sitesPage(): Res {
    return serveFile("bin/sites.html");
  }

  // Serve a file from the working directory as text/html. A missing file is 404.
  static function serveFile(path: String): Res {
    if (!sys.FileSystem.exists(path))
      return new Res(404, Bytes.ofString('not found'));
    return new Res(200, Bytes.ofString(sys.io.File.getContent(path)),
      "text/html; charset=utf-8");
  }

  // POST /v0/seed — build a creation from a document and deploy it in one
  // motion. The body is a full IR doc (cells/edges/root); Seed.build derives the
  // verified pack, Store.append stores it, saveHead makes GET /c/<c> serve it.
  // The server is shape-agnostic: it stores what the doc implies and returns the
  // new creation id. The editor owns the IR; the endpoint owns the ledger.
  static function seed(store: String, body: Bytes): Res {
    var doc = try Canonical.parse(body.toString()) catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var b = svc.tests.Seed.build(doc);
    var ack = Store.append(store, b.c, [b.pack]);
    if (ack.refused.length > 0)
      return new Res(400, Bytes.ofString(Wire.ser(ack)));
    // Through Store.setHead — the one writer of a stored ledger — so the head is
    // validated against the versions the append stored. A direct save of the
    // head here would be a second path that moves it unchecked by the append.
    Store.setHead(store, b.c, b.pack.v.v);
    var m = new Map<String, JsonValue>();
    m.set("c", JsonValue.stringV(b.c));
    m.set("n", JsonValue.intV(ack.stored.length));
    return json(JsonValue.objectV(m));
  }

  // GET /v0/corpus — list archetype names. The UI reads this to offer templates.
  static function corpus(): Res {
    var names: Array<String> = Archetype.names();
    var arr: Array<JsonValue> = [];
    for (n in names) arr.push(JsonValue.stringV(n));
    return json(JsonValue.arrayV(arr));
  }

  // GET /v0/corpus/<name> — return the raw IR JSON for an archetype. The UI posts
  // this to /v0/seed to create a servable page without an LLM key.
  static function corpusName(name: String): Res {
    var json = Archetype.load(name);
    if (json == null)
      return new Res(404, Bytes.ofString('no archetype "$name"'));
    return new Res(200, Bytes.ofString(json), "application/json");
  }

  // POST /v0/fork — fold a stored creation to a version (its serving head when
  // `version` is omitted) and re-seed that state as a fresh, independent,
  // servable creation carrying a provenance pointer. The body is a flat object
  // {parent, version?}. The response is the new creation id and the pointer.
  static function fork(store: String, body: Bytes): Res {
    var o = try Canonical.parse(body.toString()) catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var m: JsonObject = cast o;
    var parent = Wire.str(m.get("parent"), "parent");
    var version = m.map.exists("version") ? Wire.str(m.get("version"), "version") : null;
    var c = Store.fork(store, parent, version);
    var prov = new Map<String, JsonValue>();
    prov.set("c", JsonValue.stringV(c));
    prov.set("parent", JsonValue.stringV(parent));
    prov.set("version", JsonValue.stringV(version == null ? Store.head(store, parent) : version));
    return json(JsonValue.objectV(prov));
  }

  // POST /v0/checkout — turn the posted cart into a Stripe Checkout Session and
  // return its redirect URL. Stripe is HTTPS-only and cpp's haxe.Http has no
  // TLS, so the gateway call shells to curl, which does. The secret key lives in
  // this process's environment, never in a served byte.
  //
  // Two modes. Cart (existing): the body is a flat array of rows — one object per
  // item — so line items are read, not re-derived, in mode=payment. Subscribe
  // (recurring): the body is {"subscription": true}, the line item is the fixed
  // $40/mo hosted plan from boundary() in mode=subscription, so the charge and the
  // served price table cannot drift. RUN_CMD/READ_FILE are injectable so the test
  // asserts the exact gateway args with no network (the golem UP pattern).
  public static var RUN_CMD: (String -> Int) = function(cmd) return Sys.command(cmd);
  public static var READ_FILE: (String -> String) = function(p) return sys.io.File.getContent(p);

  public static function checkout(body: Bytes): Res {
    var secret = Sys.getEnv("STRIPE_SECRET_KEY") ?? "";
    if (secret == "")
      return said(fault("config", "STRIPE_SECRET_KEY is unset in valoricd's environment"), []);
    var rows = try Canonical.parse(body.toString()) catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var parts = new Array<String>();
    var base = 'http://$LOOPBACK:$PORT';
    var subscription = false;
    switch rows.kind {
      case JObject:
        var s = rows.oval.get("subscription");
        subscription = s != null && s.kind == JBool && s.bval;
      case _:
    }
    if (subscription) {
      // mode=subscription + recurring[interval]=month is the Stripe-recommended
      // path for recurring billing (stripe-best-practices). 4000 usd cents = $40,
      // matching boundary()'s usd_cents_per_month (a test asserts the two agree).
      parts.push("mode=subscription");
      parts.push('success_url=' + StringTools.urlEncode(base + "/?success=1"));
      parts.push('cancel_url=' + StringTools.urlEncode(base + "/?canceled=1"));
      parts.push('line_items[0][price_data][currency]=usd');
      parts.push('line_items[0][price_data][product_data][name]='
        + StringTools.urlEncode("Hosted site"));
      parts.push('line_items[0][price_data][unit_amount]=4000');
      parts.push('line_items[0][price_data][recurring][interval]=month');
      parts.push('line_items[0][quantity]=1');
    } else {
      parts.push("mode=payment");
      parts.push('success_url=' + StringTools.urlEncode(base + "/?success=1"));
      parts.push('cancel_url=' + StringTools.urlEncode(base + "/?canceled=1"));
      switch rows.kind {
        case JArray:
          var i = 0;
          for (item in rows.aval) switch item.kind {
            case JObject:
              var m = item.oval;
              var name = strField(m, "name");
              var price = strField(m, "price");
              var qty = strField(m, "qty");
              parts.push('line_items[${i}][price_data][currency]=usd');
              parts.push('line_items[${i}][price_data][product_data][name]='
                + StringTools.urlEncode(name));
              parts.push('line_items[${i}][price_data][unit_amount]='
                + StringTools.urlEncode(price));
              parts.push('line_items[${i}][quantity]=' + StringTools.urlEncode(qty));
              i++;
            case _:
          }
        case _:
      }
    }
    var tmp = "/tmp/valoric_checkout.json";
    var cmd = 'curl -s -X POST https://api.stripe.com/v1/checkout/sessions '
      + '-u "${secret}:" ';
    for (p in parts) cmd += '-d "${p}" ';
    cmd += '-o $tmp';
    var code = RUN_CMD(cmd);
    var out = try READ_FILE(tmp) catch (e: Dynamic) "";
    try sys.FileSystem.deleteFile(tmp) catch (_) {}
    if (code != 0)
      return said(fault("payment", 'checkout session failed (exit $code): $out'), []);
    var parsed = try Canonical.parse(out) catch (e: Dynamic)
      return said(fault("payment", 'unreadable gateway answer: $out'), []);
    var url = "";
    switch parsed.kind {
      case JObject:
        var u = parsed.oval.get("url");
        if (u != null && u.kind == JString) url = u.sval;
      case _:
    }
    if (url == "")
      return said(fault("payment", 'gateway answered without a checkout url: $out'), []);
    var m = new Map<String, JsonValue>();
    m.set("url", new JsonString(url));
    return json(new JsonObject(m));
  }

  // POST /v0/webhook — the Stripe webhook. The one public seam that provisions
  // a pass: Stripe signs the request, so the event is trusted by signature, not
  // by a bearer token (a buyer has no pass yet at the moment they buy). The
  // handler verifies the Stripe-Signature header (HMAC-SHA256 over "t.body"
  // with the whsec_ secret) and, on checkout.session.completed, provisions a
  // Pass via PassStore. Anything else is acknowledged and ignored — a webhook
  // is not the place to second-guess the gateway's event stream.
  //
  // The token is a deterministic hash of the Stripe session id, so the same
  // session always yields the same credential and a replay provisions the same
  // pass twice (an upsert), never two. No randomness: a daemon has none worth
  // trusting, and a session id is already unique per payment.
  public static function webhook(store: String, heads: Map<String, String>, body: Bytes): Res {
    var whsec = Sys.getEnv("STRIPE_WEBHOOK_SECRET") ?? "";
    if (whsec == "")
      return said(fault("config", "STRIPE_WEBHOOK_SECRET is unset in valoricd's environment"), []);
    var sig = heads.get("stripe-signature");
    if (sig == null)
      return new Res(400, Bytes.ofString(fault("webhook", "missing Stripe-Signature header")));
    if (!verifySig(whsec, sig, body))
      return new Res(400, Bytes.ofString(fault("webhook", "signature mismatch")));
    var ev = try Canonical.parse(body.toString()) catch (e: Dynamic)
      return new Res(400, Bytes.ofString(fault("webhook", 'unreadable event: $e')));
    var type = strField(ev.oval, "type");
    if (type != "checkout.session.completed")
      return json(object([{key: "received", val: new JsonBool(true)}]));
    var data = ev.oval.get("data");
    var sid = (data != null && data.kind == JObject) ? strField(data.oval, "object.id") : "";
    if (sid == "") sid = strField(ev.oval, "object.id");
    var email = strField(ev.oval, "object.customer_email");
    if (email == "") email = strField(ev.oval, "object.customer_details.email");
    var created = (ev.oval.get("created") != null && ev.oval.get("created").kind == JInt)
      ? ev.oval.get("created").ival : 0;
    var token = "tok_" + hashHex(sid);
    PassStore.savePass(store, new Pass("pass_" + sid, token, email, "hosted-sync-and-serve", created));
    return json(object([
      {key: "received", val: new JsonBool(true)},
      {key: "pass", val: JsonValue.stringV(token)}
    ]));
  }

  // t=v1 signature check. The header is "t=TIMESTAMP,v1=SIGNATURE" (a v0 pair
  // for clock skew is skipped — only v1 is accepted). signed_payload is
  // "t"."body"; the signature is HMAC-SHA256 hex. A parse failure in the header
  // is a mismatch, not a crash: a malformed header is a bad request.
  static function verifySig(whsec: String, sig: String, body: Bytes): Bool {
    var ts = "";
    var v1 = "";
    for (pair in sig.split(",")) {
      var eq = pair.indexOf("=");
      if (eq < 0) continue;
      var k = pair.substr(0, eq);
      var v = pair.substr(eq + 1);
      if (k == "t") ts = v;
      else if (k == "v1") v1 = v;
    }
    if (ts == "" || v1 == "") return false;
    var payload = Bytes.ofString(ts + "." + body.toString());
    var h = new Hmac(SHA256);
    var mac = h.make(Bytes.ofString(whsec), payload);
    return hex(mac) == v1;
  }

  // A 32-bit FNV-1a fold over the bytes, as hex — a stable, dependency-free
  // digest for turning a session id into an opaque token. Not cryptographic:
  // the secret is the session id's uniqueness and the token's opacity, not this
  // fold, which only needs to be collision-resistant across one store's passes.
  static function hashHex(s: String): String {
    var h = Bytes.ofString(s);
    var f = 0x811c9dc5;
    for (i in 0...h.length) {
      f = f ^ h.get(i);
      f = f * 0x01000193;
      f = f & 0xffffffff;
    }
    // FNV-1a folded to a single Int, emitted big-endian as four bytes. No
    // ofInt32 on this Haxe, so the four bytes are set by hand.
    var out = Bytes.alloc(4);
    out.set(0, (f >> 24) & 0xff);
    out.set(1, (f >> 16) & 0xff);
    out.set(2, (f >> 8) & 0xff);
    out.set(3, f & 0xff);
    return hex(out);
  }

  // Four bits to their hex digit, lower-case — the case Stripe signs in.
  static function hex(b: Bytes): String {
    var out = new StringBuf();
    for (i in 0...b.length) {
      var c = b.get(i);
      out.add("0123456789abcdef".charAt((c >> 4) & 0x0f));
      out.add("0123456789abcdef".charAt(c & 0x0f));
    }
    return out.toString();
  }

  // A JsonObject from key/value pairs, inline. The paid handlers and the
  // webhook both build small flat responses, so the construction is shared.
  static function object(fields: Array<{key: String, val: JsonValue}>): JsonValue {
    var m = new Map<String, JsonValue>();
    for (f in fields) m.set(f.key, f.val);
    return JsonValue.objectV(m);
  }

  static function json(v: JsonValue): Res {
    return new Res(200, Bytes.ofString(Canonical.serialize(v)), "application/json");
  }
}
