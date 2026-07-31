package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import ui.Backend;
import ui.Shell;
import ui.Project;
import kernel.eval.Eval;
import kernel.golem.Wire.Wired;
import kernel.golem.Provider.Reg;

class TestShell {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    switching();
    carry();
    panels();
    heights();
    rail();
    sizes();
    previews();
    modes();
    press();
    slots();
    inserts();
    registry();
    fuzzy();
    bindings();
    margins();
    vocab();
    verbs();
    summoned();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  static function switching() {
    var s = Shell.start();
    assert(s.page == PDesign, "the workspace opens on Design");
    assert(s.sel == null, "nothing is selected at the start");

    s = Shell.select(s, "inc");
    for (p in [PLogic, PMotion, PDesign]) {
      s = Shell.go(s, p);
      assert(s.page == p, 'the switcher reached ${Shell.pageName(p)}');
      assert((s.sel : String) == "inc", 'selection survives ${Shell.pageName(p)}');
    }

    s = Shell.select(s, null);
    assert(s.sel == null, "empty space clears the selection");
  }

  // Every session field survives a page switch, not the selection alone: a
  // field dropped from go() leaves the switched-to page at its default.
  static function carry() {
    var s = Shell.select(Shell.start(), "inc");
    s = Shell.resize(s, Tok.dock("min"));
    s = Shell.resizeR(s, Tok.dock("max"));
    s = Shell.show(s, false, false);
    s = Shell.show(s, true, false);
    s = Shell.halve(s, false, true);
    s.frame = "phone";
    s = Shell.label(s, false);
    s = Shell.peek(s, false);
    s = Shell.zoom(s, 50);
    s = Shell.resizeT(s, Shell.tlTok("max"));

    for (p in [PLogic, PMotion, PDesign]) {
      var g = Shell.go(s, p);
      var w = Shell.pageName(p);
      assert(g.page == p, 'the switcher reached $w');
      assert((g.sel : String) == "inc", '$w lost the selection');
      assert(g.left == Tok.dock("min"), '$w lost the left dock width');
      assert(g.right == Tok.dock("max"), '$w lost the right dock width');
      assert(g.frame == "phone", '$w lost the device frame preset');
      assert(!g.words, '$w brought the rail labels back');
      assert(!g.peek, '$w brought the device preview back');
      assert(g.zoom == 150, '$w lost the zoom value');
      assert(g.tl == Shell.tlTok("max"), '$w lost the timeline height');
      // Panel state is per page: Design was closed, the others were not
      // touched, and Design is still closed when the round trip returns.
      assert(Shell.shown(g, false) == (p != PDesign), '$w did not carry its own left panel state');
      assert(Shell.shown(g, true) == (p != PDesign), '$w did not carry its own right panel state');
      assert(Shell.halved(g, false) == (p == PDesign), '$w did not carry its own left panel height');
      assert(!Shell.halved(g, true), '$w halved a panel that was never halved');
      s = g;
    }
    assert(s.page == PDesign, "the round trip returns to Design");
  }

