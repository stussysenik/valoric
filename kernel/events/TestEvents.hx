package kernel.events;

import kernel.canonical.*;
import kernel.events.*;

class TestEvents {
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

    var tmpFile = "kernel/bin/test_events.jsonl";

    function cleanup() {
      try { sys.FileSystem.deleteFile(tmpFile); } catch (e: String) {}
    }

    cleanup();

    trace("=== event serialization round-trip ===");
    var payload = new JsonObject();
    var e1 = new Event(0, 100, Human, Key, payload);
    var s1 = e1.toString();
    var v1 = Canonical.parse(s1);
    assert(v1.kind == JObject, 'parsed event is object');

    trace("=== uniform writer path ===");
    var eHuman = new Event(0, 0, Human, Key, payload);
    Events.append(tmpFile, eHuman);
    var eGolem = new Event(1, 1, Golem, Struct, payload);
    Events.append(tmpFile, eGolem);
    var eImport = new Event(2, 2, Import, Key, payload);
    Events.append(tmpFile, eImport);

    var loaded = Events.load(tmpFile);
    assert(loaded.events.length == 3, 'loaded 3 events: ' + loaded.events.length);
    assert(loaded.events[0].w == Human, 'first is human');
    assert(loaded.events[1].w == Golem, 'second is golem');
    assert(loaded.events[2].w == Import, 'third is import');

    trace("=== torn-file skip ===");
    cleanup();
    Events.append(tmpFile, eHuman);
    Events.append(tmpFile, eGolem);
    var f = sys.io.File.append(tmpFile, false);
    f.writeString('{"i":3,"t":3,"w":"human","k":"key",');
    f.close();

    var tornLoaded = Events.load(tmpFile);
    assert(tornLoaded.events.length == 2, 'torn load got 2 complete events: ' + tornLoaded.events.length);
    assert(tornLoaded.skipped != null, 'torn has skip marker');
    if (tornLoaded.skipped != null) {
      assert(tornLoaded.skipped.from >= 0, 'skip has from offset');
      assert(tornLoaded.skipped.to > tornLoaded.skipped.from, 'skip has to > from');
    }

    trace("=== all event kinds ===");
    var kinds:Array<EventKind> = [Key, Pointer, Struct, Mark, Accept, Reject];
    for (k in kinds) {
      var e = new Event(0, 0, Human, k, payload);
      var s = e.toString();
      var p = Canonical.parse(s);
      var restored = Events.fromJsonValue(p);
      assert(restored.k == k, 'kind round-trip: ' + Event.kindName(k));
    }

    trace("=== all writers ===");
    var writers:Array<Writer> = [Human, Golem, Import];
    for (w in writers) {
      var e = new Event(0, 0, w, Key, payload);
      var s = e.toString();
      var p = Canonical.parse(s);
      var restored = Events.fromJsonValue(p);
      assert(restored.w == w, 'writer round-trip: ' + Event.writerName(w));
    }

    trace("=== empty file load ===");
    var emptyLoaded = Events.load("kernel/bin/nonexistent_file.jsonl");
    assert(emptyLoaded.events.length == 0, 'empty load returns no events');
    assert(emptyLoaded.skipped == null, 'empty load has no skip');

    cleanup();

    trace("");
    trace('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }
}
