package ui.tests;

// DOM audit of the served page.
//
// Reads the dumped DOM of a real browser load and checks what only a live page
// can answer: the first-render law was met, nothing threw, one workspace of six
// regions stands, the surface is built out of named things, values and
// commands, every control is reachable from the keyboard and legible in four
// states, and the in-page self-test's verdicts came back clean.
//
// Two literals here are laws, not style values: the 100ms first-render bound
// (canon 12) and the 32-character chrome string ceiling (CLAUDE.md Face Law).
//
// Invocations: `haxe --run ui.tests.Audit <dom.html>` for the full audit of a
// ?selftest load; `haxe --run ui.tests.Audit fr <dom.html>` for the
// first-render bound alone; `haxe --run ui.tests.Audit css <file>` for the
// four-state walk alone (the gate turns it on a fixture missing one state to
// prove the walk can fail). Every path below is read from the repo root, which
// is the directory the gates run from.
//
// The bound and the audit read two different loads on purpose: the in-page
// self-test runs on the main thread before the first frame, so a ?selftest dump
// measures the self-test rather than the product — 98ms against 15ms on the
// same tree. The bound is measured on the page a person loads.
class Audit {
  static final BOUND_MS = 100;
  // One frame at 60Hz. A pan step that costs more than this drops the frame it
  // was asking for, which is the whole cost the coalescing exists to avoid.
  static final FRAME_MS = 16;
  static final MAX_CHARS = 32;

  // The states a control class owes beside its rest rule. The classes
  // themselves are read from the page, never listed here — see states().
  static final STATES = [":hover", ":active", ":focus-visible"];

  // The grammar's vocabulary. None of it may reach a person's eyes.
  static final GRAMMAR = ["cell", "edge", "node", "slot", "stack"];

  // Prose tells. A tool labels and reports; it does not address, instruct, or
  // excuse itself to the person using it.
  static final PROSE = [
    "\\byou\\b", "\\byour\\b", "press the", "click", "\\berror\\b",
    "not built", "\\byet\\b", "coming soon", "will be", "so you can",
  ];

  // The six regions of the one workspace, as DOM anchors.
  static final REGIONS = [
    { name: "toolbar", anchor: 'class="top [a-z]+"' },
    // a panel is the same region at either of its two heights, so the anchor
    // ends at the side letter and lets the half-height class follow it
    { name: "structure", anchor: 'class="pane l[" ]' },
    { name: "artboard", anchor: 'class="cvwrap"' },
    { name: "rail", anchor: 'class="rail"' },
    { name: "inspector", anchor: 'class="pane l[" ]' },
    { name: "status", anchor: 'class="bar"' },
  ];

  // The in-page self-test's verdict fields: laws a static dump cannot witness.
  static final VERDICTS = [
    { id: "swap", law: "a mode switch swaps only the slot" },
    { id: "creation", law: "an indexed creation opens through both kernel gates, "
                           + "edits, and undoes to the mounted bytes" },
    { id: "press", law: "presses run the app, never the document" },
    { id: "pop", law: "the publish popover carries its four rows: View, the Target "
                      + "stack picker, Remix and App" },
    { id: "act", law: "the copy act lands in the status strip" },
    { id: "rows", law: "the selected row stays marked across a rebuild of the rows" },
    { id: "dense", law: "right-click collapses the rail to its icons, at token heights" },
    { id: "keep", law: "each page keeps its own panel state, with no animation" },
    { id: "low", law: "a panel and its separator halve together, per page" },
    { id: "frame", law: "the app is drawn inside a device frame, the largest region" },
    { id: "dev", law: "choosing a preset swaps the frame's box and its name, and holds" },
    { id: "part", law: "the insert list is the grammar's parts, and closes with the verb" },
    { id: "prop", law: "the inspector is the selection's values, the creation when there "
                       + "is none, and the same rows on every page" },
    { id: "told", law: "an inspector field commits one step, reads its new value back, "
                       + "and refuses a value off its scale" },
    { id: "keys", law: "a run of typing reaches the corpus as one key event per "
                       + "keystroke and the ledger as one step on commit, and a refused "
                       + "value is recorded with no step at all" },
    { id: "hush", law: "a refused value paints the status strip in the refusal token, "
                       + "records one reject, moves the ledger not at all, and the "
                       + "sentence goes when the next step lands" },
    { id: "cat", law: "the palette names the grammar's parts, on the logic page only" },
    { id: "wire", law: "the logic is one drawn region, the largest on its page, "
                       + "carrying no word of chrome" },
    { id: "peek", law: "the logic page previews the running app in the device's own "
                       + "proportion, smaller than the graph, and its toggle takes it away" },
    { id: "chord", law: "the bound chords walk the three pages under their numbers and "
                        + "move the ledger back and forward over a real edit" },
    { id: "gol", law: "the golem field opens named and focused with no placeholder, and "
                      + "its open and close leave every chrome region's bytes alone" },
    { id: "wait", law: "a proposal in flight stands in the status strip as a value that "
                       + "reads golem and its seconds, and takes no chrome box with it" },
    { id: "bid", law: "a candidate stands beside Accept and Reject; accepting appends one "
                      + "version of one op the walk goes back over and forward again, and "
                      + "the corpus holds the person's verdict then the golem's step; "
                      + "rejecting appends no version and the record of the refusal" },
    { id: "run", law: "the logic page's Reset returns the running app to the document's "
                      + "own initial value, leaves a version, moves no document byte, and "
                      + "stands on no other page's toolbar" },
    { id: "code", law: "the code pane renders the selection as source: a node's emitted "
                      + "fragment, never the whole file" },
    { id: "nav", law: "a navigation moves the artboard alone — every chrome box is "
                      + "byte-identical across it — and undo returns the prior screen" },
    { id: "marg", law: "the page edge is the margin token, computed on the stage, and "
                       + "no chrome row out-pads it" },
    { id: "hold", law: "a panel toggle moves only the panel, its separator and the slot "
                       + "it releases, and the round trip returns every region's bytes" },
    { id: "wide", law: "the inspector's box does not follow its content — the widest row "
                       + "and a pushed value both leave it byte-identical" },
    { id: "band", law: "the ruler control shows and hides two bands of numbers read off "
                       + "the camera, and the round trip returns every region's bytes" },
  ];

  // The device sizes the frame is allowed to stand at, read from the same token
  // file the shell reads, so a frame drawn at a literal fails here.
  static final TOKENS = "ds/tokens.json";

  // The emitted stylesheet, linked rather than inlined: a token the shell reads
  // in Haxe is proven to have reached the face here.
  static final SHEET = "ds/valoric.css";

  // The grammar's own node kinds, read from the IR. The insert list owes one
  // name per constructor at least, so a kind added to the algebra and left out
  // of the list fails here rather than on someone's screen.
  static final IR = "kernel/ir/Ir.hx";

