package sync;

import haxe.io.Bytes;
import haxe.io.Input;

// The HTTP/1.1 subset the sync protocol needs, read from any haxe.io.Input
// (sys.net.Socket.input at serve time, BytesInput in tests): request line +
// headers to CRLFCRLF, exact Content-Length body behind a byte ceiling,
// response with Content-Length and Connection: close. No keep-alive, chunked
// transfer, compression, HTTP/2 or TLS. A refusal is a thrown Fail carrying
// the status and body the peer receives.
//
// Both directions live here: `read`/`Res.bytes` is the server's pair and
// `ask`/`res` is the client's mirror of it, over the same head reader, the
// same body reader and the same ceiling. A client that framed its own
// requests would be a second HTTP that drifts from this one.

enum Route {
  Offer;
  Send;
  Pull(c: String);
  Boundary;
  Page(c: String);
  Golem(pre: Bool);
}

class Fail {
  public var code: Int;
  public var body: String;

  public function new(code: Int, body: String) {
    this.code = code;
    this.body = body;
  }

  public function res(): Res {
    return new Res(code, Bytes.ofString(body));
  }
}

class Req {
  public var method: String;
  public var path: String;
  public var query: Map<String, String>;
  public var heads: Map<String, String>;
  public var body: Bytes;

  public function new(method: String, path: String, query: Map<String, String>,
                      heads: Map<String, String>, body: Bytes) {
    this.method = method;
    this.path = path;
    this.query = query;
    this.heads = heads;
    this.body = body;
  }
}

class Res {
  public var code: Int;
  public var body: Bytes;
  public var type: Null<String>;
  // Extra header lines, verbatim and in order. The cross-origin allowance the
  // relay route needs is data on the response, not a second serializer.
  public var heads: Array<String>;

  public function new(code: Int, body: Bytes, ?type: String, ?heads: Array<String>) {
    this.code = code;
    this.body = body;
    this.type = type;
    this.heads = heads == null ? [] : heads;
  }

  // Fixed header order so response bytes are a function of (code, body, type).
  public function bytes(): Bytes {
    var b = new StringBuf();
    b.add('HTTP/1.1 $code ${Http.phrase(code)}\r\n');
    b.add("Connection: close\r\n");
    b.add('Content-Length: ${body.length}\r\n');
    if (type != null) b.add('Content-Type: $type\r\n');
    for (h in heads) b.add('$h\r\n');
    b.add("\r\n");
    var head = Bytes.ofString(b.toString());
    var out = Bytes.alloc(head.length + body.length);
    out.blit(0, head, 0, head.length);
    out.blit(head.length, body, 0, body.length);
    return out;
  }
}

class Http {
  public static inline var CAP = 16777216; // body ceiling, bytes
  public static inline var HEAD = 8192;    // request line + headers ceiling, bytes

  public static var ROUTES = [
    "POST /v0/offer",
    "POST /v0/send",
    "GET /v0/pull/<c>",
    "GET /v0/boundary",
    "GET /c/<c>",
    "POST /v0/golem",
  ];

  // The closed set carries every status a handler can emit. A status outside it
  // throws while the response is being framed, which is past the point any
  // caller can answer the peer — so the set is widened by adding the status a
  // handler needs, never by a handler inventing one.
  public static function phrase(code: Int): String {
    return switch code {
      case 200: "OK";
      case 400: "Bad Request";
      case 403: "Forbidden";
      case 404: "Not Found";
      case 413: "Payload Too Large";
      case 500: "Internal Server Error";
      default: throw 'status $code: outside the closed set';
    };
  }

  // The request bytes, in fixed header order — the mirror of Res.bytes(), so
  // the client speaks exactly the subset the server reads and there is one
  // implementation of this protocol, not two.
  public static function request(method: String, path: String, host: String, ?body: Bytes): Bytes {
    var b = body == null ? Bytes.alloc(0) : body;
    var h = new StringBuf();
    h.add('$method $path HTTP/1.1\r\n');
    h.add('host: $host\r\n');
    h.add("connection: close\r\n");
    h.add('content-length: ${b.length}\r\n');
    h.add("\r\n");
    var head = Bytes.ofString(h.toString());
    var out = Bytes.alloc(head.length + b.length);
    out.blit(0, head, 0, head.length);
    out.blit(head.length, b, 0, b.length);
    return out;
  }

