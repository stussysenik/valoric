package kernel.eval;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.Eval;  // Rt and Stepped are sub-types of the Eval module

// What a new generation did to the previous generation's cells. Every cell id
// in either document lands in exactly one list, so the four lists partition the
// union — which is what makes the record assertable rather than advisory.
@:structInit class Fate {
  public var kept: Array<CellId>;     // id in both, type equal — value carried
  public var added: Array<CellId>;    // new only — opens at init
  public var gone: Array<CellId>;     // old only — dropped with the document
  public var retyped: Array<CellId>;  // id in both, type changed — back to init
}

// A second generation reshapes a running app without costing the user the work
// already done. The policy is one pure function over two documents; the drivers
// hold the runtime. Nothing here coerces a value: a cell whose type changed is
// a different cell wearing an old name, so it opens at init.
class Morph {
  // The whole survival policy, and no I/O. Identity is the cell id; sameness is
  // Ir.eqTy, which is structural — a record whose fields are declared in another
  // order is the same type, so its value survives.
  public static function survive(was: App, next: App): Fate {
    var wasTy = new Map<String, Ty>();
    for (c in was.cells) wasTy.set(c.id, c.ty);

    var kept: Array<CellId> = [];
    var added: Array<CellId> = [];
    var retyped: Array<CellId> = [];
    var here = new Map<String, Bool>();
    for (c in next.cells) {
      here.set(c.id, true);
      var old = wasTy.get(c.id);
      if (old == null) added.push(c.id);
      else if (Ir.eqTy(old, c.ty)) kept.push(c.id);
      else retyped.push(c.id);
    }
    var gone: Array<CellId> = [for (c in was.cells) if (!here.exists(c.id)) c.id];

    return {kept: kept, added: added, gone: gone, retyped: retyped};
  }

  // The first generation consults no prior state.
  public static function mount(a: App): Rt {
    return Eval.init(a);
  }

  // A later generation. The new document is mounted at init, then every kept
  // cell is written back at the value it held and the derived edges recompute
  // from the merged state — a counter standing at three stays at three across a
  // move. Added, dropped and retyped cells need no write: init already holds.
  public static function remount(was: Rt, doc: App): Stepped {
    var next = mount(doc);
    var writes: Array<{cell: CellId, val: Val}> = [];
    for (id in survive(was.app, doc).kept) {
      var v = Eval.cellVal(was, id);
      if (v != null) writes.push({cell: id, val: v});
    }
    if (writes.length == 0) return SOk(next);
    return Eval.pulse(next, writes);
  }

  // Candidate bytes — a generation's output, or a hand's — face gate 1 and gate
  // 2 before any state is carried. A refusal returns before `mount`, and every
  // Rt is immutable, so the running app cannot be half-morphed by a bad document.
  public static function morph(was: Rt, bytes: String): Stepped {
    return switch Parse.parseApp(bytes) {
      case PRefusal(r): SRefusal(r);
      case PApp(a): remount(was, a);
    };
  }
}
