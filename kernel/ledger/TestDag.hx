package kernel.ledger;

import kernel.canonical.*;
import kernel.ops.Ops;
import kernel.ledger.Ledger;

class TestDag {
  static function main() {
    var passed = 0;
    var failed = 0;

    function assert(cond: Bool, msg: String) {
      if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
    }

    function done() {
      trace('');
      trace('$passed passed, $failed failed');
      if (failed > 0) throw 'TESTS FAILED ($failed failures)';
    }

    function makeOp(name: String, path: String, oldVal: JsonValue, newVal: JsonValue): Op {
      var fwd = [new PatchItem(path, Set, oldVal, newVal)];
      var inv = [new PatchItem(path, Set, newVal, oldVal)];
      var op = new Op("", name, fwd, inv, 0, 0);
      op.id = Ops.opHash(op);
      return op;
    }

    trace("=== linear chain fold ===");
    var g = JsonValue.objectV(new Map());
    var linearOps = [
      makeOp("set_a", "a", JsonValue.nullV(), JsonValue.intV(1)),
      makeOp("set_b", "b", JsonValue.nullV(), JsonValue.intV(2)),
    ];
    var snap = Ledger.fold(g, linearOps);
    assert(snap.rev == 2, 'linear fold rev=2');
    assert(snap.state.oval.get("a").ival == 1, 'fold a=1');
    assert(snap.state.oval.get("b").ival == 2, 'fold b=2');

    trace("=== branching from non-leaf head ===");
    var op1 = makeOp("set_a", "a", JsonValue.nullV(), JsonValue.intV(1));
    var op2 = makeOp("set_b", "b", JsonValue.nullV(), JsonValue.intV(2));
    var op3 = makeOp("set_c", "c", JsonValue.nullV(), JsonValue.intV(3));
    var allOps = [op1, op2, op3];

    var vA = new Version("A", [], [op1.id]);
    var vB = new Version("B", ["A"], [op2.id]);
    var vC = new Version("C", ["B"], [op3.id]);
    var versions = [vA, vB, vC];

    // Commit a new version from B → should create sibling D
    var op4 = makeOp("set_x", "x", JsonValue.nullV(), JsonValue.intV(42));
    var commitResult = Ledger.commit("B", versions, [op4], "D");
    assert(commitResult.version.v == "D", 'commit creates version D: ${commitResult.version.v}');
    assert(commitResult.head == "D", 'head moves to D: ${commitResult.head}');
    assert(commitResult.version.parents.length == 1, 'D has 1 parent');
    assert(commitResult.version.parents[0] == "B", 'D parent is B');

    trace("=== C is untouched ===");
    assert(vC.v == "C", 'C still exists: ${vC.v}');
    assert(vC.parents[0] == "B", 'C parent still B');

    trace("=== state(v) folds correctly ===");
    var stateB = Ledger.fold(g, [op1, op2]);
    assert(stateB.rev == 2, 'state B has 2 ops');
    assert(stateB.state.oval.get("a").ival == 1, 'state B a=1');
    assert(stateB.state.oval.get("b").ival == 2, 'state B b=2');

    trace("=== replay from genesis via state() ===");
    var stateC = Ledger.state(g, versions, allOps, "C");
    assert(stateC.rev == 3, 'state C has 3 ops: ${stateC.rev}');
    assert(stateC.state.oval.get("c").ival == 3, 'state C c=3');

    trace("=== state from genesis works ===");
    var stateA = Ledger.state(g, versions, allOps, "A");
    assert(stateA.rev == 1, 'state A has 1 op: ${stateA.rev}');
    assert(stateA.state.oval.get("a").ival == 1, 'state A a=1');

    trace("=== load/save versions round-trip ===");
    var tmpFile = "kernel/bin/test_versions.jsonl";
    try { sys.FileSystem.deleteFile(tmpFile); } catch (e: String) {}
    for (v in versions) Ledger.saveVersion(tmpFile, v);
    var loaded = Ledger.loadVersions(tmpFile);
    assert(loaded.length == 3, 'loaded 3 versions: ${loaded.length}');
    assert(loaded[0].v == "A", 'loaded[0] is A: ${loaded[0].v}');
    assert(loaded[2].v == "C", 'loaded[2] is C: ${loaded[2].v}');
    try { sys.FileSystem.deleteFile(tmpFile); } catch (e: String) {}

    trace("=== HEAD save/load round-trip ===");
    var headFile = "kernel/bin/test_head.txt";
    Ledger.saveHead(headFile, "C");
    var loadedHead = Ledger.loadHead(headFile);
    assert(loadedHead == "C", 'head loaded: $loadedHead');
    try { sys.FileSystem.deleteFile(headFile); } catch (e: String) {}

    done();
  }
}