  // Read a response: status line, headers, exact Content-Length body. The
  // status is returned rather than thrown — a 404 is an answer the caller
  // must read, not a transport failure.
  public static function recv(inp: Input, cap: Int = CAP): Res {
    var lines = head(inp).split("\r\n");
    var st = lines[0].split(" ");
    if (st.length < 2 || (st[0] != "HTTP/1.1" && st[0] != "HTTP/1.0"))
      throw new Fail(400, "status line: expected HTTP/1.1 CODE PHRASE");
    var code = digits(st[1]);
    if (code < 0) throw new Fail(400, 'status line: expected integer code, got "${st[1]}"');
    var n = 0;
    var type: Null<String> = null;
    for (i in 1...lines.length) {
      var k = lines[i].indexOf(":");
      if (k <= 0) continue;
      var name = lines[i].substr(0, k).toLowerCase();
      var val = StringTools.trim(lines[i].substr(k + 1));
      if (name == "content-length") {
        n = digits(val);
        if (n < 0) throw new Fail(400, 'content-length: expected integer, got "$val"');
        if (n > cap) throw new Fail(413, 'body: $n bytes exceeds the $cap-byte ceiling');
      }
      if (name == "content-type") type = val;
    }
    return new Res(code, body(inp, n), type);
  }

  public static function route(method: String, path: String): Null<Route> {
    return switch [method, path] {
      case ["POST", "/v0/offer"]: Offer;
      case ["POST", "/v0/send"]: Send;
      case ["POST", "/v0/golem"]: Golem(false);
      case ["OPTIONS", "/v0/golem"]: Golem(true);
      case ["GET", "/v0/boundary"]: Boundary;
      case ["GET", _]: seg(path, "/v0/pull/", Pull) ?? seg(path, "/c/", Page);
      default: null;
    };
  }

  static function seg(path: String, pre: String, mk: String -> Route): Null<Route> {
    if (!StringTools.startsWith(path, pre)) return null;
    var c = path.substr(pre.length);
    return c == "" || c.indexOf("/") >= 0 ? null : mk(c);
  }

  public static function notFound(): Res {
    return new Res(404, Bytes.ofString(ROUTES.join("\n")));
  }

  public static function read(inp: Input, cap: Int = CAP): Req {
    var lines = head(inp).split("\r\n");
    var rq = lines[0].split(" ");
    if (rq.length != 3 || (rq[2] != "HTTP/1.1" && rq[2] != "HTTP/1.0"))
      throw new Fail(400, "request line: expected METHOD PATH HTTP/1.1");
    var hs = fields(lines);
    var t = split(rq[1]);
    return new Req(rq[0], t.path, t.query, hs, body(inp, length(hs, cap, 0)));
  }

  // The request a client sends, framed in fixed header order so the bytes are
  // a function of (method, target, host, body). Content-Length is written only
  // with a body, which is what makes a GET's frame identical every time.
  public static function ask(method: String, target: String, host: String, body: Null<Bytes>): Bytes {
    var b = new StringBuf();
    b.add('$method $target HTTP/1.1\r\n');
    b.add('Host: $host\r\n');
    b.add("Connection: close\r\n");
    if (body != null) b.add('Content-Length: ${body.length}\r\n');
    b.add("\r\n");
    var headB = Bytes.ofString(b.toString());
    if (body == null) return headB;
    var out = Bytes.alloc(headB.length + body.length);
    out.blit(0, headB, 0, headB.length);
    out.blit(headB.length, body, 0, body.length);
    return out;
  }

