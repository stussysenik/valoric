package sync.tests;

import haxe.io.Bytes;
import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import sync.Http.Res;
import sync.Store;
import sync.Store.Proj;
import sync.Valoricd;
import sync.Wire;

// The endpoints, driven through Valoricd.handle with no socket, no port and no
// sleep. The store is a temp directory and the creation is built from ordinary
// Key events, so the ledger under test is one the kernel could have written:
// ops are what Ops.coalesce derives from the events, never hand-authored, which
// is what the serving fold reads them back as.
class TestServe {
  static var root = "bin/sync/serve";
  static var pass = 0;
  static var fail = 0;

  static function wipe(p: String): Void {
    if (!sys.FileSystem.exists(p)) return;
    if (sys.FileSystem.isDirectory(p)) {
      for (f in sys.FileSystem.readDirectory(p)) wipe(p + "/" + f);
      sys.FileSystem.deleteDirectory(p);
    } else sys.FileSystem.deleteFile(p);
  }

  static function assert(cond: Bool, msg: String) {
    if (cond) { pass++; trace('  ok   $msg'); }
    else { fail++; trace('  FAIL $msg'); }
  }

  // The token pack is passed explicitly: renderPage's fallback is the compiled-in
  // resource, which an --interp run without --resource does not carry.
  static var tokens = sys.io.File.getContent("ds/tokens.json");

  static function hit(store: String, method: String, path: String, ?body: String): Res {
    var mark = path.indexOf("?");
    var q = mark < 0 ? new Map<String, String>() : Http.q(path.substr(mark + 1));
    var p = mark < 0 ? path : path.substr(0, mark);
    return Valoricd.handle(store, tokens, method, p, q, Bytes.ofString(body == null ? "" : body));
  }

  static function text(r: Res): String {
    return r.body.toString();
  }

  static function ledgerBytes(dir: String): String {
    var s = "";
    for (f in ["events.jsonl", "versions.jsonl", "HEAD"]) {
      var p = dir + "/" + f;
      s += f + ":" + (sys.FileSystem.exists(p) ? sys.io.File.getContent(p) : "") + "\n";
    }
    return s;
  }

