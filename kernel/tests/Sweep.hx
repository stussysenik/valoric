package tests;

import kernel.ir.Ser;
import kernel.ir.Repair;
import kernel.golem.Provider;
import kernel.golem.Wire;
import kernel.golem.Golem;

// A sweep of live asks, recorded. Run by kernel/golem/sweep.sh and by nothing
// in verify.sh: it opens a socket per ask, so it can only be opt-in.
//
// What it writes is the point. Each ask leaves one record in kernel/golem/tape
// holding the provider's envelope verbatim, so the same answer replays offline
// through Wires.taped with no key and no network — a refusal found here becomes
// a deterministic fixture without anyone re-typing the bytes. The extracted
// document, the verdict, the repair count and the refusal trail sit beside it,
// which is what makes the pile a corpus rather than a log.
//
// Nothing reaches the ledger: a proposal becomes state only through the face's
// accept path.
class Sweep {
  // The provider quotas the sweep, not the grammar. Cerebras 429s on calls in
  // quick succession, and a 429 arrives as a fault, so an unpaced sweep would
  // measure the allowance and report it as model failure.
  static inline var PACE = 25.0;

  static function main() {
    var key = Sys.getEnv("GOLEM_KEY");
    if (key == null || key == "") { Sys.println("GOLEM_KEY unset"); Sys.exit(1); }

    var from = arg(0, "kernel/golem/asks.txt");
    var into = arg(1, "kernel/golem/tape");
    var pace = Std.parseFloat(env("GOLEM_PACE", Std.string(PACE)));
    if (Math.isNaN(pace)) pace = PACE;

    var asks = read(from);
    if (asks.length == 0) { Sys.println('no asks in $from'); Sys.exit(1); }
    if (!sys.FileSystem.exists(into)) sys.FileSystem.createDirectory(into);

    var g = Reg.of(Cerebras);
    Sys.println('${Reg.name(g.kind)} ${g.model} — ${asks.length} asks, ${pace}s apart');
    Sys.println("");

    var yes = 0, no = 0, bad = 0, mute = 0;
    for (i in 0...asks.length) {
      if (i > 0) Sys.sleep(pace);
      var r = one(g, key, asks[i]);
      switch r.verdict {
        case "accepted": yes++; if (r.roles == 0) mute++;
        case "refused": no++;
        default: bad++;
      }
      var name = slug(i, asks[i]);
      sys.io.File.saveContent('$into/$name.json', haxe.Json.stringify(r, null, "  "));
      Sys.println(line(i, r, name));
    }

    Sys.println("");
    Sys.println('accepted $yes  refused $no  fault $bad  of ${asks.length}');
    if (mute > 0) Sys.println('$mute of $yes accepted documents name no part');
    Sys.println('tape: $into');
    // A fault is the provider giving way, not the grammar: it says nothing
    // about the model and must not read as a failing sweep. A refusal is a
    // real answer the gate rejected, which is a result, so it does not fail
    // the run either. Only an empty sweep is a broken one — and one whose
    // accepted documents came back as nameless boxes, which is the prompt
    // failing to teach rather than the model failing to answer, and is the one
    // outcome that must not be recorded as a good tape.
    Sys.exit(yes + no == 0 || mute > 0 ? 1 : 0);
  }