  // Regions that appear and disappear as values. A transition or an animation
  // here would make a panel toggle a motion instead of a state change.
  static final STILL = ["top", "pane", "body", "rows"];

  // Chrome blocks that stand in more than one home (D40): the publish verb's
  // two homes, and the title row every panel carries. Entry is by decision.
  static final BLOCKS = ["pub", "ptitle"];

  // HTML's own void elements: an opening tag that never closes, so the
  // skeleton walk must not wait for one.
  static final VOID = ["input", "br", "img", "hr", "meta", "link"];

  static var ok = true;

  static function fail(msg: String) {
    Sys.println("FAIL: " + msg);
    ok = false;
  }

  static function main() {
    final args = Sys.args();
    if (args.length < 1) {
      Sys.println("Audit: name the dumped DOM to read");
      Sys.exit(2);
    }
    if (args[0] == "css") {
      if (args.length < 2) {
        Sys.println("Audit: name the stylesheet to walk");
        Sys.exit(2);
      }
      Sys.exit(cssOnly(args[1]));
    }
    if (args[0] == "pan") {
      if (args.length < 2) {
        Sys.println("Audit: name the dumped DOM to read");
        Sys.exit(2);
      }
      Sys.exit(panOnly(args[1]));
    }
    if (args[0] == "fr") {
      if (args.length < 2) {
        Sys.println("Audit: name the dumped DOM to read");
        Sys.exit(2);
      }
      Sys.exit(frOnly(args[1]));
    }
    Sys.exit(audit(args[0]));
  }

  // ── the records the audit reads ────────────────────────────────────────

  static function tokens(): Dynamic
    return haxe.Json.parse(sys.io.File.getContent(TOKENS));

  static function sheet(): String
    return sys.io.File.getContent(SHEET);

  /** The device presets, read from the same token file the shell reads. */
  static function frames(): Dynamic
    return tokens().workbench.frame;

  /** Those presets ordered small to large, the order the dropdown owes. */
  static function ladder(): Array<String> {
    final tok = frames();
    final keys = Reflect.fields(tok);
    haxe.ds.ArraySort.sort(keys, (a, b) -> num(Reflect.field(tok, a).w) - num(Reflect.field(tok, b).w));
    return keys;
  }

  /** The NodeKind constructors the IR declares, each with its arguments. */
  static function kinds(): Array<Array<String>> {
    final src = sys.io.File.getContent(IR);
    final body = find("enum NodeKind \\{(.*?)\\n\\}", "s", src, 1);
    return body == null ? [] : scan("^\\s*(\\w+)\\((.*)\\);", "m", body[1], 2);
  }

  /**
    How many parts those constructors can be spoken as.

    A kind that carries a direction is named by the direction it runs in, so it
    stands as one part per Dir; every other kind is one part. Both counts come
    from the IR, so the list owes the grammar and not a literal.
  **/
  static function sayable(): Int {
    final dir = find("enum Dir \\{(.*?)\\}", "s", sys.io.File.getContent(IR), 1);
    final dirs = dir == null ? 0 : scan("\\w+;", "", dir[1], 0).length;
    var n = 0;
    for (k in kinds()) n += k[2].indexOf("dir: Dir") >= 0 ? dirs : 1;
    return n;
  }

  // ── reading the dump ──────────────────────────────────────────────────

  static function field(dom: String, ident: String): Null<String> {
    // (?<!-) keeps data-id="x" from shadowing id="x"
    final m = find('(?<!-)id="' + ident + '"[^>]*>([^<]*)<', "", dom, 1);
    return m == null ? null : StringTools.trim(m[1]);
  }

  /**
    Labels of every button in a region, and those standing without an icon.

    A control is its icon and its word, so the label is read from the .word
    span — the button's first text run is the icon's markup, not its name.
  **/
  static function marks(html: String): { labels: Array<String>, iconless: Array<String> } {
    final labels = [], iconless = [];
    for (b in scan('<button class="ctl([^"]*)"[^>]*>(.*?)</button>', "s", html, 2)) {
      // A pick is a value, not a command: the device preset and the rendering
      // toggle carry the value in force on their label and nothing in their
      // icon slot, the way the zoom value stands outside this walk entirely.
      // A command without an icon is still named.
      if (new EReg("\\bdev\\b|\\bren\\b", "i").match(b[1])) continue;
      final w = find('<span class="word">([^<]*)</span>', "", b[2], 1);
      final label = StringTools.trim(w != null ? w[1] : new EReg("<[^>]+>", "g").replace(b[2], ""));
      labels.push(label);
      if (!has('<span class="ico">\\s*<svg', "", b[2])) iconless.push(label == "" ? "unnamed" : label);
    }
    return { labels: labels, iconless: iconless };
  }

  // The text nodes the Face Law walks. The code pane is a content region, not
  // chrome: it shows the emitted source of the selection, and source is not a
  // chrome string — the ceiling and the prose and grammar walks govern what
  // the interface says, never what a document compiles to. The region is
  // stripped here, named rather than silent: a second region carrying source
  // must wear the same class and is stripped the same way, and the pane's
  // behaviour is witnessed by the `code` verdict instead.
  static function texts(dom: String): Array<String> {
    final body = new EReg("<(script|style)[^>]*>.*?</\\1>", "gsi").replace(dom, " ");
    final bare = new EReg("<pre[^>]*>.*?</pre>", "si").replace(body, " ");
    final out = [];
    for (m in scan(">([^<>]+)<", "", bare, 1)) {
      final t = StringTools.trim(m[1]);
      if (t != "") out.push(t);
    }
    return out;
  }

  // The code pane's source, gone: a pre is a content region, and no chrome
  // lookup — field, count, scan — may read the source a document compiles to.
  static function stripPre(dom: String): String
    return new EReg("<pre[^>]*>.*?</pre>", "si").replace(dom, " ");

  static function styles(dom: String): String {
    final out = [];
    for (m in scan("<style[^>]*>(.*?)</style>", "si", dom, 1)) out.push(m[1]);
    return out.join(" ");
  }

