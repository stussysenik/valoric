package tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.eval.Eval;
import kernel.emit.Emit;

// The generative end-to-end: one sentence in, a tested application out.
//
// `tests.TestTape` proves a recorded answer still *parses* — same verdict, same
// bytes. That is a claim about a document, and a document that parses is not an
// application that runs. This is the rest of the sentence: every accepted record
// is pulsed, projected, pressed and emitted, and then checked against the words
// the customer actually typed.
//
// Two tiers, and the split is the honest part.
//
//   Tier 1 — LIVE. The app runs: genesis pulse without refusal, a non-empty
//   projection, every button pressable, every visible string surviving into the
//   emitted source, and every registered target producing output. These are
//   properties of the kernel, they hold for every document the grammar accepts,
//   and any failure exits 1.
//
//   Tier 2 — CLAIMS. What the ask asked for. Each claim is *derived from the ask
//   string* by the closed table in `claims()` — never a hand-written expectation
//   per record, which would be a second source of truth that drifts the moment
//   the tape is re-swept. Derivation is mechanical, so it is also blunt: where
//   only a weak claim follows from the words, the weak claim is what gets made
//   and the output says `~` rather than pretending. Tier 2 does not fail a
//   record; it fails the *tape*, against one floor stated below.
//
// The floor is one number, not a list. It is what the tape scored when it was
// last swept, and it moves only with a re-sweep. A prompt change that starts
// producing hollower applications — six plant cards that say "0" where the ask
// said prices — drops the score under the floor and the gate names the records.
class TestGen {
  // Claims satisfied by the 14 accepted records of the 2026-08-01 sweep, out of
  // 38 derived. Measured, not chosen — it is what the tape scores today, so any
  // regression is one claim wide. Additive: a record that gains a claim raises
  // the score, and the floor is raised with the sweep that earned it.
  static inline var FLOOR = 28;

  static var fail = 0;