  // Every page owns its two panels and their visibility. A toggle on one page
  // that reaches another is the failure this covers; the served page proves
  // the same law through the `keep` verdict.
  static function panels() {
    var s = Shell.start();
    for (p in Shell.pages) {
      var w = Shell.pageName(p);
      assert(Shell.shown(Shell.go(s, p), false), '$w opens without its left panel');
      assert(Shell.shown(Shell.go(s, p), true), '$w opens without its right panel');
    }

    var d = Shell.show(s, false, false);
    assert(!Shell.shown(d, false), "the toggle did not close the page's own panel");
    assert(Shell.shown(s, false), "closing a panel wrote back into the previous state");
    assert(Shell.shown(Shell.go(d, PLogic), false), "closing Design's panel reached Logic");
    assert(Shell.shown(Shell.go(d, PMotion), false), "closing Design's panel reached Motion");
    var l = Shell.show(Shell.go(d, PLogic), false, false);
    assert(!Shell.shown(Shell.go(l, PDesign), false), "Design lost its own closed panel");
    assert(Shell.shown(Shell.go(l, PMotion), false), "closing Logic's panel reached Motion");
    assert(Shell.shown(Shell.show(d, true, false), false) == false,
      "the right toggle moved the left panel");

    var u = Tok.unit();
    for (p in Shell.pages) {
      var w = Shell.pageName(p);
      var pair = Shell.panes(p);
      assert(pair.length == 2, '$w does not carry exactly two side panels');
      for (n in pair) {
        assert(Shell.chrome.indexOf(n) >= 0, '"$n" is not in the chrome string set');
        assert(Shell.glyph(n).indexOf("<svg") == 0, 'the $n toggle has no icon');
        assert(Shell.glyph(n).indexOf("fill=") < 0 && Shell.glyph(n).indexOf("#") < 0,
          'the $n icon carries a colour of its own');
      }
      var key = w.toLowerCase();
      assert(Tok.page(key, "toolbar") % u == 0, '$w\'s toolbar height is off the lattice');
      assert(Tok.page(key, "toolbar") >= Tok.wb("ctl"), '$w\'s toolbar is shorter than its controls');
      for (k in ["panel1", "panel2"])
        assert(Tok.page(key, k) >= Tok.dock("min") && Tok.page(key, k) <= Tok.dock("max"),
          '$w\'s $k is outside the dock bounds');
    }
    assert(Shell.panes(PDesign)[0] == "Inspector", "Design does not lead with the inspector");
    assert(Shell.panes(PDesign)[1] == "Layers", "Design does not put structure after the canvas");
    assert(Shell.panes(PMotion)[0] == Shell.panes(PDesign)[0],
      "Inspector is one panel, rendered on two pages");
  }

  // A panel stands at one of two heights, and the value belongs to the page
  // and the side, like visibility. The served page measures the two heights
  // through the `low` verdict; this covers the value on every target.
  static function heights() {
    var s = Shell.start();
    for (p in Shell.pages) {
      var w = Shell.pageName(p);
      var g = Shell.go(s, p);
      assert(!Shell.halved(g, false), '$w opens with its left panel halved');
      assert(!Shell.halved(g, true), '$w opens with its right panel halved');
    }

    var d = Shell.halve(s, false, true);
    assert(Shell.halved(d, false), "the toggle did not halve the page's own panel");
    assert(!Shell.halved(s, false), "halving a panel wrote back into the previous state");
    assert(!Shell.halved(d, true), "the left toggle halved the right panel");
    assert(!Shell.halved(Shell.go(d, PLogic), false), "halving Design's panel reached Logic");
    assert(!Shell.halved(Shell.go(d, PMotion), false), "halving Design's panel reached Motion");
    assert(Shell.halved(Shell.go(Shell.go(d, PLogic), PDesign), false),
      "Design lost its own halved panel on the way back");
    assert(!Shell.halved(Shell.halve(d, false, false), false), "a second toggle did not restore the height");
    assert(Shell.shown(Shell.halve(s, false, true), false),
      "halving a panel closed it instead");

    assert(Shell.chrome.indexOf("Half") >= 0, "the height toggle is not in the chrome string set");
    assert(Shell.glyph("Half").indexOf("<svg") == 0, "the height toggle has no icon");
    assert(Shell.glyph("Half").indexOf("fill=") < 0 && Shell.glyph("Half").indexOf("#") < 0,
      "the height icon carries a colour of its own");
  }

  // The rail is a labelled icon per control, and two heights from one token
  // pair. The DOM audit measures the served rail against the same pair; this
  // covers the values and the toggle on every target.
  static function rail() {
    var s = Shell.start();
    assert(s.words, "the rail opens with its labels beside the icons");
    assert(!Shell.label(s, false).words, "right-click drops the labels");
    assert(Shell.label(Shell.label(s, false), true).words, "a second right-click brings them back");
    assert(Shell.label(s, false).page == s.page, "collapsing the rail is not a page switch");

    for (name in ["Design", "Logic", "Motion", "Publish"]) {
      var g = Shell.glyph(name);
      assert(g.indexOf("<svg") == 0, 'the $name control has no icon');
      assert(g.indexOf("fill=") < 0 && g.indexOf("#") < 0,
        'the $name icon carries a colour of its own');
      assert(Shell.chrome.indexOf(name) >= 0, '$name is not in the chrome string set');
    }
    assert(Shell.glyph("Trigger") == "", "a chrome word that is not a control carries an icon");

    var u = Tok.unit();
    assert(Tok.rail("icon-only") < Tok.rail("default"), "icons alone stand shorter than icons and words");
    assert(Tok.rail("default") % u == 0 && Tok.rail("icon-only") % u == 0,
      "both rail heights sit on the lattice");
    assert(Tok.rail("icon-only") > Tok.wb("ctl"), "the collapsed rail still clears its controls");
  }