  static function main() {
    wipe(root);
    sys.FileSystem.createDirectory(root);

    trace("=== the bind law is the public-hosting gate, in one function ===");
    var want = "public hosting is user-gated: see openspec/changes/ship — binding 127.0.0.1 only";
    assert(Valoricd.bind("127.0.0.1") == null, 'loopback binds');
    assert(Valoricd.bind("0.0.0.0") == want, 'a wildcard bind is refused with the user-gate text');
    assert(Valoricd.bind("192.168.1.10") == want, 'a LAN address is refused with the same text');
    assert(Valoricd.bind("localhost") == want, 'a name that could resolve anywhere is refused');

    trace("=== every route frames a response: no status escapes the closed set ===");
    // The regression this replaces: three handlers answered 501 and the catch-all
    // answered 500, neither of which Http.phrase admitted. The throw landed
    // inside serve()'s catch block, so it escaped past main's accept loop and one
    // curl of /v0/boundary ended the process.
    var routes = [
      {m: "POST", p: "/v0/offer", b: '{"c":"none","leaves":[]}'},
      {m: "POST", p: "/v0/send", b: '{"c":"none","packs":[]}'},
      {m: "GET", p: "/v0/pull/none", b: null},
      {m: "GET", p: "/v0/boundary", b: null},
      {m: "GET", p: "/v0/projects", b: null},
      {m: "GET", p: "/c/none", b: null},
      {m: "GET", p: "/admin", b: null},
    ];
    for (r in routes) {
      var framed = try { hit(root, r.m, r.p, r.b).bytes(); true; } catch (e: Dynamic) false;
      assert(framed, '${r.m} ${r.p} frames a response the peer can read');
    }

    trace("=== an unknown route names the closed set and nothing else ===");
    var nf = hit(root, "GET", "/admin");
    assert(nf.code == 404, 'GET /admin is 404');
    assert(text(nf) == Http.ROUTES.join("\n"), 'the body is exactly the served method/path pairs');
    // Derived, never retyped: a route added to the closed set moves this count
    // with it, so the 404 body cannot drift from what the server actually serves.
    assert(text(nf).split("\n").length == Http.ROUTES.length, 'one line per served route');

    trace("=== the boundary is byte-stable, integer-priced, float-free ===");
    var b1 = text(hit(root, "GET", "/v0/boundary"));
    var b2 = text(hit(root, "GET", "/v0/boundary"));
    assert(b1 == b2, 'two reads are byte-identical');
    assert(b1.indexOf("4000") >= 0, 'the price is the integer 4000');
    assert(b1.indexOf(".") < 0, 'no float anywhere in the record');
    assert(b1 == Canonical.serialize(Canonical.parse(b1)), 'the bytes are canonical');
    trace('  boundary: $b1');

    trace("=== the project index is served, ascending and canonical ===");
    var e1 = text(hit(root, "GET", "/v0/projects"));
    assert(e1 == Canonical.serialize(Canonical.parse(e1)), 'the index bytes are canonical');
    assert(e1 == text(hit(root, "GET", "/v0/projects")), 'two reads are byte-identical');
    var listed = Proj.list(Canonical.parse(e1), "");
    var stored = Store.list(root);
    assert(listed.length == stored.length, 'the served index holds what the store holds');
    var asc = true;
    for (i in 1...listed.length) if (Store.bytewise(listed[i - 1].c, listed[i].c) > 0) asc = false;
    assert(asc, 'the served index is ascending by c');
    assert(e1.indexOf('"head":""') < 0, 'no entry carries an empty-head sentinel');
    assert(text(hit("bin/sync/emptyroot", "GET", "/v0/projects")) == "[]",
           'an empty store serves the canonical empty list');
    trace('  index: $e1');

    trace("=== an unknown creation needs everything and has nothing ===");
    var offered = ["aa", "bb"];
    var ack = OfferAck.of(Canonical.parse(text(hit(root, "POST", "/v0/offer",
      Wire.ser(new Offer("nosuch", offered))))), "");
    assert(ack.need.join(",") == offered.join(","), 'need equals the offered leaves');
    assert(ack.have.length == 0, 'have is empty');
    assert(ack.head == null, 'head is omitted');

    // The creation: field.json's top-level keys, one Key event each, so coalesce
    // derives the ops and the fold reproduces the document. Seed.build is the
    // one definition of that construction; the gate's round-trip leg is its
    // other caller.
    var doc = Canonical.parse(sys.io.File.getContent("kernel/corpus/field.json"));
    var seed = Seed.build(doc);
    var c = seed.c;
    var ops = seed.ops;
    var evs = seed.ev;
    var pack = seed.pack;

    trace("=== a push stores the creation and the head deploys it ===");
    assert(ops.length == 4, '4 keystrokes coalesce to 4 ops');
    assert(Store.creation([pack.v]) == c, 'the creation id is the genesis hash');
    var sent = SendAck.of(Canonical.parse(text(hit(root, "POST", "/v0/send",
      Wire.ser(new Send(c, null, [pack]))))), "");
    assert(sent.stored.length == 1 && sent.refused.length == 0, 'the pack lands');

    trace("=== a creation with no serving head says which of the two it was ===");
    var headless = hit(root, "GET", '/c/$c');
    assert(headless.code == 404, 'a stored creation with no head is 404');
    assert(text(headless) == 'creation $c: no serving head — push with a head to deploy',
           'the body names the missing head, verbatim');
    var absent = hit(root, "GET", "/c/deadbeef");
    assert(absent.code == 404 && text(absent) == 'creation deadbeef: not stored',
           'an unknown creation names the other case');

    trace("=== the head is the deploy: one send, live URL ===");
    var deployed = SendAck.of(Canonical.parse(text(hit(root, "POST", "/v0/send",
      Wire.ser(new Send(c, c, [pack]))))), "");
    assert(deployed.refused.length == 0, 'a stored head is not refused');
    assert(Ledger.loadHead(Store.dir(root, c) + "/HEAD") == c, 'ledger/HEAD names the pushed head');

    var served = hit(root, "GET", '/c/$c');
    assert(served.code == 200, 'the URL is live the moment the send returned');
    assert(text(served).indexOf('data-valoric-creation="$c"') >= 0, 'the document carries its creation');

    // Serving is the run projection: the folded ledger must render to the same
    // bytes as rendering the document directly. Byte identity proves the fold
    // reproduced the document, with no refusal page passing as a served one.
    var direct = kernel.eval.Eval.renderPage(Canonical.serialize(doc), tokens, null, null, c);
    assert(text(served) == direct, 'the served page is the document rendered, byte for byte');

    trace("=== an empty offer reads the frontier ===");
    var front = OfferAck.of(Canonical.parse(text(hit(root, "POST", "/v0/offer",
      Wire.ser(new Offer(c, []))))), "");
    assert(front.need.length == 0, 'nothing offered, nothing needed');
    assert(front.have.length == 1 && front.have[0] == c, 'have is the server leaf set');
    assert(front.head == c, 'head is the serving head');

    trace("=== re-push changes zero bytes ===");
    var before = ledgerBytes(Store.dir(root, c));
    var again = SendAck.of(Canonical.parse(text(hit(root, "POST", "/v0/send",
      Wire.ser(new Send(c, c, [pack]))))), "");
    assert(again.stored.length == 1 && again.refused.length == 0, 'the hash still counts as stored');
    assert(ledgerBytes(Store.dir(root, c)) == before, 'the store bytes are identical');

    trace("=== an unstored head is stated, not silently dropped ===");
    var ghost = "00000000000000000000000000000000000000000000000000000000deadbeef";
    var kept = SendAck.of(Canonical.parse(text(hit(root, "POST", "/v0/send",
      Wire.ser(new Send(c, ghost, [pack]))))), "");
    assert(kept.refused.length == 1 && kept.refused[0].h == ghost, 'the head is listed as refused');
    assert(kept.refused[0].reason == "head: not stored; serving head unchanged",
           'the reason is the spec\'s, verbatim (got "${kept.refused[0].reason}")');
    assert(Ledger.loadHead(Store.dir(root, c) + "/HEAD") == c, 'the serving head did not move');

    trace("=== pull mirrors push ===");
    var whole = text(hit(root, "GET", '/v0/pull/$c'));
    var lines = whole.split("\n").filter(function(l) return l != "");
    assert(lines.length == 1, 'an empty have streams the whole creation');
    var back = Pack.of(Canonical.parse(lines[0]), "");
    assert(back.v.v == c, 'the streamed pack is the version that was pushed');
    assert(back.ops.length == ops.length && back.ev.length == evs.length,
           'the pack carries its ops and their events');
    assert(Wire.ser(back) == Wire.ser(pack), 'the pack round-trips to the pushed bytes');
    var nothing = text(hit(root, "GET", '/v0/pull/$c?have=$c'));
    assert(nothing == "", 'a caller holding the leaf needs nothing');
    var unknown = hit(root, "GET", "/v0/pull/deadbeef");
    assert(unknown.code == 404, 'pull of an unknown creation is 404');

    trace("=== the checkout seam: route, dispatch, parse, honest fault ===");
    // The cart the client posts is a flat array of rows — one object per item.
    // No STRIPE_SECRET_KEY is set in the test environment, so the handler must
    // fault honestly naming the missing key rather than crash or call out. The
    // fault is the gate: it proves the route resolves, the dispatch lands, the
    // body parses, and the config short-circuit fires before any network touch.
    var cart = '[{"name":"Broadway Cap","price":3200,"qty":1,"key":"p1"},'
      + '{"name":"Linen Shirt","price":6800,"qty":2,"key":"p2"}]';
    var co = hit(root, "POST", "/v0/checkout", cart);
    assert(co.code == 200, 'checkout answers 200 even when faulted (JSON body, not HTTP)');
    var fault = Canonical.parse(text(co));
    var err = switch fault.kind {
      case JObject: fault.oval.get("error");
      case _: null;
    };
    var isConfigFault = err != null && err.kind == JObject
      && err.oval.get("type").kind == JString
      && err.oval.get("type").sval == "config"
      && err.oval.get("message").kind == JString
      && err.oval.get("message").sval.indexOf("STRIPE_SECRET_KEY") >= 0;
    assert(isConfigFault, 'a missing key faults "config" naming STRIPE_SECRET_KEY, verbatim');
    trace('  checkout fault: ${text(co)}');

    trace("=== the store is an ordinary ledger, readable with no sync module ===");
    var dir = Store.dir(root, c);
    sys.io.File.saveContent("bin/sync/serve-expect.txt", Canonical.serialize(doc));
    assert(sys.FileSystem.exists(dir + "/events.jsonl")
        && sys.FileSystem.exists(dir + "/versions.jsonl")
        && sys.FileSystem.exists(dir + "/HEAD"), 'three files, at store/<c>/ledger/');
    trace('  ledger dir: $dir');

    trace("");
    trace("NOT PROVEN: the socket shell — concurrent connections and");
    trace("            byte-stability across two processes are shell-level.");
    trace('serve: $pass passed, $fail failed');
    if (fail > 0) Sys.exit(1);
  }
}