  /**
    Every control is legible in four states, and the roster is derived.

    A written list of control classes drifts from the chrome: a class added to
    the shell escapes the law until someone remembers the list. Both halves are
    read from the page instead — a class that declares any interaction state
    owes all of them, and every element marked `ctl` owes at least one class
    that has them, so a control styled in nothing fails here by name.
  **/
  static function states(dom: String) {
    final css = styles(dom);
    final roster = sorted(uniq(col(scan("\\.([a-z][\\w-]*)(?::hover|:active|:focus-visible)", "", css, 1), 1)));
    final whole = [];
    for (cls in roster) {
      if (!has("\\." + cls + "[\\s,{]", "", css)) {
        fail("control class ." + cls + " has no rest state");
        continue;
      }
      final gaps = [];
      for (state in STATES) {
        final m = find("\\." + cls + state + "\\s*\\{([^}]*)\\}", "", css, 1);
        if (m == null || StringTools.trim(m[1]) == "") gaps.push(state);
      }
      for (state in gaps) fail("control class ." + cls + " is missing " + state);
      if (gaps.length == 0) whole.push(cls);
    }
    final dotted = [];
    for (c in roster) dotted.push("." + c);
    Sys.println("      control classes: " + or0(dotted.join(", ")) + ", states: rest" + STATES.join(""));
    if (whole.length == 0) fail("no control class is legible in four states");
    for (attr in sorted(uniq(col(scan('class="([^"]*\\bctl\\b[^"]*)"', "", dom, 1), 1)))) {
      var styled = false;
      for (c in words(attr)) if (whole.indexOf(c) >= 0) styled = true;
      if (!styled) fail("control ." + words(attr).join(".") + " is legible in no state");
    }
  }

  static function cssOnly(path: String): Int {
    ok = true;
    states(sys.io.File.getContent(path));
    return ok ? 0 : 1;
  }

  // D45 — the pan's cost is a measured number, not an assumption. The page
  // scripted 200 steps and printed its p99; the bound is held here. One
  // derivation, read by the whole audit and by the bound's own leg.
  static function pan99(dom: String): Void {
    final p99 = scan('data-p99="([^"]*)"', "", dom, 1);
    if (p99.length != 1 || p99[0][1] == "") { fail("the pan left no p99"); return; }
    final ms = Std.parseFloat(p99[0][1]);
    if (Math.isNaN(ms)) { fail("the pan reported a p99 that is not a number: " + p99[0][1]); return; }
    Sys.println("      pan p99 over 200 steps: " + ms + " ms ("
      + (ms < FRAME_MS ? "within" : "OVER") + " the " + FRAME_MS + " ms frame)");
    if (ms >= FRAME_MS) ok = false;
  }

  // The pan bound alone, so the leg that proves it can fail fails for it.
  static function panOnly(path: String): Int {
    ok = true;
    pan99(stripPre(sys.io.File.getContent(path)));
    return ok ? 0 : 1;
  }

  // The first-render law, read from a load carrying no self-test.
  static function frOnly(path: String): Int {
    ok = true;
    final dom = stripPre(sys.io.File.getContent(path));
    final fr = field(dom, "fr");
    if (fr == null || fr == "" || fr == "—") {
      fail("the page never reported a first render");
    } else {
      final ms = Std.parseFloat(fr);
      if (Math.isNaN(ms)) {
        fail("the page reported a first render that is not a number: " + fr);
      } else {
        Sys.println("      first render: " + fr + " ms (" + (ms < BOUND_MS ? "within" : "OVER")
          + " the " + BOUND_MS + " ms bound)");
        if (ms >= BOUND_MS) ok = false;
      }
    }
    return ok ? 0 : 1;
  }

  // ── the audit ─────────────────────────────────────────────────────────

