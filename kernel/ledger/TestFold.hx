package kernel.ledger;

import kernel.canonical.*;
import kernel.ops.Ops;
import kernel.ledger.*;

class TestFold {
  static function main() {
    var passed = 0;
    var failed = 0;

    function assert(cond: Bool, msg: String) {
      if (cond) passed++ else { trace('FAIL: $msg'); failed++; }
    }

    function genesisState(): JsonObject {
      var state = new Map<String, JsonValue>();
      state.set("text", new JsonString(""));
      state.set("count", new JsonInt(0));
      var items = new Map<String, JsonValue>();
      items.set("list", new JsonArray([]));
      state.set("data", new JsonObject(items));
      return new JsonObject(state);
    }

    function makeOp(id: String, path: String, from: Int, to: Int, oldVal: JsonValue, newVal: JsonValue): kernel.ops.Op {
      var fwd = [new PatchItem(path, Set, oldVal, newVal)];
      var inv = [new PatchItem(path, Set, newVal, oldVal)];
      return new kernel.ops.Op(id, "test_" + id, fwd, inv, from, to);
    }

    trace("=== fold(genesis, []) ===");
    var genesis = genesisState();
    var snapshot = Ledger.fold(genesis, []);
    assert(snapshot.rev == 0, 'empty fold rev is 0: ' + snapshot.rev);
    assert(Canonical.serialize(genesis) == Canonical.serialize(snapshot.state), 'empty fold state equals genesis');

    trace("=== fold determinism ===");
    var genesis2 = genesisState();
    var op1 = makeOp("a", "text", 0, 0, new JsonString(""), new JsonString("hello"));
    var op2 = makeOp("b", "count", 1, 1, new JsonInt(0), new JsonInt(99));
    var ops = [op1, op2];

    var s1 = Ledger.fold(genesis2, ops);
    var s2 = Ledger.fold(genesisState(), ops);
    assert(s1.rev == s2.rev, 'same rev: ${s1.rev} == ${s2.rev}');
    assert(Canonical.serialize(s1.state) == Canonical.serialize(s2.state), 'byte-identical state');

    trace("=== fold through 100 ops ===");
    var genesis3 = genesisState();
    var manyOps: Array<kernel.ops.Op> = [];
    for (i in 0...100) {
      manyOps.push(makeOp("op" + i, "count", i, i, new JsonInt(i), new JsonInt(i + 1)));
    }
    var finalSnapshot = Ledger.fold(genesis3, manyOps);
    assert(finalSnapshot.rev == 100, '100 ops -> rev 100: ' + finalSnapshot.rev);
    var countField: JsonInt = cast (cast finalSnapshot.state: JsonObject).map.get("count");
    assert(countField.n == 100, 'count reached 100: ' + countField.n);

    trace("=== fold determinism with 100 random cases ===");
    for (caseIdx in 0...100) {
      var g = genesisState();
      var randomOps: Array<kernel.ops.Op> = [];
      for (j in 0...Std.random(20) + 1) {
        var oldI = new JsonInt(j);
        var newI = new JsonInt(j + Std.random(100));
        var o = makeOp("r" + caseIdx + "_" + j, "count", j, j, oldI, newI);
        randomOps.push(o);
      }
      var a = Ledger.fold(g, randomOps);
      var g2 = genesisState();
      var b = Ledger.fold(g2, randomOps);
      var serA = Canonical.serialize(a.state);
      var serB = Canonical.serialize(b.state);
      if (serA != serB) {
        trace('FAIL: fold non-deterministic at case $caseIdx');
        failed++;
        break;
      }
      passed++;
    }

    trace("=== structural sharing (NOT PROVEN — deepClone, not structural sharing yet) ===");
    var genesis4 = genesisState();
    var dataField = (cast genesis4: JsonObject).map.get("data");
    var op3 = makeOp("share1", "text", 0, 0, new JsonString(""), new JsonString("changed"));
    var result3 = Ledger.fold(genesis4, [op3]).state;
    var resultDataField = (cast result3: JsonObject).map.get("data");
    if (dataField == resultDataField) {
      trace('NOT PROVEN: structural sharing passes');
    } else {
      trace('NOT PROVEN: structural sharing not implemented — deepClone only');
    }

    trace("=== fold produces correct state ===");
    var genesis5 = genesisState();
    var ops5 = [
      makeOp("s1", "text", 0, 0, new JsonString(""), new JsonString("hello")),
      makeOp("s2", "text", 1, 1, new JsonString("hello"), new JsonString("world")),
      makeOp("s3", "count", 2, 2, new JsonInt(0), new JsonInt(7)),
    ];
    var snap = Ledger.fold(genesis5, ops5);
    var root: JsonObject = cast snap.state;
    var textVal = (cast root.map.get("text"): JsonString).s;
    var countVal = (cast root.map.get("count"): JsonInt).n;
    assert(textVal == "world", 'text is world: $textVal');
    assert(countVal == 7, 'count is 7: $countVal');
    assert(snap.rev == 3, 'rev is 3');

    trace("");
    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
