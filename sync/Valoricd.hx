package sync;

import haxe.io.Bytes;
import haxe.io.Output;
import sync.Http.Route;
import sync.Http.Res;
import sync.Http.Req;
import sync.Http.Fail;
import sync.Wire;
import kernel.golem.Provider.Reg;
import kernel.golem.Wire.Wired;
import kernel.golem.Wire.Wires;

// valoricd — the sync server. One connection at a time, no threading, no TLS,
// no keep-alive. Every `GET /c/<c>` renders the stored creation through the
// same seam the workbench uses.
//
// Compile: haxe --cpp bin/valoricd --main sync.Valoricd --class-path kernel
//          --class-path sync --resource ds/tokens.json@tokens
// Run:     bin/valoricd/Valoricd --listen 8080 --store ./store
class Valoricd {
  static var STORE = "store";
  static var TOKENS = "";

  // Loopback only. Public hosting is user-gated (TLS, a domain, an account
  // model, a bill), none of which this binary has, so a bind address that
  // could accept a stranger is refused by name rather than served weakly.
  public static var LOOPBACK = ["127.0.0.1", "localhost", "::1"];

  // The relay's upstream, built from the key. Injectable so every gate leg
  // runs against a recorded transcript; the default is the live socket, which
  // is the only code that writes the Authorization header.
  public static var UP: String -> kernel.golem.Wire = Wires.live;

  // Read once at startup and held nowhere else. A page byte, a document, a
  // ledger event and a refusal are all written without it.
  static var KEY = "";

  static function main() {
    var args = Sys.args();
    var port = 8080;
    var host = "127.0.0.1";
    for (i in 0...args.length) {
      if (args[i] == "--listen" && i + 1 < args.length) port = Std.parseInt(args[i + 1]);
      if (args[i] == "--store" && i + 1 < args.length) STORE = args[i + 1];
      if (args[i] == "--host" && i + 1 < args.length) host = args[i + 1];
    }
    if (LOOPBACK.indexOf(host) < 0) {
      Sys.stderr().writeString('refused: --host $host is not loopback; '
        + 'valoricd binds ${LOOPBACK.join(", ")} only\n');
      Sys.exit(1);
    }
    if (!sys.FileSystem.exists(STORE)) sys.FileSystem.createDirectory(STORE);
    Sys.println('valoricd --listen $port --store $STORE');

    TOKENS = try sys.io.File.getContent("ds/tokens.json") catch (_) "";
    KEY = Sys.getEnv("GOLEM_KEY") ?? "";

    var server = new sys.net.Socket();
    server.bind(new sys.net.Host("127.0.0.1"), port);
    server.listen(1);
    Sys.println('listening on http://127.0.0.1:$port');

    while (true) {
      var client = try server.accept() catch (_) continue;
      serve(client);
      try client.close() catch (_) {}
    }
  }

  static function serve(client: sys.net.Socket) {
    try {
      var req = Http.read(client.input, Http.CAP);
      var route = Http.route(req.method, req.path);
      var res = switch route {
        case null:          Http.notFound();
        case Offer:         handleOffer(req);
        case Send:          handleSend(req);
        case Pull(c):       handlePull(c);
        case Boundary:      handleBoundary();
        case Page(c):       handlePage(c);
        case Golem(pre):    handleGolem(req, pre, KEY, UP);
      };
      send(client.output, res);
    } catch (f: Fail) {
      send(client.output, f.res());
    } catch (e: Dynamic) {
      send(client.output, new Res(500, Bytes.ofString("internal error")));
    }
  }

  static function send(out: Output, res: Res) {
    var b = res.bytes();
    out.write(b);
    out.flush();
  }

  // GET /c/<c> — the live creation. The page is a fold of the stored ledger,
  // not a file beside it: what a reader sees is exactly what was pushed, and
  // there is no second copy to drift. A creation with no stored version is a
  // 404; a document the web target refuses renders the refusal page, so a
  // pushable creation is never answered with "not found".
  static function handlePage(c: String): Res {
    if (!has(c)) return new Res(404, Bytes.ofString('creation $c not found'));
    var html = kernel.eval.Eval.renderPage(Store.state(STORE, c), TOKENS, null, null, c);
    return new Res(200, Bytes.ofString(html), "text/html; charset=utf-8");
  }

