package ui.tests;

import kernel.ir.Ir;
import kernel.ir.Parse;
import kernel.ir.Ser;
import ui.Backend;
import ui.Cam;
import ui.Shell;
import ui.Project;
import kernel.eval.Eval;

class TestShell {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    switching();
    byName();
    carry();
    panels();
    heights();
    rail();
    pages();
    sizes();
    previews();
    modes();
    press();
    slots();
    inserts();
    vocab();
    surfaces();
    fuzzy();
    bindings();
    viewport();
    rulers();
    time();
    guides();
    alignment();
    registry();
    verbs();
    bar();
    conserved();
    rendered();
    picks();
    hostless();
    sections();
    codes();
    codePane();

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

  // Graft 6: the palette's text entry selects a part by exact node id. The
  // address space is ids, never visible text — a partial or text match is
  // inert, and selection is the only thing that changes.
  static function byName() {
    var doc = Golden.doc();
    var s = Shell.start();

    var sCnt = Shell.selectByName(s, doc, "cnt");
    assert((sCnt.sel : String) == "cnt", "typing the id cnt selects cnt");

    var sInc = Shell.selectByName(s, doc, "inc");
    assert((sInc.sel : String) == "inc", "typing the id inc selects inc");

    // The address space is ids, not visible text: the text node's content is
    // "0" and the button's label is "+1" — neither selects.
    assert(Shell.selectByName(s, doc, "0").sel == null,
      "a node's visible text is not its address");
    assert(Shell.selectByName(s, doc, "+1").sel == null,
      "a button's label is not its address");

    // An unknown name is inert — selection untouched, no refusal.
    assert(Shell.selectByName(s, doc, "nope").sel == null,
      "an unknown name is inert");

    // A name that is a prefix of an id does not match — exact only.
    assert(Shell.selectByName(s, doc, "cn").sel == null,
      "a prefix is not an id");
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
    for (i in 0...s.cam.length) s.cam[i] = {x: 0, y: 0, z: 500};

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
      assert(g.cam[Shell.pages.indexOf(g.page)].z == 500, '$w lost the camera zoom');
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

  // One page declaration drives the rail, the Page menu group and the ⌘n chords —
  // so a page appended to `Shell.pages` yields a fourth rail button, a fourth
  // menu item and a working ⌘4 with no other source change. The loop is indexed
  // off the declaration, not a literal three, which is what makes the property
  // hold: every surface is `pages[i]`, never a restatement of the list.
  static function pages() {
    var t = Shell.table();
    var group = null;
    for (g in Shell.menu()) if (g.name == "Page") group = g;
    assert(group != null, "there is no Page menu group");
    assert(group.items.length == Shell.pages.length,
      'the Page group carries ${group.items.length} items for ${Shell.pages.length} pages');
    assert(Shell.railbar().length == Shell.pages.length + 1,
      'the rail carries ${Shell.railbar().length} controls for ${Shell.pages.length} pages');
    for (i in 0...Shell.pages.length) {
      var name = Shell.pageName(Shell.pages[i]);
      assert(Shell.railbar()[i] == name, 'rail button $i names "${Shell.railbar()[i]}", not "$name"');
      assert(group.items[i].name == name, 'Page item $i names "${group.items[i].name}", not "$name"');
      assert(group.items[i].key == Std.string(i + 1), '$name is on ⌘${group.items[i].key}, not ⌘${i + 1}');
      assert(t[i].name == name && t[i].key == Std.string(i + 1),
        'table row $i is "${t[i].name}" ⌘${t[i].key}, not "$name" ⌘${i + 1}');
    }
    // The rail's trailing control is Publish, which is not a page.
    assert(Shell.railbar()[Shell.pages.length] == Shell.PUB, "the rail does not end on Publish");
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
    assert(s.cam[Shell.pages.indexOf(s.page)].z == Cam.Z_ONE, "the stage opens at 100%");
    assert(Cam.step(s.cam[Shell.pages.indexOf(s.page)], true) == 1500,
      "zoom in raises the display scale to the next rung");
    assert(Cam.step(s.cam[Shell.pages.indexOf(s.page)], false) == 667,
      "zoom out lowers the display scale to the previous rung");
    assert(Cam.step({x: 0, y: 0, z: 6401}, true) == Cam.Z_MAX,
      "zoom does not step past the ceiling");
    assert(Cam.step({x: 0, y: 0, z: 99}, false) == Cam.Z_MIN,
      "zoom does not step past the floor");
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
        case SCheckout(_): rt;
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
    // The golden document names no clock, so the ruler keeps its marks and
    // carries no value: a time reading with no clock behind it would be a
    // number that is not true of anything.
    var ticks = Shell.ruler(rt);
    assert(ticks.length == 5, "the ruler carries five ticks");
    for (t in ticks)
      assert(t == "", 'the ruler read "$t" from a document naming no clock');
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

  // The clock corpus document: two cells, one of them named as the clock, and
  // one edge sourcing the text part from it. The one fixture in the tree that
  // carries motion, so it is what proves the Timeline reads a document at all.
  static function clockRt(): Rt {
    return Eval.init(switch Parse.parseApp(haxe.Resource.getString("clock")) {
      case PApp(a): a;
      case PRefusal(r): throw 'the clock document refused: ${r.render()}';
    });
  }

  // The Timeline is a rendering of the document, never a scale drawn beside
  // it: its rows are the parts the clock feeds and its leading mark is the
  // clock cell's value now. Two surfaces, one derivation — the chrome read
  // here and the panel read in Project must agree part for part.
  static function time() {
    var rt = clockRt();
    var rows = Shell.tracks(rt);
    assert(rows.length == 1,
      'the clock document feeds one part, the Timeline drew ${rows.length} rows');
    assert(rows[0] == "Label", 'the moving part reads "${rows[0]}", not its kind');
    var mirror = [for (t in Project.tracks(rt)) t.name];
    assert(Std.string(rows) == Std.string(mirror),
      "the Timeline and the motion panel disagree over the same document");

    var ticks = Shell.ruler(rt);
    assert(ticks.length == 5, "the ruler carries five ticks");
    // Read off the document rather than typed here: the leading mark is the
    // clock cell's value now, so a fixture whose start value changes moves
    // the ruler with it instead of turning this assert into a literal.
    var now = switch Eval.cellVal(rt, rt.app.clock) { case VInt(i): i; case _: -1; };
    assert(ticks[0] == '$now ms',
      'the ruler leads with "${ticks[0]}", not the clock cell\'s value "$now ms"');
    assert(Std.string(ticks) == Std.string(Project.ruler(rt)),
      "the ruler and the motion panel disagree over the same clock");

    // The dock the rows stand in. Its height is a session value on the one
    // copy path, bounded by the token pair, so a drag can shrink the region
    // and can never close it — a dock nobody can reopen is a lost surface.
    var u = Tok.unit();
    assert(Shell.tlTok("min") > 0, "the timeline floor is not a height");
    assert(Shell.tlTok("max") > Shell.tlTok("min"), "the timeline ceiling is under its floor");
    assert(Shell.tlTok("min") % u == 0 && Shell.tlTok("max") % u == 0,
      "the timeline bounds are off the lattice");
    var s = Shell.start();
    assert(s.tl == Shell.tlTok("min"), "the timeline dock opens off its token floor");
    assert(Shell.resizeT(s, 0).tl == Shell.tlTok("min"),
      "a drag past the floor closed the timeline dock");
    assert(Shell.resizeT(s, 9000).tl == Shell.tlTok("max"),
      "a drag past the ceiling grew the timeline dock without bound");
    assert(s.tl == Shell.tlTok("min"), "resizing wrote back into the previous state");
    var grown = Shell.resizeT(s, Shell.tlTok("min") + u);
    assert(Shell.go(grown, PDesign).tl == grown.tl,
      "the timeline height did not survive a page switch");
    assert(Shell.chrome.indexOf("Track") >= 0, "Track is not in the chrome string set");
    verbs();

    // A document naming no clock keeps the ruler and the column and carries
    // no rows: the empty region is the structure, not a sentence about it.
    var still = Eval.init(Golden.doc());
    assert(Shell.tracks(still).length == 0,
      "a document with no clock drew a Timeline row");
    assert(Shell.ruler(still).length == 5,
      "a document with no clock lost the ruler's marks");
  }

  // Playback read as a value. The toolbar control is one rendering of it, so
  // what a press does is provable with no browser: the session opens stopped,
  // a press starts it, a second press stops it, and neither press writes back
  // into the state it was read from or moves the page.
  static function verbs() {
    var s = Shell.start();
    assert(!s.playing, "the workspace opens with time already running");

    var on = Shell.play(s);
    assert(on.playing, "the play verb did not start time");
    assert(!s.playing, "starting time wrote back into the previous state");
    assert(on.page == s.page, "the play verb switched the page");

    var off = Shell.play(on);
    assert(!off.playing, "a second press did not stop time");
    assert(on.playing, "stopping time wrote back into the previous state");

    // The field is on the one copy path, so it survives a page switch. A
    // literal that dropped it would leave Motion stopped on every visit.
    assert(Shell.go(on, PDesign).playing, "playback did not survive a page switch");
    assert(Shell.go(Shell.go(on, PDesign), PMotion).playing,
      "playback did not survive the round trip");

    // The command exists only where a clock does: the registry is derived
    // from the document, so a document with no time to run loses the toolbar
    // control, the menu row and the palette entry in one act.
    var was = Shell.hasClock;
    Shell.hasClock = false;
    for (c in Shell.table()) assert(c.name != "Play", "Play stands with no clock to run");
    Shell.hasClock = true;
    var n = 0;
    for (c in Shell.table()) if (c.name == "Play") n++;
    assert(n == 1, 'the clock document puts Play on the table $n times');
    Shell.hasClock = was;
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

  // One command, one home per surface. A name the toolbar or the rail draws
  // twice is two controls carrying one act — the interface saying the same
  // thing in two places on one bar, and the second one is the control that
  // stands over whatever it lands on. Read off the declaration the page is
  // built from, so a duplicate is refused before a browser draws it.
  //
  // Two surfaces are two homes and legal: `Publish` stands in the toolbar and
  // in the rail by the workspace spec, which is why this counts per surface
  // rather than over the whole face.
  static function surfaces() {
    var seen: Array<String> = [];
    for (p in Shell.pages) {
      for (peek in [true, false]) {
        for (b in [BNone, BWait(0), BHold(Golden.doc())]) {
          var bar = Shell.toolbar(p, peek, b);
          var d = Shell.dupes(bar);
          assert(d.length == 0,
            '${Shell.pageName(p)} draws ${d.join(", ")} twice on one bar');
          for (n in bar) {
            law(n);
            if (seen.indexOf(n) < 0) seen.push(n);
          }
        }
      }
    }
    assert(Shell.dupes(Shell.railbar()).length == 0, "the rail draws one command twice");
    for (n in Shell.railbar()) law(n);

    // Every control on the bar is a command the registry holds, or one of the
    // two values it carries. A control off the registry is a control the
    // palette, the menu and the chord cannot reach.
    var vals = ["Device", "Render", "Zoom"];
    for (n in seen) {
      if (vals.indexOf(n) >= 0) continue;
      var known = false;
      for (c in Shell.table(BNone)) if (c.name == n) known = true;
      for (c in Shell.table(BHold(Golden.doc()))) if (c.name == n) known = true;
      for (p in Shell.pages) for (q in Shell.panes(p)) if (q == n) known = true;
      assert(known, 'the toolbar draws "$n", which no registry row names');
    }

    // The screen is a surface too. The toolbar and the rail stand in front of
    // a person at the same moment, so a command with a home in each is one act
    // offered twice in one field. `Publish` is the single pair the workspace
    // spec names, so it is the one word this count allows — a third rendering
    // of it, or any other doubled name, still fails here.
    for (p in Shell.pages) {
      for (peek in [true, false]) {
        for (b in [BNone, BWait(0), BHold(Golden.doc())]) {
          var face = Shell.face(p, peek, b);
          var d = Shell.dupes(face);
          assert(d.length == 1 && d[0] == Shell.PUB,
            '${Shell.pageName(p)} puts ${d.join(", ")} on screen twice');
          var pubs = 0;
          for (n in face) if (n == Shell.PUB) pubs++;
          assert(pubs == 2, '${Shell.pageName(p)} gives Publish $pubs homes, not two');
        }
      }
    }

    // The check is real: a bar with a name in it twice is named as such.
    assert(Shell.dupes(["Publish", "Rulers", "Publish"]).join(",") == "Publish",
      "a bar holding one command twice passed the count");
    assert(Shell.dupes(["Publish", "Rulers"]).length == 0,
      "a bar with no repeat was counted as one");
  }

  // The native menu bar is the command registry read a second way. What is
  // proved here is that the second reading loses nothing: every command lands
  // in exactly one menu, under a title that is legal chrome.
  static function bar() {
    var cs = Shell.table();
    var seen: Array<String> = [];
    for (g in Shell.menu()) {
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
    assert(Shell.score("", "Design") == 0, "an empty query refuses a row");
    // Every row here is a real command, so the sample cannot name a title the
    // registry has stopped carrying. The looser match is written first, so an
    // unsorted sift would return it first.
    var some = [
      {name: "Preview", key: "", menu: "View"}, {name: "Redo", key: "⌘⇧z", menu: "Edit"},
      {name: "Insert", key: "", menu: "Edit"}, {name: "Publish", key: "", menu: "File"}
    ];
    for (r in some) assert(named(r.name), 'the sample names "${r.name}", which is off the table');
    var rank = Shell.sift("re", some);
    assert(rank.length == 2, '"re" leaves ${rank.length} rows standing, not 2');
    assert(rank[0].name == "Redo" && rank[1].name == "Preview",
      '"re" does not rank the tighter whole match first');
    var even = Shell.sift("p", some);
    assert(even.length == 2 && even[0].name == "Preview" && even[1].name == "Publish",
      "rows of equal rank did not keep their registry order");
    // The palette reads the phase's own table, so what it can reach is what the
    // page can do — checked in every phase rather than in the resting one only.
    for (b in [BNone, BWait(0), BHold(Golden.doc())]) {
      var cs = Shell.table(b);
      assert(Shell.sift("", cs).length == cs.length, "an empty query drops rows from the table");
      var hit = Shell.sift("re", cs);
      for (i in 1...hit.length)
        assert(Shell.score("re", hit[i - 1].name) <= Shell.score("re", hit[i].name),
          "the ranked rows are out of order");
      for (c in hit) assert(Shell.score("re", c.name) >= 0, 'sift kept "${c.name}", which "re" refuses');
      for (c in cs) if (Shell.score("re", c.name) >= 0) {
        var stood = false;
        for (h in hit) if (h.name == c.name) stood = true;
        assert(stood, 'sift dropped "${c.name}", which "re" ranks');
      }
    }
  }

  // The keymap is the table's own `key` column, not a second list beside it —
  // so what is gated here is that the one column is a legal chord grammar, that
  // no keystroke has two answers, and that the three conventions the face is
  // written to actually hold.
  static function bindings() {
    var grammar = ~/^([a-z0-9=\-%]|⇧[a-z0-9]|⌘⇧[a-z0-9])$/;
    for (b in [BNone, BWait(0), BHold(Golden.doc())]) {
      var cs = Shell.table(b);
      var seen: Array<String> = [];
      for (c in cs) {
        if (c.key == "") continue;
        assert(grammar.match(c.key), 'the chord "${c.key}" on "${c.name}" is off the chord grammar');
        assert(seen.indexOf(c.key) < 0, 'the chord "${c.key}" is claimed twice, second by "${c.name}"');
        seen.push(c.key);
        var n = 0;
        for (d in cs) if (d.name == c.name) n++;
        assert(n == 1, 'the chord "${c.key}" aims at "${c.name}", which the table holds $n times');
      }
    }
    // The three conventions. Read off the table so a rebind moves the face and
    // this assertion together rather than leaving one behind.
    var key = function(n: String) { for (c in Shell.table()) if (c.name == n) return c.key; return "?"; };
    for (p in Shell.pages)
      assert(key(Shell.pageName(p)) == Std.string(Shell.pages.indexOf(p) + 1),
        'the ${Shell.pageName(p)} page is not on its ⌘ number, got "${key(Shell.pageName(p))}"');
    assert(key("Commands") == "k", 'the palette is not on ⌘K, got "${key("Commands")}"');
    assert(key("Undo") == "z" && key("Redo") == "⌘⇧z",
      "undo and redo are not on the macOS pair");
    // The palette is the one command that must survive every phase: it is how a
    // person reaches the acts the toolbar dropped, so a phase that loses it is
    // a keystroke that dies exactly when the registry got smaller.
    for (b in [BNone, BWait(0), BHold(Golden.doc())]) {
      var n = 0;
      for (c in Shell.table(b)) if (c.name == "Commands") n++;
      assert(n == 1, 'the phase carries the palette $n times');
    }
  }

  // Every viewport act is one registry entry, so its chord, its menu item and
  // its palette row are three renderings of one command rather than three
  // lists that can disagree. A canvas that grows a second `Fit` for the
  // toolbar is the defect this counts.
  static function viewport() {
    var cs = Shell.table();
    for (n in ["Pan", "Zoom In", "Zoom Out", "Fit", "100%", "Zoom Selection"]) {
      var seen = 0;
      for (c in cs) if (c.name == n) seen++;
      assert(seen == 1, 'the viewport act "$n" appears $seen times in the registry');
      assert(Shell.chrome.indexOf(n) >= 0, 'the viewport act "$n" is not in the chrome set');
      assert(n.length <= 32, 'the chrome string "$n" is over 32 characters');
    }
    // The chords the platform puts these on, read off the one table.
    var key = function(n: String) { for (c in cs) if (c.name == n) return c.key; return "?"; };
    assert(key("100%") == "0", '100% is on ⌘0, got "${key("100%")}"');
    assert(key("Fit") == "⇧1", 'Fit is on ⇧1, got "${key("Fit")}"');
    assert(key("Zoom Selection") == "⇧2", 'Zoom Selection is on ⇧2, got "${key("Zoom Selection")}"');
    assert(key("Zoom In") == "=" && key("Zoom Out") == "-", "the two zooms keep their chords");
    // No two commands answer the same chord: a duplicate makes one of them
    // unreachable from the keyboard, silently.
    var taken: Array<String> = [];
    for (c in cs) if (c.key != "") {
      assert(taken.indexOf(c.key) < 0, 'the chord "${c.key}" is claimed twice, second by "${c.name}"');
      taken.push(c.key);
    }

    // 100% is the known place, computed rather than remembered.
    var o = Cam.one();
    assert(o.x == 0 && o.y == 0 && o.z == Cam.Z_ONE, '100% is 1:1 at the region origin, got $o');

    // Fit on an empty document is inert: there is nothing to frame, so the
    // camera does not move and nothing is refused.
    assert(Project.extent([], 0, 0) == null, "an empty document has no extent to fit");
  }

  // The bands read the scene. Every number they carry is an absolute multiple
  // of the step, so a pan slides the numbers past the edge rather than
  // renumbering them — which is what makes a ruler a value display.
  static function rulers() {
    var u = Backend.Tok.unit();
    assert(Shell.labStep(Cam.Z_ONE) == u * 10, "at 1:1 a number stands at every tenth cell");
    assert(Shell.labStep(500) == u * 10, "half scale is still the tenth cell");
    assert(Shell.labStep(499) == u * 50, "below half scale the number falls back to the fiftieth");
    assert(Shell.labStep(Cam.Z_MIN) == u * 50, "the bottom of the range keeps the fiftieth");
    assert(Shell.band() == 24, 'the band is one chrome row, got ${Shell.band()}');

    // The scenario's own case: the camera panned so a labelled multiple sits
    // at the region's edge, and the leftmost number reads it.
    var s10 = Shell.labStep(Cam.Z_ONE);
    var edge = s10 * 2;
    var c: Cam = {x: -edge, y: 0, z: Cam.Z_ONE};
    var ls = Shell.labels(c, 800, false);
    assert(ls.length > 0, "a band 800 wide at 1:1 carries numbers");
    assert(ls[0].at == edge, 'the leftmost number reads the scene at the edge, got ${ls[0].at}');
    assert(ls[0].px == 0, 'the leftmost number stands at the edge, got ${ls[0].px}');

    // The general law, over every rung and several pans: the first number is
    // the first multiple of the step at or after the edge, every number is a
    // multiple, they ascend, they stand inside the band, and each one's offset
    // is exactly where the camera puts its own value.
    for (z in Cam.LADDER) for (p in [-1000, -137, 0, 91, 640]) {
      var cc: Cam = {x: p, y: p, z: z};
      for (vert in [false, true]) {
        var st = Shell.labStep(z);
        var ed = vert ? Cam.scene(cc, 0, 0).y : Cam.scene(cc, 0, 0).x;
        var out = Shell.labels(cc, 800, vert);
        assert(out.length > 0, 'z=$z pan=$p vert=$vert: the band carries no number');
        if (out.length > 0) {
          assert(out[0].at % st == 0, 'z=$z: the first number ${out[0].at} is off the step $st');
          assert(out[0].at >= ed && out[0].at - st < ed,
            'z=$z pan=$p: ${out[0].at} is not the first multiple at or after the edge $ed');
        }
        var prev = -1;
        for (i in 0...out.length) {
          var l = out[i];
          assert(l.at % st == 0, 'z=$z: the number ${l.at} is off the step $st');
          assert(i == 0 || l.at == prev + st, 'z=$z: the numbers skip a step at ${l.at}');
          assert(l.px >= 0 && l.px <= 800, 'z=$z: the number ${l.at} stands outside the band at ${l.px}');
          var put = vert ? Cam.screen(cc, 0, l.at).y : Cam.screen(cc, l.at, 0).x;
          assert(l.px == put, 'z=$z: the number ${l.at} is drawn at ${l.px}, the camera puts it at $put');
          prev = l.at;
        }
      }
    }
    // A band with no length carries nothing, rather than one number at zero.
    assert(Shell.labels(Cam.one(), 0, false).length == 0, "a band of no length carries no number");
  }

  // A guide is session state in scene units: the camera moves over it, and its
  // stored value never moves.
  static function guides() {
    var s = Shell.start();
    for (g in s.guides) assert(g.length == 0, "a new session carries no guide");
    assert(s.rules, "the bands stand on a new session");

    var one = Shell.guide(s, PDesign, {vert: true, at: 64});
    assert(one.guides[0].length == 1 && one.guides[0][0].at == 64,
      "a guide is placed at the scene value it was dragged to");
    assert(s.guides[0].length == 0, "placing a guide leaves the prior state alone");
    assert(one.guides[1].length == 0, "a guide stands on the page it was placed on");

    // The value survives every camera the range can hold; only its drawn place
    // moves, which is the whole point of storing the scene coordinate.
    var moved = false;
    for (z in Cam.LADDER) {
      var c: Cam = {x: -300, y: 17, z: z};
      assert(one.guides[0][0].at == 64, "a guide's stored value moves with the camera");
      if (Cam.screen(c, 64, 0).x != 64) moved = true;
    }
    assert(moved, "the guide is drawn where the camera puts it");

    var back = Shell.unguide(one, PDesign, 0);
    assert(back.guides[0].length == 0, "a guide dropped on its band is gone");
    assert(one.guides[0].length == 1, "removing a guide leaves the prior state alone");
    assert(Shell.unguide(back, PDesign, 0).guides[0].length == 0,
      "removing a guide that is not there removes nothing");

    var off = Shell.ruled(one, false);
    assert(!off.rules && Shell.ruled(off, true).rules, "the bands toggle and come back");
    assert(off.guides[0].length == 1, "hiding the bands keeps the guides");
    assert(Std.string(Shell.ruled(Shell.ruled(one, false), true).guides)
      == Std.string(one.guides), "the band round trip returns the same guides");
  }

  // Align is a computed command over a parameter the document already carries,
  // so the registry row, the word and the value are one list.
  static function alignment() {
    var cs = Shell.table();
    var words = ["Align Left", "Align Center", "Align Right",
                 "Align Top", "Align Middle", "Align Bottom"];
    assert(Shell.aligns().length == 6, "there are six align acts");
    for (n in words.concat(["Rulers"])) {
      var seen = 0;
      for (c in cs) if (c.name == n) seen++;
      assert(seen == 1, 'the act "$n" appears $seen times in the registry');
      assert(Shell.chrome.indexOf(n) >= 0, 'the act "$n" is not in the chrome set');
      assert(n.length <= 32, 'the chrome string "$n" is over 32 characters');
      assert(n.split(" ").length <= 2, 'the command "$n" is over two words');
    }
    for (a in Shell.aligns())
      assert(words.indexOf(a.w) >= 0, 'the act list carries "${a.w}", which the registry does not');
    // The value each act writes is a value the document's own scale holds: a
    // word this list invented would be refused at the commit seam.
    for (a in Shell.aligns()) {
      var v = kernel.scale.Scale.readAlign(a.v);
      assert(v != null && kernel.scale.Scale.alignName(v) == a.v,
        'the align act "${a.w}" writes "${a.v}", which is not on the scale');
    }
    // Three acts cross a column and three cross a row, so every container
    // shape has a full set.
    var col = 0;
    for (a in Shell.aligns()) if (a.col) col++;
    assert(col == 3, 'three acts cross a column, got $col');

    // The container a part stands in is what an align act writes.
    var app = Golden.doc();
    var kid = null;
    switch app.root.k {
      case NStack(_, _, ks): kid = ks[0].id;
      case _: {}
    }
    assert(kid != null, "the golden document's root holds a part");
    if (kid != null) {
      var o = Shell.owner(app, kid);
      assert(o != null && (o.id : String) == (app.root.id : String),
        "a part's container is the stack that holds it");
    }
    assert(Shell.owner(app, app.root.id) == null, "the root stands in no container");
    assert(Shell.owner(app, (("nope" : NodeId))) == null, "a part the document has not got has no container");
  }

  // The command registry is one table keyed by id, rendered per page. This is the
  // proof the seam carries: ids are unique and shaped like `a.b`, every name is
  // legal chrome, each page carries its panels' commands, and the page verbs are
  // exclusive to the page that owns them.
  static function registry() {
    var all: Array<String> = [];
    for (p in Shell.pages) {
      var cs = Shell.commands(p);
      assert(cs.length > 0, 'the $p registry is empty');
      for (c in cs) {
        if (all.indexOf(c.id) < 0) all.push(c.id);
        var seg = c.id.split(".");
        assert(seg.length >= 1 && seg.length <= 2, 'the id "${c.id}" is not one or two segments');
        for (s in seg)
          assert(s == s.toLowerCase() && s.indexOf("-") < 0 && s.length > 0,
            'the id "${c.id}" carries a capital, a hyphen, or an empty segment');
        assert(Shell.chrome.indexOf(c.name) >= 0, 'the name "${c.name}" is not in the chrome set');
        law(c.name);
      }
      for (pn in Shell.panes(p)) {
        var id = "panel." + pn.toLowerCase();
        var hit = false;
        for (c in cs) if (c.id == id) hit = true;
        assert(hit, 'the $p registry carries no "$id" command');
      }
    }
    var logic = Shell.commands(PLogic);
    for (c in logic) assert(c.id != "insert", 'insert leaked onto the Logic page');
    var design = Shell.commands(PDesign);
    var designHasInsert = false;
    for (c in design) if (c.id == "insert") designHasInsert = true;
    assert(designHasInsert, 'insert is missing from the Design page');
    // The universal table is page-scoped for panels, so the true set is the
    // de-duped union of the per-page phase lists — the same derivation the
    // palette, rail and chord dispatch read.
    var uni: Array<String> = [];
    for (pg in Shell.pages)
      for (c in Shell.phaseCommands(null, pg))
        if (uni.indexOf(c.id) < 0) uni.push(c.id);
    assert(all.length == uni.length, 'the per-page union has ${all.length} ids, the universal set has ${uni.length}');
  }

  // Every declared box on every page's screen, as one string. The dump is what
  // D68 is asserted on: take it, move the state, take it again.
  static function dump(s: St): String {
    var out: Array<String> = [];
    for (p in Shell.pages)
      for (n in Shell.face(p, s.peek, s.bid))
        out.push(Shell.pageName(p) + "/" + n + "=" + Shell.slot(n));
    return out.join("|");
  }

  // D68 — space is conserved. The device preset is the one control on the bar
  // whose word changes with the state, so it is the only place the bar can
  // re-lay itself out. Dump every box, walk the preset through its whole
  // scale, dump again: the word moved and not one box did. The third leg is
  // the defect the owner photographed — a box that does not clear the word it
  // holds shows that word from its tail, which is `esktop`.
  static function conserved() {
    var s = Shell.start();
    var before = dump(s);
    for (d in Shell.devs()) {
      var t = Shell.dev(s, d);
      assert(Shell.says("Device", t) == Shell.cap(d),
        'the preset\'s label does not carry its value at ${Shell.cap(d)}');
      assert(dump(t) == before,
        'D68: the screen re-laid out when the preset became ${Shell.cap(d)}');
      assert(Shell.slot("Device") >= Shell.pickWidth([d]),
        'D68.1: "${Shell.cap(d)}" does not fit the box the bar gives the preset');
    }
    // A command's word is its own name, and its box is the token control box —
    // neither reads the state, which is the same law from the other side.
    for (n in ["Rulers", "Publish", "Insert"]) {
      assert(Shell.says(n, s) == n, '"$n" draws a word that is not its name');
      assert(Shell.slot(n) == Tok.wb("ctl"), '"$n" takes a box off the control scale');
    }
    var u = Tok.unit();
    assert(Shell.slot("Device") % u == 0 && Shell.slot("Zoom") % u == 0,
      "a pick's box is off the lattice");
  }

  // The frame rendering is a closed value on St — `device` (bezel) or `screen`
  // (hairline) — and it obeys the same D68 law the device preset does: toggling
  // the rendering leaves every other region's box byte-identical, the label
  // names the rendering in force, and the device preset survives the round trip.
  static function rendered() {
    var s = Shell.start();
    var before = dump(s);
    for (r in Shell.renders()) {
      var t = Shell.rend(s, r);
      assert(Shell.says("Render", t) == Shell.cap(r),
        'the rendering\'s label does not carry its value at ${Shell.cap(r)}');
      assert(dump(t) == before,
        'D68: the screen re-laid out when the rendering became ${Shell.cap(r)}');
      assert(Shell.slot("Render") >= Shell.pickWidth([r]),
        'D68.1: "${Shell.cap(r)}" does not fit the box the bar gives the rendering');
      assert(t.frame == s.frame,
        'the device preset did not survive the rendering round trip at ${Shell.cap(r)}');
    }
    assert(Shell.slot("Render") % Tok.unit() == 0,
      "the rendering pick's box is off the lattice");
  }

  // A pick commits in one gesture over a closed scale, and every value it can
  // land on is a command the registry holds — a control that renders and
  // dispatches nothing is the thing D44 refuses.
  static function named(cmd: String): Bool {
    for (c in Shell.table(BNone)) if (c.name == cmd) return true;
    return false;
  }

  static function picks() {
    var ds = Shell.devs();
    for (d in ds) {
      var n = Shell.next(ds, d);
      assert(ds.indexOf(n) >= 0, 'the preset stepped off its own scale at $d');
      assert(n != d, 'the preset did not move at $d');
      assert(named(Shell.cap(n)), 'the preset can land on $n, which no command names');
      var back = d;
      for (_ in 0...ds.length) back = Shell.next(ds, back);
      assert(back == d, 'walking the scale once did not come back to $d');
    }
    for (t in Shell.stacks())
      assert(named(Shell.cap(Shell.next(Shell.stacks(), t))),
        'the target pick can land past $t, where no command stands');
    // Totality: a value the scale has not got is a valid input, not an error.
    assert(Shell.next(ds, "nope") == ds[0], "an off-scale value did not land on the scale");
    assert(Shell.next([], "nope") == "nope", "an empty scale moved");
    // The box is the scale's, never the value's: the whole scale takes exactly
    // the box its widest word alone would take.
    var wide = ds[0];
    for (d in ds) if (d.length > wide.length) wide = d;
    assert(Shell.pickWidth(ds) == Shell.pickWidth([wide]),
      "the pick's box is not sized by the widest word its scale can hold");
    assert(Shell.pickWidth(ds) > Shell.pickWidth(["a"]),
      "the pick's box ignored the words on its scale");
  }

  // No host widget draws chrome. A native `select` brings the platform's own
  // type, pad and arrow and takes no floor on a flex row, so it is the one
  // element that cannot be held to the density scale — the source is read and
  // refused rather than the rendering inspected.
  static function hostless() {
    assert(sys.FileSystem.exists("ui"), "the gate is not standing at the tree root");
    // One deferral, named rather than hidden: `HarnessEdit` is the editor
    // gate's driver, it still reaches for a native select, and it is outside
    // the write set of the seat that drew the picks (tandem batch 12). A
    // deferral that is not printed is a weakened gate, so it is printed.
    var defer = ["HarnessEdit.hx"];
    var bad = 0;
    var held = 0;
    for (f in sys.FileSystem.readDirectory("ui")) {
      if (f.substr(-3) != ".hx") continue;
      var src = sys.io.File.getContent("ui/" + f);
      for (lit in ["\"select\"", "createSelectElement", "createOptionElement"]) {
        if (src.indexOf(lit) < 0) continue;
        if (defer.indexOf(f) >= 0) { held++; continue; }
        bad++;
        assert(false, 'ui/$f creates a host widget with $lit');
      }
    }
    assert(bad == 0, "the chrome draws a native select");
    if (held > 0)
      Sys.println("NOT PROVEN: ui/HarnessEdit.hx still creates a native select");
    for (f in defer)
      assert(sys.FileSystem.exists("ui/" + f), 'the deferral names ui/$f, which is not there');
    // The check is real: the literal it looks for is one the tree could carry.
    assert("var s = el(\"select\", \"ctl\");".indexOf("\"select\"") >= 0,
      "the host-widget scan cannot see a select it is given");
  }

  // One section, the shape the golem answers with: a root stack and one text.
  // Bytes rather than a built value, so the candidate reaches the weld the way
  // a real answer does — through both gates, never handed in as a struct.
  static function sect(id: String, kid: String): App {
    return switch Parse.parseApp(
      '{"cells":[],"edges":[],"root":{"dir":"v","gap":"within-group","id":"$id",'
      + '"k":"stack","kids":[{"content":"Studio","id":"$kid","k":"text","pos":"a0"}]},"v":0}') {
      case PApp(a): a;
      case PRefusal(_): null;
    };
  }

  // The ids of the root's kids, in the order the document holds them.
  static function kidIds(app: App): Array<String> {
    return switch app.root.k {
      case NStack(_, _, ks) | NEach(_, ks) | NGrid(_, _, ks) | NScreen(_, ks):
        [for (e in ks) (e.id : String)];
      case _: [];
    }
  }

  // The accept as the strip runs it, with the page taken out: weld, remount,
  // one step. `keep` adds only the record and the redraw around this, so a
  // refusal here is the refusal the status strip shows and the phase it leaves
  // holding is the phase the page leaves holding.
  static function accept(h: ui.Hist.Hist, rt: Rt, guest: App)
      : {h: ui.Hist.Hist, rt: Rt, no: Null<Refusal>} {
    return switch Shell.join(rt.app, guest) {
      case PRefusal(r): {h: h, rt: rt, no: r};
      case PApp(doc): switch ui.Hist.Doc.morph(rt, doc) {
        case SOk(next): {h: ui.Hist.Doc.step(h, next, "golem"), rt: next, no: null};
        case SCheckout(_): {h: h, rt: rt, no: null};
        case SRefusal(r): {h: h, rt: rt, no: r};
      }
    };
  }

  // Accept joins the golem's section to the standing document instead of
  // replacing it. What is proven here is the shell's use of the weld — where
  // the section lands, what the ledger records for it, and what a collision
  // leaves behind.
  static function sections() {
    var rt = Eval.init(Golden.doc());
    var before = Ser.serializeApp(rt.app);
    var was = kidIds(rt.app);
    var foot = sect("foot", "mark");
    assert(foot != null, "the section fixture does not parse");

    // (a) The weld is the two gates' own verdict, and the section lands last
    // among the root's kids with the document it landed on still standing.
    switch Shell.join(rt.app, foot) {
      case PRefusal(r): assert(false, 'a clean section is refused: ${r.render()}');
      case PApp(doc):
        assert(doc.root.id == rt.app.root.id, "the weld replaced the host root");
        assert(kidIds(doc).length == was.length + 1, "the weld did not add one kid");
        assert(kidIds(doc)[kidIds(doc).length - 1] == "foot",
          "the section did not land last among the root's kids");
        for (k in was) assert(kidIds(doc).indexOf(k) >= 0, 'the weld dropped the kid "$k"');
        assert(Parse.parseApp(Ser.serializeApp(doc)).match(PApp(_)),
          "the welded document does not pass the two gates");
    }
    assert(Ser.serializeApp(rt.app) == before, "the weld mutated the standing document");

    // (b) Exactly one op reaches the ledger, and the undo of that one op
    // returns the document byte-for-byte to what it was before the accept.
    var h = ui.Hist.Doc.start(rt);
    var v1 = h.versions.length;
    var o1 = h.ops.length;
    var a = accept(h, rt, foot);
    assert(a.no == null, "the accept refused a clean section");
    assert(a.h.versions.length == v1 + 1, "the accept did not commit one version");
    assert(a.h.ops.length == o1 + 1, "the accept did not commit exactly one op");
    assert(kidIds(a.rt.app)[kidIds(a.rt.app).length - 1] == "foot",
      "the accepted section is not last among the root's kids");
    var back = ui.Hist.Doc.undo(a.h);
    switch ui.Hist.Doc.restore(a.rt, back.cur) {
      case SCheckout(_): assert(false, 'the undo of an accept is a checkout');
      case SRefusal(r): assert(false, 'the undo of an accept is refused: ${r.render()}');
      case SOk(pre):
        assert(Ser.serializeApp(pre.app) == before,
          "undo did not return the document to its pre-weld bytes");
    }

    // Four accepts in ask order: four kids in that order and four versions,
    // one per section and never two.
    var many = ui.Hist.Doc.start(rt);
    var art = rt;
    var ask = ["hero", "feat", "price", "foot"];
    for (i in 0...ask.length) {
      var step = accept(many, art, sect(ask[i], "m" + i));
      assert(step.no == null, 'the accept refused the section "${ask[i]}"');
      many = step.h;
      art = step.rt;
    }
    assert(many.versions.length == 4, 'four accepts left ${many.versions.length} versions');
    assert(many.ops.length == 4, 'four accepts left ${many.ops.length} ops');
    assert(kidIds(art.app).join(",") == was.concat(ask).join(","),
      'four accepts left the kids ${kidIds(art.app)}, not the ask order');

    // (c) A colliding section is refused in the kernel's own words, and the
    // refusal leaves the document and the ledger exactly as they were: no
    // partial application, no second op, and the proposal still standing.
    var stood = Ser.serializeApp(a.rt.app);
    var again = accept(a.h, a.rt, sect("foot", "again"));
    assert(again.no != null, "a section colliding on its root id is accepted");
    var word = again.no == null ? "" : again.no.render();
    assert(word.indexOf('node "foot" exists in both') >= 0,
      'the refusal is a paraphrase, not the kernel\'s: $word');
    assert(again.no != null && again.no.gate == G2Graph,
      "the weld refusal does not carry the graph gate");
    assert(again.h.versions.length == a.h.versions.length
      && again.h.ops.length == a.h.ops.length, "a refused weld reached the ledger");
    assert(Ser.serializeApp(again.rt.app) == stood, "a refused weld moved the document");

    // The collision is named by the kernel's own walk, so a cell it names is
    // reported as a cell rather than folded into one sentence for everything.
    var cell = switch Parse.parseApp(
      '{"cells":[{"id":"count","init":0,"ty":"int"}],"edges":[],"root":{"dir":"v",'
      + '"gap":"within-group","id":"side","k":"stack","kids":[{"content":"Studio",'
      + '"id":"note","k":"text","pos":"a0"}]},"v":0}') {
      case PApp(x): x;
      case PRefusal(_): null;
    };
    assert(cell != null, "the colliding-cell fixture does not parse");
    switch Shell.join(rt.app, cell) {
      case PApp(_): assert(false, "a section redeclaring a cell is accepted");
      case PRefusal(r): assert(r.render().indexOf('cell "count" exists in both') >= 0,
        'the cell collision is not named by the kernel: ${r.render()}');
    }
  }

  // The code pane is the selection rendered as source. What is proved here is
  // the text: a node names its own emitted fragment — the same walk the file
  // it came from uses, scoped to that node — never the whole file, a part's
  // fragment is its own and not its siblings', and a button under a repeater
  // reads the row it stands on. The pane's own read (Shell.code) falls back to
  // the project's entry unit the way the inspector falls back to the creation,
  // and a selection the document no longer holds is a fallback, not an error.
  static function codes() {
    var app = Golden.doc();
    var t = kernel.emit.Registry.find("html");
    var k = new kernel.emit.skins.Inline();
    assert(t != null, "the html target is not on the registry");
    var file = kernel.emit.Emit.app(app, t, k);
    var root = kernel.emit.Emit.fragment(app, t, k, app.root.id);
    // The static page's unit is the root's own emission: `file` wraps nothing.
    assert(file == root, "the root's fragment is not the static page's unit");

    var cnt = kernel.emit.Emit.fragment(app, t, k, (("cnt" : NodeId)));
    var inc = kernel.emit.Emit.fragment(app, t, k, (("inc" : NodeId)));
    assert(cnt.indexOf('id="cnt"') >= 0 && cnt.indexOf("inc") < 0,
      'the cnt fragment reads "${cnt}", not its sibling');
    assert(cnt != file && root.indexOf(cnt) >= 0,
      "a part's fragment is the whole file or stands outside its subtree");

    // A component target wraps the body, so the file is more than the root's
    // fragment there; and it renders every control, so the button fragment is
    // a real element — the html row's static page draws nothing for a control
    // that does not navigate, which is the same law from the other side (D44).
    var s = kernel.emit.Registry.find("svelte");
    assert(s != null, "the svelte target is not on the registry");
    var sfile = kernel.emit.Emit.app(app, s, k);
    var sroot = kernel.emit.Emit.fragment(app, s, k, app.root.id);
    assert(sfile != sroot && sfile.indexOf(sroot) >= 0,
      "the component unit is not the root's emission");
    var sb = kernel.emit.Emit.fragment(app, s, k, (("inc" : NodeId)));
    assert(sb.indexOf("onclick={on_inc}") >= 0 && sb.indexOf("cnt") < 0,
      'the inc fragment reads "${sb}", not its sibling');

    // A button under a repeater is a function of the row it was pressed in;
    // the same button in a stack reads no row. The fragment says which, from
    // the node's own nesting.
    var rec = '"of":{"fields":[{"name":"key","ty":"str"},{"name":"label","ty":"str"}],"t":"rec"}';
    var cells = '{"cells":[{"id":"count","init":0,"ty":"int"},'
      + '{"id":"items","init":{"items":[],' + rec + ',"t":"list"},"ty":{'
      + rec + ',"t":"list"}}],"edges":[],';
    var eachDoc = switch Parse.parseApp(cells
      + '"root":{"id":"list","k":"each","kids":[{"act":{"a":"incr","cell":"count"},'
      + '"id":"go","k":"button","label":"Go","pos":"a0"}],"src":"items"},"v":0}') {
      case PApp(a): a;
      case PRefusal(r): throw 'the repeater fixture refused: ${r.render()}';
    };
    var stacked = switch Parse.parseApp(cells
      + '"root":{"dir":"v","gap":"within-group","id":"box","k":"stack",'
      + '"kids":[{"act":{"a":"incr","cell":"count"},"id":"up","k":"button",'
      + '"label":"Up","pos":"a0"}]},"v":0}') {
      case PApp(a): a;
      case PRefusal(r): throw 'the stack fixture refused: ${r.render()}';
    };
    var inRow = kernel.emit.Emit.fragment(eachDoc, s, k, (("go" : NodeId)));
    var plain = kernel.emit.Emit.fragment(stacked, s, k, (("up" : NodeId)));
    assert(inRow.indexOf("onclick={() => on_go(item)}") >= 0,
      'a repeater button reads no row: ${inRow}');
    assert(plain.indexOf("onclick={on_up}") >= 0 && plain.indexOf("item") < 0,
      'a plain button reads a row: ${plain}');

    // The pane's own read: a selection names its fragment, nothing selected
    // names the entry unit, a vanished node falls back, and a stack off the
    // registry renders nothing rather than guessing.
    assert(Shell.code(app, "html", (("cnt" : NodeId))) == cnt,
      "the pane's read of a selected node is not its fragment");
    assert(Shell.code(app, "html", null) == file,
      "the pane's read with nothing selected is not the entry unit");
    assert(Shell.code(app, "html", (("nope" : NodeId))) == file,
      "a selection the document no longer holds falls back to the unit");
    assert(Shell.code(app, "nope", null) == "",
      "a stack off the registry renders text");
    // The seam refuses an unknown id; the pane never reaches it, because the
    // fallback above resolves the node first.
    var threw = false;
    try { kernel.emit.Emit.fragment(app, t, k, (("nope" : NodeId))); }
    catch (_: Dynamic) threw = true;
    assert(threw, "a fragment for a missing node did not refuse");
  }

  // The code pane renders the selection, never the whole file: a node
  // answers the fragment the kernel's own walk emits for it — the element,
  // the coat, the subtree — and anything else answers the creation's unit.
  // A control is dead in a static served page (D44), so the html project
  // honestly carries no button; the component stacks render one. A selection
  // the document no longer holds falls back to the unit, the way the
  // inspector falls back to the creation.
  static function codePane() {
    var a = switch Parse.parseApp(haxe.Resource.getString("counter")) {
      case PApp(a): a;
      case _: throw "the counter fixture refused";
    };
    var whole = Shell.code(a, "html", null);
    assert(whole.length > 0, "the creation answers an entry unit");
    assert(whole.indexOf('id="cnt"') >= 0, "the entry unit holds the document's nodes");
    var text = Shell.code(a, "html", "cnt");
    assert(text != whole && StringTools.startsWith(text, "<p"),
      "a text selection shows its fragment, not the file");
    assert(Shell.code(a, "html", "inc") == "",
      "the static project carries no fragment for a dead control");
    var swhole = Shell.code(a, "svelte", null);
    var frag = Shell.code(a, "svelte", "inc");
    assert(swhole.indexOf("+1") >= 0, "the svelte entry unit holds the button");
    assert(frag != swhole && frag.indexOf("+1") >= 0,
      "a control selection shows its fragment, not the file");
    assert(frag.indexOf("cnt") < 0, "the fragment is the node's own, not its sibling's");
    assert(Shell.code(a, "svelte", "cnt") != frag, "two nodes answer two fragments");
    assert(Shell.code(a, "html", "ghost") == whole,
      "a selection the document does not hold names the creation's unit");
  }
}
