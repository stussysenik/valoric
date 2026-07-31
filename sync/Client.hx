package sync;

import haxe.io.Bytes;
import kernel.canonical.Canonical;
import kernel.ledger.Ledger;
import sync.Http.Res;
import sync.Wire;

// The push/clone client. A creation travels as its ledger and nothing else:
// push offers its leaves, subtracts what the server already reaches, and
// sends the difference; clone asks for everything and appends it. Both ends
// run the same verified append, so a clone is byte-identical to its source
// without either side trusting the other's names.
//
// Run: haxe --interp --main sync.Client --class-path kernel --class-path .
//        -- push  --from <ledger-dir> --to http://127.0.0.1:8080
//        -- clone --c <creation> --from http://127.0.0.1:8080 --into <dir>
class Client {
  static function main() {
    var args = Sys.args();
    var verb = args.length > 0 ? args[0] : "";
    var o = flags(args);
    switch verb {
      case "seed":  seed(need(o, "from"), need(o, "into"));
      case "push":  push(need(o, "from"), o.get("to") ?? "http://127.0.0.1:8080");
      case "clone": clone(need(o, "c"), o.get("from") ?? "http://127.0.0.1:8080", need(o, "into"));
      default:
        Sys.stderr().writeString("usage: seed  --from <document.json> --into <dir>\n"
          + "       push  --from <dir> [--to <url>]\n"
          + "       clone --c <creation> [--from <url>] --into <dir>\n");
        Sys.exit(1);
    }
  }

  // `valoric seed` — bytes become a creation. A document enters the ledger as
  // the ops that build it: one struct event per top-level field, folded from
  // the empty object, one version per op. It travels the same writer path an
  // edit does, so a seeded ledger and an edited one are the same three files
  // and there is no second way in.
  static function seed(from: String, into: String) {
    var doc: kernel.canonical.JsonObject = cast Canonical.parse(sys.io.File.getContent(from));
    var keys = [for (k in doc.map.keys()) k];
    keys.sort(Reflect.compare);
    if (keys.length == 0) refuse('$from: an empty object is not a creation');

    var evs = [
      for (i => k in keys) {
        var p = new Map<String, kernel.canonical.JsonValue>();
        p.set("p", kernel.canonical.JsonValue.stringV(k));
        p.set("t", doc.map.get(k));
        new kernel.events.Event(i, i * 100, Human, Struct, kernel.canonical.JsonValue.objectV(p));
      }
    ];
    var ops = kernel.ops.Ops.coalesce(evs);

    var head = "";
    var versions: Array<Version> = [];
    for (o in ops) {
      var w = Ledger.commit(head, [o]);
      versions.push(w.version);
      head = w.head;
    }
    var c = Store.creation(versions);

    // Written through the store's own verified append, so a seed that could
    // not be pushed cannot be created either.
    var ack = Store.append(into, c, Store.pack(evs, versions));
    for (r in ack.refused) Sys.stderr().writeString('refused ${r.h}: ${r.reason}\n');
    if (ack.refused.length > 0) Sys.exit(1);
    Store.setHead(into, c, head);
    Sys.println(c);
  }

  // `valoric push` — offer, subtract, send. The head travels as advisory, so
  // the server can name the leaf a reader folds to without deciding it.
  static function push(from: String, to: String) {
    var evs = kernel.events.Events.load(from + "/events.jsonl").events;
    var versions = Ledger.loadVersions(from + "/versions.jsonl");
    if (versions.length == 0) refuse('$from: no versions.jsonl — nothing to push');
    var c = Store.creation(versions);
    var mine = Store.leaves(versions);

    var ack = OfferAck.of(json(post(to, "/v0/offer", new Offer(c, mine).json())), "");
    var want = Store.need(mine, ack.have, versions);
    var wanted = new Map<String, Bool>();
    for (h in want) wanted.set(h, true);
    var packs = [for (p in Store.pack(evs, versions)) if (wanted.exists(p.v.v)) p];

    var head = Ledger.loadHead(from + "/HEAD");
    if (head == "") head = mine.length == 1 ? mine[0] : "";
    var sent = SendAck.of(json(post(to, "/v0/send",
      new sync.Wire.Send(c, head == "" ? null : head, packs).json())), "");

    for (r in sent.refused) Sys.stderr().writeString('refused ${r.h}: ${r.reason}\n');
    Sys.println('${sent.stored.length} of ${versions.length} versions stored');
    Sys.println('$to/c/$c');
    if (sent.refused.length > 0) Sys.exit(1);
  }

  // `valoric clone` — pull every pack the server holds and append it locally
  // through the same verification the server ran on arrival.
  static function clone(c: String, from: String, into: String) {
    var res = get(from, '/v0/pull/$c');
    if (res.code != 200) refuse('pull $c: ${res.code} ${res.body.toString()}');
    var s = sync.Wire.Send.of(json(res), "");
    var ack = Store.append(into, c, s.packs);
    for (r in ack.refused) Sys.stderr().writeString('refused ${r.h}: ${r.reason}\n');
    if (ack.refused.length > 0) Sys.exit(1);
    if (s.head != null && s.head != "") Store.setHead(into, c, s.head);
    Sys.println('${ack.stored.length} versions into ${Store.dir(into, c)}');
  }

  // One connection, one request, one response — the subset sync/Http.hx
  // defines at both ends. No keep-alive, no redirects, no retry: a failed
  // push is reported, never quietly worked around.
  static function call(url: String, method: String, path: String, ?body: Bytes): Res {
    var u = split(url);
    var s = new sys.net.Socket();
    try {
      s.connect(new sys.net.Host(u.host), u.port);
      s.output.write(Http.request(method, path, '${u.host}:${u.port}', body));
      s.output.flush();
      var res = Http.recv(s.input);
      s.close();
      return res;
    } catch (f: Http.Fail) {
      try s.close() catch (_) {}
      refuse('$method $path: ${f.body}');
      return null;
    } catch (e: Dynamic) {
      try s.close() catch (_) {}
      refuse('$method $path: $e');
      return null;
    }
  }

  static function get(url: String, path: String): Res {
    return call(url, "GET", path);
  }

  static function post(url: String, path: String, v: kernel.canonical.JsonValue): Res {
    var res = call(url, "POST", path, Bytes.ofString(Canonical.serialize(v)));
    if (res.code != 200) refuse('POST $path: ${res.code} ${res.body.toString()}');
    return res;
  }

  static function json(res: Res): kernel.canonical.JsonValue {
    return Canonical.parse(res.body.toString());
  }

  static function split(url: String): {host: String, port: Int} {
    var rest = StringTools.startsWith(url, "http://") ? url.substr(7) : url;
    var slash = rest.indexOf("/");
    if (slash >= 0) rest = rest.substr(0, slash);
    var colon = rest.lastIndexOf(":");
    if (colon < 0) return {host: rest, port: 80};
    var port = Std.parseInt(rest.substr(colon + 1));
    if (port == null) refuse('$url: expected http://host:port');
    return {host: rest.substr(0, colon), port: port};
  }

  static function flags(args: Array<String>): Map<String, String> {
    var m = new Map<String, String>();
    for (i in 0...args.length)
      if (StringTools.startsWith(args[i], "--") && i + 1 < args.length)
        m.set(args[i].substr(2), args[i + 1]);
    return m;
  }

  static function need(m: Map<String, String>, k: String): String {
    var v = m.get(k);
    if (v == null || v == "") refuse('--$k is required');
    return v;
  }

  static function refuse(why: String) {
    Sys.stderr().writeString('$why\n');
    Sys.exit(1);
  }
}