  static function audit(path: String): Int {
    ok = true;
    // The code pane is a content region: its pre carries the emitted source of
    // the selection, and source is never a chrome string. Stripped here, once,
    // so every lookup — field, count, scan — reads the chrome the audit
    // governs; a second content region wearing pre is stripped the same way.
    final dom = stripPre(sys.io.File.getContent(path));

    final errs = field(dom, "errs");
    Sys.println("      problems reported: " + or0(errs));
    if (errs != "0") ok = false;

    // ONE WORKSPACE — all six regions, present exactly once, no second one
    var seen = 0;
    for (r in REGIONS) {
      final n = count(r.anchor, "", dom);
      if (n != 1) fail("the " + r.name + " region appears " + n + " times, not once");
      else seen++;
    }
    Sys.println("      regions: " + seen + " of " + REGIONS.length);
    if (count('id="wb"', "", dom) != 1) fail("there is more than one workspace");

    // WHAT IS THIS — the thing on screen carries its own name
    final name = find('class="appname"[^>]*>([^<]+)<', "", dom, 1);
    Sys.println("      app name: " + (name != null ? name[1] : "none"));
    if (name == null) fail("the app has no visible name");

    // WHAT CAN I DO — modes are labelled words, and commands are offered
    final seg = find('<nav class="seg"[^>]*>(.*?)</nav>', "s", dom, 1);
    final modes = col(scan('<span class="word">([^<]+)</span>', "", seg != null ? seg[1] : "", 1), 1);
    Sys.println("      modes: " + or0(modes.join(", ")));
    if (!eq(modes, ["Design", "Logic", "Motion", "Document", "AI"]))
      fail("the mode switcher is not the five labelled modes");
    // the bottom rail carries exactly the four controls, in order, each one an
    // icon and its word — the icon alone is what the collapsed rail keeps
    final rail = find('<footer class="rail">(.*?)</footer>', "s", dom, 1);
    if (rail == null) {
      fail("the bottom rail is not in the page");
    } else {
      final m = marks(rail[1]);
      Sys.println("      rail: " + or0(m.labels.join(", ")));
      if (!eq(m.labels, ["Design", "Logic", "Motion", "Document", "AI", "Publish"]))
        fail("the bottom rail is not the six labelled controls");
      if (m.iconless.length > 0)
        fail("rail controls carry no icon: " + m.iconless.join(", "));
    }

    // the toolbar is the page's own: a toggle per side panel, each a labelled
    // icon like the rail's controls, plus the Publish verb
    final top = find('<header class="top ([a-z]+)">(.*?)</header>', "s", dom, 2);
    if (top == null) {
      fail("the toolbar is not in the page");
    } else {
      final m = marks(top[2]);
      final pins = col(scan('<button class="ctl cmd pin"[^>]*>.*?<span class="word">([^<]*)</span>',
        "s", top[2], 1), 1);
      Sys.println("      toolbar (" + top[1] + "): " + or0(m.labels.join(", ")));
      if (!eq(pins, ["Inspector", "Layers"]))
        fail("the Design toolbar is not inspector-left / structure-right");
      if (m.iconless.length > 0)
        fail("toolbar controls carry no icon: " + m.iconless.join(", "));
      if (m.labels.indexOf("Publish") < 0) fail("the Publish verb is not on the toolbar");
      if (m.labels[m.labels.length - 1] != "Publish")
        fail("the Publish verb is not at the toolbar's trailing edge: "
          + (m.labels.length > 0 ? m.labels[m.labels.length - 1] : "none"));
      // Counted on the pin controls themselves. A bare count over the toolbar
      // reads every other toggle on it as a panel toggle, so the number went
      // wrong the moment a second kind of toggle stood there.
      if (count('class="ctl cmd pin"[^>]*aria-pressed=', "", top[2]) != pins.length)
        fail("a panel toggle does not report whether its panel is shown");
    }

    // the publish verb has two homes and no more — the page's toolbar and the
    // rail — both the same control class, so a third rendering of the command
    // fails here. Its popover is chrome beside a control, never a modal.
    final homes = count('<button class="ctl cmd pub"', "", dom);
    if (homes != 2) fail("the publish verb does not stand in its two homes: " + homes);
    if (has("<dialog|aria-modal", "", dom)) fail("a popover stands as a modal");

    // the preset is the toolbar's rendering of the device: one drawn pick over
    // the devices the tokens carry, its label the value in force. A pick holds
    // no list in the markup — the scale is a walk of presses, which only the
    // running page can witness, so the dev verdict holds it there — and what
    // a dump can read is that the pick stands and names a device the tokens
    // carry, exactly one.
    var chosen: Null<String> = null;
    final dd = find('<button class="ctl cmd dev"[^>]*>.*?<span class="word">([^<]*)</span>',
      "s", dom, 1);
    if (dd == null) {
      fail("the toolbar carries no device preset");
    } else {
      final lbl = StringTools.trim(dd[1]);
      Sys.println("      preset: " + lbl);
      if (lbl == "" || ladder().indexOf(lbl.toLowerCase()) < 0)
        fail("the preset names a device the tokens do not carry: " + lbl);
      else chosen = lbl.toLowerCase();
    }

    // the Insert verb offers what the artboard can hold: a labelled control on
    // the toolbar and, under it, one named row per part. The list is the
    // grammar's — every kind the IR declares is named, and every kind the
    // document already shows is offered — so a hand-written list drifts and
    // fails here rather than standing wrong on someone's screen.
    final add = find('<button class="ctl cmd add"[^>]*>.*?<span class="word">([^<]*)</span>',
      "s", dom, 1);
    if (add == null || add[1] != "Insert") fail("the toolbar carries no insert verb");
    final ins = find('<div class="pop ins"[^>]*>(.*?)</header>', "s", dom, 1);
    if (ins == null) {
      fail("the insert verb offers no parts");
    } else {
      final offered = col(scan('<button class="prow cat"><span class="pk">([^<]*)</span></button>',
        "", ins[1], 1), 1);
      Sys.println("      insert: " + or0(offered.join(", ")));
      final bad = [];
      for (p in offered)
        if (p == "" || p.length > MAX_CHARS || words(p).length != 1 || !caps(p)) bad.push(p);
      if (bad.length > 0) fail("an offered part is not a noun: " + bad.join(", "));
      if (offered.length != uniq(offered).length) fail("the insert list names a part twice");
      if (offered.length != sayable())
        fail("the insert list names " + offered.length + " parts against the " + sayable()
          + " the grammar can be spoken as");
      final missing = [];
      for (k in sorted(uniq(col(scan('<span class="k">([^<]+)</span>', "", dom, 1), 1))))
        if (offered.indexOf(k) < 0) missing.push(k);
      if (missing.length > 0)
        fail("a part the document holds is not offered: " + missing.join(", "));
    }

    // each panel carries its own height toggle at the top-right of its title
    // row: one labelled icon, reporting which of the two heights it stands at
    final titles = col(scan('<div class="ptitle">(.*?)</div>', "s", dom, 1), 1);
    if (titles.length != 2) fail("the two panels do not each carry a title row");
    for (t in titles) {
      final m = marks(t);
      if (!eq(m.labels, ["Half"]))
        fail("a panel title row is not its one height toggle: " + or0(m.labels.join(", ")));
      if (m.iconless.length > 0)
        fail("a panel height toggle carries no icon: " + m.iconless.join(", "));
      if (!has('class="ctl cmd half"[^>]*aria-pressed=', "", t))
        fail("a panel height toggle does not report its height");
    }

    // the structure panel is the document's node list: a row per node, each
    // row a named kind carrying its value, one row marked, and the strip
    // counting the rows that stand and naming the one that is marked
    final rows = scan('<button class="ctl node"([^>]*)>(.*?)</button>', "s", dom, 2);
    if (rows.length == 0) {
      fail("the structure panel stands without its rows");
    } else {
      Sys.println("      layers: " + rows.length + " rows");
      final bare = [];
      for (i in 0...rows.length)
        if (!has('<span class="k">[^<]+</span>', "", rows[i][2])
          || !has('<span class="v">', "", rows[i][2])) bare.push(Std.string(i));
      if (bare.length > 0)
        fail("a layer row is not a named kind with its value: row " + bare.join(", "));
      final cnt = find('<b id="cnt">([^<]*)</b>', "", dom, 1);
      if (cnt == null || cnt[1] != Std.string(rows.length))
        fail("the strip counts " + (cnt != null ? cnt[1] : "nothing") + " layers against "
          + rows.length + " rows");
      final marked = [];
      for (r in rows) if (r[1].indexOf('aria-current="true"') >= 0) marked.push(r[2]);
      final strip = find('<span id="sel">([^<]*)</span>', "", dom, 1);
      if (marked.length != 1) {
        fail("the selection is not one marked row: " + marked.length + " marked");
      } else {
        final k = find('<span class="k">([^<]*)</span>', "", marked[0], 1);
        if (strip == null || k == null || k[1] != strip[1])
          fail("the marked row and the status strip name different nodes");
      }
    }

    // the centre is a device frame, not a bare stage: the label stands above
    // the frame as chrome, the frame's box is the size its token names, and
    // inside the boundary there is the running app and nothing else
    final stage = find('<div class="stage">\\s*<div class="frame-label">([^<]*)</div>\\s*'
      + '<div class="device-frame"([^>]*)>\\s*<div class="cvwrap">\\s*<canvas', "", dom, 2);
    if (stage == null) {
      fail("the app is not drawn inside a device frame under its own label");
    } else {
      final label = StringTools.trim(stage[1]);
      final attr = stage[2];
      final size = find("width:\\s*(\\d+)px;\\s*height:\\s*(\\d+)px", "", attr, 2);
      Sys.println("      frame: " + label + " " + (size != null ? size[0] : "unsized"));
      if (label == "" || label.length > MAX_CHARS)
        fail("the frame label is not a noun within " + MAX_CHARS + " characters");
      final want = Reflect.field(frames(), label.toLowerCase());
      if (want == null) {
        fail("the frame label names no device the tokens carry: " + label);
      } else {
        final bez = tokens().workbench.bezel;
        final bd = num(bez.band);
        if (size == null || num(size[1]) != num(want.w) + bd * 2
          || num(size[2]) != num(want.h) + bd * 2)
          fail("the " + label + " frame is not the size its token names");
      }
      if (chosen != null && chosen != label.toLowerCase())
        fail("the preset and the frame name different devices: " + chosen + ", " + label);
      // the device frame carries a bezel: border, radius and background
      // from tokens, so a screenshot reads the device without narration
      final bez = tokens().workbench.bezel;
      final bd = num(bez.band);
      final dev = Reflect.field(bez, label.toLowerCase());
      if (dev != null) {
        // chrome emits rgb() in inline styles, so match by value, not format
        if (attr.indexOf("border: " + bd + "px solid") < 0)
          fail("the " + label + " frame bezel is not " + bd + "px");
        if (attr.indexOf("border-radius: " + num(dev.radius) + "px") < 0)
          fail("the " + label + " frame radius is not " + num(dev.radius) + "px");
        if (attr.indexOf("box-sizing: border-box") < 0)
          fail("the " + label + " frame does not use border-box");
      }
    }

    final names = col(scan('<span class="pt">([^<]*)</span>', "", dom, 1), 1);
    Sys.println("      panels: " + or0(names.join(", ")));
    var named = names.length == 2;
    for (n in names) if (n == "") named = false;
    if (!named) fail("a panel stands without its name");

    // the inspector states the selection: a name and a value per row, its own
    // word in its title row — the same word the toolbar's toggle carries, so
    // one panel is never two names — and no control among the values
    final left = find('<aside class="pane l[" ][^>]*>(.*?)</aside>', "s", dom, 1);
    if (left == null) {
      fail("the page carries no inspector");
    } else {
      final pane = left[1];
      final word = find('<span class="pt">([^<]*)</span>', "", pane, 1);
      final pins = col(scan('<button class="ctl cmd pin"[^>]*aria-label="([^"]*)"', "", dom, 1), 1);
      // the value of a row is a drawn pick's word, a field's value, or a
      // span, so a row is read by kind rather than by one brittle pattern
      final props = scan('<div class="prop"><span class="pk">([^<]*)</span>(.*?</div>)', "", pane, 2);
      final keys = [], vals = [];
      for (p in props) {
        final sel = find("<option[^>]*selected[^>]*>([^<]*)</option>", "", p[2], 1);
        final inp = find('value="([^"]*)"', "", p[2], 1);
        final span = find('<span[^>]*class="pv"[^>]*>([^<]*)</span>', "", p[2], 1);
        final btn = find('<button[^>]*class="[^"]*\\bpv\\b[^"]*"[^>]*>.*?<span class="word">([^<]*)</span>',
          "", p[2], 1);
        keys.push(p[1]);
        vals.push(sel != null ? sel[1] : inp != null ? inp[1] : span != null ? span[1]
          : btn != null ? btn[1] : "");
      }
      final shown = [];
      for (i in 0...keys.length) shown.push(keys[i] + " " + vals[i]);
      Sys.println("      inspector (" + (word != null ? word[1] : "unnamed") + "): "
        + or0(shown.join(", ")));
      if (word == null || pins.length == 0 || word[1] != pins[0])
        fail("the inspector and its toggle name the panel differently: "
          + (word != null ? word[1] : "none") + ", " + (pins.length > 0 ? pins[0] : "none"));
      if (keys.length == 0) fail("the inspector states nothing about the selection");
      if (count('<div class="prop">', "", pane) != keys.length)
        fail("an inspector row stands without its name or its value");
      for (i in 0...keys.length) {
        final k = keys[i];
        if (k == "" || k.length > MAX_CHARS)
          fail("an inspector row is not a name and a value: " + k + ", " + vals[i]);
        if (k.indexOf(" ") >= 0 || !upper(k))
          fail("an inspector row is not named by a noun: " + k);
      }
    }

    // the halved panel and the separator beside it are one state: one rule
    // names both and sets the height, so they can never disagree on screen
    final half = find("([^{}]*\\.pane\\.half[^{}]*)\\{([^}]*)\\}", "", styles(dom), 2);
    if (half == null) fail("no rule takes a panel to half height");
    else if (half[1].indexOf(".grip.half") < 0 || half[2].indexOf("height") < 0)
      fail("the half-height rule does not take the separator with the panel");

    // Zero-state composure: every panel carries its title row and its column
    // area regardless of how many rows stand inside it, so an empty panel reads
    // as structure (an instrument surface with a label and a work area) rather
    // than collapsing or offering a sentence about the emptiness.
    for (p in [{ side: "l", name: "inspector" }, { side: "r", name: "structure" }]) {
      final pane = find('<aside class="pane ' + p.side + '["\'][^>]*>(.*?)</aside>', "s", dom, 1);
      if (pane == null) {
        fail("the " + p.name + " panel is not on the page");
      } else {
        final inner = pane[1];
        if (!has('<div class="ptitle">', "", inner)) fail("the " + p.name + " panel carries no title row");
        if (!has('<span class="pt">', "", inner)) fail("the " + p.name + " panel's title row carries no name");
        if (!has('<div class="rows">', "", inner)) fail("the " + p.name + " panel carries no column area");
        // no sentence about emptiness — the face is structure, not prose.
        // The code pane's source is stripped the way texts() strips it: it is
        // content, and content is not a sentence the panel is saying.
        final inner = new EReg("<pre[^>]*>.*?</pre>", "si").replace(pane[1], " ");
        final said = col(scan(">([^<>]+)<", "", inner, 1), 1).join(" ").toLowerCase();
        for (phrase in ["no layers", "no selection", "nothing here", "empty"])
          if (said.indexOf(phrase) >= 0)
            fail("the " + p.name + " panel reads as a sentence: \"" + phrase + "\"");
      }
    }

    // the palette's rows are rows of the same tool: one rule sets the box for
    // the layers, the inspector and the palette, so the panel that names the
    // parts cannot drift to metrics of its own
    final row = find("([^{}]*\\.cat[^{}]*)\\{([^}]*)\\}", "", styles(dom), 2);
    if (row == null) fail("no rule sets the palette rows");
    else if (row[1].indexOf(".node") < 0 || row[2].indexOf("--wb-row") < 0)
      fail("the palette rows do not stand at the row height the panels share");

    // the logic region carries geometry and nothing else: the lattice it
    // stands on is drawn by the projection, so chrome that paints a surface of
    // its own is a second derivation of the same picture
    final graph = find("[^{}]*\\.graph[\\s,{][^{}]*\\{([^}]*)\\}", "", styles(dom), 1);
    if (graph == null) {
      fail("no rule sets the logic region");
    } else {
      for (prop in ["background", "border", "box-shadow"])
        if (graph[1].indexOf(prop) >= 0) fail("the logic region paints itself in chrome: " + prop);
    }
    if (!has("\\.gv[\\s,{]", "", styles(dom))) fail("the logic region holds no drawn surface");

    // the preview is the device frame at another size, so its rule carries the
    // gap above it and nothing else: a paint of its own would be a second
    // device frame, and a height of its own would leave the token behind
    final peek = find("[^{}]*\\.stage\\.peek[\\s,{][^{}]*\\{([^}]*)\\}", "", styles(dom), 1);
    if (peek == null) {
      fail("no rule places the device preview");
    } else {
      for (prop in ["background", "border", "box-shadow", "height"])
        if (peek[1].indexOf(prop) >= 0)
          fail("the device preview stands apart from the device frame: " + prop);
    }
    final wantPeek = num(tokens().workbench.preview);
    final gotPeek = find("--wb-preview:\\s*(\\d+)px", "", sheet(), 1);
    if (gotPeek == null || num(gotPeek[1]) != wantPeek)
      fail("the preview height is not the " + wantPeek + "px the tokens name");

    // bezel tokens are emitted to the stylesheet so the frame reads as device
    final bez = tokens().workbench.bezel;
    final css = sheet();
    if (css.indexOf("--wb-bezel-band: " + num(bez.band) + "px") < 0)
      fail("the bezel band is not " + num(bez.band) + "px in the emitted stylesheet");
    for (dev in Reflect.fields(bez)) {
      if (dev == "band") continue;
      final spec = Reflect.field(bez, dev);
      if (css.indexOf("--wb-bezel-" + dev + "-radius: " + num(spec.radius) + "px") < 0)
        fail("the " + dev + " bezel radius is not in the emitted stylesheet");
      if (css.indexOf("--wb-bezel-" + dev + "-color: " + spec.color) < 0)
        fail("the " + dev + " bezel color is not in the emitted stylesheet");
    }

    // the gutter token is emitted to the stylesheet and the frame has measured
    // clearance everywhere
    final gutter = num(tokens().workbench.gutter);
    if (css.indexOf("--wb-gutter: " + gutter + "px") < 0)
      fail("the gutter is not " + gutter + "px in the emitted stylesheet");

    // the margin scale is emitted at the values the token file names, and the
    // centre rule binds the page margin as the stage padding (D40)
    final mgn = tokens().workbench.margin;
    for (k in Reflect.fields(mgn))
      if (css.indexOf("--wb-margin-" + k + ": " + num(Reflect.field(mgn, k)) + "px") < 0)
        fail("the " + k + " margin is not " + num(Reflect.field(mgn, k))
          + "px in the emitted stylesheet");

    // the centre stage area carries the desk surface, one step from the panels
    final center = find("\\.center[\\s,{][^{}]*\\{([^}]*)\\}", "", styles(dom), 1);
    if (center == null) {
      fail("no rule sets the centre stage area");
    } else {
      if (center[1].indexOf("--wb-margin-page") < 0)
        fail("the centre stage is not padded by the page margin token");
      if (center[1].indexOf("--semantic-surface-desk") < 0)
        fail("the centre stage does not sit on the desk surface");
    }

    // the desk is a step of the neutral ramp away from the panels beside it:
    // two roles, two token names, one achromatic ramp. A stage painted in the
    // panel's own surface leaves the frame standing on nothing, and a tinted
    // neutral reads as a template rather than as chrome.
    final pane = find("\\.pane[\\s,{][^{}]*\\{([^}]*)\\}", "", styles(dom), 1);
    if (pane == null) fail("no rule sets the panel surface");
    else if (pane[1].indexOf("--semantic-surface-raised") < 0)
      fail("the panels do not sit on the raised surface");
    final sem = tokens().semantic;
    final desk: String = Reflect.field(sem, "surface-desk");
    final raised: String = Reflect.field(sem, "surface-raised");
    if (desk == raised) fail("the stage and the panels stand on one surface: " + desk);
    final dk = desk.lastIndexOf("-"), rk = raised.lastIndexOf("-");
    final dRamp = dk < 0 ? desk : desk.substr(0, dk);
    final rRamp = rk < 0 ? raised : raised.substr(0, rk);
    if (dRamp != "paper" || rRamp != "paper")
      fail("the stage and the panels are not from the paper ramp: " + desk + ", " + raised);
    final dv = dk < 0 ? null : tone(desk.substr(dk + 1));
    final rv = rk < 0 ? null : tone(raised.substr(rk + 1));
    if (dv == null || rv == null) {
      fail("the stage and the panels carry unrecognised tone values: " + desk + ", " + raised);
    } else {
      if (dv <= rv)
        fail("the stage surface is not darker than the panels: desk=paper-" + dv
          + ", raised=paper-" + rv);
      if (dv - rv < 20)
        fail("the stage and panel surfaces are less than 2 keys apart: desk=paper-" + dv
          + ", raised=paper-" + rv);
    }
    Sys.println("      surfaces: stage " + desk + ", panel " + raised);

    // both rail heights and every page's toolbar height come from tokens,
    // never a literal — the measured heights are the verdicts below
    final sheetCss = styles(dom);
    final binds = [
      { sel: "\\.rail\\s*\\{", vr: "--wb-rail" },
      { sel: "\\.rail\\.icons\\s*\\{", vr: "--wb-rail-icon-only" },
    ];
    for (p in ["design", "logic", "motion"])
      binds.push({ sel: "\\.top\\." + p + "\\s*\\{", vr: "--wb-page-" + p + "-toolbar" });
    for (b in binds) {
      final m = find(b.sel + "([^}]*)\\}", "", sheetCss, 1);
      if (m == null || m[1].indexOf("var(" + b.vr + ")") < 0)
        fail("a chrome height is not bound to " + b.vr);
    }

    // panels appear and disappear as values: nothing animates them
    for (cls in STILL)
      for (rule in col(scan("\\." + cls + "[\\s.,:{][^{}]*\\{([^}]*)\\}", "", sheetCss, 1), 1))
        if (rule.indexOf("transition") >= 0 || rule.indexOf("animation") >= 0)
          fail("the ." + cls + " region animates between states");

    // the parts are listed, named by what they are, and selectable
    final parts = col(scan('data-id="([^"]+)"', "", dom, 1), 1);
    final ks = col(scan('<span class="k">([^<]+)</span>', "", dom, 1), 1);
    Sys.println("      parts: " + parts.length + " (" + ks.join(", ") + ")");
    if (parts.length < 3) fail("the app's parts are not all listed");
    if (ks.length != parts.length) fail("a listed part is not named by what it is");

    // WHAT JUST HAPPENED — properties and status carry values, not sentences
    final shownProps = count('<(?:span|input|select)[^>]*class="pv"[^>]*>|<button[^>]*class="[^"]*\\bpv\\b[^"]*"[^>]*>', "", dom);
    Sys.println("      properties: " + shownProps);
    if (shownProps < 2) fail("the properties panel shows nothing about the selection");
    final cnt = field(dom, "cnt");
    if (cnt == null || cnt == "" || cnt == "0")
      fail("the status strip does not report the part count");

    // the laws only the running page can witness, verdicts from the self-test
    for (v in VERDICTS) {
      final got = field(dom, v.id);
      Sys.println("      selftest " + v.id + ": " + (got == null || got == "" ? "—" : got));
      if (got != "ok") fail("the self-test did not prove: " + v.law);
    }

    // D68 — navigation moves no chrome. The page dumped every region's box
    // before and after the walk onto the nav verdict's element; the bytes
    // are compared here rather than believed there.
    final navWas = scan('data-was="([^"]*)"', "", dom, 1);
    final navNow = scan('data-now="([^"]*)"', "", dom, 1);
    if (navWas.length != 1 || navNow.length != 1 || navWas[0][1] == "")
      fail("the navigation left no chrome geometry dump");
    else if (navWas[0][1] != navNow[0][1])
      fail("a chrome region moved on navigation: " + moved(navWas[0][1], navNow[0][1]));
    else
      Sys.println("      chrome across navigation: byte-identical ("
        + (navWas[0][1].split(";").length - 1) + " regions)");

    // D68 rule 2 — the panel walk's round trip, compared here rather than
    // believed there: what a toggle took, its reopening gave back, byte for
    // byte, in every region.
    final hb = scan('data-hb="([^"]*)"', "", dom, 1);
    final ha = scan('data-ha="([^"]*)"', "", dom, 1);
    if (hb.length != 1 || ha.length != 1 || hb[0][1] == "")
      fail("the panel walk left no chrome geometry dump");
    else if (hb[0][1] != ha[0][1])
      fail("a chrome region did not return after the panel walk: "
        + moved(hb[0][1], ha[0][1]));

    // D68 rule 3 — the inspector's box with nothing selected and with a value
    // pushed past any width, one pair of bytes.
    final wbx = scan('data-wb="([^"]*)"', "", dom, 1);
    final wax = scan('data-wa="([^"]*)"', "", dom, 1);
    if (wbx.length != 1 || wax.length != 1 || wbx[0][1] == "")
      fail("the inspector walk left no geometry dump");
    else if (wbx[0][1] != wax[0][1])
      fail("the inspector's box moved with its content: "
        + moved(wbx[0][1], wax[0][1]));

    // D68 — the golem field's open and close move no chrome: the dumps before
    // and after the round trip are the same bytes, compared here rather than
    // believed there.
    final gwb = scan('data-gwas="([^"]*)"', "", dom, 1);
    final gwn = scan('data-gnow="([^"]*)"', "", dom, 1);
    if (gwb.length != 1 || gwn.length != 1 || gwb[0][1] == "")
      fail("the golem field left no chrome geometry dump");
    else if (gwb[0][1] != gwn[0][1])
      fail("a chrome region moved for the golem field: " + moved(gwb[0][1], gwn[0][1]));
    else
      Sys.println("      golem round trip: byte-identical ("
        + (gwb[0][1].split(";").length - 1) + " regions)");

    // D68 — the wait is text in a region the strip already keeps, so no box
    // moves between the dump taken before the submit and the dump taken with
    // the wait on screen.
    final swb = scan('data-swas="([^"]*)"', "", dom, 1);
    final swn = scan('data-snow="([^"]*)"', "", dom, 1);
    if (swb.length != 1 || swn.length != 1 || swb[0][1] == "")
      fail("the proposal wait left no chrome geometry dump");
    else if (swb[0][1] != swn[0][1])
      fail("a chrome region moved for the proposal wait: " + moved(swb[0][1], swn[0][1]));
    else
      Sys.println("      proposal wait: byte-identical ("
        + (swb[0][1].split(";").length - 1) + " regions)");

    // D45 — one frame per camera change. A pan is a burst of moves between two
    // frames: the page must be built zero times while the hand moves, the
    // camera must carry every move, and the scene must be offset once, by the
    // frame. The page dumped its counts; the arithmetic is done here.
    final pan = scan('data-pan="([^"]*)"', "", dom, 1);
    if (pan.length != 1 || pan[0][1] == "")
      fail("the pan left no frame dump");
    else {
      final f = new Map<String, Int>();
      for (kv in pan[0][1].split(" ")) {
        final p = kv.split("=");
        if (p.length == 2) f.set(p[0], Std.parseInt(p[1]));
      }
      final b = f.exists("b") ? f.get("b") : -1;
      final m = f.exists("m") ? f.get("m") : 0;
      final dx = f.exists("dx") ? f.get("dx") : 0;
      final moved = (f.exists("t") ? f.get("t") : 0) - (f.exists("p") ? f.get("p") : 0);
      if (m < 8) fail("the pan burst was too short to coalesce: " + m + " moves");
      else if (b != 0)
        fail("a pan rebuilt the page " + b + " times over " + m + " moves");
      else if (dx != m)
        fail("the camera did not carry the pan: " + dx + "px over " + m + " moves");
      else if (moved != dx)
        fail("the frame did not offset the scene by the camera: " + moved
             + "px against " + dx + "px");
      else
        Sys.println("      pan: " + m + " moves, 0 rebuilds, one frame, " + dx + "px");
    }

    // D44 — a viewport control acts. The page dumped the camera either side of
    // every act it renders; an act that left the camera where it found it is a
    // control that renders and does not dispatch.
    final vp = scan('data-vp="([^"]*)"', "", dom, 1);
    if (vp.length != 1 || vp[0][1] == "")
      fail("the viewport acts left no camera dump");
    else {
      var acted = 0;
      for (seg in vp[0][1].split(";")) {
        final p = seg.split("|");
        if (p.length != 3) { fail("a viewport act dumped no camera: " + seg); continue; }
        if (p[1] == p[2]) fail("the act moved no camera: " + p[0] + " at " + p[1]);
        else acted++;
      }
      if (acted > 0) Sys.println("      viewport acts: " + acted + ", each moved the camera");
    }

    pan99(dom);

    // D40 — one block, many placements. A chrome structure standing in two
    // homes must carry one markup skeleton in both: a hand-written second
    // copy drifts, and drift is what betrays a second definition.
    for (b in BLOCKS) {
      final sks = uniq(shapes(dom, b));
      if (sks.length == 0) fail("the " + b + " block stands nowhere");
      else if (sks.length > 1) fail("a chrome block stands in two markups: " + b);
    }

    // every control class is legible in four states, from tokens
    states(dom);

    // the compiler's words never reach the surface
    final nodes = texts(dom);
    final text = nodes.join(" ").toLowerCase();
    final leaked = [];
    for (w in GRAMMAR) if (has("\\b" + w + "s?\\b", "", text)) leaked.push(w);
    if (leaked.length > 0) fail("grammar vocabulary is visible: " + leaked.join(", "));
    else Sys.println("      grammar vocabulary on screen: none");

    // neither does prose: no address, no instruction, no excuse, no sentences
    final prose = [];
    for (p in PROSE) if (has(p, "", text)) prose.push(p);
    if (prose.length > 0) fail("the surface reads as prose: " + prose.join(", "));
    var longest = 0;
    for (t in nodes) if (t.length > longest) longest = t.length;
    Sys.println("      strings: " + nodes.length + ", longest " + longest + " chars");
    final over = [];
    for (t in nodes) if (t.length > MAX_CHARS) over.push(t);
    if (over.length > 0)
      fail("chrome strings over the " + MAX_CHARS + "-character ceiling: " + over.join(" | "));

    // every chrome control is natively focusable: a <button>, or a deliberate
    // tabindex. A div you can only click is a hole in the keyboard walk.
    final holes = [];
    for (m in scan('<(\\w+)([^>]*class="[^"]*\\bctl\\b[^"]*"[^>]*)>', "", dom, 2))
      if (m[1] != "button" && m[2].indexOf("tabindex") < 0) holes.push(m[1]);
    final controls = count('class="[^"]*\\bctl\\b[^"]*"', "", dom);
    Sys.println("      controls: " + controls + ", unreachable: " + holes.length);
    if (holes.length > 0) fail("not keyboard reachable: " + holes.join(", "));
    if (controls < 5) fail("the chrome is missing controls");

    if (dom.indexOf('role="separator"') < 0)
      fail("the panel resize affordance is not exposed as a separator");

    return ok ? 0 : 1;
  }

