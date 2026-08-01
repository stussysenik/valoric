package ui;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import ui.Project;
import js.Browser;
import js.html.Element;

// The instrument for falsifier #5 (VALORIC.mdx §11): hand-editing the IR must
// reach confirmed feedback under 100ms at p95, or the workbench thesis needs
// rework. Compiled only under -D editharness, so the release face carries none
// of it.
//
// A step is timed from the input that commits it to the frame that submitted
// the result — Shell.painted fires last inside that frame, so the number is
// feedback a hand would see, not the call that asked for it. Picking a part,
// opening a panel and moving the pointer are the hand's other acts and stand
// outside the measured window.
class HarnessEdit {
  // The bound the thesis rests on.
  static final BOUND = 100.0;

  // The mix the falsifier names. `resize` is a word on the closed size scale
  // rather than a corner drag: no node in the IR carries a coordinate, so a
  // size change is a step on that scale — the same gap editor 7.2 names.
  static final MIX = [
    {k: "drag", n: 200}, {k: "resize", n: 150},
    {k: "prop", n: 100}, {k: "refusal", n: 50}
  ];

  // One seed, so the session is the same session on every machine.
  static final SEED = 20260730;

  // A stall is a step whose input drew nothing within this many frames. It is
  // counted and reported rather than waited on: a gate that hangs yields no
  // number at all, which is worse than a named gap.
  static final PATIENCE = 16;

  static var seed = SEED;
  static var script: Array<String> = [];
  static var at = 0;
  static var lat: Array<Float> = [];
  static var kinds: Array<String> = [];
  static var stalls = 0;
  static var missed = 0;
  static var t0 = 0.0;
  static var cv: js.html.CanvasElement;

  public static function run(started: Float): Void {
    var app = fixture();
    if (app == null) { out('{"refused":"the harness fixture did not pass the gates"}',
                           "FALSIFIER HARNESS REFUSED: the fixture is not a document"); return; }
    Shell.mount(app, "Harness", started);
    cv = cast Browser.document.querySelector("canvas.cv");
    if (cv == null) { out('{"refused":"no artboard stood"}',
                          "FALSIFIER HARNESS REFUSED: no artboard"); return; }
    // The instrument's own dry run, for proving the plumbing before the gate's
    // one session: `n` in the report is what was measured, so a shortened run
    // can never be read as the full one.
    script = plan();
    var q = Browser.window.location.search;
    var cut = q.indexOf("steps=");
    if (cut >= 0) {
      var k = Std.parseInt(q.substr(cut + 6).split("&")[0]);
      if (k != null && k > 0 && k < script.length) script = script.slice(0, k);
    }
    // The first frame is the page's own, not a step's: the run starts once the
    // canvas has stood at least once.
    Browser.window.requestAnimationFrame(function(_) next());
  }

  // ---- the session -------------------------------------------------------

  static function next(): Void {
    if (at >= script.length) { report(); return; }
    var k = script[at];
    var fire = step(k);
    if (fire == null) { missed++; at++; Browser.window.requestAnimationFrame(function(_) next()); return; }
    var mine = at;
    Shell.painted = function() {
      Shell.painted = null;
      lat.push(Browser.window.performance.now() - t0);
      kinds.push(k);
      at++;
      Browser.window.requestAnimationFrame(function(_) next());
    };
    watch(mine, 0);
    t0 = Browser.window.performance.now();
    fire();
  }

  // An input that draws nothing would leave the run waiting on a frame that
  // never comes. The watchdog gives up on that step, names it, and goes on.
  static function watch(mine: Int, frames: Int): Void {
    Browser.window.requestAnimationFrame(function(_) {
      if (at != mine) return;
      if (frames >= PATIENCE) {
        Shell.painted = null;
        stalls++;
        at++;
        next();
        return;
      }
      watch(mine, frames + 1);
    });
  }

  static function step(k: String): Null<Void -> Void> {
    return switch k {
      case "drag": drag();
      case "resize": tell(["Measure", "Size"]);
      case "prop": tell(["Axis", "Gap", "Rule", "Align"]);
      case "refusal": refuse();
      case _: null;
    }
  }

  // A part is taken from where it stands and let go over another stack. The
  // press and the move are the hand arriving; the release is the edit, so it
  // is the input the clock starts on.
  static function drag(): Null<Void -> Void> {
    var p = Shell.probe();
    var leaves = [for (h in p.hits) if (leaf(p.app, h.id)) h];
    var hosts = [for (h in p.hits) if (!leaf(p.app, h.id)) h];
    if (leaves.length == 0 || hosts.length == 0) return null;
    var a = mid(leaves[rnd(leaves.length)]);
    var b = mid(hosts[rnd(hosts.length)]);
    if (a.x == b.x && a.y == b.y) return null;
    send("pointerdown", a.x, a.y);
    send("pointermove", b.x, b.y);
    return function() send("pointerup", b.x, b.y);
  }

