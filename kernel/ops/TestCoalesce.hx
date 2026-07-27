package kernel.ops;

import kernel.canonical.*;
import kernel.events.*;
import kernel.ops.Ops;

class TestCoalesce {
  static var passed: Int = 0;
  static var failed: Int = 0;
  static var total: Int = 0;

  static function assert(cond: Bool, msg: String) {
    total++;
    if (cond) { passed++; } else { failed++; trace('FAIL: $msg'); }
  }

  static function makePayload(path: String, fval: kernel.canonical.JsonValue, tval: kernel.canonical.JsonValue): kernel.canonical.JsonValue {
    var o: Map<String, kernel.canonical.JsonValue> = new Map<String, kernel.canonical.JsonValue>();
    o["p"] = kernel.canonical.JsonValue.stringV(path);
    o["f"] = fval;
    o["t"] = tval;
    return kernel.canonical.JsonValue.objectV(o);
  }

  static function makeKeyEvent(i: Int, t: Int, w: kernel.events.Writer, path: String, fval: kernel.canonical.JsonValue, tval: kernel.canonical.JsonValue): kernel.events.Event {
    return new kernel.events.Event(i, t, w, kernel.events.EventKind.Key, makePayload(path, fval, tval));
  }

  static function makeStructEvent(i: Int, t: Int, w: kernel.events.Writer, path: String, fval: kernel.canonical.JsonValue, tval: kernel.canonical.JsonValue): kernel.events.Event {
    return new kernel.events.Event(i, t, w, kernel.events.EventKind.Struct, makePayload(path, fval, tval));
  }

  static function makeMarkEvent(i: Int, t: Int, w: kernel.events.Writer): kernel.events.Event {
    var o: Map<String, kernel.canonical.JsonValue> = new Map<String, kernel.canonical.JsonValue>();
    o["p"] = kernel.canonical.JsonValue.stringV("");
    return new kernel.events.Event(i, t, w, kernel.events.EventKind.Mark, kernel.canonical.JsonValue.objectV(o));
  }

  static function test14KeyEventsSingleOp() {
    var events: Array<kernel.events.Event> = [];
    var chars = "hello world!!";
    var accumulated = "";
    for (i in 0...14) {
      var prev = accumulated;
      accumulated += chars.charAt(i);
      events.push(makeKeyEvent(i, 100 + i, Human, "text",
        kernel.canonical.JsonValue.stringV(prev),
        kernel.canonical.JsonValue.stringV(accumulated)));
    }

    var ops = Ops.coalesce(events);
    assert(ops.length == 1, '14 key events → 1 op, got ${ops.length}');
    if (ops.length == 1) {
      assert(ops[0].from == 0, 'from == 0');
      assert(ops[0].to == 13, 'to == 13');
      assert(ops[0].fwd.length == 1, 'fwd has 1 patch');
      assert(ops[0].inv.length == 1, 'inv has 1 patch');
      assert(ops[0].fwd[0].path == "text", 'fwd path is text');
      assert(ops[0].fwd[0].newV.sval == "hello world!!", 'fwd value is "hello world!!"');
      assert(ops[0].inv[0].newV.sval == "", 'inv value is ""');
    }
  }