  // The response a client reads. Content-Length is required, not optional as
  // in a request: this peer is valoricd, which always writes one, so a missing
  // length is a peer that is not the protocol rather than a body to guess at.
  public static function res(inp: Input, cap: Int = CAP): Res {
    var lines = head(inp).split("\r\n");
    var st = lines[0].split(" ");
    if (st.length < 2 || (st[0] != "HTTP/1.1" && st[0] != "HTTP/1.0"))
      throw new Fail(400, "status line: expected HTTP/1.1 CODE PHRASE");
    var code = digits(st[1]);
    if (code < 0) throw new Fail(400, 'status line: expected integer code, got "${st[1]}"');
    var hs = fields(lines);
    if (!hs.exists("content-length")) throw new Fail(400, "content-length: missing");
    return new Res(code, body(inp, length(hs, cap, -1)), hs.get("content-type"));
  }

  // A request target split once: `/v0/pull/<c>?have=a,b` becomes the path the
  // router matches and the query the handler reads. One split, so a caller
  // framing a target and a server parsing one cannot disagree about it.
  public static function split(target: String): {path: String, query: Map<String, String>} {
    var mark = target.indexOf("?");
    return mark < 0
      ? {path: target, query: new Map<String, String>()}
      : {path: target.substr(0, mark), query: q(target.substr(mark + 1))};
  }

  static function fields(lines: Array<String>): Map<String, String> {
    var hs = new Map<String, String>();
    for (i in 1...lines.length) {
      var k = lines[i].indexOf(":");
      if (k <= 0) throw new Fail(400, 'headers[${i - 1}]: expected "name: value"');
      var name = lines[i].substr(0, k).toLowerCase();
      if (hs.exists(name)) throw new Fail(400, 'headers[${i - 1}]: duplicate "$name"');
      hs.set(name, StringTools.trim(lines[i].substr(k + 1)));
    }
    return hs;
  }

  // `miss` is the length of an absent Content-Length: 0 for a request, and -1
  // for a response, where the caller has already refused the absence.
  static function length(hs: Map<String, String>, cap: Int, miss: Int): Int {
    var cl = hs.get("content-length");
    if (cl == null) return miss;
    var n = digits(cl);
    if (n < 0) throw new Fail(400, 'content-length: expected integer, got "$cl"');
    if (n > cap) throw new Fail(413, 'body: $n bytes exceeds the $cap-byte ceiling');
    return n;
  }

  // `have=a,b&x=` — the only query the protocol reads. A repeated or valueless
  // name is not refused: the routes take one optional list, so a shape the
  // handler does not read cannot change what it answers.
  public static function q(s: String): Map<String, String> {
    var m = new Map<String, String>();
    if (s == "") return m;
    for (pair in s.split("&")) {
      var k = pair.indexOf("=");
      if (k > 0) m.set(pair.substr(0, k), pair.substr(k + 1));
    }
    return m;
  }

  // Head bytes to CRLFCRLF, ceiling-bounded. Eof before the terminator is a
  // closed or truncated peer, refused — never a hang, never an empty request.
  static function head(inp: Input): String {
    var b = new haxe.io.BytesBuffer();
    var tail = 0;
    while (tail != 4) {
      if (b.length >= HEAD) throw new Fail(400, 'headers: exceed $HEAD bytes');
      var c = try inp.readByte() catch (e: haxe.io.Eof)
        throw new Fail(400, "request: closed before CRLFCRLF");
      b.addByte(c);
      tail = c == (tail % 2 == 0 ? 13 : 10) ? tail + 1 : c == 13 ? 1 : 0;
    }
    var s = b.getBytes();
    return s.getString(0, s.length - 4);
  }

  static function body(inp: Input, n: Int): Bytes {
    var b = Bytes.alloc(n);
    var got = 0;
    while (got < n) {
      var k = try inp.readBytes(b, got, n - got) catch (e: haxe.io.Eof) 0;
      if (k == 0) throw new Fail(400, 'body: expected $n bytes, got $got');
      got += k;
    }
    return b;
  }

  static function digits(s: String): Int {
    if (s.length == 0 || s.length > 9) return -1;
    var n = 0;
    for (i in 0...s.length) {
      var d = s.charCodeAt(i) - 48;
      if (d < 0 || d > 9) return -1;
      n = n * 10 + d;
    }
    return n;
  }
}
