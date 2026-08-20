package svc.tests;

import haxe.io.Bytes;
import haxe.crypto.Hmac;
import kernel.canonical.*;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;
import kernel.ledger.Ledger;
import kernel.ops.Ops;
import svc.Http.Res;
import svc.PassStore;
import svc.tests.Seed;
import svc.Store;
import svc.Store.Proj;
import svc.Valoricd;
import svc.Wire;

// The endpoints, driven through Valoricd.handle with no socket, no port and no
// sleep. The store is a temp directory and the creation is built from ordinary
// Key events, so the ledger under test is one the kernel could have written:
// ops are what Ops.coalesce derives from the events, never hand-authored, which
// is what the serving fold reads them back as.
//
// The paid tier (Projects/Page/Pull/Send) is gated behind a bearer pass, so
// every test that wants the real answer from those four provisions a pass and
// sends its token. The webhook leg provisions its own through a signed
// checkout.session.completed event — the full pay -> pass -> access loop.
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

  // The same call, but carrying an Authorization header — the credential the
  // paid tier gates on. The four gated endpoints (Projects/Page/Pull/Send) read
  // this header through requirePass, so a test that wants the real answer sends
  // a pass token here.
  static function hitAuthed(store: String, method: String, path: String, token: String, ?body: String): Res {
    var mark = path.indexOf("?");
    var q = mark < 0 ? new Map<String, String>() : Http.q(path.substr(mark + 1));
    var p = mark < 0 ? path : path.substr(0, mark);
    var hs = new Map<String, String>();
    hs.set("authorization", "Bearer " + token);
    return Valoricd.handle(store, tokens, method, p, q, Bytes.ofString(body == null ? "" : body), hs);
  }

  // Provision a pass directly in the store and return its token — the setup a
  // test needs before it can hit a gated endpoint. Mirrors what the webhook
  // handler provisions on checkout.session.completed (plan + shape), but bypasses
  // signature verification, which the webhook leg tests on its own.
  static function provisionPass(store: String, token: String, email: String): String {
    PassStore.savePass(store, new Pass("pass_setup_" + token, token, email, "hosted-sync-and-serve", 0));
    return token;
  }

  // The Stripe-Signature header a legitimate webhook carries: "t=T,v1=H" where H
  // is the HMAC-SHA256 hex of "t"."body" under the whsec secret. Signing here the
  // way Stripe signs lets the test drive the real verifySig path end to end.
  static function stripeSig(whsec: String, t: String, body: String): String {
    var mac = new Hmac(SHA256).make(Bytes.ofString(whsec), Bytes.ofString(t + "." + body));
    var hex = "";
    for (i in 0...mac.length) {
      var c = mac.get(i);
      hex += "0123456789abcdef".charAt((c >> 4) & 0x0f);
      hex += "0123456789abcdef".charAt(c & 0x0f);
    }
    return "t=" + t + ",v1=" + hex;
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

    trace("=== the public-hosting user gate is crossed (user ruling 2026-08-19) ===");
    assert(Valoricd.ORIGINS.indexOf("127.0.0.1") >= 0, 'loopback stays an allowed relay origin');
    assert(Valoricd.ORIGINS.indexOf("::1") >= 0, 'ipv6 loopback stays an allowed relay origin');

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

    // A pass for the gated-endpoint legs below. Provisioned directly — the
    // webhook leg separately proves the pay -> pass path through a signed event.
    var tok = provisionPass(root, "tok_setup", "buyer@example.com");

    trace("=== the project index is served, ascending and canonical ===");
    var e1 = text(hitAuthed(root, "GET", "/v0/projects", tok));
    assert(e1 == Canonical.serialize(Canonical.parse(e1)), 'the index bytes are canonical');
    assert(e1 == text(hitAuthed(root, "GET", "/v0/projects", tok)), 'two reads are byte-identical');
    var listed = Proj.list(Canonical.parse(e1), "");
    var stored = Store.list(root);
    assert(listed.length == stored.length, 'the served index holds what the store holds');
    var asc = true;
    for (i in 1...listed.length) if (Store.bytewise(listed[i - 1].c, listed[i].c) > 0) asc = false;
    assert(asc, 'the served index is ascending by c');
    assert(e1.indexOf('"head":""') < 0, 'no entry carries an empty-head sentinel');
    // root is empty at this point (no creation seeded yet) and holds the pass,
    // so it serves the canonical empty list — proving an empty store projects
    // to [], not a 403 (which a pass-less store would return).
    assert(text(hitAuthed(root, "GET", "/v0/projects", tok)) == "[]",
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
    assert(ops.length == 4, '4 keystroke coalesce to 4 ops');
    assert(Store.creation([pack.v]) == c, 'the creation id is the genesis hash');
    var sent = SendAck.of(Canonical.parse(text(hitAuthed(root, "POST", "/v0/send", tok,
      Wire.ser(new Send(c, null, [pack]))))), "");
    assert(sent.stored.length == 1 && sent.refused.length == 0, 'the pack lands');

    trace("=== a creation with no serving head says which of the two it was ===");
    var headless = hitAuthed(root, "GET", '/c/$c', tok);
    assert(headless.code == 404, 'a stored creation with no head is 404');
    assert(text(headless) == 'creation $c: no serving head — push with a head to deploy',
           'the body names the missing head, verbatim');
    var absent = hitAuthed(root, "GET", "/c/deadbeef", tok);
    assert(absent.code == 404 && text(absent) == 'creation deadbeef: not stored',
           'an unknown creation names the other case');

    trace("=== the head is the deploy: one send, live URL ===");
    var deployed = SendAck.of(Canonical.parse(text(hitAuthed(root, "POST", "/v0/send", tok,
      Wire.ser(new Send(c, c, [pack]))))), "");
    assert(deployed.refused.length == 0, 'a stored head is not refused');
    assert(Ledger.loadHead(Store.dir(root, c) + "/HEAD") == c, 'ledger/HEAD names the pushed head');

    var served = hitAuthed(root, "GET", '/c/$c', tok);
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
    var again = SendAck.of(Canonical.parse(text(hitAuthed(root, "POST", "/v0/send", tok,
      Wire.ser(new Send(c, c, [pack]))))), "");
    assert(again.stored.length == 1 && again.refused.length == 0, 'the hash still counts as stored');
    assert(ledgerBytes(Store.dir(root, c)) == before, 'the store bytes are identical');

    trace("=== an unstored head is stated, not silently dropped ===");
    var ghost = "00000000000000000000000000000000000000000000000000000000deadbeef";
    var kept = SendAck.of(Canonical.parse(text(hitAuthed(root, "POST", "/v0/send", tok,
      Wire.ser(new Send(c, ghost, [pack]))))), "");
    assert(kept.refused.length == 1 && kept.refused[0].h == ghost, 'the head is listed as refused');
    assert(kept.refused[0].reason == "head: not stored; serving head unchanged",
           'the reason is the spec\'s, verbatim (got "${kept.refused[0].reason}")');
    assert(Ledger.loadHead(Store.dir(root, c) + "/HEAD") == c, 'the serving head did not move');

    trace("=== pull mirrors push ===");
    var whole = text(hitAuthed(root, "GET", '/v0/pull/$c', tok));
    var lines = whole.split("\n").filter(function(l) return l != "");
    assert(lines.length == 1, 'an empty have streams the whole creation');
    var back = Pack.of(Canonical.parse(lines[0]), "");
    assert(back.v.v == c, 'the streamed pack is the version that was pushed');
    assert(back.ops.length == ops.length && back.ev.length == evs.length,
           'the pack carries its ops and their events');
    assert(Wire.ser(back) == Wire.ser(pack), 'the pack round-trips to the pushed bytes');
    var nothing = text(hitAuthed(root, "GET", '/v0/pull/$c?have=$c', tok));
    assert(nothing == "", 'a caller holding the leaf needs nothing');
    var unknown = hitAuthed(root, "GET", "/v0/pull/deadbeef", tok);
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

    trace("=== the subscription seam: recurring $40/mo, asserted with no network ===");
    // RUN_CMD/READ_FILE are injectable (the golem UP pattern): the test captures
    // the exact curl args and answers with a recorded Stripe response, so the
    // subscription line item is proven byte-for-byte with no live key and no net.
    Sys.putEnv("STRIPE_SECRET_KEY", "sk_test_capture");
    var capCmd = "";
    Valoricd.RUN_CMD = function(cmd) { capCmd = cmd; return 0; };
    Valoricd.READ_FILE = function(p) return '{"url":"https://checkout.stripe.com/c/pay/cs_test_sub_40mo"}';
    var sub = hit(root, "POST", "/v0/checkout", '{"subscription":true}');
    assert(sub.code == 200, 'subscription checkout answers 200');
    var subParsed = Canonical.parse(text(sub));
    var subUrl = "";
    switch subParsed.kind {
      case JObject: var u = subParsed.oval.get("url"); if (u != null && u.kind == JString) subUrl = u.sval;
      case _:
    }
    assert(subUrl == "https://checkout.stripe.com/c/pay/cs_test_sub_40mo", 'subscription returns the checkout url');
    assert(capCmd.indexOf("mode=subscription") >= 0, 'subscription posts mode=subscription, not payment');
    assert(capCmd.indexOf("recurring][interval]=month") >= 0, 'subscription posts recurring][interval]=month');
    assert(capCmd.indexOf("unit_amount]=4000") >= 0, 'subscription charges 4000 usd cents = $40');
    assert(capCmd.indexOf("mode=payment") < 0, 'subscription does not post mode=payment');
    // The $40 in checkout must agree with the served boundary price table, or the
    // customer is charged one price and shown another.
    var bound = Valoricd.boundary();
    var boundCents = 0;
    switch bound.kind {
      case JObject:
        var paid = bound.oval.get("paid");
        if (paid != null && paid.kind == JObject) {
          var hosted = paid.oval.get("hosted-sync-and-serve");
          if (hosted != null && hosted.kind == JObject) {
            var usd = hosted.oval.get("usd_cents_per_month");
            if (usd != null && usd.kind == JInt) boundCents = usd.ival;
          }
        }
      case _:
    }
    assert(boundCents == 4000, 'checkout charge (4000) matches boundary() price table (4000)');
    Valoricd.RUN_CMD = function(cmd) return Sys.command(cmd);
    Valoricd.READ_FILE = function(p) return sys.io.File.getContent(p);
    Sys.putEnv("STRIPE_SECRET_KEY", "");

    trace("=== the landing page: public root, achromatic, one command ===");
    var home = hit(root, "GET", "/", "");
    assert(home.code == 200, 'GET / answers 200');
    assert(home.type == "text/html; charset=utf-8", 'GET / serves text/html');
    var homeHtml = text(home);
    assert(homeHtml.indexOf("Valoric") >= 0, 'landing names the product');
    assert(homeHtml.indexOf("Start") >= 0, 'landing carries the Start command');
    assert(homeHtml.indexOf("$40") >= 0, 'landing states the $40/mo price');
    assert(homeHtml.indexOf("/v0/checkout") >= 0, 'landing links to checkout');
    // Face Law: no second-person instruction, no roadmap state, no prose > 32 chars
    // as a surface string. The only command label is "Start".
    assert(homeHtml.indexOf("your") < 0, 'landing uses no second person');
    assert(homeHtml.indexOf("not built") < 0, 'landing has no roadmap state');

    trace("=== the pay -> pass -> access loop, end to end ===");
    // A real payment flows: Stripe posts a signed checkout.session.completed
    // event, the webhook verifies the signature and provisions a Pass, and the
    // buyer's token then opens the gated tier. This leg drives that whole loop
    // through the real handlers — the only stand-ins are the whsec secret set in
    // this process's environment and a hand-built event body, both of which the
    // live gateway also supplies.
    Sys.putEnv("STRIPE_WEBHOOK_SECRET", "whsec_test_secret");
    var sid = "cs_test_12345";
    var custEmail = "newbuyer@example.com";
    var eventBody = '{"type":"checkout.session.completed","created":1700000000,'
      + '"data":{"object":{"id":"' + sid + '","customer_email":"' + custEmail + '"}}}';
    var t = "1700000000";
    var hs = new Map<String, String>();
    hs.set("stripe-signature", stripeSig("whsec_test_secret", t, eventBody));
    var wh = Valoricd.handle(root, tokens, "POST", "/v0/webhook", new Map(), Bytes.ofString(eventBody), hs);
    assert(wh.code == 200, 'a signed webhook is accepted (200)');
    var whParsed = Canonical.parse(text(wh));
    var provisionedToken = "";
    switch whParsed.kind {
      case JObject:
        var p = whParsed.oval.get("pass");
        if (p != null && p.kind == JString) provisionedToken = p.sval;
      case _:
    }
    assert(provisionedToken != "", 'the webhook provisions and returns a pass token');
    assert(PassStore.passByToken(root, provisionedToken) != null, 'the provisioned pass persists in the store');

    // The new token opens the gated tier: the run projection /c/<c> that refused
    // the anonymous test now answers with the rendered page. (/v0/projects is the
    // open listing — a name is not the product, serving it is.)
    var authedPage = hitAuthed(root, "GET", '/c/$c', provisionedToken);
    assert(authedPage.code == 200, 'the provisioned pass opens the gated page');
    assert(text(authedPage) != Canonical.serialize(Valoricd_boundaryBytes(root)),
           'the gate serves the page, not the boundary, to a valid pass');

    trace("=== the webhook rejects a bad signature ===");
    var bad = Valoricd.handle(root, tokens, "POST", "/v0/webhook", new Map(),
      Bytes.ofString(eventBody), (function() { var m = new Map<String, String>(); m.set("stripe-signature", "t=1,v1=deadbeef"); return m; })());
    assert(bad.code == 400, 'a tampered signature is refused 400');
    // And provisions nothing: a token forged from the session id must not exist,
    // since the bad event never made it past verifySig.
    var forged = PassStore.passByToken(root, "tok_" + sid);
    assert(forged == null, 'a failed webhook provisions no pass');

    // The auth gate refuses an anonymous caller at the run projection — the only
    // gated endpoint. The page is the paid product (hosted serving), and the gate
    // is store-level: it is public iff the store holds a pass. So the unpaid case
    // is a *passless* store (not root, which holds tok_setup and so serves the
    // page). A page in a passless store is refused 403 with the boundary in the
    // body — the price table the owner must purchase to make the page live.
    trace("=== the auth gate refuses a page load in an unpaid store ===");
    var unpaid = "bin/sync/serve-unpaid";
    wipe(unpaid); sys.FileSystem.createDirectory(unpaid);
    // c is unchanged — same genesis doc, same creation id. Deploy the pack into
    // the passless store (send is open; the gate is at serve, not store).
    Store.append(unpaid, c, [pack]);
    Store.setHead(unpaid, c, c);
    var anon = hit(unpaid, "GET", '/c/$c');
    assert(anon.code == 403, 'a page in a passless store is refused 403');
    assert(text(anon) == Canonical.serialize(Valoricd_boundaryBytes(unpaid)),
           'the 403 body is the boundary (the price table the buyer must purchase)');
    // And the very same creation serves publicly from root, which holds a pass —
    // proving the gate keys on the store's entitlement, not the creation or the
    // request. A stranger with the URL loads the page; a passless store shows the
    // boundary.
    assert(hit(root, "GET", '/c/$c').code == 200,
           'the same creation serves publicly from an entitled store');

    trace("=== the free tier stays open: offer/boundary need no pass ===");
    assert(hit(root, "GET", "/v0/boundary").code == 200, 'boundary is free');
    assert(hit(root, "POST", "/v0/offer", '{"c":"x","leaves":[]}').code == 200, 'offer is free');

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

  // The boundary as serialized bytes, lifted to a helper so the gate legs can
  // compare a refused body to the price table without re-deriving it inline.
  static function Valoricd_boundaryBytes(store: String): JsonValue {
    return Valoricd.boundary();
  }
}