  static function testMarkClosesOp() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
      makeKeyEvent(1, 101, Human, "text",
        kernel.canonical.JsonValue.stringV("a"),
        kernel.canonical.JsonValue.stringV("ab")),
      makeMarkEvent(2, 102, Human),
      makeKeyEvent(3, 103, Human, "text",
        kernel.canonical.JsonValue.stringV("ab"),
        kernel.canonical.JsonValue.stringV("abc")),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length >= 2, 'mark closes op: got ${ops.length} ops');

    var markOpIdx = -1;
    for (i in 0...ops.length) {
      if (ops[i].name == "mark") markOpIdx = i;
    }
    assert(markOpIdx >= 0, 'mark event produces its own op');
    assert(ops[0].to == 1, 'first op ends before mark');
  }

  static function testWriterChangeClosesOp() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
      makeKeyEvent(1, 101, Golem, "text",
        kernel.canonical.JsonValue.stringV("a"),
        kernel.canonical.JsonValue.stringV("ab")),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 2, 'writer change → 2 ops, got ${ops.length}');
  }

  static function testKindChangeClosesOp() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
      makeStructEvent(1, 101, Human, "data",
        kernel.canonical.JsonValue.intV(0),
        kernel.canonical.JsonValue.intV(1)),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 2, 'kind change → 2 ops, got ${ops.length}');
  }

  static function testPathChangeClosesOp() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
      makeKeyEvent(1, 101, Human, "other",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("x")),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 2, 'path change → 2 ops, got ${ops.length}');
  }

  static function testTickGapClosesOp() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
      makeKeyEvent(1, 113, Human, "text",
        kernel.canonical.JsonValue.stringV("a"),
        kernel.canonical.JsonValue.stringV("ab")),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 2, 'tick gap > 12 → 2 ops, got ${ops.length}');
  }

  static function testIdenticalSequenceSameOps() {
    function makeEvents(): Array<kernel.events.Event> {
      return [
        makeKeyEvent(0, 100, Human, "text",
          kernel.canonical.JsonValue.stringV(""),
          kernel.canonical.JsonValue.stringV("h")),
        makeKeyEvent(1, 101, Human, "text",
          kernel.canonical.JsonValue.stringV("h"),
          kernel.canonical.JsonValue.stringV("hi")),
        makeKeyEvent(2, 102, Human, "text",
          kernel.canonical.JsonValue.stringV("hi"),
          kernel.canonical.JsonValue.stringV("hi!")),
      ];
    }

    var ops1 = Ops.coalesce(makeEvents());
    var ops2 = Ops.coalesce(makeEvents());

    assert(ops1.length == ops2.length, 'same length');
    for (i in 0...ops1.length) {
      assert(ops1[i].id == ops2[i].id, 'op $i same id');
      assert(ops1[i].name == ops2[i].name, 'op $i same name');
      assert(ops1[i].fwd.length == ops2[i].fwd.length, 'op $i same fwd count');
    }
  }

  static function testInverseRestoresPreTypingState() {
    var preTyping = kernel.canonical.JsonValue.objectV(new Map<String, kernel.canonical.JsonValue>());
    preTyping.oval["text"] = kernel.canonical.JsonValue.stringV("foo");

    var events: Array<kernel.events.Event> = [];
    var acc = "foo";
    var charsToType = "hello world!!";
    for (i in 0...14) {
      var prev = acc;
      acc += charsToType.charAt(i);
      events.push(makeKeyEvent(i, 100 + i, Human, "text",
        kernel.canonical.JsonValue.stringV(prev),
        kernel.canonical.JsonValue.stringV(acc)));
    }

    var ops = Ops.coalesce(events);
    assert(ops.length == 1, '14 key events → 1 op');

    var op = ops[0];
    var newState = Ops.applyOp(preTyping, op);
    var restored = Ops.applyOp(newState, Ops.invert(op));

    var preBytes = kernel.canonical.Canonical.serialize(preTyping);
    var restoredBytes = kernel.canonical.Canonical.serialize(restored);
    assert(preBytes == restoredBytes, 'inverse restores pre-typing state: $preBytes vs $restoredBytes');
  }

  static function testEmptyEvents() {
    var ops = Ops.coalesce([]);
    assert(ops.length == 0, 'empty events → 0 ops');
  }

  static function testSingleEvent() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 1, 'single event → 1 op');
    assert(ops[0].from == 0, 'from == 0');
    assert(ops[0].to == 0, 'to == 0');
  }

  static function testCoalesceMaintainsEventRange() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "a",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("x")),
      makeKeyEvent(1, 101, Human, "a",
        kernel.canonical.JsonValue.stringV("x"),
        kernel.canonical.JsonValue.stringV("xy")),
      makeKeyEvent(2, 200, Human, "a",
        kernel.canonical.JsonValue.stringV("xy"),
        kernel.canonical.JsonValue.stringV("xyz")),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 2, 'gap creates 2 ops');
    assert(ops[0].from == 0 && ops[0].to == 1, 'first op range 0-1');
    assert(ops[1].from == 2 && ops[1].to == 2, 'second op range 2-2');
  }

  static function testPointerEventsNotCoalescedWithKey() {
    var events: Array<kernel.events.Event> = [
      makeKeyEvent(0, 100, Human, "text",
        kernel.canonical.JsonValue.stringV(""),
        kernel.canonical.JsonValue.stringV("a")),
      new kernel.events.Event(1, 101, Human, Pointer,
        makePayload("text", kernel.canonical.JsonValue.stringV(""), kernel.canonical.JsonValue.stringV(""))),
    ];

    var ops = Ops.coalesce(events);
    assert(ops.length == 2, 'pointer not coalesced with key');
  }

  public static function main() {
    test14KeyEventsSingleOp();
    testMarkClosesOp();
    testWriterChangeClosesOp();
    testKindChangeClosesOp();
    testPathChangeClosesOp();
    testTickGapClosesOp();
    testIdenticalSequenceSameOps();
    testInverseRestoresPreTypingState();
    testEmptyEvents();
    testSingleEvent();
    testCoalesceMaintainsEventRange();
    testPointerEventsNotCoalescedWithKey();
    trace('Results: $passed passed, $failed failed out of $total');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