  // The preview is the device at reading height: one height for every preset,
  // the proportion the token pair gives that device, and a box the graph beside
  // it can dominate. The served `peek` verdict measures the frame it produces.
  static function previews() {
    var h = Tok.wb("preview");
    for (d in Shell.devs()) {
      var f = Shell.frameSize(d);
      var p = Shell.peekSize(d);
      assert(p.h == h, '$d previews at ${p.h}, not the preview height $h');
      assert(p.w > 0, '$d previews at no width');
      assert(Math.abs(p.w / p.h - f.w / f.h) < 0.01,
        '$d previews at ${p.w}x${p.h}, which is not the device\'s proportion');
      assert(p.w * p.h < f.w * f.h, '$d previews at the device\'s own area');
    }
    assert(Shell.start().peek, "the workspace opens with the preview standing");
    assert(!Shell.peek(Shell.start(), false).peek, "the preview can be taken away");
    assert(Shell.chrome.indexOf("Preview") >= 0,
      "the preview's toggle is not named in the chrome the Face Law walks");

    var s = Shell.start();
    assert(s.zoom == 100, "the stage opens at 100%");
    assert(Shell.zoom(s, 25).zoom == 125, "zoom in does not raise the display scale");
    assert(Shell.zoom(s, -25).zoom == 75, "zoom out does not lower the display scale");
    assert(Shell.zoom(s, 1000).zoom == 200, "zoom does not clamp at the ceiling");
    assert(Shell.zoom(s, -1000).zoom == 25, "zoom does not clamp at the floor");
    assert(Shell.chrome.indexOf("Zoom In") >= 0 && Shell.chrome.indexOf("Zoom Out") >= 0,
      "zoom commands are not named in the chrome set");
    assert(Shell.glyph("Zoom In").indexOf("<svg") == 0
      && Shell.glyph("Zoom Out").indexOf("<svg") == 0,
      "zoom commands have no icons");
  }

  static function sizes() {
    var s = Shell.start();
    var u = Tok.unit();
    assert(s.left == Tok.dock("default"), "the left dock opens at its token width");
    assert(s.right == Tok.dock("default"), "the right dock opens at its token width");

    assert(Shell.resize(s, Tok.dock("min") - u * 10).left == Tok.dock("min"), "left clamps at the floor");
    assert(Shell.resize(s, Tok.dock("max") + u * 10).left == Tok.dock("max"), "left clamps at the ceiling");
    assert(Shell.resizeR(s, Tok.dock("min") - u * 10).right == Tok.dock("min"), "right clamps at the floor");
    assert(Shell.resizeR(s, Tok.dock("max") + u * 10).right == Tok.dock("max"), "right clamps at the ceiling");

    var w = Tok.dock("min") - u * 4;
    while (w < Tok.dock("max") + u * 4) {
      var got = Shell.resize(s, w).left;
      assert(got % u == 0, 'width $w snapped to $got, which is off the lattice');
      assert(got >= Tok.dock("min") && got <= Tok.dock("max"), 'width $w left the token bounds at $got');
      got = Shell.resizeR(s, w).right;
      assert(got % u == 0, 'right width $w snapped off the lattice to $got');
      w++;
    }

    // The timeline is the third dock and takes the same drag: two bounds off
    // the token file, both on the lattice, and a height that never leaves them.
    var lo = Shell.tlTok("min");
    var hi = Shell.tlTok("max");
    assert(lo > 0, "the timeline floor is not a height");
    assert(hi > lo, "the timeline ceiling is not above its floor");
    assert(lo % u == 0 && hi % u == 0, "a timeline bound is off the lattice");
    assert(s.tl == lo, "the timeline opens at its token floor");
    assert(Shell.resizeT(s, lo - u * 10).tl == lo, "the timeline clamps at the floor");
    assert(Shell.resizeT(s, hi + u * 10).tl == hi, "the timeline clamps at the ceiling");
    var h = lo - u * 4;
    while (h < hi + u * 4) {
      var got = Shell.resizeT(s, h).tl;
      assert(got % u == 0, 'timeline height $h snapped off the lattice to $got');
      assert(got >= lo && got <= hi, 'timeline height $h left the token bounds at $got');
      h++;
    }
  }

