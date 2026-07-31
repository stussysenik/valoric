package tests;

import kernel.ir.Ir;
import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;

// The wire's target story, proven offline and on every target. Nothing here
// opens a socket and nothing here reads a file, so this suite compiles to js as
// well as it interprets — which is itself one of the claims, since a client the
// face's target cannot build is not a client.
//
// The subject is WHEN a wire answers, not what it answers. A wire that answers
// later is the shape a browser gives; the drivers that read their result inside
// the call cannot be fed by one, and that is measured here rather than trusted
// to a comment.
class TestWire {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
  }

  static var g = Reg.of(Cerebras);
  static inline var DOC = '{"cells":[],"edges":[],"root":"r","v":0}';

  static function said(doc: String): String {
    return haxe.Json.stringify({choices: [{message: {content: doc}}]});
  }

  // A wire that keeps its continuation until it is let go: every browser client
  // answers on a later turn, so this is that shape with the timing made explicit.
  static var held: Array<Void->Void> = [];

  static function later(r: Wired): Wire {
    return (p, body, back) -> held.push(() -> back(r));
  }

  static function flush() {
    var q = held;
    held = [];
    for (f in q) f();
  }

  static function main() {
    deferred();
    sync();
    asked();
    built();

    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // spawn is the shape a later answer can drive: nothing before the wire lets
  // go, the document's bytes after.
  static function deferred() {
    var got: Null<Answer> = null;
    Golem.spawn(g, later(WBody(said(DOC))), "a counter", a -> got = a);
    assert(got == null, "spawn delivered before the wire answered");
    flush();
    switch got {
      case ABytes(b): assert(b == DOC, 'spawn did not deliver the provider bytes, got $b');
      case _: assert(false, 'spawn delivered no bytes: $got');
    }

    // A creation's fault keeps its name. Collapsing it to no bytes would reach
    // gate 1 as a grammar refusal, naming the document for a failure the
    // provider owned.
    var f: Null<Answer> = null;
    Golem.spawn(g, Wires.taped([WFault(Quota, "allowance spent")]), "a counter", a -> f = a);
    switch f {
      case ANo(r): assert(r.path == "golem/cerebras/quota",
        'a creation fault does not name the boundary: ${r.path}');
      case _: assert(false, 'a creation fault did not arrive as a refusal: $f');
    }

    // The same wire through the synchronous driver. This is the trap the face
    // would fall into: no bytes, which gate 1 refuses as if the provider had
    // failed. Measured, so the limit cannot quietly stop being true.
    var out = Golem.create(g, later(WBody(said(DOC))), "a counter");
    assert(out == "", 'create over a later-answering wire returned bytes: $out');
    flush();
  }

  // Where both drivers are correct they agree: one policy, two drivers.
  static function sync() {
    var tape = [WBody(said(DOC))];
    var direct = Golem.create(g, Wires.taped(tape), "a counter");
    var through = "";
    Golem.spawn(g, Wires.taped(tape), "a counter", a -> through = switch a {
      case ABytes(b): b;
      case ANo(r): r.path;
    });
    assert(direct == DOC, 'create over a wire that answers inside the call lost the bytes: $direct');
    assert(direct == through, 'the two drivers disagree: $direct against $through');
  }

  // A fault survives the deferral as a refusal naming the boundary, which is
  // what the async repair driver puts last in its trail.
  static function asked() {
    var a: Null<Answer> = null;
    Golem.ask(g, later(WFault(Time, "no answer inside 30000ms")))(
      DOC, {gate: G1Shape, path: "root", msg: "no bytes"}, x -> a = x);
    assert(a == null, "ask delivered before the wire answered");
    flush();
    switch a {
      case null: assert(false, "ask delivered nothing after the wire answered");
      case ABytes(b): assert(false, 'a fault arrived as bytes: $b');
      case ANo(r): assert(r.path == "golem/cerebras/timeout",
        'the refusal does not name the boundary that gave way: ${r.path}');
    }
  }

  // The live wire is constructible on whatever target this was compiled for.
  // On js that is the whole claim of the compile leg: a target with no client
  // could not have built one.
  static function built() {
    assert(Wires.live("no-key-needed-to-construct") != null,
      "no live wire can be built on this target");
    // The page's wire, which reaches the provider only through the daemon and
    // is handed no key to hold in bytes a stranger can read.
    assert(Wires.relay("http://127.0.0.1:8080/v0/golem") != null,
      "no relay wire can be built on this target");
  }
}