  // Every instance of a block class in the page, each as its skeleton. The
  // walk advances by matchedRight, never by an offset — see scan().
  static function shapes(dom: String, cls: String): Array<String> {
    final open = new EReg('<([a-zA-Z0-9]+)[^>]*class="[^"]*\\b' + cls + '\\b[^"]*"[^>]*>', "");
    final out = [];
    var rest = dom;
    while (open.match(rest)) {
      out.push(shape(open.matched(0) + open.matchedRight()));
      rest = open.matchedRight();
    }
    return out;
  }

  // The skeleton of the element opening at the head of the text: the tag and
  // class of every element down to the matching close, text and the values of
  // every other attribute erased. Two homes built by one builder are one
  // string; a hand-written copy is not.
  static function shape(s: String): String {
    final tag = new EReg("<(/?)([a-zA-Z0-9]+)((?:[^>\"]|\"[^\"]*\")*?)(/?)>", "");
    final cls = new EReg('class="([^"]*)"', "");
    final sk = new StringBuf();
    var rest = s;
    var depth = 0;
    while (tag.match(rest)) {
      final name = tag.matched(2).toLowerCase();
      if (tag.matched(1) == "/") {
        sk.add("</" + name + ">");
        depth--;
        if (depth <= 0) return sk.toString();
      } else {
        sk.add("<" + name + (cls.match(tag.matched(3)) ? " " + cls.matched(1) : "") + ">");
        if (tag.matched(4) != "/" && VOID.indexOf(name) < 0) depth++;
        else if (depth == 0) return sk.toString();
      }
      rest = tag.matchedRight();
    }
    return sk.toString();
  }

