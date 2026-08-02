package ui.tests;

import kernel.canonical.*;
import kernel.eval.Eval;
import kernel.ir.Ir;
import kernel.ledger.Ledger;
import ui.Dev;
import ui.Hist;
import ui.Log;

// The instrument over the ledger. `state = fold(ledger)` is proven in
// TestHist; what is proven here is that the number the panel puts beside a
// version means the document — that walking `dist(a,b)` ops from `a` lands
// byte-identically on the fold that names `b`, over a history that forks.
//
// The history every claim is made against: three presses, two undos, then a
// step off the undone head. That fork is what makes the metric laws
// non-trivial — with one straight line, distance is a subtraction of depths
// and every law below holds for the wrong reason.
//
//   root ── v1 ── v2 ── v3      (reachable, and no longer on any branch walk)
//            └─── v4            (head)
//
// The undone history is kept beside it: at that point v1 is the head and v3 is
// the tip the undo walked away from. The fork clears the tip — a step off an
// undone head makes the old branch unreachable by redo — so the two marks are
// asserted on the two histories that actually carry them.
class TestDev {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    ancestry();
    metric();
    lands();
    folded();
    unknown();
    corpus();
    render();
    seam();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // --- the fixture ---------------------------------------------------------

  static function base(): Rt {
    return Eval.init(Golden.doc());
  }

  static function press(rt: Rt): Rt {
    return switch Eval.press(rt, "inc") {
      case SOk(next): next;
      case SRefusal(r): throw 'press refused: ${r.render()}';
    }
  }

  static function set(rt: Rt, n: Int): Rt {
    return switch Eval.pulse(rt, [{cell: "count", val: VInt(n)}]) {
      case SOk(next): next;
      case SRefusal(r): throw r.render();
    }
  }

  // The forked history above, and the four version ids by name.
  static function forked(): {h: Hist, v: Array<String>} {
    var rt = base();
    var h = Doc.start(rt);
    var a = press(rt);   h = Doc.step(h, a, "press");
    var b = press(a);    h = Doc.step(h, b, "press");
    var c = press(b);    h = Doc.step(h, c, "press");
    var v1 = h.versions[0].v;
    var v2 = h.versions[1].v;
    var v3 = h.versions[2].v;
    h = Doc.undo(Doc.undo(h));
    h = Doc.step(h, set(rt, 9), "set");
    var v4 = h.versions[3].v;
    return {h: h, v: [v1, v2, v3, v4]};
  }

  // The same run stopped one step earlier: head at v1, v3 standing as the tip.
  static function undone(): Hist {
    var rt = base();
    var h = Doc.start(rt);
    var a = press(rt);   h = Doc.step(h, a, "press");
    var b = press(a);    h = Doc.step(h, b, "press");
    var c = press(b);    h = Doc.step(h, c, "press");
    return Doc.undo(Doc.undo(h));
  }

  static function bytes(v: JsonValue): String {
    return Canonical.serialize(v);
  }

  // Genesis and every version, which is the set every law below quantifies
  // over — the walk must reach the root, not only the versions.
  static function nodes(f: {h: Hist, v: Array<String>}): Array<String> {
    return [""].concat(f.v);
  }

  // --- ancestry ------------------------------------------------------------

  static function ancestry() {
    var f = forked();
    var h = f.h;
    var v = f.v;
    assert(h.versions.length == 4, 'the fixture is four versions, got ${h.versions.length}');
    assert(h.head == v[3], "the head is the forked step");
    assert(h.tip == "", "the fork left a tip standing that redo cannot reach");
    var u = undone();
    assert(u.head == v[0] && u.tip == v[2], "the undone head does not name the branch it left");

    assert(Dev.depth(h, "") == 0, "genesis is at depth 0");
    assert(Dev.depth(h, v[0]) == 1 && Dev.depth(h, v[2]) == 3,
      "the straight branch is three deep");
    assert(Dev.depth(h, v[3]) == 2, "the fork stands one step off v1");

    assert(Dev.meet(h, v[2], v[3]) == v[0], "the two branches meet at v1");
    assert(Dev.meet(h, v[0], v[2]) == v[0], "an ancestor meets its descendant at itself");
    assert(Dev.meet(h, v[3], "") == "", "a version and genesis meet at genesis");

    var p = Dev.path(h, v[2], v[3]);
    assert(p.down.length == 2 && p.down[0] == v[2] && p.down[1] == v[1],
      "the walk comes down the near version first");
    assert(p.up.length == 1 && p.up[0] == v[3], "the walk goes up one version");
  }

  // --- the metric ----------------------------------------------------------

