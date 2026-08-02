package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.ir.Repair;
import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;
import kernel.canonical.JsonValue;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.ops.Ops;

// Every leg runs against a recorded transcript. No socket is opened here, which
// is what lets determinism and byte-golden discipline survive offline.
class TestGolem {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static var g = Reg.of(Cerebras);
  static var base = sys.io.File.getContent("kernel/tests/golden/counter.json");

  static function tape(names: Array<String>): Array<Wired> {
    return names.map(n -> WBody(sys.io.File.getContent('kernel/tests/golden/golem/$n.json')));
  }

  // Counts what the tape was actually asked for: the bound is a claim about
  // provider calls, so the calls are counted at the wire, not inferred.
  static var calls = 0;

  static function wire(names: Array<String>, ?faults: Array<Wired>): Wire {
    var t = faults == null ? tape(names) : tape(names).concat(faults);
    var inner = Wires.taped(t);
    return (p, body, back) -> { calls++; inner(p, body, back); };
  }

  // A wire that keeps its continuation until it is let go. Every browser client
  // answers on a later turn, so a driver measured only against a tape that
  // answers inside the call has not been measured asynchronously at all.
  static var held: Array<Void->Void> = [];

  static function slow(names: Array<String>, ?faults: Array<Wired>): Wire {
    var inner = wire(names, faults);
    return (p, body, back) -> inner(p, body, r -> held.push(() -> back(r)));
  }

  // Draining is a loop, not a pass: each answer the driver receives may open the
  // next request, and a single pass would leave that one standing.
  static function flush() {
    while (held.length > 0) {
      var q = held;
      held = [];
      for (f in q) f();
    }
  }

  static function broken(): String {
    return StringTools.replace(base, '{"cells":', '{"colour":"red","cells":');
  }

