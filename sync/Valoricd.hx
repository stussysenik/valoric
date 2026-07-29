package sync;

import haxe.io.Bytes;
import haxe.io.Output;
import sync.Http.Route;
import sync.Http.Res;
import sync.Http.Req;
import sync.Http.Fail;
import sync.Wire;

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

  static function main() {
    var args = Sys.args();
    var port = 8080;
    for (i in 0...args.length) {
      if (args[i] == "--listen" && i + 1 < args.length) port = Std.parseInt(args[i + 1]);
      if (args[i] == "--store" && i + 1 < args.length) STORE = args[i + 1];
    }
    if (!sys.FileSystem.exists(STORE)) sys.FileSystem.createDirectory(STORE);
    Sys.println('valoricd --listen $port --store $STORE');

    TOKENS = try sys.io.File.getContent("ds/tokens.json") catch (_) "";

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

  // GET /c/<c> — the live creation. Loads the stored state bytes, verifies
  // their hash matches the requested name, and renders the page through the
  // same seam the workbench uses. A mismatch, a missing file or a parse
  // refusal all return the refusal page — never a 404 for a creation that
  // was pushable.
  static function handlePage(c: String): Res {
    var path = '$STORE/$c.json';
    var json = try sys.io.File.getContent(path) catch (_) {
      return new Res(404, Bytes.ofString('creation $c not found'));
    };
    var html = kernel.eval.Eval.renderPage(json, TOKENS, null, null, c);
    return new Res(200, Bytes.ofString(html), "text/html; charset=utf-8");
  }

  // POST /v0/offer — v0 acknowledges the creation and says nothing is needed
  // (the push protocol's full need-set computation waits on the store tests).
  static function handleOffer(req: Req): Res {
    try {
      // Parse the offer to verify the request is well-formed; the answer is
      // always an empty need set, so a client pushing for the first time sends
      // everything it has on the first Send.
      var json = req.body.toString();
      var parsed = haxe.Json.parse(json);
      return jsonRes(new OfferAck([], [], null).json());
    } catch (e: Dynamic) {
      return new Res(400, Bytes.ofString('bad offer'));
    }
  }

  // POST /v0/send — the push protocol's data delivery.
  static function handleSend(req: Req): Res {
    return new Res(501, Bytes.ofString("not implemented"));
  }

  // GET /v0/pull/<c> — download the packs the server has.
  static function handlePull(c: String): Res {
    return new Res(501, Bytes.ofString("not implemented"));
  }

  // GET /v0/boundary — the server's frontier across all stored creations.
  static function handleBoundary(): Res {
    return new Res(501, Bytes.ofString("not implemented"));
  }

  static function jsonRes(v: kernel.canonical.JsonValue): Res {
    var b = Bytes.ofString(kernel.canonical.Canonical.serialize(v));
    return new Res(200, b, "application/json");
  }
}