  static function modes() {
    assert(Shell.pages.length == 3, "the page set is closed at three");
    for (p in Shell.pages) {
      var name = Shell.pageName(p);
      assert(name.length > 1, 'page "$name" is a word, not an initial');
      assert(Shell.chrome.indexOf(name) >= 0, 'page "$name" is not in the chrome string set');
    }
    assert(Shell.pageName(PDesign) == "Design", "the base mode is Design");
    assert(Shell.chrome.indexOf("Publish") >= 0, "Publish is a chrome command, never a mode");
  }

  static function press() {
    var bytes = haxe.Resource.getString("counter");
    for (p in Shell.pages) {
      var rt = Eval.init(Golden.doc());
      var s = Shell.go(Shell.start(), p);
      for (i in 0...3) switch Eval.press(rt, "inc") {
        case SOk(next): rt = next;
        case SRefusal(r): assert(false, 'press refused in ${Shell.pageName(p)}: ${r.render()}');
      }
      var shown = "";
      for (n in Project.order(rt.app)) switch n.k {
        case NText(_): shown = Project.textOf(rt, n);
        case _: {}
      }
      assert(shown == "3", '${Shell.pageName(p)}: the counter reads 3, got "$shown"');
      assert(Ser.serializeApp(rt.app) == bytes,
        '${Shell.pageName(p)}: the document bytes never move under presses');
      assert(s.page == p, "the mode is untouched by running the app");
    }
  }

  static function slots() {
    var rt = Eval.init(Golden.doc());
    var rows = Shell.logic(rt);
    assert(rows.length == 1, "the golden counter projects one behavior row");
    assert(rows[0][0] == "+1", 'the trigger is the control\'s label, got "${rows[0][0]}"');
    assert(rows[0][1] == "Number + 1", 'the effect is plain language, got "${rows[0][1]}"');
    assert(Std.string(Shell.logic(rt)) == Std.string(rows),
      "the logic projection is deterministic");
    for (r in rows) for (c in r)
      assert(c.length <= 32, 'logic cell "$c" is over the 32-character ceiling');

    var still = switch Parse.parseApp(
      '{"cells":[{"id":"count","init":0,"ty":"int"}],'
      + '"edges":[{"dst":"cnt","fn":"show-int","slot":"text","src":"count"}],'
      + '"root":{"dir":"v","gap":"within-group","id":"col","k":"stack",'
      + '"kids":[{"content":"0","id":"cnt","k":"text","pos":"a0"}]},"v":0}') {
      case PApp(a): a;
      case PRefusal(r): throw 'the still document refused: ${r.render()}';
    }
    assert(Shell.logic(Eval.init(still)).length == 0,
      "a document with no behaviors projects the columns and zero rows");

    assert(Shell.tracks(rt).length == 0,
      "no node kind carries motion, so the golden document has zero tracks");
    var ticks = Shell.ruler();
    assert(ticks.length == 5, "the ruler carries five ticks");
    assert(ticks[0] == "0 ms", 'the ruler starts at zero, got "${ticks[0]}"');
    for (t in ticks)
      assert(t.split(" ")[1] == "ms" && Std.parseInt(t) != null,
        'ruler tick "$t" is a real time value');
  }

