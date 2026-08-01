package sync.tests;

import kernel.canonical.JsonValue;
import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;
import sync.Step;

class TestStep {
  static var passed = 0;
  static var failed = 0;

  static function assert(c: Bool, why: String) {
    if (c) { passed++; } else { failed++; trace('FAIL: $why'); }
  }

  static function refuses(f: Void -> Dynamic, frag: String, why: String) {
    try { f(); failed++; trace('FAIL: $why — no refusal'); }
    catch (e: Dynamic) {
      var m = Std.string(e);
      if (m.indexOf(frag) >= 0) passed++;
      else { failed++; trace('FAIL: $why — wanted "$frag", got "$m"'); }
    }
  }

  static function ev(i: Int, w: Writer, k: EventKind): Event {
    return new Event(i, 0, w, k, JsonValue.objectV(new Map<String, JsonValue>()));
  }

  // A golem proposal: golem-written, and not an outcome kind.
  static inline function propose(i: Int) return ev(i, Writer.Golem, EventKind.Struct);
  static inline function accept(i: Int) return ev(i, Writer.Golem, EventKind.Accept);
  static inline function reject(i: Int) return ev(i, Writer.Golem, EventKind.Reject);
  static inline function human(i: Int) return ev(i, Writer.Human, EventKind.Key);

  public static function main() {
    trace('=== an empty ledger has an empty trail ===');
    assert(Step.trail([]).length == 0, 'no events, no steps');
    assert(Step.open([]) == -1, 'no events, nothing to resume');

    trace('=== human events do not open steps ===');
    var only = [human(0), human(1), human(2)];
    assert(Step.trail(only).length == 0, 'human-only ledger has no steps');
    assert(Step.open(only) == -1, 'human-only ledger has nothing to resume');

    trace('=== a settled trail has no open step ===');
    var settled = [human(0), propose(1), accept(2), human(3), propose(4), reject(5)];
    var t = Step.trail(settled);
    assert(t.length == 2, 'two attempts folded');
    assert(t[0].i == 1 && t[0].state == Done && t[0].out == 2, 'first is Done, closed at 2');
    assert(t[1].i == 4 && t[1].state == Refused && t[1].out == 5, 'second is Refused, closed at 5');
    assert(Step.open(settled) == -1, 'a settled trail resumes nothing');

    trace('=== the step id is the opening index, never a payload key ===');
    var wide = [propose(9), accept(40)];
    assert(Step.trail(wide)[0].i == 9, 'the id is the opening event index');
    assert(Step.trail(wide)[0].out == 40, 'the outcome index is carried, not assumed adjacent');

    trace('=== an interrupted generation is the open tail ===');
    var died = [human(0), propose(1), accept(2), propose(3)];
    var d = Step.trail(died);
    assert(d.length == 2, 'the dead attempt is in the trail');
    assert(d[1].state == Open && d[1].out == -1, 'the tail is Open with no outcome');
    assert(Step.open(died) == 3, 'resume names the unclosed proposal');

    trace('=== an interrupted generation survives events written after it ===');
    var after = [propose(1), human(2), human(3)];
    assert(Step.open(after) == 1, 'human edits after a proposal do not settle it');

    trace('=== an orphan outcome is refused ===');
    refuses(() -> Step.trail([human(0), accept(1)]),
            'outcome at 1 closes no open step', 'accept with no proposal');
    refuses(() -> Step.trail([propose(0), accept(1), reject(2)]),
            'outcome at 2 closes no open step', 'a second outcome for one proposal');

    trace('=== two open steps are refused ===');
    refuses(() -> Step.trail([propose(1), propose(4)]),
            'step 4 opens while 1 is open', 'concurrency is a named absence, not a silent one');

    trace('=== out-of-order events are refused ===');
    refuses(() -> Step.trail([propose(5), accept(2)]),
            'index 2 out of order', 'the fold requires ledger order');

    trace('=== the fold is pure — a re-read yields the same trail ===');
    var a = Step.trail(settled);
    var b = Step.trail(settled);
    assert(a.length == b.length, 're-read yields the same length');
    var same = true;
    for (k => s in a) if (s.i != b[k].i || s.state != b[k].state || s.out != b[k].out) same = false;
    assert(same, 're-read yields identical steps');

    trace('');
    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