  // A pick commits the next word on its own scale. It is a drawn control, not
  // a native widget, so it is driven the one way a hand can drive it: pressed.
  // The part is picked first — an act of its own, and not the one being timed.
  static function tell(names: Array<String>): Null<Void -> Void> {
    var f = pick(names);
    if (f == null) return null;
    var b: js.html.ButtonElement = cast f;
    return function() b.click();
  }

  // A word the scale does not carry can no longer be put on a pick by hand: a
  // drawn control over a closed scale has no gesture that reaches an illegal
  // value, which is the whole point of it. The refusal a hand can still make
  // is a drop nothing can hold: a part let go over open frame has no receiving
  // stack, so the gesture is refused and the kernel's own sentence lands in
  // the strip — the feedback this step times.
  static function refuse(): Null<Void -> Void> {
    var p = Shell.probe();
    var leaves = [for (h in p.hits) if (leaf(p.app, h.id)) h];
    if (leaves.length == 0) return null;
    var a = mid(leaves[rnd(leaves.length)]);
    var fs = Shell.frameSize(p.frame);
    var b = {x: fs.w - 2, y: fs.h - 2};
    if (a.x == b.x && a.y == b.y) return null;
    send("pointerdown", a.x, a.y);
    send("pointermove", b.x, b.y);
    return function() send("pointerup", b.x, b.y);
  }

  // The first pick among the named ones that some part offers. Parts are tried
  // in the seeded order, so which part answers is fixed for the seed.
  static function pick(names: Array<String>): Element {
    var rows = Browser.document.querySelectorAll(".pane.r .node");
    if (rows.length == 0) return null;
    for (_ in 0...8) {
      var b: js.html.ButtonElement = cast rows.item(rnd(rows.length));
      b.click();
      for (n in names) {
        var f = field(n);
        if (f != null) return f;
      }
    }
    return null;
  }

  // The pick standing in the row a name titles, found the way a hand finds it —
  // by the word in its title row. A native `select` is not one: the box would
  // be the host's rather than the slot's (D68 rule 1), so the tag is asserted
  // and a row wearing any other control answers nothing.
  static function field(name: String): Element {
    var rs = Browser.document.querySelectorAll(".pane.l .rows .prop");
    for (i in 0...rs.length) {
      var r: Element = cast rs.item(i);
      var k = r.querySelector(".pk");
      var v = r.querySelector(".pv");
      if (k != null && k.textContent == name && v != null
          && v.tagName.toLowerCase() == "button") return v;
    }
    return null;
  }

  static function leaf(app: App, id: NodeId): Bool {
    return switch Edit.kindOf(app, id) {
      case null: false;
      case NStack(_, _, _) | NEach(_, _) | NGrid(_, _, _): false;
      case _: true;
    }
  }

  static function mid(h: Hit): {x: Int, y: Int} {
    return {x: h.x + Std.int(h.w / 2), y: h.y + Std.int(h.h / 2)};
  }

  // The scene's own coordinates, put back through the box the canvas occupies:
  // the artboard is laid out at the device, so an input aimed in scene space is
  // the same input a hand makes over that part.
  static function send(type: String, x: Int, y: Int): Void {
    var r = Cam.box(cv);
    var fs = Shell.frameSize(Shell.probe().frame);
    cv.dispatchEvent(new js.html.PointerEvent(type, cast {
      pointerId: 1, isPrimary: true, bubbles: true,
      clientX: r.left + x * r.width / fs.w,
      clientY: r.top + y * r.height / fs.h
    }));
  }

  // ---- the subject ------------------------------------------------------

  // The canvas the falsifier asks for: 53 nodes, built rather than authored so
  // the harness carries its own subject, and put through Parse like every other
  // document — a fixture the gates would refuse is not a measurement.
  static function fixture(): Null<App> {
    return switch Parse.parseApp(Ser.serializeApp(dense())) {
      case PApp(a): a;
      case PRefusal(_): null;
    }
  }