  // The insert list is the grammar spoken by Say, not a list beside it: one
  // sample per NodeKind constructor, every offered word a word the Layers
  // rows can carry, and every kind the golden document holds offered.
  static function inserts() {
    var ctors = Type.getEnumConstructs(NodeKind);
    var covered = [for (k in Shell.samples) Type.enumConstructor(k)];
    for (c in ctors)
      assert(covered.indexOf(c) >= 0, 'the insert list holds no sample for a node kind');
    assert(Shell.samples.length >= ctors.length,
      "the insert samples are fewer than the kinds the grammar declares");

    var ps = Shell.parts();
    assert(ps.length > 0, "the insert list offers nothing");
    for (p in ps) {
      law(p);
      assert(ps.indexOf(p) == ps.lastIndexOf(p), 'the insert list names "$p" twice');
    }
    var rt = Eval.init(Golden.doc());
    for (n in Project.order(rt.app))
      assert(ps.indexOf(Say.kind(n)) >= 0,
        'the document holds "${Say.kind(n)}" and the insert list does not offer it');

    assert(Shell.glyph("Insert").indexOf("<svg") == 0, "the insert verb has no icon");
    assert(Shell.glyph("Insert").indexOf("fill=") < 0 && Shell.glyph("Insert").indexOf("#") < 0,
      "the insert icon carries a colour of its own");
    assert(Shell.chrome.indexOf("Insert") >= 0, "Insert is not in the chrome string set");
  }

  static function law(s: String) {
    assert(s.length > 0, "a chrome string is never empty");
    assert(s.length <= 32, 'chrome string "$s" is over the 32-character ceiling');
    assert(s.split(" ").length <= 2, 'chrome string "$s" is a phrase, not a noun or a command');
    assert(s.charAt(0) == s.charAt(0).toUpperCase(), 'chrome string "$s" does not read as a label');
    assert(s.indexOf(".") < 0 && s.indexOf("!") < 0, 'chrome string "$s" is punctuated like prose');
    var low = s.toLowerCase();
    for (w in ["cell", "edge", "node", "slot", "stack"])
      assert(low.indexOf(w) < 0, 'chrome string "$s" leaked the grammar word "$w"');
    for (w in ["you", "your", "press the", "click", "error", "not built", "yet", "coming"])
      assert(low.indexOf(w) < 0, 'chrome string "$s" instructs or excuses: "$w"');
  }

  static function vocab() {
    for (s in Shell.chrome) law(s);
    var rt = Eval.init(Golden.doc());
    for (n in Project.order(rt.app)) {
      law(Say.kind(n));
      for (r in Say.rows(rt, n)) {
        law(r.name);
        assert(r.val.length <= 32, 'value "${r.val}" is over the ceiling');
      }
    }
    for (r in Say.app(rt)) law(r.name);
    bar();
  }

  // The registry is the one table every command surface reads. What is proved
  // here is that it can be one: ids name a single act, they are typeable, the
  // titles are chrome a person may read, and a page's own verbs stand in that
  // page's registry alone.
  static function registry() {
    for (p in Shell.pages) {
      var cs = Shell.commands(p);
      var seen: Array<String> = [];
      for (c in cs) {
        assert(seen.indexOf(c.id) < 0, 'command id "${c.id}" is in the registry twice');
        seen.push(c.id);
        var seg = c.id.split(".");
        assert(seg.length <= 2, 'command id "${c.id}" is deeper than two segments');
        for (g in seg)
          assert(g != "" && ~/^[a-z]+$/.match(g),
            'command id "${c.id}" is not bare lowercase');
        assert(Shell.chrome.indexOf(c.name) >= 0,
          'command "${c.name}" is not in the chrome string set');
        law(c.name);
      }
      // The page's own panels are its own commands: a toggle for a panel the
      // page does not carry would be a control that changes nothing.
      for (s in Shell.panes(p))
        assert(has(cs, "panel." + s.toLowerCase()),
          'page "${Shell.pageName(p)}" carries the panel "$s" with no command');
    }
    // A page verb stands in one registry. Insert places into the artboard, so
    // it belongs to the page that draws one; Preview shows the app beside the
    // logic, so it belongs to the page that draws the logic.
    var verb = ["insert" => PDesign, "preview" => PLogic];
    for (id => home in verb)
      for (p in Shell.pages)
        assert(has(Shell.commands(p), id) == (p == home),
          'command "$id" ${p == home ? "is missing from" : "reaches"} the ${Shell.pageName(p)} registry');
  }

