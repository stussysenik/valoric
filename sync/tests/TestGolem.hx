package sync.tests;

import haxe.io.Bytes;
import sync.Http.Req;
import sync.Valoricd;
import kernel.ir.Ir;
import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;

// The relay, gated offline. Every leg drives a recorded upstream, so nothing
// here opens a socket and no key exists in the environment that runs it.
//
// The subject is what crosses and what does not: the body untouched in both
// directions, the key into the wire builder and nowhere else, and a refusal
// that names what gave way rather than answering an empty success.
class TestGolem {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
  }

  static inline var CANARY = "zz-relay-canary-4b1e";
  static inline var ASK = '{"model":"m","messages":[{"role":"user","content":"a counter"}]}';
  static inline var SAID = '{"choices":[{"message":{"content":"{}"}}]}';

  // What the upstream saw: one entry per call, so a leg that must make no
  // upstream call proves it by count rather than by inspection.
  static var keys: Array<String> = [];
  static var bodies: Array<String> = [];

  static function tape(r: Wired): String -> Wire {
    return function(key: String): Wire {
      keys.push(key);
      return (g, body, back) -> { bodies.push(body); back(r); };
    };
  }

  static function req(body: String, ?origin: String): Req {
    var h = new Map<String, String>();
    if (origin != null) h.set("origin", origin);
    return new Req("POST", "/v0/golem", new Map(), h, Bytes.ofString(body));
  }

  static function reset() {
    keys = [];
    bodies = [];
  }

  // The relay's answer read the way the face reads it: through the wire the
  // page holds, so the parser under test is the kernel's one parser.
  static function heard(body: String): Null<Answer> {
    var a: Null<Answer> = null;
    Golem.spawn(Reg.pinned(), Wires.taped([WBody(body)]), "x", x -> a = x);
    return a;
  }

  static function main() {
    verbatim();
    keyed();
    unset();
    stranger();
    preflight();

    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // Both directions untouched: the upstream reads the bytes that were posted
  // and the caller reads the bytes the upstream answered.
  static function verbatim() {
    reset();
    var res = Valoricd.handleGolem(req(ASK), false, CANARY, tape(WBody(SAID)));
    assert(bodies.length == 1, 'the relay made ${bodies.length} upstream calls, not one');
    assert(bodies[0] == ASK, 'the upstream did not receive the posted bytes: ${bodies[0]}');
    assert(res.code == 200, 'the relay answered ${res.code}');
    assert(res.body.toString() == SAID, 'the caller did not receive the upstream bytes: ${res.body.toString()}');
    switch heard(res.body.toString()) {
      case ABytes(b): assert(b == "{}", 'the relayed answer did not parse to the provider content: $b');
      case x: assert(false, 'the relayed answer did not parse to bytes: $x');
    }
  }

  // The key reaches the wire builder and is the one the environment held.
  // Wires.live is the only code that writes it into a header, which the kernel
  // gate proves; nothing between the environment and that closure sees it.
  static function keyed() {
    reset();
    Valoricd.handleGolem(req(ASK, "http://127.0.0.1:8000"), false, CANARY, tape(WBody(SAID)));
    assert(keys.length == 1 && keys[0] == CANARY, 'the wire was built with $keys');
    var allow = Valoricd.handleGolem(req(ASK, "http://localhost:8000"), false, CANARY, tape(WBody(SAID)));
    assert(allow.heads.indexOf("Access-Control-Allow-Origin: http://localhost:8000") >= 0,
      'a loopback origin was not allowed: ${allow.heads}');
  }

  // No key is a named fault, not an empty success and not a fabrication.
  static function unset() {
    reset();
    var res = Valoricd.handleGolem(req(ASK), false, "", tape(WBody(SAID)));
    assert(keys.length == 0, "the relay built a wire with no key");
    assert(res.code == 200, 'the no-key answer was ${res.code}, not the fault shape');
    switch heard(res.body.toString()) {
      case ANo(r): assert(r.msg.indexOf("GOLEM_KEY") >= 0,
        'the fault does not name the unset variable: ${r.msg}');
      case x: assert(false, 'no key did not parse to a refusal: $x');
    }
  }

  // A drive-by page is refused before the allowance is spent.
  static function stranger() {
    reset();
    var res = Valoricd.handleGolem(req(ASK, "https://example.com"), false, CANARY, tape(WBody(SAID)));
    assert(res.code == 403, 'a foreign origin was answered ${res.code}');
    assert(keys.length == 0 && bodies.length == 0, "a foreign origin reached the upstream");
    assert(res.body.toString().indexOf(CANARY) < 0, "the refusal carries the key");
  }

  // The preflight answers the allowance without spending one.
  static function preflight() {
    reset();
    var res = Valoricd.handleGolem(req("", "http://127.0.0.1:8000"), true, CANARY, tape(WBody(SAID)));
    assert(res.code == 200 && res.body.length == 0, 'the preflight answered ${res.code} with ${res.body.length} bytes');
    assert(res.heads.length == 3, 'the preflight carries ${res.heads.length} allowance headers');
    assert(keys.length == 0 && bodies.length == 0, "the preflight reached the upstream");
  }
}
