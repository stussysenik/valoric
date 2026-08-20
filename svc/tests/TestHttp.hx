package svc.tests;

import haxe.io.Bytes;
import haxe.io.BytesInput;
import svc.Http;

class TestHttp {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
  }

  static function refuses(f: () -> Void, code: Int, part: String, msg: String) {
    try {
      f();
      trace('FAIL: $msg — no refusal');
      failed++;
    } catch (e: Fail) {
      if (e.code == code && e.body.indexOf(part) >= 0) passed++
      else { trace('FAIL: $msg — got ${e.code} "${e.body}"'); failed++; }
    }
  }

  static function req(s: String): Req {
    return Http.read(new BytesInput(Bytes.ofString(s)));
  }

  static function main() {
    trace("=== request parse round-trip ===");
    var r = req("POST /v0/send HTTP/1.1\r\nHost: 127.0.0.1:8000\r\nContent-Length: 11\r\n\r\nhello bytes");
    assert(r.method == "POST", "method");
    assert(r.path == "/v0/send", "path");
    assert(r.heads.get("host") == "127.0.0.1:8000", "header lowercased and trimmed");
    assert(r.heads.get("content-length") == "11", "content-length kept");
    assert(r.body.toString() == "hello bytes", "exact body");
    var g = req("GET /v0/boundary HTTP/1.1\r\n\r\ntrailing ignored");
    assert(g.body.length == 0, "no content-length is an empty body");
    assert(req("GET / HTTP/1.0\r\n\r\n").method == "GET", "HTTP/1.0 accepted");

    trace("=== malformed requests refused ===");
    refuses(() -> req("GET /\r\n\r\n"), 400, "request line: expected METHOD PATH HTTP/1.1", "two-token request line");
    refuses(() -> req("GET / HTTP/2\r\n\r\n"), 400, "request line: expected METHOD PATH HTTP/1.1", "wrong version");
    refuses(() -> req("GET / HTTP/1.1\r\nno colon here\r\n\r\n"), 400, 'headers[0]: expected "name: value"', "header without colon");
    refuses(() -> req("GET / HTTP/1.1\r\nA: 1\r\na: 2\r\n\r\n"), 400, 'headers[1]: duplicate "a"', "duplicate header");
    refuses(() -> req("GET / HTTP/1.1\r\nContent-Length: 12x\r\n\r\n"), 400, 'content-length: expected integer, got "12x"', "non-integer length");
    refuses(() -> req("GET / HTTP/1.1\r\nHost: x"), 400, "request: closed before CRLFCRLF", "peer closes mid-head");

    trace("=== limits ===");
    var big = "GET / HTTP/1.1\r\nX: " + StringTools.rpad("", "a", Http.HEAD) + "\r\n\r\n";
    refuses(() -> req(big), 400, 'headers: exceed ${Http.HEAD} bytes', "head over the ceiling");
    refuses(() -> Http.read(new BytesInput(Bytes.ofString("POST /v0/send HTTP/1.1\r\nContent-Length: 100\r\n\r\n")), 50),
            413, "body: 100 bytes exceeds the 50-byte ceiling", "declared body over the ceiling");
    refuses(() -> req("POST /v0/send HTTP/1.1\r\nContent-Length: 1000\r\n\r\n0123456789"),
            400, "body: expected 1000 bytes, got 10", "truncated body terminates");

    trace("=== the closed route set ===");
    assert(Http.route("POST", "/v0/offer").match(Offer), "offer");
    assert(Http.route("POST", "/v0/send").match(Send), "send");
    assert(Http.route("GET", "/v0/boundary").match(Boundary), "boundary");
    assert(Http.route("GET", "/v0/pull/abc12").match(Pull("abc12")), "pull carries the creation id");
    assert(Http.route("GET", "/c/abc12").match(Page("abc12")), "page carries the creation id");
    assert(Http.route("GET", "/admin") == null, "outside the set");
    assert(Http.route("GET", "/v0/pull/") == null, "empty creation id");
    assert(Http.route("GET", "/c/a/b") == null, "creation id with a slash");
    assert(Http.route("PUT", "/v0/offer") == null, "method outside the set");
    assert(Http.route("POST", "/v0/golem").match(Golem(false)), "the relay");
    assert(Http.route("OPTIONS", "/v0/golem").match(Golem(true)), "the relay preflight");
    assert(Http.route("OPTIONS", "/v0/send") == null, "preflight outside the relay route");
    assert(Http.route("GET", "/v0/projects").match(Projects), "the project index");
    assert(Http.route("POST", "/v0/projects") == null, "the index is read-only");
    // Derived from Http.ROUTES, never retyped: a route added to the closed set
    // moves this assertion with it, so the 404 body cannot drift from what the
    // server actually serves. (A hardcoded list silently stops checking the new
    // route — the drift this leg exists to catch.)
    assert(Http.notFound().body.toString() == Http.ROUTES.join("\n"),
           "404 body is exactly the served pairs");

    trace("=== response bytes are exact ===");
    assert(new Res(200, Bytes.ofString("hello"), "text/html; charset=utf-8").bytes().toString()
           == "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: 5\r\nContent-Type: text/html; charset=utf-8\r\n\r\nhello",
           "200 with a content type");
    assert(new Res(200, Bytes.alloc(0), null, ["A: 1", "B: 2"]).bytes().toString()
           == "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: 0\r\nA: 1\r\nB: 2\r\n\r\n",
           "extra headers follow the fixed three, in order");
    assert(new Res(413, Bytes.ofString("no")).bytes().toString()
           == "HTTP/1.1 413 Payload Too Large\r\nConnection: close\r\nContent-Length: 2\r\n\r\nno",
           "413 without a content type");
    assert(new Fail(400, "why").res().bytes().toString()
           == "HTTP/1.1 400 Bad Request\r\nConnection: close\r\nContent-Length: 3\r\n\r\nwhy",
           "a refusal serializes as its status and body");

    // The client's half framed and read back by the server's half, and the
    // server's half read back by the client's. A drift between the two pairs
    // is invisible over a loopback socket that happens to tolerate it.
    trace("=== the client frame and the server frame are one grammar ===");
    var post = Http.ask("POST", "/v0/send", "127.0.0.1:4640", Bytes.ofString("{\"c\":\"x\"}"));
    assert(post.toString()
           == "POST /v0/send HTTP/1.1\r\nHost: 127.0.0.1:4640\r\nConnection: close\r\nContent-Length: 9\r\n\r\n{\"c\":\"x\"}",
           "a request with a body is framed in fixed header order");
    assert(Http.ask("GET", "/v0/boundary", "h:1", null).toString()
           == "GET /v0/boundary HTTP/1.1\r\nHost: h:1\r\nConnection: close\r\n\r\n",
           "a request without a body writes no Content-Length");

    var back = Http.read(new BytesInput(post));
    assert(back.method == "POST" && back.path == "/v0/send" && back.body.toString() == "{\"c\":\"x\"}",
           "the server reads back what the client framed");
    var pull = Http.read(new BytesInput(Http.ask("GET", "/v0/pull/abc?have=p,q", "h:1", null)));
    assert(pull.path == "/v0/pull/abc" && pull.query.get("have") == "p,q",
           "the query survives the frame the client wrote");

    var res = Http.res(new BytesInput(new Res(200, Bytes.ofString("body"), "application/json").bytes()));
    assert(res.code == 200 && res.body.toString() == "body" && res.type == "application/json",
           "the client reads back the status, body and type the server framed");
    assert(Http.res(new BytesInput(new Res(404, Bytes.ofString("gone")).bytes())).code == 404,
           "a refusal reaches the client as its status, not as an exception");
    refuses(() -> Http.res(new BytesInput(Bytes.ofString("HTTP/1.1 200 OK\r\n\r\n"))), 400,
            "content-length", "a response without a length is refused, never guessed at");
    refuses(() -> Http.res(new BytesInput(Bytes.ofString("200 OK\r\nContent-Length: 0\r\n\r\n"))), 400,
            "status line", "a response that is not HTTP/1.1 is refused");

    trace('');
    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