  static function dense(): App {
    var cp = Ir.spread(4);
    var cols: Array<ChildEntry> = [];
    for (c in 0...4) {
      var gp = Ir.spread(4);
      var gs: Array<ChildEntry> = [];
      for (g in 0...4) {
        var lp = Ir.spread(2);
        var at = 'c${c}g$g';
        gs.push({id: at, pos: gp[g], k: NStack(DH, Micro, [
          {id: at + "t", pos: lp[0], k: NText('Part $c$g')},
          {id: at + "b", pos: lp[1], k: NButton("Add", AIncr("n"))}
        ])});
      }
      cols.push({id: 'c$c', pos: cp[c], k: NStack(DV, Micro, gs)});
    }
    return {
      v: 0, cells: [{id: "n", ty: TInt, init: VInt(0)}], edges: [],
      root: {id: "app", k: NStack(DH, Between, cols)}
    };
  }

  // ---- the number ------------------------------------------------------

  static function report(): Void {
    // A kind the session planned and never measured is a hand act the page no
    // longer answers. Reported before the number, because a p95 taken over the
    // kinds that still fire is a p95 of a smaller session wearing the whole
    // one's name.
    var mute = [for (m in MIX) if (only(m.k).length == 0) m.k];
    if (mute.length > 0) {
      out(dist(), 'FALSIFIER HARNESS MUTE: ${mute.join(", ")} measured 0 steps — '
        + 'the page offers no gesture that fires them');
      return;
    }
    var p95 = pct(lat, 0.95);
    var line = p95 >= BOUND
      ? 'FALSIFIER #5 TRIGGERED: input→feedback p95=${ms(p95)}ms ≥ 100ms — workbench thesis rework required'
      : 'PASS: input→feedback p95=${ms(p95)}ms < 100ms over ${lat.length} steps';
    out(dist(), line);
  }

  // Canonical shape: keys sorted, one derivation per number, milliseconds to
  // one decimal — the unit the bound is written in.
  static function dist(): String {
    var ks = [for (m in MIX) m.k];
    ks.sort(Reflect.compare);
    var per = [for (k in ks) '"$k":${ms(pct(only(k), 0.95))}'];
    return '{"kinds":{${per.join(",")}},"max":${ms(pct(lat, 1.0))}'
      + ',"missed":$missed,"n":${lat.length},"nodes":${nodes()}'
      + ',"p50":${ms(pct(lat, 0.5))},"p95":${ms(pct(lat, 0.95))}'
      + ',"plan":${fingerprint()},"stalls":$stalls}';
  }

  // The seed is only a claim until the script it produced can be compared. This
  // is that comparison: the same number on two machines is the same session.
  static function fingerprint(): Int {
    var h = 5381;
    for (i in 0...script.length)
      for (c in 0...script[i].length)
        h = (h * 33 + script[i].charCodeAt(c)) % 2147483647;
    return h;
  }

  static function only(k: String): Array<Float> {
    return [for (i in 0...lat.length) if (kinds[i] == k) lat[i]];
  }

  static function nodes(): Int {
    return Project.order(Shell.probe().app).length;
  }

  // Nearest-rank: the pth value is one the run actually measured, never an
  // average of two it did not.
  static function pct(v: Array<Float>, p: Float): Float {
    if (v.length == 0) return 0;
    var s = v.copy();
    s.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
    var i = Std.int(Math.ceil(p * s.length)) - 1;
    if (i < 0) i = 0;
    if (i >= s.length) i = s.length - 1;
    return s[i];
  }

  static function ms(f: Float): String {
    return Std.string(Math.round(f * 10) / 10);
  }

  // Lehmer, so the multiply stays inside the mantissa every target keeps ints
  // in: the same script comes back on every machine and every run.
  static function rnd(n: Int): Int {
    seed = Std.int((seed * 48271) % 2147483647);
    return seed % n;
  }

  static function plan(): Array<String> {
    var out: Array<String> = [];
    for (m in MIX) for (_ in 0...m.n) out.push(m.k);
    // The kinds interleave the way a session does rather than running in
    // blocks, and the shuffle is the seed's, so the order is fixed.
    var i = out.length - 1;
    while (i > 0) {
      var j = rnd(i + 1);
      var t = out[i]; out[i] = out[j]; out[j] = t;
      i--;
    }
    return out;
  }

  // A headless run has no driver to read it: the load event fires long before
  // the session ends, so the result leaves the page as a request the server
  // writes to its own log. The gate reads that line back.
  static function out(json: String, line: String): Void {
    var note = Browser.document.getElementById("note");
    if (note != null) note.textContent = line;
    var i = Browser.document.createImageElement();
    i.src = "/FALSIFIER?json=" + StringTools.urlEncode(json)
      + "&line=" + StringTools.urlEncode(line);
    Browser.document.body.appendChild(i);
  }
}
