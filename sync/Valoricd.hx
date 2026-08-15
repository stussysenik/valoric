package sync;

import haxe.io.Bytes;
import haxe.io.Output;
import StringTools;
import kernel.canonical.*;
import kernel.events.Events;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Http.Fail;
import sync.Http.Req;
import sync.Http.Res;
import sync.Http.Route;
import sync.Store.Proj;
import sync.Wire;
import kernel.golem.Provider.Reg;
import kernel.golem.Wire.Wired;
import kernel.golem.Wire.Wires;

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
// Compile: haxe --cpp bin/valoricd --main sync.Valoricd --class-path kernel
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

  // Public hosting is a blocking user gate: the bind law is the one place the
  // decision could leak into code, so it is a pure function with a test.
  public static function bind(host: String): Null<String> {
    return host == LOOPBACK ? null
      : "public hosting is user-gated: see openspec/changes/ship — binding 127.0.0.1 only";
  }

  // The origins the relay answers. A page served from any of these is this
  // machine's own workbench; the bind law above is what keeps that true.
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

    var refusal = bind(host);
    if (refusal != null) { Sys.println(refusal); Sys.exit(1); }

    if (!sys.FileSystem.exists(store)) sys.FileSystem.createDirectory(store);

    // The token pack is compiled in as a resource; a file beside the working
    // directory overrides it. Absent both, renderPage falls back to the
    // resource — never to an empty pack, which would serve an unstyled page.
    var tokens = sys.FileSystem.exists("ds/tokens.json")
      ? sys.io.File.getContent("ds/tokens.json") : null;

    // Read once and held nowhere else. A page byte, a document, a ledger event
    // and a refusal are all written without it.
    KEY = Sys.getEnv("GOLEM_KEY") ?? "";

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
    return switch Http.route(method, path) {
      case null:     Http.notFound();
      case Offer:    offer(store, body);
      case Send:     send(store, body);
      case Pull(c):  pull(store, c, query.exists("have") ? query.get("have") : "");
      case Boundary: json(boundary());
      case Projects: json(Proj.json(Store.list(store)));
      case Page(c):  page(store, tokens, c);
      case Seed:     seed(store, body);
      case Fork:     fork(store, body);
      case Checkout: checkout(body);
      case Golem(pre): handleGolem(
        new Req(method, path, query, heads == null ? new Map() : heads, body), pre, KEY, UP);
    };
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

  // POST /v0/offer — the frontier. `need` is the offered leaves this server
  // does not store; `have` is its own leaf set; `head` is omitted when unset.
  // An unknown creation therefore needs everything and has nothing.
  static function offer(store: String, body: Bytes): Res {
    // Qualified: the Route constructors of the same name shadow the wire
    // classes wherever a `case Offer:` is in scope.
    var o = try sync.Offer.of(Canonical.parse(body.toString()), "") catch (e: Dynamic)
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
  static function send(store: String, body: Bytes): Res {
    var s = try sync.Send.of(Canonical.parse(body.toString()), "") catch (e: Dynamic)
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
  static function pull(store: String, c: String, have: String): Res {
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
  static function page(store: String, tokens: Null<String>, c: String): Res {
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
    var html = kernel.eval.Eval.renderPage(Canonical.serialize(snap.state), tokens, null, null, c, true);
    return new Res(200, Bytes.ofString(html), "text/html; charset=utf-8");
  }

  // POST /v0/seed — build a creation from a document and deploy it in one
  // motion. The body is a full IR doc (cells/edges/root); Seed.build derives the
  // verified pack, Store.append stores it, saveHead makes GET /c/<c> serve it.
  // The server is shape-agnostic: it stores what the doc implies and returns the
  // new creation id. The editor owns the IR; the endpoint owns the ledger.
  static function seed(store: String, body: Bytes): Res {
    var doc = try Canonical.parse(body.toString()) catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var b = sync.tests.Seed.build(doc);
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
  // this process's environment, never in a served byte. The body is a flat array
  // of cart rows — one object per item — so line items are read, not re-derived.
  public static function checkout(body: Bytes): Res {
    var secret = Sys.getEnv("STRIPE_SECRET_KEY") ?? "";
    if (secret == "")
      return said(fault("config", "STRIPE_SECRET_KEY is unset in valoricd's environment"), []);
    var rows = try Canonical.parse(body.toString()) catch (e: Dynamic)
      return new Res(400, Bytes.ofString(Std.string(e)));
    var parts = new Array<String>();
    parts.push("mode=payment");
    var base = 'http://$LOOPBACK:$PORT';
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
    var tmp = "/tmp/valoric_checkout.json";
    var cmd = 'curl -s -X POST https://api.stripe.com/v1/checkout/sessions '
      + '-u "${secret}:" ';
    for (p in parts) cmd += '-d "${p}" ';
    cmd += '-o $tmp';
    var code = Sys.command(cmd);
    var out = try sys.io.File.getContent(tmp) catch (e: Dynamic) "";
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

  static function json(v: JsonValue): Res {
    return new Res(200, Bytes.ofString(Canonical.serialize(v)), "application/json");
  }
}
