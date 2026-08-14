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
