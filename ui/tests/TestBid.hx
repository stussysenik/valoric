package ui.tests;

import kernel.golem.Wire;
import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Repair;
import ui.Shell;

// The proposal seam, driven with recorded transcripts instead of a socket. The
// page is never mounted: every assertion here is about the phase value and the
// bytes, which is the whole reason the transition is a pure function.
class TestBid {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    asked();
    faulted();
    held();
    stale();
    verdicts();
    strip();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // The provider's own envelope around a body, so the tape is the shape the
  // wire really reads and no test-only parser exists.
  static function said(body: String): Wired {
    return WBody(haxe.Json.stringify({choices: [{message: {content: body}}]}));
  }

  static function tape(rs: Array<Wired>): Wire {
    return Wires.taped(rs);
  }

  static function doc(): App {
    return switch kernel.ir.Parse.parseApp(haxe.Resource.getString("counter")) {
      case PApp(a): a;
      case PRefusal(r): throw 'the golden document does not parse: ${r.render()}';
    };
  }

  static function waiting(at: Int): St {
    return Shell.bade(Shell.start(), BWait(at));
  }

  // Submitting takes the page to a wait and nowhere else: no document has been
  // proposed, so nothing has moved.
  static function asked() {
    var s = waiting(7);
    assert(s.bid.match(BWait(7)), "a submitted proposal leaves the page waiting");
    assert(Shell.start().bid == BNone, "a fresh page has no proposal standing");
    var m = Repair.readModel(doc());
    assert(Shell.plead(m, "a shop") == m + "\na shop",
      "the golem is shown the model and then the words");
  }

  // A boundary that gives way names itself in the refusal path, and the page
  // comes back to rest rather than waiting forever.
  static function faulted() {
    var got: Null<Bade> = null;
    var calls = 0;
    var t = tape([WFault(Quota, "spent"), WFault(Quota, "spent"),
                  WFault(Quota, "spent"), WFault(Quota, "spent")]);
    var counted: Wire = (g, body, back) -> { calls++; t(g, body, back); };
    Shell.summon(() -> waiting(1), Repair.readModel(doc()), "a shop",
      counted, 1, b -> got = b);
    assert(calls > 0, "the seam reached the wire");
    assert(calls <= 2, 'the repair bound held: $calls calls to the provider');
    assert(got != null, "the continuation ran");
    assert(got != null && got.why != null, "a fault reaches the strip");
    assert(got != null && got.why != null && got.why.path == "golem/cerebras/quota",
      'the refusal names the seam and the fault, got "${got == null || got.why == null ? "" : got.why.path}"');
    assert(got != null && got.s.bid == BNone, "a fault leaves no proposal standing");
  }

  // A tape that answers with a document reaches BHold, and the document the
  // page is showing is not touched: a proposal is not an edit.
  static function held() {
    var before = Ser.serializeApp(doc());
    var got: Null<Bade> = null;
    Shell.summon(() -> waiting(2), before, "a shop", tape([said(before)]), 2,
      b -> got = b);
    assert(got != null && got.why != null == false, "a valid answer speaks no refusal");
    var app = switch (got == null ? BNone : got.s.bid) { case BHold(a): a; case _: null; };
    assert(app != null, "a valid answer leaves a proposal standing");
    assert(app != null && Ser.serializeApp(app) == before,
      "the proposal is the bytes the golem answered with");
    assert(Ser.serializeApp(doc()) == before,
      "the document under the page is unchanged while a proposal stands");
  }

  // The guard this task exists to prove: an answer that lands after its own
  // proposal was discarded changes nothing and says nothing. Without the
  // `waiting` test in `land` every assertion below flips.
  static function stale() {
    var bytes = Ser.serializeApp(doc());
    for (now in [Shell.start(), Shell.bade(Shell.start(), BWait(99)),
                 Shell.bade(Shell.start(), BHold(doc()))]) {
      var back = Shell.landRepair(now, 3, RApp(doc(), 0));
      assert(back.s.bid == now.bid, "an off-phase answer leaves the phase alone");
      assert(back.why == null, "an off-phase answer speaks no refusal");
      var no = Shell.landRepair(now, 3, RTrail([({gate: G1Shape, path: "golem/cerebras/net", msg: "x"} : Refusal)]));
      assert(no.s.bid == now.bid, "an off-phase fault leaves the phase alone");
      assert(no.why == null, "an off-phase fault speaks no refusal");
    }
    var live = Shell.landRepair(waiting(3), 3, RApp(doc(), 0));
    assert(live.s.bid.match(BHold(_)), "the answer its own wait asked for does land");
  }

  // The registry is one entry read in three phases: the door while nothing
  // stands, the two verdicts while a proposal does, and neither mid-flight.
  static function verdicts() {
    function names(b: Bid): Array<String> return [for (c in Shell.table(b)) c.name];
    var rest = names(BNone);
    assert(rest.indexOf("Golem") >= 0, "the front door stands while nothing is proposed");
    assert(rest.indexOf("Accept") < 0 && rest.indexOf("Reject") < 0,
      "no verdict exists with nothing to judge");
    for (c in Shell.table(BNone)) if (c.name == "Golem")
      assert(c.key == "g", 'the front door answers to cmd+g, got "${c.key}"');

    var wait = names(BWait(0));
    for (n in ["Golem", "Accept", "Reject"])
      assert(wait.indexOf(n) < 0, 'the registry offers "$n" mid-flight');

    var hold = names(BHold(doc()));
    assert(hold.indexOf("Golem") < 0, "a second proposal cannot be opened over one standing");
    assert(hold.indexOf("Accept") >= 0 && hold.indexOf("Reject") >= 0,
      "both verdicts stand while a proposal does");

    // Every phase's rows reach a menu, so the chord, the item and the palette
    // entry are three readings of one list in every phase.
    for (b in [BNone, BWait(0), BHold(doc())]) {
      var seen = 0;
      for (g in Shell.menu(b)) seen += g.items.length;
      assert(seen == Shell.table(b).length,
        'the menu bar drops a command in one phase: $seen of ${Shell.table(b).length}');
    }
  }

  // The wait is a value with one decimal place and no prose around it.
  static function strip() {
    assert(Shell.waited(0) == "golem 0.0s", 'a fresh wait reads "golem 0.0s"');
    assert(Shell.waited(1240) == "golem 1.2s", 'got "${Shell.waited(1240)}"');
    assert(Shell.waited(12999) == "golem 12.9s", 'got "${Shell.waited(12999)}"');
    assert(Shell.waited(-5) == "golem 0.0s", "a clock that went backwards reads zero");
    var re = ~/^golem [0-9]+\.[0-9]s$/;
    for (ms in [0, 7, 999, 1000, 60123]) assert(re.match(Shell.waited(ms)),
      'the wait is off its shape at $ms ms: "${Shell.waited(ms)}"');
    assert(Shell.waited(1240).length <= 32, "the wait is within the chrome ceiling");
  }
}