  // One ask, end to end. The wire is wrapped rather than replaced so the
  // envelope is captured on the way past — the parser still reads the
  // provider's own bytes, which is what keeps the record replayable.
  static function one(g: Provider, key: String, ask: String): Dynamic {
    // Every envelope, in call order — not the last one. A refused ask spends a
    // repair round, so a record holding one envelope replays as a different
    // conversation than the one it recorded. The array is what Wires.taped
    // consumes, which is the whole reason the record exists.
    var raw: Array<String> = [];
    var live = Wires.live(key);
    var w: Wire = (p, body, back) -> live(p, body, r -> {
      switch r { case WBody(b): raw.push(b); case WFault(f, m): raw.push(""); }
      back(r);
    });

    var rec: Dynamic = {
      ask: ask,
      provider: Reg.name(g.kind),
      model: g.model,
      verdict: "fault",
      // The parser's own attempt count, and it exists on the success arm only:
      // `Repaired` is `RApp(app, attempts) | RTrail(trail)`, so a refused
      // document has no number to report and used to be written as `tries: 0`.
      // Zero there did not mean "no repair was attempted" — it meant the field
      // did not apply, and two refusals reading `tries=0` while one had spent
      // the whole budget and the other one round is a record that misreports.
      tries: 0,
      // What the conversation actually cost, on every arm, read off the
      // envelopes captured rather than off a branch that may not carry it.
      // This is also what the offline replay needs: a record whose `rounds`
      // exceeds its `wire` length is short, and the replay says so instead of
      // reporting the missing bytes as a changed verdict.
      rounds: 0,
      // How many nodes of the accepted document name a part. Zero is the
      // failure this field exists to catch: a document that parses and emits a
      // page of nameless boxes is accepted by both gates and is still not a
      // document, so the count is the only place that shows up.
      roles: 0,
      wire: ([]: Array<String>),
      doc: "",
      trail: ([]: Array<String>),
      fault: "",
      app: ""
    };

    var doc: Null<String> = null;
    Golem.spawn(g, w, ask, a -> switch a {
      case ABytes(b): doc = b;
      case ANo(r): rec.fault = r.render();
    });
    rec.wire = raw;
    rec.rounds = raw.length - 1;
    if (doc == null) return rec;

    rec.doc = doc;
    switch Repair.parseWithRepair(doc, Golem.repair(g, w)) {
      case RApp(a, tries):
        rec.verdict = "accepted";
        rec.tries = tries;
        rec.app = Ser.serializeApp(a);
        rec.roles = roles(rec.app);
      case RTrail(t):
        rec.verdict = "refused";
        rec.trail = [for (r in t) r.render()];
    }
    // After the repair loop, not before it: every repair round is a second
    // provider call and lands in `raw` on its way past. Written on both arms,
    // so a refusal reports what it spent.
    rec.rounds = raw.length - 1;
    return rec;
  }

  // Counted off the canonical bytes rather than by walking the tree, because
  // that is exactly what the count is about: `Ser` writes the key only for a
  // non-`none` role, so an occurrence in the serialized document is a node that
  // named its part and there is no other producer of the key.
  public static function roles(app: String): Int {
    var n = 0, at = 0;
    while (true) {
      var i = app.indexOf('"role":', at);
      if (i < 0) return n;
      n++;
      at = i + 7;
    }
  }

  static function line(i: Int, r: Dynamic, name: String): String {
    var head = StringTools.lpad(Std.string(i + 1), " ", 3) + "  " +
               StringTools.rpad(r.verdict, " ", 9) + StringTools.rpad(name, " ", 26);
    return switch (r.verdict: String) {
      case "accepted": head + 'repairs ${r.tries}  roles ${r.roles}  ${(r.doc: String).length}b';
      case "refused": head + 'rounds ${r.rounds}  ' +
        (r.trail.length == 0 ? "" : (r.trail: Array<String>)[0]);
      default: head + (r.fault: String);
    };
  }

  // The file name carries the ask, so a tape directory reads as a list of
  // applications rather than a list of numbers. The index leads so the record
  // order survives an alphabetical listing.
  static function slug(i: Int, ask: String): String {
    var out = new StringBuf();
    var n = 0;
    for (c in ask.toLowerCase().split("")) {
      if (n >= 18) break;
      var ok = (c >= "a" && c <= "z") || (c >= "0" && c <= "9");
      if (ok) { out.add(c); n++; }
      else if (n > 0 && out.toString().charAt(n - 1) != "-") { out.add("-"); n++; }
    }
    var s = out.toString();
    while (StringTools.endsWith(s, "-")) s = s.substr(0, s.length - 1);
    return StringTools.lpad(Std.string(i + 1), "0", 3) + "-" + s;
  }

  static function read(path: String): Array<String> {
    if (!sys.FileSystem.exists(path)) { Sys.println('no such file: $path'); Sys.exit(1); }
    var out = [];
    for (l in sys.io.File.getContent(path).split("\n")) {
      var s = StringTools.trim(l);
      if (s != "" && s.charAt(0) != "#") out.push(s);
    }
    return out;
  }

  static function arg(i: Int, or: String): String {
    var a = Sys.args()[i];
    return a == null || a == "" ? or : a;
  }

  static function env(k: String, or: String): String {
    var v = Sys.getEnv(k);
    return v == null || v == "" ? or : v;
  }
}