  static function metric() {
    var f = forked();
    var h = f.h;
    var v = f.v;
    var ns = nodes(f);

    // Counted off the picture, not off the formula: v3 → v2 → v1 → v4 is
    // three ops, and every version in this fixture carries exactly one.
    assert(Dev.dist(h, v[2], v[3]) == 3, 'the cross-branch walk is 3 ops, got ${Dev.dist(h, v[2], v[3])}');
    assert(Dev.dist(h, "", v[2]) == 3, 'genesis to v3 is 3 ops, got ${Dev.dist(h, "", v[2])}');
    assert(Dev.dist(h, "", v[3]) == 2, 'genesis to the head is 2 ops, got ${Dev.dist(h, "", v[3])}');
    assert(Dev.dist(h, v[0], v[3]) == 1, "v1 to the fork is one op");
    for (o in h.ops) assert(o.fwd.length > 0, "a recorded op patches nothing");

    for (a in ns) {
      assert(Dev.dist(h, a, a) == 0, 'a version is not zero from itself: $a');
      for (b in ns) {
        assert(Dev.dist(h, a, b) == Dev.dist(h, b, a), 'the distance is not symmetric: $a $b');
        assert(Dev.dist(h, a, b) >= 0, 'a distance in the ledger went negative: $a $b');
        // Every version this fixture holds carries exactly one op, so two
        // distinct versions are never zero apart. This is the ledger's rule
        // arriving as a metric law: a step that patches nothing writes no
        // version, so no two names can stand for one state by distance.
        assert((Dev.dist(h, a, b) == 0) == (a == b),
          'two distinct versions measured zero apart: $a $b');
        for (c in ns)
          assert(Dev.dist(h, a, c) <= Dev.dist(h, a, b) + Dev.dist(h, b, c),
            'the triangle inequality broke through $b: $a $c');
      }
    }
  }

  // --- the bridge ----------------------------------------------------------

  // The assertion the whole instrument rests on: the number is not a property
  // of the drawing. Applying the ops the walk names to one version's state
  // produces the other version's state, byte for byte, for every ordered pair
  // in the fixture — including both directions across the fork, which is the
  // only pair that exercises the down-leg and the up-leg in one walk.
  static function lands() {
    var f = forked();
    var h = f.h;
    var ns = nodes(f);
    for (a in ns) for (b in ns) {
      var w = Dev.walk(h, a, b);
      var s = Dev.at(h, b);
      assert(w != null && s != null, 'the walk did not reach: $a $b');
      if (w != null && s != null)
        assert(bytes(w) == bytes(s),
          'walking ${Dev.dist(h, a, b)} ops from $a did not land on $b');
    }
  }

  // --- the fold ------------------------------------------------------------

  // The state read back is the fold from genesis, not the incremental state
  // the head carries. Proven by asking for a version that is NOT the head:
  // `cur` cannot answer that question, so a cache substituted here reads the
  // wrong document and this goes red.
  static function folded() {
    var f = forked();
    var h = f.h;
    var v = f.v;

    var rt = base();
    var one = Doc.step(Doc.start(rt), press(rt), "press");
    assert(bytes(Dev.at(h, v[0])) == bytes(one.cur),
      "the state at v1 is not the state one press reaches");

    var head = Ledger.state(h.genesis, h.versions, h.ops, h.head);
    assert(bytes(Dev.at(h, h.head)) == bytes(head.state), "the head reads its own fold");
    assert(bytes(Dev.at(h, "")) == bytes(h.genesis), "genesis reads the genesis state");
    assert(bytes(Dev.at(h, v[2])) != bytes(Dev.at(h, v[3])),
      "the two branches read the same state");

    // The values a person reads off the panel, at a version that is not the
    // head: three presses is 3, the fork is 9.
    var tip = Dev.cells(h, v[2]);
    var at = function(rows: Array<{k: String, v: String}>, k: String) {
      for (r in rows) if (r.k == k) return r.v;
      return "?";
    };
    assert(at(tip, "count") == "3", 'the tip reads ${at(tip, "count")}, not 3');
    assert(at(Dev.cells(h, v[3]), "count") == "9", "the fork does not read its own value");
    assert(at(Dev.cells(h, ""), "count") == "0", "genesis does not read 0");
  }

  // An id the ledger does not hold is unreachable, never zero away and never
  // a state. A `0` here would put a version on the panel that does not exist.
  static function unknown() {
    var f = forked();
    var h = f.h;
    var ghost = "0000000000000000000000000000000000000000000000000000000000000000";
    assert(!Dev.known(h, ghost), "an id off the ledger reads as known");
    assert(Dev.known(h, ""), "genesis reads as unknown");
    assert(Dev.dist(h, ghost, h.head) == -1, "an unknown version measured a distance");
    assert(Dev.dist(h, h.head, ghost) == -1, "an unknown version measured a distance");
    assert(Dev.at(h, ghost) == null, "an unknown version returned a state");
    assert(Dev.walk(h, ghost, h.head) == null, "the walk started nowhere");
    assert(Dev.chain(h, ghost).length == 0, "an unknown version carried an ancestry");
  }

