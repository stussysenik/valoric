package tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.ir.Repair;

class TestRepair {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static var base = sys.io.File.getContent("kernel/tests/golden/counter.json");

  // Stub proposers are deterministic string surgery — no LLM exists here.
  // Deletes the refused unknown key, whose test value is always "red".
  static function dropKey(bytes: String, r: Refusal): String {
    var key = between(r.msg, 'unknown key "', '"');
    return key == null ? bytes : StringTools.replace(bytes, '"$key":"red",', "");
  }

  static function between(s: String, open: String, close: String): Null<String> {
    var i = s.indexOf(open);
    if (i < 0) return null;
    var rest = s.substr(i + open.length);
    var j = rest.indexOf(close);
    return j < 0 ? null : rest.substr(0, j);
  }

  static function main() {
    noAttempt();
    oneAttempt();
    twoAttempts();
    earlyStop();
    exhaustion();
    golemProposal();
    golemRefused();
    snapshotRead();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function noAttempt() {
    var calls = 0;
    var propose: Proposer = (b, r) -> { calls++; b; };
    switch Repair.parseWithRepair(base, propose) {
      case RApp(a, attempts):
        assert(attempts == 0, 'valid bytes cost 0 attempts, got $attempts');
        assert(Ser.serializeApp(a) == base, "the app is the golden counter");
      case RTrail(t): assert(false, 'valid bytes refused: ${t[0].render()}');
    }
    assert(calls == 0, 'no proposer call on valid bytes, got $calls');
  }

  static function oneAttempt() {
    var calls = 0;
    var propose: Proposer = (b, r) -> { calls++; dropKey(b, r); };
    var broken = StringTools.replace(base, '{"cells":', '{"colour":"red","cells":');
    switch Repair.parseWithRepair(broken, propose) {
      case RApp(a, attempts):
        assert(attempts == 1, 'one repair suffices, got $attempts attempts');
        assert(Ser.serializeApp(a) == base, "the repaired app round-trips to the golden bytes");
      case RTrail(t): assert(false, 'single unknown key not repaired: ${t[0].render()}');
    }
    assert(calls == 1, 'exactly one proposer call, got $calls');
  }

  static function twoAttempts() {
    var calls = 0;
    var propose: Proposer = (b, r) -> { calls++; dropKey(b, r); };
    var broken = StringTools.replace(base, '{"cells":', '{"colour":"red","cells":');
    broken = StringTools.replace(broken, '{"content":"0"', '{"shade":"red","content":"0"');
    switch Repair.parseWithRepair(broken, propose) {
      case RApp(a, attempts):
        assert(attempts == 2, 'two repairs used, got $attempts attempts');
        assert(Ser.serializeApp(a) == base, "two repairs land on the golden bytes");
      case RTrail(t): assert(false, 'two unknown keys not repaired: ${t.length} refusals');
    }
    assert(calls == 2, 'exactly two proposer calls, got $calls');
  }

  // A proposal identical to its input is a dead end, not a spent budget.
  static function earlyStop() {
    var calls = 0;
    var propose: Proposer = (b, r) -> { calls++; b; };
    var broken = StringTools.replace(base, '{"cells":', '{"colour":"red","cells":');
    switch Repair.parseWithRepair(broken, propose) {
      case RApp(_, _): assert(false, "identical bytes cannot repair anything");
      case RTrail(t):
        assert(t.length == 1, 'early stop keeps the single refusal, got ${t.length}');
        assert(t[0].render() == 'colour: unknown key "colour"', 'trail names the fault, got ${t[0].render()}');
    }
    assert(calls == 1, 'one call, then the loop stops, got $calls');
  }

  // Budget exhausts honestly: 3 refusals, 2 calls, no third call.
  static function exhaustion() {
    var calls = 0;
    // each proposal clears its predecessor and introduces one fresh fault
    var propose: Proposer = (b, r) -> {
      calls++;
      var cleaned = StringTools.replace(b, '"x${calls - 1}":"red",', "");
      StringTools.replace(cleaned, '"cells":', '"x$calls":"red","cells":');
    };
    var a = Fix.counter();
    a.edges[0].src = SCell("missing");
    switch Repair.parseWithRepair(Ser.serializeApp(a), propose) {
      case RApp(_, _): assert(false, "a proposer that only adds faults cannot succeed");
      case RTrail(t):
        assert(t.length == 3, 'trail of exactly 3, got ${t.length}');
        assert(t[0].gate == G2Graph && t[0].render() == 'edges[0].src: no cell named "missing"',
          'trail[0] is the original graph refusal, got ${t[0].render()}');
        assert(t[1].gate == G1Shape && t[1].render() == 'x1: unknown key "x1"',
          'trail[1] is the first proposal\'s fault, got ${t[1].render()}');
        assert(t[2].gate == G1Shape && t[2].render() == 'x2: unknown key "x2"',
          'trail[2] is the second proposal\'s fault, got ${t[2].render()}');
    }
    assert(calls == 2, 'the budget is 2 proposer calls, got $calls');
  }

  // A golem proposal that produces valid bytes returns the parsed app.
  static function golemProposal() {
    var bytes = Ser.serializeApp(Fix.counter());
    var propose: Proposer = (b, r) -> b;
    switch Repair.tryProposal(bytes, propose) {
      case RApp(a, attempts):
        assert(attempts == 0, 'valid bytes cost 0 attempts, got $attempts');
        assert(Ser.serializeApp(a) == bytes, 'proposed app equals the original');
      case RTrail(t): assert(false, 'valid bytes refused: ${t[0].render()}');
    }
  }

  // A golem proposal that produces invalid bytes is refused. The repair loop
  // catches it: the proposer keeps introducing new faults instead of fixing
  // the original one, so the bytes never become valid. 3 refusals in the trail
  // over 2 proposer calls.
  static function golemRefused() {
    var calls = 0;
    var propose: Proposer = (b, r) -> {
      calls++;
      // Each attempt introduces a fresh unknown key instead of fixing the
      // prior one, so the bytes never become valid.
      var cleaned = StringTools.replace(b, '"x${calls - 1}":"red",', "");
      StringTools.replace(cleaned, '"cells":', '"x$calls":"red","cells":');
    };
    // Pass bytes with an unknown key (the golem's first proposal is broken).
    var broken = StringTools.replace(Ser.serializeApp(Fix.counter()),
      '{"cells":', '{"x0":"red","cells":');
    switch Repair.tryProposal(broken, propose) {
      case RApp(_, _): assert(false, "off-scale proposal was admitted");
      case RTrail(t):
        assert(t.length == 3, 'trail of exactly 3, got ${t.length}');
        assert(t[0].gate == G1Shape, 'trail[0] is a shape refusal, got ${t[0].gate}');
    }
    assert(calls == 2, 'the budget is 2 proposer calls, got $calls');
  }

  // A snapshot read returns bytes equal to the serialized app, and subsequent
  // mutations leave the snapshot unchanged.
  static function snapshotRead() {
    var app = Fix.counter();
    var snap = Repair.readModel(app);
    assert(snap == Ser.serializeApp(app), 'snapshot equals the serialized app');
    // Mutate the app: the snapshot is independent.
    app.cells = [];
    assert(snap == Ser.serializeApp(Fix.counter()), 'snapshot unchanged after mutation');
  }
}
