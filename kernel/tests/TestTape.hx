package tests;

import kernel.ir.Ser;
import kernel.ir.Repair;
import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;

// The sweep's history, replayed offline. Every record in kernel/golem/tape
// holds the provider's envelopes in call order, so the same conversation runs
// again through Wires.taped with no key and no socket — and must reach the
// same verdict, the same document, and a running application.
//
// This is what makes the tape a corpus rather than a log. A grammar change
// that quietly starts accepting a document it refused, or refusing one it
// accepted, is a diff against recorded evidence rather than against an
// opinion; a prompt change that stops producing the shape shows up as the
// accepted count moving. Both are the point of keeping the bytes.
//
// A verdict is where the replay used to stop, and stopping there was the gap:
// a document that parses is not an application that runs. Every accepted record
// now goes on through `tests.TestGen.live` — genesis pulse, projection, every
// button pressed, every target emitted — before it counts.
class TestTape {
  static function main() {
    var dir = Sys.args()[0];
    if (dir == null || dir == "") dir = "kernel/golem/tape";
    if (!sys.FileSystem.exists(dir)) { Sys.println('no tape at $dir'); Sys.exit(1); }

    var names = sys.FileSystem.readDirectory(dir).filter(n -> StringTools.endsWith(n, ".json"));
    names.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
    if (names.length == 0) { Sys.println('no records in $dir'); Sys.exit(1); }

    var fail = 0, yes = 0, no = 0, skip = 0, short = 0, syn = 0;
    for (n in names) {
      var r: Dynamic = haxe.Json.parse(sys.io.File.getContent('$dir/$n'));
      var want: String = r.verdict;
      // A fault recorded nothing the grammar judged — the provider gave way,
      // not the document. There is no offline claim to re-check.
      if (want == "fault") { skip++; continue; }

      var got = replay(r);

      // The record holds fewer envelopes than its own conversation spent, so
      // the replay ran out of bytes partway. The missing envelopes were never
      // written to disk and cannot be derived from what is: this is the shape
      // of the record, not a verdict about the grammar, and calling it a pass
      // or a failure would both be inventions. It is a stated finding, and the
      // one act that closes it is a re-sweep.
      if (got.verdict == "short") {
        Sys.println('  ----  $n: record holds ${got.calls} envelope(s), the conversation spent more');
        short++;
        continue;
      }
      if (got.verdict == "shapeless") {
        Sys.println('  ----  $n: pre-array record, no envelope list to replay');
        short++;
        continue;
      }

      if (got.verdict != want) {
        Sys.println('  FAIL  $n: recorded $want, replays ${got.verdict}');
        fail++;
      } else if (got.app != (r.app: String)) {
        Sys.println('  FAIL  $n: $want, but the document differs from the record');
        fail++;
      } else if (want == "accepted") {
        // The document is the record's. What it does is not recorded anywhere,
        // so it is computed here every run.
        var why = alive(got.app);
        if (why != null) { Sys.println('  FAIL  $n: accepted, but the app is not alive — $why'); fail++; }
        else yes++;
      } else {
        no++;
        // Two failures wear the word `refused` and they are not the same
        // result. Bytes that are not JSON never reach gate 1: the grammar was
        // never consulted, and the refusal is the provider mis-nesting a brace.
        // A document that IS JSON and still refuses is the grammar doing its
        // job. Derived from the recorded bytes rather than recorded beside
        // them, so no reader has to trust a field.
        if (!json(r.doc)) { Sys.println('  ....  $n: refused before the grammar — the bytes are not JSON'); syn++; }
      }
    }

    Sys.println('tape ${names.length}: alive $yes  refused $no (syntax $syn)  short $short  fault $skip  FAIL $fail');
    // A short record still holds its document, so the application it produced is
    // still testable — just not through the conversation. tests.TestGen runs the
    // liveness legs and the ask claims over every recorded document, replayable
    // or not, so a short tape narrows replay coverage and not app coverage.
    if (short > 0) Sys.println('  note  $short record(s) predate the envelope list; their apps are covered by tests.TestGen');
    Sys.exit(fail == 0 ? 0 : 1);
  }

  static function json(bytes: String): Bool {
    if (bytes == null || bytes == "") return false;
    return try { haxe.Json.parse(bytes); true; } catch (_: Dynamic) false;
  }

  static function alive(bytes: String): Null<String> {
    return switch kernel.ir.Parse.parseApp(bytes) {
      case PApp(a): TestGen.live(a);
      case PRefusal(r): 'the record\'s own app refuses: ${r.render()}';
    };
  }

  static function replay(r: Dynamic): { verdict: String, app: String, calls: Int } {
    var g = Reg.of(Cerebras);
    // The envelopes are a list because a repair round is a second call. A
    // record holding one string is a pre-array sweep: say so rather than
    // throwing, so the shape is the finding instead of a stack trace.
    if (!Std.isOfType(r.wire, Array)) return { verdict: "shapeless", app: "", calls: 0 };
    var bodies: Array<String> = r.wire;
    var tape: Array<Wired> = [for (b in bodies) WBody(b)];

    // Wires.taped answers a fault once the list is spent, and a fault is
    // indistinguishable downstream from the provider dropping the call. The
    // draw is counted here so exhaustion is a fact about the record rather than
    // a guess read off the verdict.
    var i = 0, dry = false;
    var inner = Wires.taped(tape);
    var w: Wire = (p, body, back) -> { if (i++ >= bodies.length) dry = true; inner(p, body, back); };

    var doc: Null<String> = null;
    Golem.spawn(g, w, r.ask, a -> switch a {
      case ABytes(b): doc = b;
      case ANo(_): doc = null;
    });
    if (doc == null) return { verdict: dry ? "short" : "fault", app: "", calls: bodies.length };

    var out = switch Repair.parseWithRepair(doc, Golem.repair(g, w)) {
      case RApp(a, _): { verdict: "accepted", app: Ser.serializeApp(a), calls: bodies.length };
      case RTrail(_): { verdict: "refused", app: "", calls: bodies.length };
    };
    return dry ? { verdict: "short", app: "", calls: bodies.length } : out;
  }
}
