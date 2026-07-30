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
    vocab();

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
}