  // The first region whose box differs between the two navigation dumps.
  static function moved(was: String, now: String): String {
    final a = was.split(";");
    final b = now.split(";");
    final n = a.length > b.length ? a.length : b.length;
    for (i in 0...n) {
      final x = i < a.length ? a[i] : "";
      final y = i < b.length ? b[i] : "";
      if (x != y) return x.split(":")[0];
    }
    return "?";
  }

  // ── regex and text ────────────────────────────────────────────────────

  /**
    Every match of the pattern, each as its groups (index 0 is the match).

    The walk advances by the text to the right of the match rather than by an
    offset: on the eval target a match position counts bytes while a string
    length counts characters, so one multibyte glyph in the dump makes offset
    arithmetic match the same place forever. A match that consumes nothing
    cannot advance the walk and ends it.
  **/
  static function scan(pat: String, flags: String, s: String, groups: Int): Array<Array<String>> {
    final re = new EReg(pat, flags);
    final out = [];
    var rest = s;
    while (rest != "" && re.match(rest)) {
      final g = [];
      for (i in 0...groups + 1) g.push(grp(re, i));
      out.push(g);
      final right = re.matchedRight();
      if (right.length >= rest.length) break;
      rest = right;
    }
    return out;
  }

  /** The groups of the first match, or null when the pattern does not hold. */
  static function find(pat: String, flags: String, s: String, groups: Int): Null<Array<String>> {
    final re = new EReg(pat, flags);
    if (!re.match(s)) return null;
    final g = [];
    for (i in 0...groups + 1) g.push(grp(re, i));
    return g;
  }