  static function main() {
    bytes();
    pinned();
    sameSig();
    bound();
    awaited();
    awaitedStop();
    stop();
    timeout();
    netless();
    quota();
    junked();
    sealed();
    lexicon();
    leak();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // create returns bytes, not a document: the caller must submit them to the
  // parser to obtain an App or a Refusal.
  static function bytes() {
    calls = 0;
    var out = Golem.create(g, wire(["ok"]), "a counter with one button");
    assert(Std.isOfType(out, String), "create returns String");
    assert(out == base, 'the returned bytes are the transcript content, got ${out.length} bytes');
    switch Parse.parseApp(out) {
      case PApp(a): assert(Ser.serializeApp(a) == base, "the caller's parse yields the document");
      case PRefusal(r): assert(false, 'created bytes refused: ${r.render()}');
    }
    assert(calls == 1, 'one provider call per create, got $calls');
  }

  // A provider is a registry entry: pinned model, named endpoint, and both
  // request limits. Nothing outside the registry names a provider by string.
  static function pinned() {
    assert(Reg.name(Cerebras) == "cerebras", 'the kind has one name, got ${Reg.name(Cerebras)}');
    assert(g.model != "" && g.model.indexOf("latest") < 0,
      'the model id is pinned, got "${g.model}"');
    assert(g.url.indexOf("cerebras.ai") > 0, 'the endpoint is the provider\'s, got ${g.url}');
    assert(g.cap > 0 && g.wait > 0, 'both request limits are set, got ${g.cap}/${g.wait}');
  }

  // The Proposer typedef is unchanged, so a golem is one without an adapter.
  static function sameSig() {
    calls = 0;
    var p: Proposer = Golem.repair(g, wire(["fix"]));
    switch Repair.parseWithRepair(broken(), p) {
      case RApp(a, tries):
        assert(tries == 1, 'one golem repair suffices, got $tries');
        assert(Ser.serializeApp(a) == base, "the golem's mend round-trips to the golden bytes");
      case RTrail(t): assert(false, 'golem mend refused: ${t[t.length - 1].render()}');
    }
    assert(calls == 1, 'exactly one provider call, got $calls');
  }

  // Both drivers run the same policy, so against a transcript that never yields
  // valid bytes they spend the same budget and produce the same trail.
  static function bound() {
    calls = 0;
    var syncTrail = trailOf(Repair.parseWithRepair(broken(), Golem.repair(g, wire(["no1", "no2"]))));
    var syncCalls = calls;

    calls = 0;
    var asyncTrail: Array<String> = null;
    Repair.parseAsync(broken(), Golem.ask(g, wire(["no1", "no2"])), r -> asyncTrail = trailOf(r));

    assert(syncCalls == 2, 'the sync driver spends 2 provider calls, got $syncCalls');
    assert(calls == 2, 'the async driver spends the same 2, got $calls');
    assert(asyncTrail != null, "the async driver reaches its continuation");
    assert(syncTrail.length == 3, 'the trail holds 3 refusals, got ${syncTrail.length}');
    assert(syncTrail.join("\n") == asyncTrail.join("\n"),
      'the two trails are byte-identical\n  sync:  ${syncTrail.join(" | ")}\n  async: ${asyncTrail.join(" | ")}');
  }

  // `bound` reads its async result inside the call, so it measures the policy
  // under a driver that never actually deferred. This is the only leg where the
  // answers arrive later, which is the shape the face's target gives: the bound,
  // the call count and the trail must all survive the deferral unchanged.
  static function awaited() {
    calls = 0;
    var direct = trailOf(Repair.parseWithRepair(broken(), Golem.repair(g, wire(["no1", "no2"]))));

    calls = 0;
    var out: Array<String> = null;
    Repair.parseAsync(broken(), Golem.ask(g, slow(["no1", "no2"])), r -> out = trailOf(r));
    assert(out == null, "the deferred driver finished before the wire answered");
    assert(calls == 1, 'one request stands open before the first answer, got $calls');

    flush();
    assert(out != null, "the deferred driver never reached its continuation");
    assert(calls == 2, 'deferral spends the same 2 provider calls, got $calls');
    assert(out != null && out.join("\n") == direct.join("\n"),
      'deferral changed the trail\n  direct:   ${direct.join(" | ")}\n  deferred: ${out == null ? "nothing" : out.join(" | ")}');
  }

  // The identical-bytes stop belongs to the policy, not to a driver: an answer
  // that arrives later must not buy an attempt the sync driver would not spend.
  static function awaitedStop() {
    calls = 0;
    var out: Array<String> = null;
    Repair.parseAsync(broken(), Golem.ask(g, slow(["same"])), r -> out = trailOf(r));
    flush();
    assert(out != null && out.length == 1,
      'the deferred early stop keeps one refusal, got ${out == null ? "nothing" : Std.string(out.length)}');
    assert(calls == 1, 'a deferred identical proposal spends one call, got $calls');
  }

  // An identical proposal is a dead end, not a spent budget: the transcript
  // answers with its own input, and no second call is made.
  static function stop() {
    calls = 0;
    switch Repair.parseWithRepair(broken(), Golem.repair(g, wire(["same"]))) {
      case RApp(_, _): assert(false, "identical bytes cannot repair anything");
      case RTrail(t):
        assert(t.length == 1, 'the early stop keeps the single refusal, got ${t.length}');
        assert(t[0].render() == 'colour: unknown key "colour"',
          'the trail names the document fault, got ${t[0].render()}');
    }
    assert(calls == 1, 'one call, then nothing further is spent, got $calls');
  }

  // A boundary failure is a refusal in the trail, never a thrown exception.
  static function timeout() {
    calls = 0;
    var trail: Array<String> = null;
    var w = wire([], [WFault(Time, "connection timed out")]);
    Repair.parseAsync(broken(), Golem.ask(g, w), r -> trail = trailOf(r));
    assert(trail != null, "a timeout still reaches the continuation");
    assert(trail.length == 2, 'the parse refusal and the timeout, got ${trail.length}');
    assert(trail[1] == "golem/cerebras/timeout: connection timed out",
      'the timeout names gate and path, got ${trail[1]}');
    assert(calls == 1, 'a timeout spends one call and stops, got $calls');
  }

  // A dead socket is its own path, told apart from a slow one.
  static function netless() {
    var trail: Array<String> = null;
    var w = wire([], [WFault(Net, "connection refused")]);
    Repair.parseAsync(broken(), Golem.ask(g, w), r -> trail = trailOf(r));
    assert(trail != null && trail.length == 2, "a network error reaches the trail");
    assert(trail[1] == "golem/cerebras/net: connection refused",
      'a network error names its path, got ${trail[1]}');
  }

  // An exhausted allowance is told apart from a bad answer.
  static function quota() {
    var trail: Array<String> = null;
    Repair.parseAsync(broken(), Golem.ask(g, wire(["quota"])), r -> trail = trailOf(r));
    assert(trail != null && trail.length == 2, "quota exhaustion reaches the trail");
    assert(trail[1] == "golem/cerebras/quota: token quota exceeded for this period",
      'quota is its own path, got ${trail[1]}');
  }

  // A response that is not the shape the provider documents is a refusal too.
  static function junked() {
    var trail: Array<String> = null;
    Repair.parseAsync(broken(), Golem.ask(g, wire(["junk"])), r -> trail = trailOf(r));
    assert(trail != null && trail.length == 2, "a malformed response reaches the trail");
    assert(trail[1] == "golem/cerebras/malformed: response carries no choice",
      'malformed names its path, got ${trail[1]}');
  }

  // Accepted bytes reach state only as an Op through Ops.applyOp, carrying
  // writer Golem — the same path a hand's pointer edit takes.
  static function sealed() {
    var made = Golem.create(g, wire(["ok"]), "a counter");
    var app = switch Parse.parseApp(made) {
      case PApp(a): a;
      case PRefusal(r): { assert(false, 'accepted bytes refused: ${r.render()}'); return; }
    };
    var doc = JsonValue.stringV(Ser.serializeApp(app));
    var op = new Op("golem-1", "create", [new PatchItem("doc", Set, null, doc)], [], 0, 1);
    var after = Ops.applyOp(JsonValue.objectV(new Map()), op);
    var e = new Event(1, 0, kernel.events.Writer.Golem, Accept, after);
    assert(Event.writerName(e.w) == "golem", 'the event carries writer golem, got ${Event.writerName(e.w)}');
    var held = after.oval.get("doc");
    assert(held != null && held.sval == Ser.serializeApp(app),
      "applyOp is what put the accepted document into state");
    assert(e.p == after, "the event carries exactly the state applyOp returned");
  }

  // The prompt is the only place the closed word set reaches the provider, so a
  // word the algebra holds and the prompt omits is a word every answer spells
  // in HTML and every answer is refused for. Both lists are read off `Ir`, not
  // retyped: a tenth kind or a tenth role fails `kindName`/`roleName` to
  // compile, and a word dropped from the prompt fails here.
  // `each` and `screen` are the two kinds the prompt does not teach, and the
  // reason is upstream of the prompt: `each` needs a list cell and `screen` a
  // route cell, and the prompt teaches int, str and bool only. Naming them here
  // is what keeps the hole a tracked fact — teaching either one moves it out of
  // this list or reds the gate, and neither can be taught without teaching its
  // cell type first. Measured 2026-08-01.
  static final untaught = ["each", "screen"];

  static function lexicon() {
    var kinds = [
      NStack(DV, Within, []), NText(""), NButton("", AIncr("c")), NInput("c", ""),
      NEach("c", []), NImg("", ""), NGrid(C2, Within, []), NScreen("c", [])
    ].map(Ir.kindName);
    for (n in kinds) {
      var named = Golem.HOW.indexOf('"$n"') >= 0;
      if (untaught.indexOf(n) >= 0)
        assert(!named, 'the prompt names $n but it is listed untaught');
      else
        assert(named, 'the prompt never names the kind $n');
    }

    // Every role is offered by name. `none` is the one the prompt must name
    // without showing written down: Ser omits it, so a document spelling it out
    // is refused as non-canonical and the model would have been taught a
    // refusal.
    for (r in Ir.roles)
      assert(Golem.HOW.indexOf(Ir.roleName(r)) >= 0,
        'the prompt never names the role ${Ir.roleName(r)}');
    assert(Golem.HOW.indexOf('"role"') >= 0, "the prompt never names the role key");
    assert(Golem.HOW.indexOf('"role":"none"') < 0,
      "the prompt shows a document writing role none, which Ser omits");

    // The number the sweep refuses on, proven offline against two documents of
    // known shape: the counter predates the parameter and names no part, the
    // comic shop names thirteen. Round-tripped rather than counted on the file
    // bytes, so the count is over what the parser accepted.
    assert(Sweep.roles(canon("kernel/tests/golden/counter.json")) == 0,
      "the counter names a part");
    assert(Sweep.roles(canon("kernel/corpus/cargo.json")) == 13,
      'the comic shop names ${Sweep.roles(canon("kernel/corpus/cargo.json"))} parts, not 13');
  }

  static function canon(path: String): String {
    return switch Parse.parseApp(sys.io.File.getContent(path)) {
      case PApp(a): Ser.serializeApp(a);
      case PRefusal(r): { assert(false, '$path refused: ${r.render()}'); ""; }
    };
  }

  // The key lives in the wire's closure and nowhere else. This writes the very
  // artifacts the gate then greps: a serialized document, a ledger event, and
  // every refusal the seam can render.
  static function leak() {
    var key = Sys.getEnv("GOLEM_KEY");
    if (key == null || key == "") { Sys.println("SKIP: GOLEM_KEY unset"); return; }
    var w = Wires.live(key);
    var faults = [Net, Time, Junk, Quota].map(f -> Golem.no(g, f, "boundary gave way").render());
    for (line in faults) assert(line.indexOf(key) < 0, 'a refusal carries the key: $line');

    var app = switch Parse.parseApp(base) { case PApp(a): a; case PRefusal(_): return; };
    var doc = Ser.serializeApp(app);
    var e = new Event(1, 0, kernel.events.Writer.Golem, Accept, JsonValue.stringV(doc));
    sys.io.File.saveContent("bin/golem/doc.json", doc);
    sys.io.File.saveContent("bin/golem/events.log", e.toString() + "\n");
    sys.io.File.saveContent("bin/golem/refusals.txt", faults.join("\n") + "\n");
    assert(doc.indexOf(key) < 0, "the serialized document does not hold the key");
    assert(e.toString().indexOf(key) < 0, "the ledger event does not hold the key");
    assert(w != null, "a live wire is constructible without the key reaching an artifact");
  }

  static function trailOf(r: Repaired): Array<String> {
    return switch r {
      case RApp(_, _): [];
      case RTrail(t): t.map(x -> x.render());
    };
  }
}