  // --- the corpus ----------------------------------------------------------

  // The refusal is the act no version can hold, so the instrument is the only
  // place it is readable. Its own row, carrying the kernel's own text.
  static function corpus() {
    Log.clock = function() return 0;
    Log.wipe();
    Log.emit(Pointer, "inc");
    Log.emit(Struct, "cells.count", "press");
    Log.emit(Reject, "root.kids", "the grammar refuses this part");
    Log.emit(Accept, "root", null, null, Golem);

    var rows = Dev.acts();
    assert(rows.length == 4, 'four acts, got ${rows.length}');
    assert(rows[0].i == "0" && rows[3].i == "3", "the acts are out of order");
    assert(rows[0].k == "pointer" && rows[2].k == "reject", "an act lost its kind");
    assert(rows[2].p == "the grammar refuses this part",
      'the refusal text did not reach the row: "${rows[2].p}"');
    assert(rows[3].w == "golem" && rows[0].w == "human", "the hand behind an act was lost");
    assert(rows[1].p == "press", "the act that reached the ledger lost its name");

    // A refusal never becomes a version: the corpus and the DAG are two
    // readings of two different things, which is why both are on the panel.
    var f = forked();
    assert(Dev.dag(f.h).length == f.h.versions.length,
      "the DAG rendering dropped a version");
    Log.wipe();
  }

  // --- the face ------------------------------------------------------------

  static function law(s: String) {
    assert(s.length <= 32, 'the string "$s" is over the 32-character ceiling');
    assert(s.indexOf(".") < 0 || s.indexOf("cells.") == 0,
      'the string "$s" is punctuated like prose');
    var low = s.toLowerCase();
    for (w in ["you", "your", "click", "press the", "not built", "yet", "coming"])
      assert(low.indexOf(w) < 0, 'the string "$s" instructs or excuses: "$w"');
  }

  static function render() {
    var f = forked();
    var h = f.h;
    var rows = Dev.dag(h);
    var heads = 0;
    var tips = 0;
    for (r in rows) {
      law(r.v); law(r.par); law(r.n); law(r.d); law(r.at);
      assert(r.v.length == 7, 'a version name is ${r.v.length} characters, not 7');
      assert(r.d != "-1", "a version in the ledger rendered as unreachable");
      if (r.at == "head") heads++;
      if (r.at == "tip") tips++;
    }
    assert(heads == 1, 'the DAG marks $heads heads');
    assert(tips == 0, 'the fork left $tips tips marked on the DAG');

    // The tip mark, on the history that carries one. Two undos put the head
    // back at v1 and leave v3 named — the panel shows the branch the walk came
    // off, which is the whole reason the ledger keeps it.
    var ur = Dev.dag(undone());
    var uh = 0;
    var ut = 0;
    for (r in ur) { if (r.at == "head") uh++; if (r.at == "tip") ut++; }
    assert(uh == 1 && ut == 1, 'the undone DAG marks $uh heads and $ut tips');
    assert(ur[0].at == "head" && ur[2].at == "tip", "the marks landed on the wrong rows");
    assert(ur[2].d == "2", 'the tip stands ${ur[2].d} ops from the undone head, not 2');
    assert(rows[3].d == "0" && rows[2].d == "3",
      'the distance column reads ${rows[2].d} at the tip, not 3');
    assert(Dev.short("") == "root", "genesis has no name on the panel");

    for (c in Dev.cells(h, h.head)) { law(c.k); law(c.v); }

    // A value too long for a row is cut to the ceiling rather than pushing the
    // box it stands in (D68 rule 3).
    Log.wipe();
    Log.emit(Reject, "root", "the grammar refuses this part and keeps refusing it");
    var a = Dev.acts();
    assert(a[0].p.length == 32, 'a long value rendered at ${a[0].p.length} characters');
    law(a[0].p);
    Log.wipe();
  }

  // --- the seam ------------------------------------------------------------

  // The panel is reached the way every act is reached: one row on the command
  // registry, so the menu item and the palette entry are renderings of it and
  // not a second door. Deleting the row leaves TestShell green — it counts
  // whatever the table holds — so the row is pinned here.
  static function seam() {
    var n = 0;
    for (c in ui.Shell.table()) if (c.name == "History") {
      n++;
      assert(c.menu == "View", 'the panel hangs under ${c.menu}');
      assert(c.key == "", "the panel claims a chord of its own");
    }
    assert(n == 1, 'the command registry names the panel $n times');
    law("History");
    for (w in ["cell", "edge", "node", "slot", "stack"])
      assert("history".indexOf(w) < 0, 'the panel\'s name leaked the grammar word "$w"');
  }
}