  static function main() {
    var dir = Sys.args()[0];
    if (dir == null || dir == "") dir = "kernel/golem/tape";
    if (!sys.FileSystem.exists(dir)) { Sys.println('no tape at $dir'); Sys.exit(1); }

    var names = sys.FileSystem.readDirectory(dir).filter(n -> StringTools.endsWith(n, ".json"));
    names.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));

    var apps = 0, met = 0, made = 0;
    for (n in names) {
      var r: Dynamic = haxe.Json.parse(sys.io.File.getContent('$dir/$n'));
      if ((r.verdict : String) != "accepted") continue;
      // A record written before `app` existed carries no document to run. Say
      // so and keep going — the shape is the finding, not a stack trace.
      var bytes: String = r.app;
      if (bytes == null || bytes == "") { Sys.println('  ----  $n: no app in record'); continue; }

      var a = switch Parse.parseApp(bytes) {
        case PApp(a): a;
        case PRefusal(x): { say(n, 'the record\'s own app refuses: ${x.render()}'); continue; }
      };
      apps++;

      var w = live(a);
      if (w != null) say(n, w);

      var cs = claims(r.ask, a, w == null ? run(a) : null);
      var line = new StringBuf();
      for (c in cs) { made++; if (c.ok) met++; line.add(" " + (c.ok ? "" : "no ") + c.name + (c.weak ? "~" : "")); }
      Sys.println(StringTools.rpad(n.substr(0, 3), " ", 4) + StringTools.rpad(short(r.ask), " ", 46) + line.toString());
    }

    Sys.println('gen $apps live  claims $met/$made (floor $FLOOR)  FAIL $fail');
    if (met < FLOOR) {
      Sys.println('  FAIL  the tape satisfies $met ask claims, under the floor of $FLOOR');
      fail++;
    }
    Sys.exit(fail == 0 ? 0 : 1);
  }

  static function say(n: String, why: String) { Sys.println('  FAIL  $n: $why'); fail++; }

  static function short(s: String): String {
    return s.length <= 44 ? s : s.substr(0, 43) + "…";
  }

  // ── Tier 1 ────────────────────────────────────────────────────────────────
  // The app runs. Null is alive; a string is the first way it was not.
  //
  // Every leg here is a property of any document the grammar accepts, so a leg
  // that cannot fail on a valid app is a leg that proves nothing — each one is
  // written to fail on a kernel that stops doing its job, not on a model that
  // wrote a thin page.
  public static function live(a: App): Null<String> {
    var rt = try Eval.init(a) catch (r: Refusal) return 'genesis pulse refused: ${r.render()}';

    var view = Eval.renderView(rt);
    if (view == null || view.length == 0) return "the projection is empty";

    // Every string a person can read on screen must survive into the emitted
    // source. This is where a target quietly dropping content shows up: the app
    // still parses, still pulses, still renders — and ships a blank page.
    //
    // Text only, and the exclusion is a finding rather than a convenience: the
    // static `html` target has no script, so it renders a button that is not a
    // nav link as the empty string. Asserting labels here would red every
    // document with a working control — the leg would be reporting the target's
    // own design as a defect.
    var seen = shown(rt, a);
    for (t in kernel.emit.Registry.registry()) {
      var src = Emit.app(a, t, new kernel.emit.skins.Inline());
      if (src == null || src.length == 0) return 'target ${t.name()} emitted nothing';
      // Raw or escaped: React keeps `Bath & Brush` verbatim inside a JSX string
      // literal, html writes `Bath &amp; Brush`. Both are the string arriving.
      for (s in seen) if (src.indexOf(s) < 0 && src.indexOf(esc(s)) < 0)
        return 'target ${t.name()} drops "${s}"';
    }

    // Every button presses. A button that refuses is a dead control on a page
    // the gate otherwise calls accepted.
    for (id in buttons(a)) switch Eval.press(rt, id) {
      case SOk(_):
      case SCheckout(_):
      case SRefusal(r): return 'button "$id" refuses: ${r.render()}';
    }
    return null;
  }

  static function run(a: App): Rt { return Eval.init(a); }

  // Some button moves the projection. Compared against the frame the app opens
  // on, so a press that writes a cell nothing reads scores nothing.
  static function acts(a: App, rt: Rt): Bool {
    var was = Eval.renderView(rt);
    for (id in buttons(a)) switch Eval.press(rt, id) {
      case SOk(next): if (Eval.renderView(next) != was) return true;
      case SCheckout(_):
      case SRefusal(_):
    }
    return false;
  }

  // The copy the running app shows: slot values, not document literals, so a
  // text bound to a cell contributes what it actually displays.
  static function shown(rt: Rt, a: App): Array<String> {
    var out: Array<String> = [];
    walk(a.root.id, a.root.k, (id, k) -> switch k {
      case NText(_):
        var v = Eval.slotVal(rt, id, SText);
        if (v != null && StringTools.trim(v) != "") out.push(v);
      case _:
    });
    return out;
  }

  // Everything readable, copy plus control labels. The claims read this; the
  // emit-drop leg reads `shown` alone, for the reason stated there.
  static function words(rt: Rt, a: App): Array<String> {
    var out = shown(rt, a);
    walk(a.root.id, a.root.k, (id, k) -> switch k {
      case NButton(_, _):
        var v = Eval.slotVal(rt, id, SLabel);
        if (v != null && StringTools.trim(v) != "") out.push(v);
      case NInput(_, ph): if (StringTools.trim(ph) != "") out.push(ph);
      case _:
    });
    return out;
  }

  // Emitters escape for their host language; the raw string is not what lands in
  // the file. Only the ampersand/angle family is common to all five, which is
  // enough for the drop test and keeps this from becoming a second emitter.
  static function esc(s: String): String {
    s = StringTools.replace(s, "&", "&amp;");
    s = StringTools.replace(s, "<", "&lt;");
    return StringTools.replace(s, ">", "&gt;");
  }

  static function buttons(a: App): Array<String> {
    var out: Array<String> = [];
    walk(a.root.id, a.root.k, (id, k) -> switch k { case NButton(_, _): out.push(id); case _: });
    return out;
  }

  // ── Tier 2 ────────────────────────────────────────────────────────────────
  // Everything checked here is read out of the ask string. The table is closed
  // and small on purpose: a rule that needs a record's name to fire is not a
  // derivation, it is an expectation list wearing one.
  static function claims(ask: String, a: App, ?rt: Rt): Array<Claim> {
    if (rt == null) rt = Eval.init(a);
    var q = ask.toLowerCase();
    var hay = (Eval.renderView(rt) + " " + words(rt, a).join(" ")).toLowerCase();
    var out: Array<Claim> = [];

    // subject — the noun the customer named before saying what goes on the page.
    // A page about a ramen shop that never says "ramen" is a page about nothing,
    // however well-formed. Weak: one of the subject words is enough, because
    // "bookstore" legitimately arrives as "Books".
    var subj = subject(q);
    if (subj.length > 0) {
      var hit = false;
      for (w in subj) if (hay.indexOf(w) >= 0) hit = true;
      out.push({name: "subject", ok: hit, weak: true});
    }

    // count — "three dishes", "six photos", "four cuts". The strong reading
    // (a group of exactly n) is wrong: a container legitimately holds the n
    // things plus a heading. So: some sibling group holds at least n. n of 1 is
    // skipped outright — every document with a child satisfies it, and a claim
    // that cannot fail is worse than no claim.
    var n = count(q);
    if (n >= 2) {
      var big = false;
      for (g in groups(a)) if (g >= n) big = true;
      out.push({name: 'count$n', ok: big, weak: true});
    }

    // money — the ask named a price, so a number with a currency mark has to be
    // on screen. This is the claim that catches the hollow page: six plant cards
    // reading "0" pass every structural gate there is.
    if (asks(q, ["price", "prices", "cost", "costs", "rate", "rates", "deposit", "fee", "fees"]))
      out.push({name: "money", ok: money(hay), weak: false});

    // time — hours, a schedule, tour dates.
    if (asks(q, ["hours", "schedule", "dates", "opening", "open"]))
      out.push({name: "time", ok: time(hay), weak: false});

    // phone — a number a customer can actually dial.
    if (asks(q, ["phone"]))
      out.push({name: "phone", ok: digits(hay) >= 7, weak: false});

    // control — the ask described acting on the page. The claim is not that a
    // button exists but that pressing one *changes what is on screen*: a
    // control the grammar accepts and the evaluator presses without refusing
    // can still be wired to nothing, and that page reads as working in every
    // gate that stops at the refusal.
    if (asks(q, ["button", "buttons", "press", "click", "switches", "adds"]))
      out.push({name: "acts", ok: acts(a, rt), weak: false});

    // typing — an input, and a cell behind it.
    if (q.indexOf("i type") >= 0 || q.indexOf("type a") >= 0 || q.indexOf("enter a") >= 0)
      out.push({name: "input", ok: inputs(a).length > 0, weak: false});

    return out;
  }

  // A trigger fires on a whole word of the ask, never a substring of one. The
  // substring reading was the first version and it was wrong in the way that
  // matters: "coffee" contains "fee", so the coffee shop was asked for a price
  // it never mentioned and scored a miss the model never earned. A claim
  // derived from a spurious trigger is worse than a missing claim — it reports
  // the derivation's bug as the generator's.
  static function asks(q: String, ws: Array<String>): Bool {
    for (t in q.split(" ")) if (ws.indexOf(word(t)) >= 0) return true;
    return false;
  }

  // A whole word inside the rendered haystack, by the same rule and for the
  // same reason: "money" and "summary" must not answer a question about Monday.
  static function has(hay: String, w: String): Bool {
    var i = hay.indexOf(w);
    while (i >= 0) {
      var before = i == 0 ? " " : hay.charAt(i - 1);
      var after = i + w.length >= hay.length ? " " : hay.charAt(i + w.length);
      if (!alpha(before) && !alpha(after)) return true;
      i = hay.indexOf(w, i + 1);
    }
    return false;
  }

  static function alpha(c: String): Bool { return c >= "a" && c <= "z"; }

  // The words before the ask turns into a list of parts. "a page for a ramen
  // shop with …" → ramen, shop.
  static final STOP = ["a", "an", "the", "for", "of", "and", "page", "my", "one", "list", "where", "i"];

  static function subject(q: String): Array<String> {
    var head = q;
    for (cut in [" with ", " where ", " that "]) {
      var i = head.indexOf(cut);
      if (i > 0) head = head.substr(0, i);
    }
    var out: Array<String> = [];
    for (w in head.split(" ")) {
      var s = word(w);
      if (s.length >= 3 && STOP.indexOf(s) < 0) out.push(s);
    }
    return out;
  }

  static final NUM = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"];

  // The first number word that is followed by something — "three dishes" counts,
  // a bare trailing "adds one" does not.
  static function count(q: String): Int {
    var ws = [for (w in q.split(" ")) word(w)];
    for (i in 0...ws.length - 1) {
      var n = NUM.indexOf(ws[i]);
      if (n >= 0 && ws[i + 1].length > 0) return n + 1;
    }
    return 0;
  }

  static function word(w: String): String {
    var out = new StringBuf();
    for (c in w.toLowerCase().split("")) if (c >= "a" && c <= "z") out.add(c);
    return out.toString();
  }

  static function money(hay: String): Bool {
    for (i in 0...hay.length - 1) {
      var c = hay.charAt(i);
      if (c == "$" || c == "€" || c == "£") if (num(hay.charAt(i + 1))) return true;
    }
    return false;
  }

  // A clock reading, a weekday, or a month — the shapes an hours block takes.
  static final WHEN = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
                       "mon", "tue", "wed", "thu", "fri", "sat", "sun"];

  // A clock reading — a digit against am/pm, or 9:30 — or a named day. The
  // clock forms lead because they are the ones an hours block actually takes;
  // the day names are whole-word for the reason `has` states.
  static function time(hay: String): Bool {
    for (i in 0...hay.length - 2) {
      if (num(hay.charAt(i)) && hay.charAt(i + 1) == ":" && num(hay.charAt(i + 2))) return true;
      var two = hay.substr(i + 1, 2);
      if (num(hay.charAt(i)) && (two == "am" || two == "pm")) return true;
    }
    for (w in WHEN) if (has(hay, w)) return true;
    return false;
  }

  // The longest run of digits ignoring the separators a phone number is written
  // with, so 555-123-4567 and (555) 123 4567 read the same.
  static function digits(hay: String): Int {
    var best = 0, cur = 0;
    for (i in 0...hay.length) {
      var c = hay.charAt(i);
      if (num(c)) { cur++; if (cur > best) best = cur; }
      else if (c != "-" && c != " " && c != "(" && c != ")" && c != ".") cur = 0;
    }
    return best;
  }

  static function num(c: String): Bool { return c >= "0" && c <= "9"; }

  static function inputs(a: App): Array<String> {
    var out: Array<String> = [];
    walk(a.root.id, a.root.k, (id, k) -> switch k { case NInput(_, _): out.push(id); case _: });
    return out;
  }

  static function groups(a: App): Array<Int> {
    var out: Array<Int> = [];
    walk(a.root.id, a.root.k, (_, k) -> switch k {
      case NStack(_, _, kids) | NGrid(_, _, kids) | NScreen(_, kids) | NEach(_, kids): out.push(kids.length);
      case _:
    });
    return out;
  }

  static function walk(id: String, k: NodeKind, f: (String, NodeKind) -> Void) {
    f(id, k);
    switch k {
      case NStack(_, _, kids) | NGrid(_, _, kids) | NScreen(_, kids) | NEach(_, kids):
        for (kid in kids) walk(kid.id, kid.k, f);
      case _:
    }
  }
}

// One derived expectation about the running app. `weak` marks a claim the ask
// only weakly implies, so the report never reads stronger than the derivation.
private typedef Claim = { name: String, ok: Bool, weak: Bool };