  static function has(cs: Array<Cmd>, id: String): Bool {
    for (c in cs) if (c.id == id) return true;
    return false;
  }

  // Two laws about how a verb is named, both of the shape a second definition
  // would break. Reset is not a page verb: returning the running app to the
  // document's initial state means the same thing wherever the app is drawn, so
  // it stands in every page's registry and Logic only renders it. And the
  // inspector is one word at one side on every page, so a page inventing an
  // inspector of its own fails here rather than in the DOM.
  // The ask, driven end to end against recorded wires. Nothing here opens a
  // socket: the golem's answers are a tape and the clock is a counter.
  static var calls = 0;

  static function tape(t: Array<Wired>): kernel.golem.Wire {
    var i = 0;
    return function(p, b, back) {
      calls++;
      back(i < t.length ? t[i++] : WFault(Net, "tape exhausted"));
    };
  }

  static function said(doc: String): String {
    return haxe.Json.stringify({choices: [{message: {content: doc}}]});
  }

  // A continuation the wire keeps until it is let go — the shape every browser
  // client gives, and the only shape a stale answer can be measured in.
  static var held: Array<Void->Void> = [];

  static function later(r: Wired): kernel.golem.Wire {
    return function(p, b, back) { calls++; held.push(() -> back(r)); };
  }

  static function summoned(): Void {
    var g = Reg.pinned();
    var doc = haxe.Resource.getString("counter");
    var ticks = 0.0;
    Shell.clock = function() return ticks;

    // The bound is the kernel's. A tape that never yields parseable bytes is
    // driven to exhaustion, the trail's last refusal is what the face is
    // handed, and the phase returns to idle.
    calls = 0;
    Shell.drop();
    var no: Null<Refusal> = null;
    var got: Null<App> = null;
    Shell.fire(g, tape([WBody(said("{")), WBody(said("{"))]), "a counter", doc,
      r -> no = r, a -> got = a);
    assert(calls == 2, 'the ask spent $calls provider calls, not the creation plus the kernel\'s repair');
    assert(no != null && got == null, "an unparseable tape did not refuse");
    assert(Shell.bid.match(BNone), 'a refused ask did not return to idle: ${Shell.bid}');

    // A provider fault is the refusal it already is, named for the boundary
    // that gave way rather than for the document.
    calls = 0;
    Shell.drop();
    no = null;
    Shell.fire(g, tape([WFault(Time, "no answer inside 30000ms")]), "a counter", doc,
      r -> no = r, a -> got = a);
    assert(calls == 1, 'a faulting wire was called $calls times');
    var seam = "golem/" + Reg.name(Reg.pinned().kind);
    assert(no != null && no.path == seam + "/timeout",
      'the fault does not name the boundary: ${no == null ? "none" : no.path}');

    // A parsed proposal stands: the phase holds it, and the driver hands it
    // over rather than committing it.
    calls = 0;
    Shell.drop();
    no = null;
    got = null;
    ticks = 1000;
    Shell.fire(g, tape([WBody(said(doc))]), "a counter", doc, r -> no = r, a -> got = a);
    assert(no == null && got != null, "a valid tape did not yield a proposal");
    switch Shell.bid {
      case BHold(a): assert(Ser.serializeApp(a) == Ser.serializeApp(got), "the held proposal is not the one handed over");
      case b: assert(false, 'a valid tape left the phase at $b');
    }

    // What was asked reaches the provider with the document's own bytes, so
    // one path serves a creation and a change to what is on screen.
    var sent = "";
    Shell.drop();
    Shell.fire(g, function(p, b, back) { sent = b; back(WBody(said(doc))); },
      "a counter", doc, r -> no = r, a -> got = a);
    var asked: Dynamic = haxe.Json.parse(sent);
    var user: String = asked.messages[1].content;
    assert(user.indexOf("a counter") >= 0 && user.indexOf(doc) >= 0,
      'the ask carried neither the text nor the document: $user');

    // An answer that outlived its ask is discarded unread. The continuation is
    // held back, the phase abandoned, and releasing it paints nothing.
    calls = 0;
    held = [];
    Shell.drop();
    no = null;
    got = null;
    Shell.fire(g, later(WBody(said(doc))), "a counter", doc, r -> no = r, a -> got = a);
    assert(Shell.bid.match(BWait(_)), 'a submitted ask is not waiting: ${Shell.bid}');
    Shell.drop();
    for (f in held) f();
    held = [];
    assert(no == null && got == null, "a stale answer reached the face");
    assert(Shell.bid.match(BNone), 'a stale answer moved the phase: ${Shell.bid}');

    // A stale fault is discarded on the same rule: an abandoned ask cannot
    // paint a refusal over what replaced it.
    held = [];
    Shell.drop();
    no = null;
    Shell.fire(g, later(WFault(Time, "no answer inside 30000ms")), "a counter", doc,
      r -> no = r, a -> got = a);
    Shell.drop();
    for (f in held) f();
    held = [];
    assert(no == null, 'a stale fault reached the face: ${no == null ? "none" : no.path}');
    Shell.drop();
  }

