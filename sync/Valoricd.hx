package sync;

import haxe.io.Bytes;
import haxe.io.Output;
import kernel.canonical.*;
import kernel.events.Events;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Http.Fail;
import sync.Http.Req;
import sync.Http.Res;
import sync.Http.Route;
import sync.Wire;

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
      handle(store, tokens, req.method, req.path, req.query, req.body);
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
                                path: String, query: Map<String, String>, body: Bytes): Res {
    return switch Http.route(method, path) {
      case null:     Http.notFound();
      case Offer:    offer(store, body);
      case Send:     send(store, body);
      case Pull(c):  pull(store, c, query.exists("have") ? query.get("have") : "");
      case Boundary: json(boundary());
      case Page(c):  page(store, tokens, c);
    };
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
    if (s.head != null) {
      var led = Store.dir(store, s.c);
      if (Store.byId(Ledger.loadVersions(led + "/versions.jsonl")).exists(s.head))
        Ledger.saveHead(led + "/HEAD", s.head);
      else
        ack.refused.push(new Refusal(s.head, "head: not stored; serving head unchanged"));
    }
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
    var map = Store.byId(versions);
    var evs = Events.load(led + "/events.jsonl").events;
    var ops = new Map<String, kernel.ops.Op>();
    for (o in Ops.coalesce(evs)) ops.set(o.id, o);

    var want = Store.need(Store.leaves(versions), have == "" ? [] : have.split(","), versions);
    var out = new StringBuf();
    for (h in want) {
      var v = map.get(h);
      if (v == null) continue;
      var mine = [for (id in v.ops) if (ops.exists(id)) ops.get(id)];
      var keep = new Map<Int, Bool>();
      for (o in mine) { var i = o.from; while (i <= o.to) { keep.set(i, true); i++; } }
      out.add(Wire.ser(new Pack(v, mine, [for (e in evs) if (keep.exists(e.i)) e])));
      out.add("\n");
    }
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
    var html = kernel.eval.Eval.renderPage(Canonical.serialize(snap.state), tokens, null, null, c);
    return new Res(200, Bytes.ofString(html), "text/html; charset=utf-8");
  }

  static function json(v: JsonValue): Res {
    return new Res(200, Bytes.ofString(Canonical.serialize(v)), "application/json");
  }
}