  static function has(pat: String, flags: String, s: String): Bool
    return new EReg(pat, flags).match(s);

  static function count(pat: String, flags: String, s: String): Int
    return scan(pat, flags, s, 0).length;

  // A group that took part in no alternative reads as the empty string, the
  // same value a findall over the pattern would have collected.
  static function grp(re: EReg, i: Int): String {
    return try {
      final m = re.matched(i);
      m == null ? "" : m;
    } catch (e: Dynamic) "";
  }

  /** One group of every match, in order. */
  static function col(ms: Array<Array<String>>, i: Int): Array<String> {
    final out = [];
    for (m in ms) out.push(m[i]);
    return out;
  }

  static function uniq(xs: Array<String>): Array<String> {
    final seen = new Map<String, Bool>(), out = [];
    for (x in xs) if (!seen.exists(x)) { seen.set(x, true); out.push(x); }
    return out;
  }

  static function sorted(xs: Array<String>): Array<String> {
    final c = xs.copy();
    haxe.ds.ArraySort.sort(c, (a, b) -> a < b ? -1 : a > b ? 1 : 0);
    return c;
  }

  static function words(s: String): Array<String> {
    final out = [];
    for (w in new EReg("\\s+", "g").split(s)) if (w != "") out.push(w);
    return out;
  }

  static function eq(a: Array<String>, b: Array<String>): Bool {
    if (a.length != b.length) return false;
    for (i in 0...a.length) if (a[i] != b[i]) return false;
    return true;
  }

  static function or0(s: Null<String>): String
    return s == null || s == "" ? "none" : s;

  static function quoted(xs: Array<String>): String {
    final out = [];
    for (x in xs) out.push("'" + x + "'");
    return out.join(", ");
  }

  /** A word begins with a capital: the noun form every chrome label owes. */
  static function caps(s: String): Bool {
    if (s == "") return false;
    final c = s.charAt(0);
    return c == c.toUpperCase();
  }

  /** A word begins with an upper-case letter, so a digit is not a name. */
  static function upper(s: String): Bool {
    if (s == "") return false;
    final c = s.charAt(0);
    return c == c.toUpperCase() && c != c.toLowerCase();
  }

  static function num(v: Dynamic): Int
    return Std.int(Std.parseFloat(Std.string(v)));

  static function tone(s: String): Null<Int> {
    if (!new EReg("^[0-9]+$", "").match(s)) return null;
    return Std.parseInt(s);
  }
}