  static function verbs() {
    for (p in Shell.pages) {
      assert(has(Shell.commands(p), "reset"),
        'the ${Shell.pageName(p)} registry does not reach Reset');
      assert(Shell.panes(p)[0] == "Inspector",
        '${Shell.pageName(p)} names its left panel "${Shell.panes(p)[0]}"');
    }
    // A mark is geometry, keyed by the control's own word. It takes stroke,
    // size and colour from the stylesheet, so a fill or a colour written inside
    // it would be a second palette standing beside the four crayons.
    for (w in Shell.chrome) {
      var g = Shell.glyph(w);
      if (g == "") continue;
      assert(g.indexOf('<svg viewBox="0 0 16 16" aria-hidden="true">') == 0,
        'the $w mark is not one hidden 16-unit svg');
      for (paint in ["fill=", "stroke=", "#", "rgb", "color"])
        assert(g.indexOf(paint) < 0, 'the $w mark carries "$paint" of its own');
    }
    assert(Shell.glyph("Reset") != "", "the Reset control carries no mark");
    assert(Shell.glyph("Track") == "", "a word that is not a control carries a mark");
  }

  // Ranking is a value, so it is checked as one: a whole match beats a
  // scattered one, an early whole match beats a late one, an empty query
  // leaves the registry whole, and a query the title cannot hold refuses.
  static function fuzzy() {
    assert(Shell.score("re", "Redo") == 0, '"re" does not start "Redo"');
    assert(Shell.score("re", "Preview") == 1, '"re" does not rank one letter into "Preview"');
    assert(Shell.score("re", "Preview") > Shell.score("re", "Redo"),
      '"re" does not rank the tighter whole match first');
    assert(Shell.score("dsg", "Design") > Shell.score("re", "Preview"),
      "a scattered match outranks a whole one");
    assert(Shell.score("zz", "Design") == -1, "a title that cannot hold the query still ranks");
    // Every row here is a real command, so the sample cannot name a title the
    // registry has stopped carrying. The looser match is written first, so an
    // unsorted sift would return it first.
    var some: Array<Cmd> = [
      {id: "preview", name: "Preview"}, {id: "edit.redo", name: "Redo"},
      {id: "insert", name: "Insert"}, {id: "publish", name: "Publish"}
    ];
    var rank = Shell.sift("re", some);
    assert(rank.length == 2, '"re" leaves the wrong rows standing');
    assert(rank[0].name == "Redo" && rank[1].name == "Preview",
      '"re" does not rank the tighter whole match first');
    var even = Shell.sift("p", some);
    assert(even.length == 2 && even[0].name == "Preview" && even[1].name == "Publish",
      "rows of equal rank did not keep their registry order");
    for (p in Shell.pages) {
      var cs = Shell.commands(p);
      assert(Shell.sift("", cs).length == cs.length,
        'an empty query drops rows from the ${Shell.pageName(p)} registry');
      var hit = Shell.sift("re", cs);
      for (i in 1...hit.length)
        assert(Shell.score("re", hit[i - 1].name) <= Shell.score("re", hit[i].name),
          "the ranked rows are out of order");
    }
  }

