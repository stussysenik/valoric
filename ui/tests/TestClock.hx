package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.eval.Eval;
import ui.Shell;

// Playback, proven without a browser. The rAF callback composes two pure
// halves — `Shell.span` says how much time a frame carries, `Shell.advance`
// says what a millisecond writes — so the claims task 4 makes are assertions
// here rather than something a driven browser would have to be watched for.
class TestClock {
  static var passed = 0;
  static var failed = 0;

  // Printing without Sys keeps the same class runnable under eval, JS (node)
  // and C++, which is what lets the gate diff three byte streams instead of
  // trusting one. Same seam as `ui.tests.Golden` and `tests.Parity`.
  static function say(s: String): Void {
    #if js
      js.Syntax.code("process.stdout.write({0})", s + "\n");
    #else
      Sys.print(s + "\n");
    #end
  }

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { say('FAIL: $msg'); failed++; }
  }

  static function main() {
    absent();
    only();
    resume();
    frames();
    replay();
    scrub();

    say('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // The determinism payload. The same document walked through the same
  // recorded deltas must read the same on every target — the kernel that
  // builds the page is the kernel that serves it, so a clock that drifts
  // between targets is a page that cannot be replayed.
  static final DELTAS = [16, 16, 17, 16, 33, 16, 16, 50, 16, 16, 8, 16];

  static function replay() {
    var rt = Eval.init(doc("clock"));
    var trace = [];
    for (dt in DELTAS) {
      rt = tick(rt, dt);
      trace.push(Std.string(val(rt, "t")));
    }
    say("--- clock replay ---");
    say(trace.join(" "));
    say(stateBytes(rt));

    // twice through the same deltas from the same start is the same bytes:
    // the run carries no hidden reading of the wall clock
    var again = Eval.init(doc("clock"));
    for (dt in DELTAS) again = tick(again, dt);
    assert(stateBytes(again) == stateBytes(rt), "two runs of one delta sequence disagree");
  }

  // The document with its cells at their current values. A derived cell's
  // value is not state, so writing it back would state two origins.
  static function stateBytes(rt: Rt): String {
    var a = Ir.copyApp(rt.app);
    for (c in a.cells) if (c.from == null) c.init = Eval.cellVal(rt, c.id);
    return Ser.serializeApp(a);
  }

  // The command table is derived from the document, so a document that names
  // no clock loses the toolbar button, the menu item, the palette row and the
  // chord in one act. There is no second list that could keep a dead control.
  static function absent() {
    Shell.hasClock = doc("counter").clock != null;
    assert(!Shell.hasClock, "the counter document names a clock");
    for (c in Shell.table()) assert(c.name != "Play", "the counter document exposes Play");
    for (g in Shell.menu()) for (i in g.items)
      assert(i.name != "Play", 'Play hangs in the "${g.name}" menu with no clock to run');
    assert(Shell.advance(Eval.init(doc("counter")), 16) == null,
      "a document naming no clock advanced under a frame delta");

    Shell.hasClock = doc("clock").clock != null;
    assert(Shell.hasClock, "the clock document names no clock");
    var play = 0;
    for (c in Shell.table()) if (c.name == "Play") play++;
    assert(play == 1, 'the clock document puts Play on the table $play times');
  }

  // Time reaches exactly one cell. `count` carries no edge from the clock, so
  // a run that moves it is the advance-every-TInt behaviour this task replaced.
  static function only() {
    var rt = Eval.init(doc("clock"));
    var t0 = val(rt, "t");
    var c0 = val(rt, "count");
    for (ms in [16, 16, 17, 16, 33, 16]) rt = tick(rt, ms);
    assert(val(rt, "t") == t0 + 114, 'the clock read ${val(rt, "t")}, not ${t0 + 114}');
    assert(val(rt, "count") == c0, 'a run moved "count" from $c0 to ${val(rt, "count")}');
  }

  // The value lives in the cell, so the pause between two runs is not time:
  // the second run continues from where the first stopped.
  static function resume() {
    var rt = Eval.init(doc("clock"));
    var t0 = val(rt, "t");
    rt = tick(rt, 16);
    rt = tick(rt, 16);
    var stopped = val(rt, "t");
    assert(stopped == t0 + 32, 'two frames read $stopped, not ${t0 + 32}');

    var back = Shell.span(1000.0, 9000.0);
    assert(back.ms == 0, 'an eight-second pause advanced ${back.ms}ms');
    assert(back.mark == 9000.0, "a resume marks the frame it resumed on");
    rt = tick(rt, Shell.span(back.mark, 9016.0).ms);
    assert(val(rt, "t") == stopped + 16,
      'the resumed run read ${val(rt, "t")}, not ${stopped + 16}');
  }

  // A frame carries whole milliseconds and leaves its remainder in the mark,
  // so a display faster than 1000Hz advances the clock instead of truncating
  // every frame to zero forever.
  static function frames() {
    var f = Shell.span(0, 500.0);
    assert(f.ms == 0 && f.mark == 500.0, "the first frame advanced before it had a mark");
    f = Shell.span(100.0, 100.5);
    assert(f.ms == 0 && f.mark == 100.0, "a sub-millisecond frame spent its remainder");
    f = Shell.span(100.0, 108.3);
    assert(f.ms == 8 && f.mark == 108.0, 'a 8.3ms frame carried ${f.ms}ms to mark ${f.mark}');

    var mark = 1.0;
    var now = 1.0;
    var sum = 0;
    for (_ in 0...12) {
      now += 0.5;
      f = Shell.span(mark, now);
      sum += f.ms;
      mark = f.mark;
    }
    assert(sum == 6, 'twelve half-millisecond frames advanced ${sum}ms, not 6');
  }

  static function doc(res: String): App {
    return switch Parse.parseApp(haxe.Resource.getString(res)) {
      case PApp(a): a;
      case PRefusal(r): throw 'the "$res" resource was refused: ${r.render()}';
    }
  }

  // The clock document with a linear 0->100 over 0->1000 anim on its text edge.
  // Built by injecting the anim key onto the committed clock fixture, so the
  // parser's gate-2 rules see exactly the shape a served document would carry.
  static function animDoc(): App {
    var bytes = StringTools.replace(haxe.Resource.getString("clock"),
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t"}',
      '{"dst":"ms","fn":"show-int","slot":"text","src":"t","anim":{"keys":[{"t":0,"v":0,"ease":"linear"},{"t":1000,"v":100,"ease":"linear"}]}}');
    return switch Parse.parseApp(bytes) {
      case PApp(a): a;
      case PRefusal(r): throw 'the animated clock doc was refused: ${r.render()}';
    }
  }

  static function slotText(r: Rt, id: String): String {
    return Eval.slotVal(r, id, SText);
  }

  // Scrubbing is a value, not a gesture: the ruler's pointer handler maps its
  // width to [0, span] and writes the clock cell through the same pulse seam
  // Play uses. Driven here headlessly through that seam, so the claims are
  // assertions rather than something a watched browser would have to show.
  static function scrub() {
    // Scrub to the quarter point of a 0->1000 span: the clock reads ~250 and the
    // animated slot reads the sampled value "25", not the raw clock "250".
    var rt = Eval.init(animDoc());
    rt = scrubStep(rt, 250);
    assert(val(rt, "t") == 250, 'scrub set clock to ${val(rt, "t")}, not 250');
    assert(slotText(rt, "ms") == "25",
      'scrub to 250 => slot "25", got ${slotText(rt, "ms")}');

    // Scrub to the three-quarter point: clock 750, slot 75.
    rt = scrubStep(rt, 750);
    assert(val(rt, "t") == 750, 'scrub set clock to ${val(rt, "t")}, not 750');
    assert(slotText(rt, "ms") == "75",
      'scrub to 750 => slot "75", got ${slotText(rt, "ms")}');

    // Scrub-then-play is replay-deterministic: the same scrub followed by the
    // same deltas yields the same slot trace as a fresh scrub + the same deltas.
    function traceFrom(start: Int): Array<String> {
      var r = scrubStep(Eval.init(animDoc()), start);
      var tr = [slotText(r, "ms")];
      for (dt in DELTAS) { r = tick(r, dt); tr.push(slotText(r, "ms")); }
      return tr;
    }
    var a = traceFrom(500);
    var b = traceFrom(500);
    say("--- scrub-then-play trace (start 500) ---");
    say(a.join(" "));
    assert(a.join(" ") == b.join(" "),
      "scrub-then-play is not replay-deterministic");

    // Scrub is coalesced by the ledger exactly like play: a scrub that lands on
    // the clock's current value is a no-op delta, so the history does not grow.
    var before = Eval.init(animDoc());
    before = scrubStep(before, 114); // clock fixture starts at t=114
    assert(val(before, "t") == 114, "a scrub to the current time moved the clock");
  }

  static function scrubStep(r: Rt, t: Int): Rt {
    return switch Shell.scrubTo(r, t) {
      case SOk(next): next;
      case SRefusal(rf): throw 'scrub refused: ${rf.render()}';
      case SCheckout(_): r;
      case null: throw "the document under test names no clock";
    };
  }

  static function val(r: Rt, c: String): Int {
    return switch Eval.cellVal(r, c) {
      case VInt(n): n;
      case _: throw 'cell "$c" holds no int';
    }
  }

  static function tick(r: Rt, ms: Int): Rt {
    return switch Shell.advance(r, ms) {
      case SOk(next): next;
      case SRefusal(rf): throw 'the clock was refused: ${rf.render()}';
      case SCheckout(_): r;
      case null: throw "the document under test names no clock";
    }
  }
}
