package ui.tests;

import kernel.events.EventKind;
import kernel.events.Writer;
import ui.Log;

// What the corpus holds and what it is read back as. The acts are recorded in
// the order they landed; the ops they imply are the kernel's coalescing law
// applied to them, so a run of typing is one patch and a mark stands between
// two gestures.
class TestLog {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static var t = 0;

  static function main() {
    Log.clock = function() return t;
    order();
    run();
    marked();
    paused();
    refused();
    handed();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function fresh(): Void {
    Log.wipe();
    t = 0;
  }

  // Every act carries the hand that made it and its place in the run. The
  // index is the corpus's own, so two acts on the same millisecond still have
  // an order.
  static function order(): Void {
    fresh();
    Log.emit(Pointer, "n1");
    Log.emit(Mark, "n1");
    Log.emit(Struct, "app", "move");
    var es = Log.all();
    assert(es.length == 3, 'three acts, got ${es.length}');
    assert(es[0].i == 0 && es[1].i == 1 && es[2].i == 2, 'indices run 0,1,2');
    assert(es[0].k == Pointer && es[1].k == Mark && es[2].k == Struct,
      'the kinds stand in the order they landed');
    for (e in es) assert(e.w == Human, 'the writer is the person');
    assert(Log.since(2).length == 1, 'a gesture reads out of a run by index');
  }

  // Fourteen keystrokes inside the window are one op, and that op's patch is
  // the value before the first and the value after the last — the run read
  // back as the single change it made.
  static function run(): Void {
    fresh();
    var was = "";
    var now = "";
    for (i in 0...14) {
      t += 5;
      now = was + "x";
      Log.emit(Key, "n1.Text", was, now);
      was = now;
    }
    var ops = kernel.ops.Ops.coalesce(Log.all());
    assert(ops.length == 1, 'fourteen keystrokes are one op, got ${ops.length}');
    if (ops.length != 1) return;
    var op = ops[0];
    assert(op.name == 'key:"n1.Text"', 'the op names the field, got ${op.name}');
    assert(op.fwd.length == 1 && op.fwd[0].newV.sval == now,
      'the patch carries the value the last keystroke left');
    assert(op.inv.length == 1 && op.inv[0].newV.sval == "",
      'the inverse carries the value the first keystroke found');
  }

  // A mark stands between gestures: what was typed is one op, what the press
  // opened is another.
  static function marked(): Void {
    fresh();
    t += 5; Log.emit(Key, "n1.Text", "", "a");
    t += 5; Log.emit(Key, "n1.Text", "a", "ab");
    t += 5; Log.emit(Mark, "n1");
    t += 5; Log.emit(Key, "n1.Text", "ab", "abc");
    var ops = kernel.ops.Ops.coalesce(Log.all());
    assert(ops.length == 3, 'a mark splits the run in two, got ${ops.length}');
    assert(ops.length == 3 && ops[1].name == "mark", 'the mark is its own op');
  }

  // The window is a law, and it is 12ms: a hand that pauses longer than that
  // has made two changes, not one. NOT PROVEN by this test: whether typing at
  // a person's speed falls inside it — it does not, which is why the ledger
  // step is taken on commit rather than on the keystroke.
  static function paused(): Void {
    fresh();
    t += 5; Log.emit(Key, "n1.Text", "", "a");
    t += 40; Log.emit(Key, "n1.Text", "a", "ab");
    assert(kernel.ops.Ops.coalesce(Log.all()).length == 2, 'a pause past the window breaks the run');
  }

  // A refusal is corpus data: it names the place the grammar pinched, and it
  // implies an op that patches nothing — the document did not move.
  static function refused(): Void {
    fresh();
    t += 5;
    Log.emit(Reject, "gap", "gap: not a value on this scale");
    var ops = kernel.ops.Ops.coalesce(Log.all());
    assert(ops.length == 1 && ops[0].name == "reject", 'the refusal is recorded');
    assert(ops.length == 1 && ops[0].fwd.length == 0,
      'a refusal patches nothing');
    assert(Log.all()[0].p.oval.get("p").sval == "gap",
      'the record keeps the path, not only the sentence');
  }

  // The hand behind an act survives the file. A proposal the person accepts is
  // authored by the golem, and the corpus must still say so after a reload —
  // otherwise provenance is a value that only exists in memory. The default is
  // the person, so an unmarked act reads exactly as it did before.
  static function handed(): Void {
    fresh();
    t += 5;
    Log.emit(Struct, "app", "was", "now", Golem);
    Log.emit(Accept, "golem/cerebras");
    assert(Log.all()[0].w == Golem, 'the golem-authored act names the golem');
    assert(Log.all()[1].w == Human, 'an unmarked act is still the person');

    var path = haxe.io.Path.join([Sys.getCwd(), "bin", "handed.jsonl"]);
    if (sys.FileSystem.exists(path)) sys.FileSystem.deleteFile(path);
    for (e in Log.all()) kernel.events.Events.append(path, e);
    var back = kernel.events.Events.load(path).events;
    sys.FileSystem.deleteFile(path);
    assert(back.length == 2, 'both acts came back, got ${back.length}');
    assert(back.length == 2 && back[0].w == Golem,
      'the writer survives the round trip through Events');
    assert(back.length == 2 && back[1].w == Human,
      'the default writer survives the round trip too');
    assert(back.length == 2 && back[0].k == Struct && back[1].k == Accept,
      'the kinds survive beside the writers');
  }
}