  // The keymap is data pointing at ids. A row aimed anywhere else is a chord
  // that does nothing, and a chord bound twice is a keystroke with two answers.
  static function bindings() {
    var seen: Array<String> = [];
    for (b in Shell.binds) {
      var reach = false;
      for (p in Shell.pages) if (has(Shell.commands(p), b.cmd)) reach = true;
      assert(reach, 'chord ${b.chord} aims at "${b.cmd}", which is no registry id');
      assert(seen.indexOf(b.chord) < 0, 'chord ${b.chord} is bound twice');
      seen.push(b.chord);
      assert(~/^cmd\+(shift\+)?[a-z0-9=\-]$/.match(b.chord),
        'chord ${b.chord} is off the chord grammar');
    }
    // The three conventions the face is written to.
    for (p in Shell.pages)
      assert(chord("page." + Shell.pageName(p).toLowerCase())
             == "cmd+" + (Shell.pages.indexOf(p) + 1),
        'the ${Shell.pageName(p)} page is not on its ⌘ number');
    assert(chord("palette") == "cmd+k", "the palette is not on ⌘K");
    assert(chord("edit.undo") == "cmd+z" && chord("edit.redo") == "cmd+shift+z",
      "undo and redo are not on the macOS pair");
    // A menu bar draws ⌘ and one key, so a chord carrying more draws none.
    assert(Shell.chordKey("edit.redo") == "" && Shell.chordKey("edit.undo") == "z",
      "the menu bar would draw a shortcut that is not the one bound");
  }

  static function chord(id: String): String {
    for (b in Shell.binds) if (b.cmd == id) return b.chord;
    return "";
  }

  // D40 — the editorial edge. The page margin is three spacing units and the
  // panel's is one, both read from workbench.margin.* and standing on the
  // lattice; the page edge equals the stage gutter, and no panel-internal
  // spacing step reaches past it. Sections and Page stay editorial ranks.
  static function margins() {
    var u = Tok.unit();
    var pg = Tok.margin("page");
    var pn = Tok.margin("panel");
    assert(pg == 3 * u, "the page margin is not three spacing units");
    assert(pn == u, "the panel margin is not one spacing unit");
    assert(pg % u == 0 && pn % u == 0, "a margin stands off the lattice");
    assert(pg == Tok.gutter(), "the page margin is not the stage gutter");
    var steps: Array<SpaceRank> = [Micro, Inline, Within, GroupPad, Between];
    for (r in steps)
      assert(Tok.space(r) <= pg,
        'panel spacing ${Ir.rankName(r)} out-pads the page edge');
  }

  // The native menu bar is the command registry read a second way. What is
  // proved here is that the second reading loses nothing: every command lands
  // in exactly one menu, under a title that is legal chrome.
  static function bar() {
    for (p in Shell.pages) barOf(p);
  }

  static function barOf(p: PageKind) {
    var cs = Shell.table(p);
    var seen: Array<String> = [];
    for (g in Shell.menu(p)) {
      law(g.name);
      assert(Shell.menus.indexOf(g.name) >= 0, 'menu "${g.name}" is off the menu order');
      for (i in g.items) {
        law(i.name);
        assert(seen.indexOf(i.name) < 0, 'command "${i.name}" hangs in two menus');
        seen.push(i.name);
        var m = null;
        for (c in cs) if (c.name == i.name) m = c;
        assert(m != null, 'menu item "${i.name}" is not a command');
        assert(m.menu == g.name, 'command "${i.name}" was grouped under the wrong menu');
        assert(m.key == i.key, 'command "${i.name}" carries a different shortcut in the menu');
      }
    }
    assert(seen.length == cs.length,
      'the menu bar renders ${seen.length} of ${cs.length} commands — grouping dropped one');
    for (c in cs)
      assert(Shell.menus.indexOf(c.menu) >= 0,
        'command "${c.name}" names the menu "${c.menu}", which the bar does not draw');
  }
}
