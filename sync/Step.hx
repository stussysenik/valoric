package sync;

import kernel.events.Event;
import kernel.events.EventKind;
import kernel.events.Writer;

// A step is one generation attempt. Its state is derived from the ledger the
// attempt already wrote — there is no step file, no step event family, and no
// payload key. The algebra carries Writer.Golem with Accept and Reject; what
// was missing is the replay rule, and a replay rule is a fold.

enum StepState {
  Open;
  Done;
  Refused;
}

class Step {
  // The opening event's index names the step. `out` is the closing event's
  // index, or -1 while the step is open.
  public var i: Int;
  public var state: StepState;
  public var out: Int;

  public function new(i: Int, state: StepState, out: Int) {
    this.i = i; this.state = state; this.out = out;
  }

  static inline function golem(e: Event): Bool return e.w == Writer.Golem;

  static inline function closes(e: Event): Bool
    return e.k == EventKind.Accept || e.k == EventKind.Reject;

  // The trail, in ledger order. One `cur` slot carries the open step, so the
  // one-attempt-in-flight law is structural rather than checked afterwards.
  public static function trail(evs: Array<Event>): Array<Step> {
    var out: Array<Step> = [];
    var cur: Step = null;
    var last = -1;
    for (j => e in evs) {
      if (e.i <= last) throw 'events[$j]: index ${e.i} out of order';
      last = e.i;
      if (!golem(e)) continue;
      if (closes(e)) {
        if (cur == null)
          throw 'events[$j]: outcome at ${e.i} closes no open step';
        cur.state = e.k == EventKind.Accept ? Done : Refused;
        cur.out = e.i;
        cur = null;
      } else {
        if (cur != null)
          throw 'events[$j]: step ${e.i} opens while ${cur.i} is open';
        cur = new Step(e.i, Open, -1);
        out.push(cur);
      }
    }
    return out;
  }

  // The resume query: the index of the unfinished attempt, or -1 when the
  // trail is settled. Re-running the tail is the caller's act.
  public static function open(evs: Array<Event>): Int {
    var t = trail(evs);
    if (t.length == 0) return -1;
    var lastStep = t[t.length - 1];
    return lastStep.state == Open ? lastStep.i : -1;
  }
}
