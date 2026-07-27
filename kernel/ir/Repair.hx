package kernel.ir;

import kernel.ir.Ir;

// The golem's socket, bounded before any golem exists: at most 2 proposer
// invocations, and a proposal identical to its input ends the loop instead of
// spending the budget. Unrepresentable stays unbillable — the caller learns
// exactly which refusals were hit, in encounter order.
class Repair {
  public static function parseWithRepair(bytes: String, propose: Proposer): Repaired {
    var trail: Array<Refusal> = [];
    var cur = bytes;
    var attempts = 0;
    while (true) {
      switch Parse.parseApp(cur) {
        case PApp(a): return RApp(a, attempts);
        case PRefusal(r):
          trail.push(r);
          if (attempts == 2) return RTrail(trail);
          var proposed = propose(cur, r);
          if (proposed == cur) return RTrail(trail);
          cur = proposed;
          attempts++;
      }
    }
  }
}
