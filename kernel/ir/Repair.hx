package kernel.ir;

import kernel.ir.Ir;

// The golem's socket, bounded before any golem exists: at most 2 proposer
// invocations, and a proposal identical to its input ends the loop instead of
// spending the budget. Unrepresentable stays unbillable — the caller learns
// exactly which refusals were hit, in encounter order.
class Repair {
  // The bound, in one place. `start`/`step`/`take`/`halt` are the whole policy
  // and hold no I/O, so a synchronous driver and an asynchronous one run the
  // identical attempt count, identical-bytes stop and trail order.
  public static function start(bytes: String): Mend {
    return {cur: bytes, trail: [], tries: 0};
  }

  public static function step(at: Mend): Turn {
    return switch Parse.parseApp(at.cur) {
      case PApp(a): TDone(RApp(a, at.tries));
      case PRefusal(r):
        var trail = at.trail.concat([r]);
        at.tries == 2
          ? TDone(RTrail(trail))
          : TAsk(at.cur, r, {cur: at.cur, trail: trail, tries: at.tries});
    };
  }

  // A proposal identical to its input is a dead end, not a spent budget.
  public static function take(at: Mend, proposed: String): Turn {
    if (proposed == at.cur) return TDone(RTrail(at.trail));
    return step({cur: proposed, trail: at.trail, tries: at.tries + 1});
  }

  // The proposer's own refusal — no bytes arrived — closes the loop with that
  // fault last in the trail. Nothing further is spent.
  public static function halt(at: Mend, why: Refusal): Turn {
    return TDone(RTrail(at.trail.concat([why])));
  }

  public static function parseWithRepair(bytes: String, propose: Proposer): Repaired {
    var next = step(start(bytes));
    while (true) {
      switch next {
        case TDone(r): return r;
        case TAsk(cur, why, at): next = take(at, propose(cur, why));
      }
    }
  }

  // The same policy, driven by a proposer that answers later. The face's target
  // cannot block on HTTP, so this is how a network provider reaches the loop.
  public static function parseAsync(bytes: String, ask: Asker, done: Repaired->Void): Void {
    function drive(next: Turn): Void {
      switch next {
        case TDone(r): done(r);
        case TAsk(cur, why, at): ask(cur, why, a -> drive(switch a {
          case ABytes(b): take(at, b);
          case ANo(r): halt(at, r);
        }));
      }
    }
    drive(step(start(bytes)));
  }

  // A golem-proposed change run through the same repair loop: bytes a provider
  // returns face the same two gates as bytes typed by a human. The proposer
  // receives the parse refusal and returns modified bytes. At most 2 attempts,
  // then the trail is returned. The same bounded retry that guards parse repair
  // guards every proposal.
  public static function tryProposal(bytes: String, propose: Proposer): Repaired {
    return parseWithRepair(bytes, propose);
  }

  // The current state as canonical JSON — a snapshot the golem reads without
  // blocking. The returned bytes are a copy: mutating the app after this call
  // leaves the snapshot unchanged.
  public static function readModel(app: App): String {
    return Ser.serializeApp(app);
  }
}