  // POST /v0/offer — the frontier answer. `have` is what the server can
  // already reach, and the client subtracts it from its own reachable set;
  // the server cannot walk a DAG it does not hold, so it reports rather than
  // computes. `need` is the advisory hint: the offered leaves it lacks.
  static function handleOffer(req: Req): Res {
    var o = read(req, "offer", sync.Wire.Offer.of);
    var mine = Store.versionsOf(STORE, o.c);
    var known = Store.byId(mine);
    return jsonRes(new OfferAck([for (h in o.leaves) if (!known.exists(h)) h],
                                Store.leaves(mine),
                                headOf(o.c)).json());
  }

  // POST /v0/send — verified append. Every op id and version hash is
  // recomputed by the store; the ack names what landed and why the rest did
  // not. An advisory head that names an unstored version is refused, never
  // written — a head no one can replay is worse than no head.
  static function handleSend(req: Req): Res {
    var s = read(req, "send", sync.Wire.Send.of);
    var ack = Store.append(STORE, s.c, s.packs);
    if (s.head != null && s.head != "")
      try Store.setHead(STORE, s.c, s.head) catch (e: String)
        ack.refused.push(new Refusal(s.head, e));
    return jsonRes(ack.json());
  }

  // GET /v0/pull/<c> — everything the server holds for one creation, in file
  // order. The response is a Send: a pull and a push carry the same record in
  // opposite directions, so a clone is an append of what a push appended.
  static function handlePull(c: String): Res {
    if (!has(c)) return new Res(404, Bytes.ofString('creation $c not found'));
    return jsonRes(new sync.Wire.Send(c, headOf(c), Store.packsOf(STORE, c)).json());
  }

  // GET /v0/boundary — the frontier across every stored creation. Sorted by
  // creation id and serialized canonically, so two starts over the same
  // directory answer with the same bytes.
  static function handleBoundary(): Res {
    var out: Array<kernel.canonical.JsonValue> = [];
    for (c in Store.creations(STORE)) {
      var m = new Map<String, kernel.canonical.JsonValue>();
      m.set("c", kernel.canonical.JsonValue.stringV(c));
      m.set("leaves", Wire.strs(Store.leaves(Store.versionsOf(STORE, c))));
      m.set("head", kernel.canonical.JsonValue.stringV(headOf(c) ?? ""));
      out.push(kernel.canonical.JsonValue.objectV(m));
    }
    var top = new Map<String, kernel.canonical.JsonValue>();
    top.set("creations", kernel.canonical.JsonValue.arrayV(out));
    return jsonRes(kernel.canonical.JsonValue.objectV(top));
  }

  // POST /v0/golem — the provider relay. The key lives in this process's
  // environment, never in a served byte, so the face posts here with no
  // Authorization header of its own. The request body crosses upstream
  // untouched and the upstream's answer crosses back untouched: one protocol
  // and one parser (kernel.golem.Golem.answer) on both sides of the relay.
  public static function handleGolem(req: Req, pre: Bool, key: String,
                              up: String -> kernel.golem.Wire): Res {
    var o = req.heads.get("origin");
    if (o != null && !loopback(o))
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

  static function said(body: String, allow: Array<String>): Res {
    return new Res(200, Bytes.ofString(body), "application/json", allow);
  }

  // scheme://host[:port] over a loopback host. A courtesy fence, not auth: it
  // stops a drive-by page from spending the allowance.
  static function loopback(o: String): Bool {
    var k = o.indexOf("://");
    if (k < 0) return false;
    var h = o.substr(k + 3);
    if (h.indexOf("/") >= 0) return false;
    var c = h.lastIndexOf(":");
    if (c > h.lastIndexOf("]")) h = h.substr(0, c);
    if (StringTools.startsWith(h, "[") && StringTools.endsWith(h, "]"))
      h = h.substr(1, h.length - 2);
    return LOOPBACK.indexOf(h) >= 0;
  }

  static function has(c: String): Bool {
    return sys.FileSystem.exists(Store.dir(STORE, c) + "/versions.jsonl");
  }

  static function headOf(c: String): Null<String> {
    var h = Store.head(STORE, c);
    return h == "" ? null : h;
  }

  // A malformed body is the peer's fault, not the server's: the parser's
  // path-qualified refusal is the 400 body, so a client learns which field.
  static function read<T>(req: Req, name: String, of: (kernel.canonical.JsonValue, String) -> T): T {
    var j = try kernel.canonical.Canonical.parse(req.body.toString())
      catch (e: String) throw new Fail(400, e);
    return try of(j, name) catch (e: String) throw new Fail(400, e);
  }

  static function jsonRes(v: kernel.canonical.JsonValue): Res {
    var b = Bytes.ofString(kernel.canonical.Canonical.serialize(v));
    return new Res(200, b, "application/json");
  }
}
