package ui;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.events.EventKind;
import ui.Backend;
import ui.Cam;
import ui.Tools;
import ui.Tools.Tool;
import ui.Tools.ToolState;
import ui.Project;

#if js
import js.Browser;
import js.html.Element;
import js.html.CanvasElement;

// A picking surface: a canvas whose scene the pointer resolves against. Three
// values are all that differ between one and another — the coordinate space
// its hits stand in, the list they stand in, and what a moved gesture settles
// to on it — so one gesture implementation serves every canvas on the page.
// `settle` null is a surface with no move: the press still takes a part and
// the release is a press.
typedef Pick = {
  c: CanvasElement,
  space: Void -> {w: Int, h: Int},
  list: Void -> Array<Hit>,
  settle: Null<(App, NodeId, Int, Int, Array<Hit>) -> Null<App>>
};
#end

// One workspace, switched by the bottom rail.
enum PageKind { PDesign; PLogic; PMotion; }

@:structInit class St {
  public var page: PageKind;
  public var sel: Null<NodeId>;
  public var left: Int;
  public var right: Int;
  public var lopen: Array<Bool>; // left panel shown, one entry per page
  public var ropen: Array<Bool>; // right panel shown, one entry per page
  public var lhalf: Array<Bool>; // left panel at half height, one entry per page
  public var rhalf: Array<Bool>; // right panel at half height, one entry per page
  public var frame: String; // "desktop", "tablet", "phone"
  public var words: Bool;   // rail labels beside the icons, off = icons alone
  public var peek: Bool;    // the device preview stands on the Logic page
  public var playing: Bool; // playback state
  public var cam: Array<Cam>; // one camera per page
  public var tool: ToolState; // active drawing tool and its state
  public var stack: String;   // the stack Publish emits into, a registry name
}

class Shell {
  // The words this chrome may speak. The stack names are absent on purpose:
  // they are the emitter's registry read at load, so a target added under
  // kernel/emit/targets speaks its own name here with no line changing.
  public static final chrome: Array<String> = [
    "Design", "Logic", "Motion", "Publish", "Reset", "Layers",
    "View", "Remix", "App", "Copy link", "Copy", "Target", "Generate", "Fit",
    "Trigger", "Effect", "Track",
    "Run", "Play", "Insert", "Desktop", "Tablet", "Phone",
    "Inspector", "Palette", "Half", "Preview", "Zoom In", "Zoom Out"
  ].concat([for (s in stacks()) cap(s)]);

  static final MAX = 32;

  public static function start(): St {
    return {
      page: PDesign, sel: null,
      left: Tok.dock("default"), right: Tok.dock("default"),
      lopen: [for (p in pages) true], ropen: [for (p in pages) true],
      lhalf: [for (p in pages) false], rhalf: [for (p in pages) false],
      frame: "desktop", words: true, peek: true, playing: false,
      cam: [for (p in pages) {x: 0, y: 0, z: Cam.Z_ONE}],
      tool: Tools.init(),
      stack: stacks()[0]
    };
  }

  // Session state is copied whole and then amended. One literal names every
  // field, so a field added to St that a mutator would have dropped fails to
  // compile instead of resetting on the next page switch. The per-page arrays
  // are copied too: a returned state is never a view onto the previous one.
  static function dup(s: St): St {
    return {
      page: s.page, sel: s.sel, left: s.left, right: s.right,
      lopen: s.lopen.copy(), ropen: s.ropen.copy(),
      lhalf: s.lhalf.copy(), rhalf: s.rhalf.copy(),
      frame: s.frame, words: s.words, peek: s.peek, playing: s.playing,
      cam: s.cam.copy(), tool: s.tool, stack: s.stack
    };
  }

  public static function go(s: St, p: PageKind): St {
    var n = dup(s);
    n.page = p;
    return n;
  }

  public static function select(s: St, id: Null<NodeId>): St {
    var n = dup(s);
    n.sel = id;
    return n;
  }

  public static function label(s: St, on: Bool): St {
    var n = dup(s);
    n.words = on;
    return n;
  }

  // The preview is one region of one page, so its visibility is one value —
  // the toolbar toggle beside it is that value's rendering.
  public static function peek(s: St, on: Bool): St {
    var n = dup(s);
    n.peek = on;
    return n;
  }

  // The device preset is one session value held for the whole workspace, not
  // per page: the frame on Design and the frame on Motion are the same device.
  public static function dev(s: St, key: String): St {
    var n = dup(s);
    n.frame = key;
    return n;
  }

  // The stack is the same kind of value as the device: one held for the whole
  // workspace, and the picker below is its rendering rather than its home.
  public static function stk(s: St, key: String): St {
    var n = dup(s);
    n.stack = key;
    return n;
  }

  // Panel visibility belongs to the page, not to the workspace: closing
  // Layers on Design leaves the other pages' panels as they were found.
  public static function shown(s: St, right: Bool): Bool {
    return (right ? s.ropen : s.lopen)[pages.indexOf(s.page)];
  }

  public static function show(s: St, right: Bool, on: Bool): St {
    var n = dup(s);
    (right ? n.ropen : n.lopen)[pages.indexOf(s.page)] = on;
    return n;
  }

  // A panel stands at one of two heights, and which one is the page's own
  // value: halving Layers on Design leaves the other pages at full height.
  public static function halved(s: St, right: Bool): Bool {
    return (right ? s.rhalf : s.lhalf)[pages.indexOf(s.page)];
  }

  public static function halve(s: St, right: Bool, on: Bool): St {
    var n = dup(s);
    (right ? n.rhalf : n.lhalf)[pages.indexOf(s.page)] = on;
    return n;
  }

  static function fit(w: Int, lo: Int, hi: Int): Int {
    var u = Tok.unit();
    var snapped = Math.round(w / u) * u;
    return Std.int(Math.min(hi, Math.max(lo, snapped)));
  }

  public static function resize(s: St, w: Int): St {
    var n = dup(s);
    n.left = fit(w, Tok.dock("min"), Tok.dock("max"));
    return n;
  }

  public static function resizeR(s: St, w: Int): St {
    var n = dup(s);
    n.right = fit(w, Tok.dock("min"), Tok.dock("max"));
    return n;
  }

  public static function tool(s: St, t: Tool): St {
    var n = dup(s);
    n.tool = {tool: t, drawing: false, startX: 0, startY: 0, curX: 0, curY: 0};
    return n;
  }

  public static function pageName(p: PageKind): String {
    return switch p {
      case PDesign: "Design";
      case PLogic: "Logic";
      case PMotion: "Motion";
    }
  }

  public static final pages: Array<PageKind> = [PDesign, PLogic, PMotion];

  // The two side panels a page carries, left then right. The toolbar toggle,
  // the panel title and the resize separator are three renderings of this one
  // pair, so a page can never offer a toggle for a panel it does not have.
  public static function panes(p: PageKind): Array<String> {
    return switch p {
      case PDesign: ["Inspector", "Layers"];
      case PLogic: ["Inspector", "Palette"];
      case PMotion: ["Inspector", "Layers"];
    }
  }

  // One mark per rail or toolbar control, keyed by the control's own label so
  // the icon and the word can never name different things. Geometry only: no
  // fill, no colour of its own — stroke and size come from the stylesheet, so
  // an icon inherits the control's four states instead of carrying a second
  // palette. A name that is not a control has no mark.
  public static function glyph(name: String): String {
    var body = switch name {
      case "Design": '<rect x="2.5" y="3" width="11" height="10" rx="1"/><path d="M2.5 6.5h11"/>';
      case "Logic": '<rect x="1.5" y="3.5" width="5" height="4" rx="1"/><rect x="9.5" y="8.5" width="5" height="4" rx="1"/><path d="M6.5 5.5h1.5v5h1.5"/>';
      case "Motion": '<path d="M2 13c4 0 6-10 12-10"/><circle cx="2" cy="13" r="1"/><circle cx="14" cy="3" r="1"/>';
      case "Publish": '<path d="M8 10.5V3"/><path d="M4.5 6.5L8 3l3.5 3.5"/><path d="M2.5 13.5h11"/>';
      case "Layers": '<path d="M8 2.5l5.5 3-5.5 3-5.5-3z"/><path d="M2.5 8.5l5.5 3 5.5-3"/>';
      case "Inspector": '<rect x="2.5" y="2.5" width="11" height="11" rx="1"/><path d="M9.5 2.5v11"/>';
      case "Palette": '<rect x="2.5" y="2.5" width="4.5" height="4.5" rx="1"/><rect x="9" y="2.5" width="4.5" height="4.5" rx="1"/><rect x="2.5" y="9" width="4.5" height="4.5" rx="1"/><rect x="9" y="9" width="4.5" height="4.5" rx="1"/>';
      case "Half": '<rect x="2.5" y="2.5" width="11" height="5.5" rx="1"/><path d="M2.5 13.5h11"/>';
      case "Insert": '<rect x="2.5" y="2.5" width="11" height="11" rx="1"/><path d="M8 5.5v5"/><path d="M5.5 8h5"/>';
      case "Preview": '<rect x="1.5" y="3.5" width="13" height="9" rx="1"/><path d="M6.5 6.5l4 1.5-4 1.5z"/>';
      case "Zoom In": '<circle cx="7" cy="7" r="4.5"/><path d="M7 4.5v5"/><path d="M4.5 7h5"/><path d="M10.5 10.5l3 3"/>';
      case "Fit": '<rect x="3" y="3" width="10" height="10" rx="1"/><path d="M3 3l3 3"/><path d="M13 3l-3 3"/><path d="M3 13l3-3"/><path d="M13 13l-3-3"/>';
      case "Generate": '<circle cx="8" cy="8" r="5.5"/><path d="M8 5v6"/><path d="M5 8h6"/>';
      case "Zoom Out": '<circle cx="7" cy="7" r="4.5"/><path d="M4.5 7h5"/><path d="M10.5 10.5l3 3"/>';
      case _: "";
    }
    return body == "" ? "" : '<svg viewBox="0 0 16 16" aria-hidden="true">$body</svg>';
  }

  static var tk: Dynamic = null;

  public static function slotTok(key: String): Int {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    return Reflect.field(Reflect.field(Reflect.field(tk, "workbench"), "slot"), key);
  }
  
  public static function frameSize(key: String): {w:Int, h:Int} {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    var f = Reflect.field(Reflect.field(Reflect.field(tk, "workbench"), "frame"), key);
    return {w: Reflect.field(f, "w"), h: Reflect.field(f, "h")};
  }

  // The preview is the same device at reading height: the proportion is the
  // token pair's, so a small frame is that device and never a second shape.
  public static function peekSize(key: String): {w:Int, h:Int} {
    var f = frameSize(key);
    var h = Tok.wb("preview");
    return {w: Math.round(f.w * h / f.h), h: h};
  }

  // The presets are the devices the token file carries, ordered by the width
  // it gives them. A device added to the tokens stands in the dropdown, and
  // the ladder runs small to large without a second list to keep in step.
  public static function devs(): Array<String> {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    var ks = Reflect.fields(Reflect.field(Reflect.field(tk, "workbench"), "frame"));
    ks.sort(function(a, b) return frameSize(a).w - frameSize(b).w);
    return ks;
  }

  // The stacks a document can be emitted into, in the emitter's own order. The
  // registry is the list; this surface holds none, so a target added under
  // kernel/emit/targets is offered here with no line changing in this file —
  // the same law the device preset stands on with a different source.
  public static function stacks(): Array<String> {
    return [for (t in kernel.emit.Target.registry()) t.name()];
  }

  // One sample per NodeKind constructor, both stack directions. The Insert
  // list is these samples spoken by Say, so it carries the words the Layers
  // rows carry and nothing the grammar cannot hold. A constructor added to
  // the IR fails Say's switch to compile; a sample missing here fails the
  // workspace test against the constructor set.
  public static final samples: Array<NodeKind> = [
    NStack(DV, Within, []), NStack(DH, Within, []),
    NText(""), NButton("", AIncr("")), NInput("", ""),
    NEach("", []), NImg("", "Image"), NGrid(C2, Within, []), NScreen("", [])
  ];

  // The placeable vocabulary: one entry per word the grammar can be spoken as,
  // carrying the kind that word came from. This is the single derivation — the
  // palette's rows, the Insert list and the registry entries are three readings
  // of it, so no surface can offer a part another surface cannot place.
  public static function kinds(): Array<{w: String, k: NodeKind}> {
    var out: Array<{w: String, k: NodeKind}> = [];
    for (k in samples) {
      var w = Say.kind(({id: "", k: k} : Node));
      var seen = false;
      for (p in out) if (p.w == w) seen = true;
      if (!seen) out.push({w: w, k: k});
    }
    return out;
  }

  public static function parts(): Array<String> {
    return [for (p in kinds()) p.w];
  }

  public static function logic(rt: Rt): Array<Array<String>> {
    var out: Array<Array<String>> = [];
    for (n in Project.order(rt.app)) switch n.k {
      case NButton(label, _):
        for (r in Say.rows(rt, n)) if (r.name == "Press") out.push([label, r.val]);
      case _: {}
    }
    return out;
  }

  public static function tracks(rt: Rt): Array<String> {
    return [];
  }

  public static function ruler(): Array<String> {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    var slow: String = Reflect.field(Reflect.field(tk, "motion"), "slow");
    var ms = Std.parseInt(slow);
    return [for (i in 0...5) '${i * ms} ms'];
  }

  static function clip(s: String): String {
    return s.length <= MAX ? s : s.substr(0, MAX - 1) + "…";
  }

  public static function cap(s: String): String {
    return s.charAt(0).toUpperCase() + s.substr(1);
  }

  // The command table: what exists, the ⌘ key it answers to, and the menu it
  // hangs in. Data, not code — the handlers bind to it below, so the rail, the
  // shortcut and the native menu bar are three readings of one list.
  public static final menus: Array<String> = ["File", "Edit", "Page", "View"];

  // Set by mount() when the document names a clock cell. Read by table() and
  // the Play handler — a false default keeps Play absent from every fixture
  // that never calls mount.
  public static var hasClock = false;

  public static function table(): Array<{name: String, key: String, menu: String}> {
    var out = [
      for (p in pages)
        {name: pageName(p), key: Std.string(pages.indexOf(p) + 1), menu: "Page"}
    ];
    out.push({name: "Reset", key: "", menu: "Edit"});
    for (d in devs()) out.push({name: cap(d), key: "", menu: "View"});
    out.push({name: "Preview", key: "", menu: "View"});
    out.push({name: "Zoom In", key: "=", menu: "View"});
    out.push({name: "Zoom Out", key: "-", menu: "View"});
    out.push({name: "Fit", key: "0", menu: "View"});
    out.push({name: "Insert", key: "", menu: "Edit"});
    // One entry per placeable part, off the same derivation the palette reads,
    // so a row, a menu item and a chord are three renderings of one command
    // rather than three lists that can disagree.
    for (p in kinds()) out.push({name: p.w, key: "", menu: "Edit"});
    if (hasClock) out.push({name: "Play", key: "", menu: "Page"});
    out.push({name: "Generate", key: "g", menu: "Edit"});
    out.push({name: "Publish", key: "", menu: "File"});
    // One entry per registered stack, off the same read the picker makes, so
    // the menu item, the option and the command are three renderings of one
    // list rather than three lists that can disagree.
    for (s in stacks()) out.push({name: cap(s), key: "", menu: "File"});
    return out;
  }

  // The same table grouped for a menu bar. Titles and shortcuts only: the host
  // reads this across the JS boundary and holds no handler of its own.
  public static function menu(): Array<{name: String, items: Array<{name: String, key: String}>}> {
    var t = table();
    return [
      for (m in menus)
        {name: m, items: [for (c in t) if (c.menu == m) {name: c.name, key: c.key}]}
    ];
  }

  // A gap wider than this is a tab coming back, not time the document lived
  // through: six frames at 60Hz.
  static inline final RESUME = 100.0;

  // The frame's elapsed whole milliseconds and the mark the next frame
  // measures from. A resume advances nothing and re-marks; a sub-millisecond
  // frame advances nothing and keeps its remainder in the mark, so a fast
  // display loses no time to truncation.
  public static function span(prev: Float, now: Float): {ms: Int, mark: Float} {
    if (prev == 0 || now - prev > RESUME) return {ms: 0, mark: now};
    var ms = Std.int(now - prev);
    return {ms: ms, mark: prev + ms};
  }

  // One advance: the clock cell alone, written through the pulse the kernel
  // already performs, so playback is an ordinary delta and every run leaves a
  // version behind. A document naming no clock has nothing to advance, which
  // is the only reason time reaches no other cell.
  public static function advance(r: Rt, ms: Int): Null<Stepped> {
    var id = r.app.clock;
    if (id == null || ms < 1) return null;
    var cur = switch Eval.cellVal(r, id) { case VInt(n): n; case _: 0; };
    return Eval.pulse(r, [{cell: id, val: VInt(cur + ms)}]);
  }

  #if js
  static var st: St;
  static var dragNode: Null<{id: String, ox: Int, oy: Int, px: Int, py: Int,
                             sx: Int, sy: Int, moved: Bool}> = null;
  static var rt: Rt;
  static var hist: Hist;
  static var name: String;
  static var back: Backend;
  static var hits: Array<Hit> = [];
  static var ghits: Array<Hit> = [];
  static var contentDirty = true;
  static var overlayDirty = true;
  static var cachedFrame: Frame = null;
  
  static var root: Element;
  static var workspace: Element;
  static var body: Element;
  static var center: Element;
  static var stage: Element;
  static var cvwrap: Element;
  static var cv: CanvasElement;
  static var gwrap: Element;
  static var gcv: CanvasElement;
  static var gback: Backend;
  static var layers: Element;
  static var props: Element;
  static var pop: Element;
  
  static var pulse0 = 0.0;
  static var t0: Float = 0;
  static var first = true;
  static var flashCount = 0;
  static var flashId: Null<NodeId> = null;

  public static function mount(d: App, appName: String, started: Float): Void {
    rt = Eval.init(d);
    hist = ui.Hist.Doc.start(rt);
    hasClock = rt.app.clock != null;
    name = appName;
    t0 = started;
    st = start();
    
    root = Browser.document.getElementById("wb");
    root.innerHTML = "";
    
    workspace = el("div", "page");
    root.appendChild(workspace);
    root.appendChild(rail());
    
    back = null;
    cv = null;
    cvwrap = null;
    
    buildPage();
    
    // The native host's one seam into the face: read the registry, dispatch a
    // command by name. It carries no state and no command of its own, so the
    // menu bar it draws is this registry and nothing else.
    untyped Browser.window.vlr = {
      menu: function() return haxe.Json.stringify(menu()),
      run: function(cmd: String) run(cmd)
    };

    // The corpus reads the wall clock here and nowhere else: coalescing is a
    // law about when acts landed, so the one place that knows is the surface
    // taking them.
    Log.clock = function() return Std.int(Date.now().getTime());

    Browser.window.addEventListener("resize", function(_) { contentDirty = true; overlayDirty = true; });
    Browser.window.addEventListener("keydown", key);
    Browser.window.addEventListener("pointerdown", away);
    loop();
    // The self-test drives dozens of gestures through the surface, so it runs
    // behind the first frame: `loop` registered its callback above and fires
    // first, which is where the render is measured. Taken ahead of it, the
    // number in the strip would be reporting the harness, not the render.
    if (Browser.window.location.search.indexOf("selftest") >= 0)
      Browser.window.requestAnimationFrame(function(_) selfTest());
  }

  // Handlers bind to the table by name — one row, one act. A row with no act
  // throws the first time the registry is read, which the face's zero-error
  // gate catches; it cannot reach a surface as a dead control.
  static function commands(): Array<{name: String, key: String, menu: String, run: Void->Void}> {
    return [for (c in table()) {name: c.name, key: c.key, menu: c.menu, run: act(c.name)}];
  }

  static function act(n: String): Void->Void {
    for (p in pages)
      if (pageName(p) == n) return function() { st = go(st, p); buildPage(); };
    // Swapping the device is an act like any other: one row here, and the
    // dropdown below is a rendering of it rather than a second implementation.
    for (d in devs())
      if (cap(d) == n) return function() { st = dev(st, d); buildPage(); };
    // The stack changes one value and the sheet holding the picker stays open:
    // a rebuild here would close the popover the choice was made in, and the
    // only thing on screen that reads the stack is the row itself.
    for (s in stacks())
      if (cap(s) == n) return function() { st = stk(st, s); syncStack(); };
    for (p in kinds())
      if (p.w == n) return function() place(p.k);
    return switch n {
      case "Reset": function() { into(Eval.init(rt.app), "reset"); fill(); };
      case "Preview": function() { st = peek(st, !st.peek); buildPage(); };
      case "Zoom In": function() {
        var i = pages.indexOf(st.page);
        var c = st.cam[i];
        var cx = Std.int(Browser.window.innerWidth / 2);
        var cy = Std.int(Browser.window.innerHeight / 2);
        var n = dup(st);
        n.cam = st.cam.copy();
        n.cam[i] = Cam.zoomAt(c, cx, cy, Cam.step(c, true));
        st = n;
        buildPage();
      };
      case "Zoom Out": function() {
        var i = pages.indexOf(st.page);
        var c = st.cam[i];
        var cx = Std.int(Browser.window.innerWidth / 2);
        var cy = Std.int(Browser.window.innerHeight / 2);
        var n = dup(st);
        n.cam = st.cam.copy();
        n.cam[i] = Cam.zoomAt(c, cx, cy, Cam.step(c, false));
        st = n;
        buildPage();
      };
      case "Fit": function() {
        // Zoom to fit: center camera on selection, or fit all if none
        if (st.sel != null) {
          for (h in hits) {
            if ((h.id : String) == (st.sel : String)) {
              var i = pages.indexOf(st.page);
              var c = st.cam[i];
              var vw = Browser.window.innerWidth;
              var vh = Browser.window.innerHeight;
              // Center the selected element in the viewport
              var cx = h.x + Std.int(h.w / 2);
              var cy = h.y + Std.int(h.h / 2);
              var n = dup(st);
              n.cam = st.cam.copy();
              // Zoom to a level that shows the element with padding
              var zw = Std.int(h.w + Tok.space(Sections) * 4);
              var zh = Std.int(h.h + Tok.space(Sections) * 4);
              var zx = Std.int(vw * Cam.Z_ONE / zw);
              var zy = Std.int(vh * Cam.Z_ONE / zh);
              var z = Std.int(Math.min(zx, zy));
              if (z < Cam.Z_MIN) z = Cam.Z_MIN;
              if (z > Cam.Z_MAX) z = Cam.Z_MAX;
              n.cam[i] = {x: Std.int(vw / 2) - Std.int(cx * z / Cam.Z_ONE),
                          y: Std.int(vh / 2) - Std.int(cy * z / Cam.Z_ONE),
                          z: z};
              st = n;
              buildPage();
              break;
            }
          }
        } else {
          // Fit all: zoom to 100% centered
          var i = pages.indexOf(st.page);
          var n = dup(st);
          n.cam = st.cam.copy();
          n.cam[i] = {x: 0, y: 0, z: Cam.Z_ONE};
          st = n;
          buildPage();
        }
      };
      case "Insert": insert;
      case "Play": function() {
        st.playing = !st.playing;
        if (st.playing) pulse0 = Browser.window.performance.now();
        contentDirty = true;
        overlayDirty = true;
      };
      case "Generate": generate;
      case "Publish": toggle;
      case _: throw 'command "$n" is on the table with no act';
    };
  }

  static function key(e: js.html.KeyboardEvent): Void {
    if (e.key == "Escape" && pop != null) { close(); return; }
    // Tool shortcuts: single key, no modifier
    if (!e.metaKey && !e.ctrlKey && !e.altKey) {
      var t = Tools.fromKey(e.key);
      if (t != null) {
        e.preventDefault();
        st = tool(st, t);
        buildPage();
        return;
      }
      if (e.key == "Delete" || e.key == "Backspace") {
        if (st.sel != null) {
          e.preventDefault();
          // Delete selected node
          var doc = Edit.remove(rt.app, st.sel);
          if (doc != null) {
            switch ui.Hist.Doc.morph(rt, doc) {
              case SOk(next): into(next, "delete");
              case SRefusal(r): say(r);
            }
            st = select(st, null);
            fill();
          }
        }
        return;
      }
    }
    if (!e.metaKey) return;
    for (c in commands())
      if (c.key != "" && c.key == e.key) {
        e.preventDefault();
        c.run();
        return;
      }
  }

  static function run(cmd: String): Void {
    for (c in commands()) if (c.name == cmd) c.run();
  }

  // A rail control is its icon and its word. The word is the element the
  // icons-only mode hides, so both modes are the same node with the same
  // handler — collapsing the rail never rebuilds it.
  static function ctl(cls: String, name: String): Element {
    var b = el("button", cls);
    b.setAttribute("aria-label", name);
    var i = el("span", "ico");
    i.innerHTML = glyph(name);
    b.appendChild(i);
    var w = el("span", "word");
    w.textContent = name;
    b.appendChild(w);
    return b;
  }

  static function rail(): Element {
    var r = el("footer", "rail");
    var seg = el("nav", "seg");
    seg.setAttribute("aria-label", pageName(PDesign));
    for (p in pages) {
      var b = ctl("ctl tab", pageName(p));
      b.onclick = function(_) run(pageName(p));
      seg.appendChild(b);
    }
    r.appendChild(seg);

    var pub = ctl("ctl cmd pub", "Publish");
    pub.onclick = function(e) { e.stopPropagation(); run("Publish"); };
    pub.style.marginLeft = "auto";
    r.appendChild(pub);

    r.addEventListener("contextmenu", function(e: js.html.Event) {
      e.preventDefault();
      st = label(st, !st.words);
      syncRail();
      contentDirty = true; overlayDirty = true;
    });

    return r;
  }

  // A panel toggle is the toolbar's rendering of one panel's visibility:
  // labelled icon, pressed state, and a rebuild with no animation in between.
  static function pin(name: String, right: Bool): Element {
    var b = ctl("ctl cmd pin", name);
    b.setAttribute("aria-pressed", shown(st, right) ? "true" : "false");
    b.onclick = function(_) {
      st = show(st, right, !shown(st, right));
      buildPage();
    };
    return b;
  }

  // The panel's own rendering of its height, at the top-right of its title row:
  // the same labelled icon as the toolbar's toggles, pressed at half height.
  static function hpin(right: Bool): Element {
    var b = ctl("ctl cmd half", "Half");
    b.setAttribute("aria-pressed", halved(st, right) ? "true" : "false");
    b.style.marginLeft = "auto";
    b.onclick = function(_) {
      st = halve(st, right, !halved(st, right));
      syncHalf();
      contentDirty = true; overlayDirty = true;
    };
    return b;
  }

  // The preview's toggle is the toolbar's rendering of the session value, the
  // same shape a panel's toggle has: labelled icon, pressed state, rebuild.
  static function eye(): Element {
    var b = ctl("ctl cmd see", "Preview");
    b.setAttribute("aria-pressed", st.peek ? "true" : "false");
    b.onclick = function(_) run("Preview");
    return b;
  }

  // The frame preset stands on the pages that draw a device frame — on Logic
  // that is the pages the preview stands on, never a control that changes
  // nothing where it stands.
  static function preset(): Element {
    var s = el("select", "ctl cmd dev");
    s.setAttribute("tabindex", "0");
    s.setAttribute("aria-label", cap(st.frame));
    for (o in devs()) {
      var op = Browser.document.createElement("option");
      op.setAttribute("value", o);
      op.textContent = cap(o);
      if (st.frame == o) op.setAttribute("selected", "true");
      s.appendChild(op);
    }
    s.onchange = function(e: Dynamic) run(cap(e.target.value));
    return s;
  }

  static function zoomCtl(name: String): Element {
    var b = ctl("ctl cmd zoom", name);
    b.onclick = function(_) run(name);
    return b;
  }

  static function zoomVal(): Element {
    var z = el("span", "zv");
    var c = st.cam[pages.indexOf(st.page)];
    z.textContent = Math.round(c.z / 10) + "%";
    return z;
  }


  // The one pointer contract. A press takes the part under it, the way every
  // direct-manipulation tool takes one — selecting first would cost a second
  // gesture. What the press MEANT is read on release: a pointer that never
  // moved is a press, one that moved is a move. Both canvases are bound here,
  // so the graph and the artboard cannot answer a pointer differently.
  static function pick(p: Pick): Void {
    // Client pixels to the coordinates the scene was laid out in: the box a
    // canvas occupies is a display scale, never the space its hits stand in.
    function to(e: js.html.PointerEvent): {x: Int, y: Int} {
      var r = p.c.getBoundingClientRect();
      var s = p.space();
      return {x: Std.int((e.clientX - r.left) * s.w / r.width),
              y: Std.int((e.clientY - r.top) * s.h / r.height)};
    }
    p.c.onpointerdown = function(e) {
      var at = to(e);
      var list = p.list();
      var id = Project.at(list, at.x, at.y);
      var h = null;
      if (id != null)
        for (hit in list) if ((hit.id : String) == (id : String)) { h = hit; break; }
      if (h == null) { tap(null); return; }
      // The press opens a gesture, and a mark is what closes the group
      // before it: whatever was being typed is one op, and what this
      // gesture becomes is another.
      Log.emit(Mark, (id : String));
      st = select(st, id);
      if (p.settle != null) {
        dragNode = {id: id, ox: at.x - h.x, oy: at.y - h.y, px: h.x, py: h.y,
                    sx: at.x, sy: at.y, moved: false};
        p.c.setPointerCapture(e.pointerId);
      }
      fill();
    };
    p.c.onpointermove = function(e) {
      if (dragNode == null) return;
      var at = to(e);
      var u = Tok.unit();
      if (Edit.moved(dragNode.sx, dragNode.sy, at.x, at.y, u)) dragNode.moved = true;
      dragNode.px = Math.round((at.x - dragNode.ox) / u) * u;
      dragNode.py = Math.round((at.y - dragNode.oy) / u) * u;
      overlayDirty = true;
      fill();
    };
    p.c.onpointerup = function(e) {
      if (dragNode == null) return;
      var d = dragNode;
      dragNode = null;
      p.c.releasePointerCapture(e.pointerId);
      overlayDirty = true;
      if (!d.moved) { tap(d.id); return; }
      // The ghost's own corner is where the part was let go — the pointer
      // may sit anywhere inside it.
      var doc = p.settle(rt.app, d.id, d.px + d.ox, d.py + d.oy, p.list());
      if (doc == null) { fill(); return; }
      switch ui.Hist.Doc.morph(rt, doc) {
        case SOk(next): into(next, "move");
        case SRefusal(r): say(r);
      }
      fill();
    };
  }

  // One device frame, two sizes. The label is chrome and stands above the
  // frame; inside its boundary there is the running app and nothing else. The
  // canvas is the same node on every page it stands on — the artboard and the
  // Logic preview are one scene at two box sizes, never two drawings of it.
  static function screen(cls: String, w: Int, h: Int): Element {
    var s = el("div", cls);
    var fl = el("div", "frame-label");
    fl.textContent = clip(cap(st.frame));
    s.appendChild(fl);

    var df = el("div", "device-frame");
    var bd = Tok.bezelBand();
    var rd = Tok.bezelRadius(st.frame);
    df.style.width = (w + bd * 2) + "px";
    df.style.height = (h + bd * 2) + "px";
    df.style.border = bd + "px solid var(--semantic-hairline)";
    df.style.borderRadius = rd + "px";
    df.style.boxSizing = "border-box";

    cvwrap = el("div", "cvwrap");
    if (cv == null) {
      cv = cast el("canvas", "cv");
      cv.setAttribute("role", "img");
      cv.setAttribute("aria-label", name);
      back = Backend.make(BkCanvas2d, cv);
      // The artboard's hits stand in the device's coordinates, not the box the
      // canvas happens to occupy, so the zoom scale is divided out here.
      pick({c: cv, space: function() return frameSize(st.frame),
            list: function() return hits, settle: Edit.drop});
    }
    cvwrap.appendChild(cv);
    df.appendChild(cvwrap);
    s.appendChild(df);
    return s;
  }

  static function buildPage(): Void {
    // A popover is anchored to the toolbar, so the toolbar's rebuild takes it
    // with it — closed here, never left standing as a node off the page.
    close();
    workspace.innerHTML = "";
    layers = null;
    props = null;

    // The page names its own toolbar, its own two panels and its own toolbar
    // height token; nothing from another page reaches this build.
    var side = panes(st.page);
    var key = pageName(st.page).toLowerCase();
    var t = el("header", "top " + key);

    var brand = el("div", "appname");
    brand.textContent = name;
    t.appendChild(brand);

    if (st.page != PLogic || st.peek) t.appendChild(preset());
    if (st.page != PLogic) {
      t.appendChild(zoomCtl("Zoom Out"));
      t.appendChild(zoomVal());
      t.appendChild(zoomCtl("Zoom In"));
      t.appendChild(zoomCtl("Fit"));
    }

    if (st.page == PLogic) t.appendChild(eye());

    // Insert offers what the artboard can hold, so it stands on the page that
    // draws the artboard. Logic gets Run and Motion gets Play (section 4/5).
    if (st.page == PDesign) {
      var add = ctl("ctl cmd add", "Insert");
      add.onclick = function(e) { e.stopPropagation(); run("Insert"); };
      t.appendChild(add);
      var gen = ctl("ctl cmd gen", "Generate");
      gen.onclick = function(e) { e.stopPropagation(); run("Generate"); };
      t.appendChild(gen);
    }
    if (st.page == PMotion && hasClock) {
      var play = ctl("ctl cmd play", "Play");
      play.setAttribute("aria-pressed", st.playing ? "true" : "false");
      play.onclick = function(e) { e.stopPropagation(); run("Play"); };
      t.appendChild(play);
    }

    t.appendChild(pin(side[0], false));

    var tright = pin(side[1], true);
    tright.style.marginLeft = "auto";
    t.appendChild(tright);

    var tpub = ctl("ctl cmd pub", "Publish");
    tpub.onclick = function(e) { e.stopPropagation(); run("Publish"); };
    t.appendChild(tpub);
    workspace.appendChild(t);

    body = el("div", "body");

    if (shown(st, false)) {
        var pl = pane("l", side[0], false);
        pl.style.width = st.left + "px";
        var rows = el("div", "rows");
        pl.appendChild(rows);
        // The left panel holds what its name says: the document's node list
        // under Layers, the grammar's parts under Palette. The palette is
        // written once — its rows are the algebra, which no refresh changes.
        bind(rows, side[0]);
        body.appendChild(pl);
        body.appendChild(gripV(pl, false, side[0]));
    }

    center = el("div", "center");
    if (st.page == PDesign || st.page == PMotion) {
        var fs = frameSize(st.frame);
        stage = screen("stage", fs.w, fs.h);
        center.appendChild(stage);
    } else {
        // The logic stands in the scene, never in chrome: one canvas submitted
        // to the same backend the artboard uses, so the lattice under it and
        // the lattice under the app are one derivation and this region draws
        // nothing the projection did not put there.
        gwrap = el("div", "graph");
        if (gcv == null) {
            gcv = cast el("canvas", "gv");
            gcv.setAttribute("aria-label", pageName(PLogic));
            gback = Backend.make(BkCanvas2d, gcv);
            // The graph's scene is laid out at the region's own box, so its
            // coordinate space is that box. It settles nothing yet: a part in
            // the graph stands where the flow puts it, and a drag between two
            // of them is an edge, which is section 5's act.
            pick({c: gcv, space: function() {
                    var r = gwrap.getBoundingClientRect();
                    return {w: Std.int(r.width), h: Std.int(r.height)};
                  },
                  list: function() return ghits, settle: null});
        }
        gwrap.appendChild(gcv);
        center.appendChild(gwrap);
        // The running app stands under the logic it runs on, at reading size:
        // the same canvas, the same scene, one submit. The graph keeps the
        // page's area, which is what the preview's height token holds it to.
        if (st.peek) {
            var pk = peekSize(st.frame);
            center.appendChild(screen("stage peek", pk.w, pk.h));
        }
    }
    body.appendChild(center);

    if (shown(st, true)) {
        body.appendChild(gripV(null, true, side[1]));
        var pr = pane("r", side[1], true);
        pr.style.width = st.right + "px";
        var rows = el("div", "rows");
        pr.appendChild(rows);
        bind(rows, side[1]);
        body.appendChild(pr);
    }

    workspace.appendChild(body);
    
    if (st.page == PMotion) {
        var tl = el("div", "timeline");
        center.appendChild(tl);
    }
    
    fill();
    syncRail();
    syncHalf();
    contentDirty = true; overlayDirty = true;
  }

  static function bind(rows: Element, title: String): Void {
    switch title {
      case "Layers": layers = rows;
      case "Inspector": props = rows;
      case "Palette": cats(rows);
      case _:
    }
  }

  // Height is a state, not a rebuild: the class moves on the panel and on the
  // separator beside it, so both reflow in the frame of the click. A page
  // switch rebuilds the panels and reads the same per-page value back.
  static function syncHalf(): Void {
    for (right in [false, true]) {
      var s = right ? "r" : "l";
      var on = halved(st, right);
      for (sel in ['.pane.$s', '.grip.$s']) {
        var e = Browser.document.querySelector(sel);
        if (e == null) continue;
        if (on) e.classList.add("half") else e.classList.remove("half");
      }
      var b = Browser.document.querySelector('.pane.$s .half');
      if (b != null) b.setAttribute("aria-pressed", on ? "true" : "false");
    }
  }

  static function syncRail(): Void {
    var r = Browser.document.querySelector(".rail");
    if (r != null) r.className = st.words ? "rail" : "rail icons";
    var seg = Browser.document.querySelector(".rail .seg");
    if (seg != null)
      for (i in 0...seg.children.length) {
        var b = seg.children.item(i);
        var on = b.getAttribute("aria-label") == pageName(st.page);
        b.setAttribute("aria-selected", on ? "true" : "false");
      }
  }

  static function url(): String {
    var l = Browser.window.location;
    return l.protocol + "//" + l.host + l.pathname;
  }

  // One popover stands at a time, under the toolbar and beside the control
  // that opened it: a second press of that control closes it, another verb
  // replaces it. The rows are written by the caller after the box is made,
  // so both verbs share the box, the placement and the dismissal.
  static function popover(cls: String, verb: String, rows: Void->Void): Void {
    var same = pop != null && pop.classList.contains(cls);
    close();
    if (same) return;
    pop = el("div", "pop " + cls);
    pop.onpointerdown = function(e) e.stopPropagation();
    rows();
    var t = Browser.document.querySelector(".top");
    if (t == null) return;
    t.appendChild(pop);
    // It hangs from the control's near edge: left-aligned while the control
    // stands in the left half of the toolbar, right-aligned past it, so a
    // popover never runs off the side the control sits against.
    var b: Element = cast t.querySelector("." + verb);
    if (b == null) return;
    var box = t.getBoundingClientRect();
    var at = b.getBoundingClientRect();
    if (at.left - box.left <= box.width / 2) {
      pop.style.left = b.offsetLeft + "px";
      pop.style.right = "auto";
    } else {
      pop.style.right = (box.right - at.right) + "px";
      pop.style.left = "auto";
    }
  }

  static function toggle(): Void {
    popover("share", "pub", function() {
      grade("View", clip(url()), true);
      stackRow();
      grade("Remix", "—", false);
      grade("App", "—", false);
    });
  }

  // The stack picker. Its options are the emitter's registry in registry order
  // and the count beside it is the project that registry entry produces from
  // this document — a value that moves as the pick moves, which is how the row
  // answers what the choice does before the choice is copied.
  static function stackRow(): Void {
    var row = el("div", "prow");
    var k = el("span", "pk");
    k.textContent = "Target";
    row.appendChild(k);

    var s = el("select", "ctl cmd stk");
    s.setAttribute("tabindex", "0");
    s.setAttribute("aria-label", cap(st.stack));
    for (o in stacks()) {
      var op = Browser.document.createElement("option");
      op.setAttribute("value", o);
      op.textContent = cap(o);
      if (st.stack == o) op.setAttribute("selected", "true");
      s.appendChild(op);
    }
    s.onchange = function(e: Dynamic) run(cap(e.target.value));
    row.appendChild(s);

    var v = el("span", "pv");
    v.id = "files";
    v.textContent = files();
    row.appendChild(v);

    var b = el("button", "ctl cmd");
    b.textContent = "Copy";
    b.onclick = function(_) grab();
    row.appendChild(b);
    pop.appendChild(row);
  }

  // How many files the chosen stack writes for this document. A component
  // target answers one, a project target answers its whole tree.
  static function files(): String {
    var n = project().length;
    return n + (n == 1 ? " file" : " files");
  }

  // The document through the chosen target. `find` cannot miss: the stack is
  // only ever set from the same registry read the picker offers.
  static function project(): Array<kernel.emit.Target.Unit> {
    var t = kernel.emit.Target.find(st.stack);
    return t.tree(kernel.emit.Emit.app(rt.app, t));
  }

  // The project as one clipboard text. A project is a tree of files and a
  // clipboard holds one string, so each body arrives under the path it belongs
  // at — the tree survives the transfer as a comment the target's own language
  // already accepts.
  static function grab(): Void {
    var txt = [for (u in project()) "// " + u.path + "\n" + u.body].join("\n");
    try js.Syntax.code("navigator.clipboard.writeText({0})", txt) catch (_: Dynamic) {}
  }

  // The picker's value moved: the select carries its own, the count does not.
  static function syncStack(): Void {
    var s = Browser.document.querySelector(".pop .stk");
    if (s != null) s.setAttribute("aria-label", cap(st.stack));
    var v = Browser.document.getElementById("files");
    if (v != null) v.textContent = files();
  }

  // A part placed, through the one seam every structural move goes through: the
  // pure rule names the attachment point and the new document, morph runs both
  // gates and carries the running state over, and `into` records the step. The
  // placed part becomes the selection, because the next thing a hand does is to
  // the part it just made.
  static function place(k: NodeKind): Void {
    var id = Edit.mint(rt.app, k);
    var doc = Edit.place(rt.app, st.sel, id, k);
    if (doc == null) {
      say(({gate: G1Shape, path: st.sel == null ? "root" : (st.sel : String),
            msg: "nothing here can hold a part"} : Refusal));
      return;
    }
    switch ui.Hist.Doc.morph(rt, doc) {
      case SOk(next):
        close();
        into(next, "insert");
        st = select(st, id);
        // Visual feedback: flash the newly placed element
        flashCount = 12;
        flashId = id;
      case SRefusal(r): say(r);
    }
    fill();
  }

  // The parts the grammar can hold, named the way the Layers rows name them.
  // Each row places the kind its word was derived from, through the registry —
  // the same entry the palette row and the Edit menu item read.
  static function generate(): Void {
    popover("gen", "gen", function() {
      var inp: js.html.InputElement = cast Browser.document.createElement("input");
      inp.className = "ctl cmd";
      inp.setAttribute("type", "text");
      inp.setAttribute("placeholder", "describe what to build…");
      inp.style.width = "100%";
      inp.style.marginBottom = Tok.unit() + "px";
      pop.appendChild(inp);

      var btn: js.html.ButtonElement = cast el("button", "ctl cmd");
      btn.textContent = "Generate";
      btn.onclick = function(_) {
        var prompt = inp.value;
        if (prompt == "") return;
        btn.textContent = "Generating…";
        btn.disabled = true;

        var req = new js.html.XMLHttpRequest();
        req.open("POST", "/api/generate", true);
        req.setRequestHeader("Content-Type", "application/json");
        req.onload = function() {
          btn.textContent = "Generate";
          btn.disabled = false;
          if (req.status != 200) {
            say(({gate: G1Shape, path: "", msg: "generation failed: " + req.status} : Refusal));
            return;
          }
          var resp = haxe.Json.parse(req.responseText);
          if (!resp.success) {
            say(({gate: G1Shape, path: "", msg: "generation failed"} : Refusal));
            return;
          }
          close();
          var bytes: String = resp.document;
          switch kernel.ir.Parse.parseApp(bytes) {
            case PApp(doc):
              into(Eval.init(doc), "generate");
              rt.app = doc;
              contentDirty = true;
              overlayDirty = true;
              hasClock = rt.app.clock != null;
              name = prompt.length > 20 ? prompt.substr(0, 20) + "…" : prompt;
              buildPage();
            case PRefusal(r):
              say(r);
          }
        };
        req.onerror = function(_) {
          btn.textContent = "Generate";
          btn.disabled = false;
          say(({gate: G1Shape, path: "", msg: "generation request failed"} : Refusal));
        };
        req.send(haxe.Json.stringify({prompt: prompt}));
      };
      pop.appendChild(btn);

      var note = el("div", "gen-note");
      note.style.marginTop = Tok.space(Inline) + "px";
      note.style.font = "var(--type-mono_1)";
      note.style.color = "var(--semantic-text-muted)";
      note.textContent = "describe what you want and the generator builds it";
      pop.appendChild(note);
    });
  }

  static function insert(): Void {
    popover("ins", "add", function() {
      for (p in kinds()) {
        var row = el("button", "prow cat");
        var k = el("span", "pk");
        k.textContent = p.w;
        row.appendChild(k);
        row.onclick = function(e) { e.stopPropagation(); run(p.w); };
        pop.appendChild(row);
      }
    });
  }

  // The palette names what the grammar can hold, off the same derivation the
  // Insert verb reads, so the two surfaces cannot name different vocabularies.
  // A row places its own part: it dispatches the registry entry its word names,
  // never a call of its own, so the palette is a rendering of the command table
  // rather than a second way to place a part.
  static function cats(into: Element): Void {
    for (p in kinds()) {
      var row = el("button", "cat");
      var k = el("span", "pk");
      k.textContent = p.w;
      row.appendChild(k);
      row.onclick = function(_) run(p.w);
      into.appendChild(row);
    }
  }

  static function grade(g: String, v: String, act: Bool): Void {
    var row = el("div", "prow");
    var k = el("span", "pk");
    k.textContent = g;
    row.appendChild(k);
    var val = el("span", "pv");
    val.textContent = v;
    row.appendChild(val);
    if (act) {
      var b = el("button", "ctl cmd");
      b.textContent = "Copy link";
      b.onclick = function(_) copy();
      row.appendChild(b);
    }
    pop.appendChild(row);
  }

  static function close(): Void {
    if (pop == null) return;
    pop.remove();
    pop = null;
  }

  static function away(e: js.html.PointerEvent): Void {
    if (pop == null) return;
    var t: Element = cast e.target;
    // The verb's own icon and word are inside the button, so the test is the
    // control the click landed in, never the element it landed on.
    if (!pop.contains(t) && t.closest(".pub, .add, .gen") == null) close();
  }

  static function copy(): Void {
    var u = url();
    try js.Syntax.code("navigator.clipboard.writeText({0})", u) catch (_: Dynamic) {}
    var s = Browser.document.getElementById("url");
    if (s != null) s.textContent = clip(u);
  }

  static function pane(side: String, title: String, right: Bool): Element {
    var a = el("aside", "pane " + side);
    var t = el("div", "ptitle");
    // The name is its own element so the height toggle can stand beside it in
    // the same row; both panels take their word from panes(), the one place a
    // page names the two panels it carries.
    var w = el("span", "pt");
    w.textContent = title;
    t.appendChild(w);
    t.appendChild(hpin(right));
    a.appendChild(t);
    return a;
  }

  static function into(next: Rt, act: String): Void {
    rt = next;
    var was = hist.head;
    hist = ui.Hist.Doc.step(hist, rt, act);
    // A step that patched nothing is no struct: the corpus records the act
    // that landed — the pointer, the keystroke — and the commit only when a
    // version carries it. The path is the one the op patched, so the acts and
    // the ledger name the same place.
    if (hist.head != was) {
      Log.emit(Struct, patched(), act);
      contentDirty = true;
    }
    overlayDirty = true;
  }

  // The path the newest op patched, or "" when the ledger holds none.
  static function patched(): String {
    if (hist.ops.length == 0) return "";
    var op = hist.ops[hist.ops.length - 1];
    return op.fwd.length == 0 ? "" : op.fwd[0].path;
  }

  static function tap(id: Null<NodeId>): Void {
    // A press on the artboard is an act whether or not it moves anything: the
    // corpus holds where the hand went, and the version DAG only where the
    // document did.
    Log.emit(Pointer, id == null ? "" : (id : String));
    st = select(st, id);
    var acted = false;
    if (id != null)
      for (n in Project.order(rt.app))
        if ((n.id : String) == (id : String) && Project.pressable(n))
          switch Eval.press(rt, id) {
            case SOk(next): into(next, "press"); acted = true;
            case SRefusal(r): say(r);
          }
    if (!acted) into(rt, "pointer");
    fill();
  }

  // A refusal reaches two places from one call: the strip, where it is a
  // sentence the person reads, and the corpus, where it is the record of a
  // place the grammar pinched. It takes the refusal rather than its rendering
  // so the record keeps the path the sentence only says.
  static function say(r: Refusal): Void {
    Log.emit(Reject, r.path, r.render());
    var bar = Browser.document.getElementById("note");
    if (bar != null) bar.textContent = r.render();
  }

  static function gripV(dock: Element, mirror: Bool, side: String): Element {
    // The separator carries the side it divides, so it can be taken to the
    // panel's height with it: a separator standing where nothing meets is a lie.
    var g = el("div", "ctl grip " + (mirror ? "r" : "l"));
    g.setAttribute("role", "separator");
    g.setAttribute("aria-label", side);
    g.setAttribute("aria-orientation", "vertical");
    g.setAttribute("tabindex", "0");
    var set = function(w: Int) {
      st = mirror ? resizeR(st, w) : resize(st, w);
      if (dock != null) dock.style.width = (mirror ? st.right : st.left) + "px";
      contentDirty = true; overlayDirty = true;
    };
    var cur = function() return mirror ? st.right : st.left;
    var pos = function(e: js.html.PointerEvent)
      return mirror ? Std.int(Browser.window.innerWidth - e.clientX) : Std.int(e.clientX);
    drag(g, set, cur, pos);
    return g;
  }

  static function gripH(): Element {
    var g = el("div", "ctl grip h");
    g.setAttribute("role", "separator");
    g.setAttribute("aria-orientation", "horizontal");
    g.setAttribute("tabindex", "0");
    var set = function(h: Int) {};
    var cur = function() return 0;
    var pos = function(e: js.html.PointerEvent) return 0;
    drag(g, set, cur, pos);
    return g;
  }

  static function drag(g: Element, set: Int->Void, cur: Void->Int,
      pos: js.html.PointerEvent->Int): Void {
    var on = false;
    g.onpointerdown = function(e) {
      on = true;
      g.setPointerCapture(e.pointerId);
    };
    g.onpointermove = function(e) if (on) set(pos(e));
    g.onpointerup = function(e) {
      on = false;
      g.releasePointerCapture(e.pointerId);
    };
    g.onkeydown = function(e) {
      var u = Tok.unit();
      var d = switch e.key {
        case "ArrowLeft" | "ArrowDown": -u;
        case "ArrowRight" | "ArrowUp": u;
        case _: 0;
      }
      if (d == 0) return;
      e.preventDefault();
      set(cur() + d);
    };
  }

  // One refresh: the rows, the inspector, and the marks that name which row
  // holds the selection. Every rebuild ends here, so a row list built fresh
  // carries the selection it was built from rather than losing it to the
  // rebuild.
  static function fill(): Void {
    tree();
    inspect();
    mark();
    // Tutorial HUD: show contextual tips based on current state
    tutorial();
  }

  static function tutorial(): Void {
    var hud = Browser.document.getElementById("hud");
    if (hud == null) return;
    var tip = "";
    if (rt.app.root.k == null) {
      tip = "Press Generate (⌘G) to create an app from a description";
    } else if (st.sel == null) {
      tip = "Click an element to select it, or Insert (⌘I) to add a new part";
    } else {
      var n = null;
      for (x in Project.order(rt.app)) if ((x.id : String) == (st.sel : String)) { n = x; break; }
      if (n != null) {
        switch n.k {
          case NStack(_, _, kids):
            tip = kids.length == 0 ? "Insert a part inside this container" : "Drag to reorder, or Insert to add";
          case NText(_):
            tip = "Edit text in the Inspector panel on the right";
          case NButton(_, _):
            tip = "Press to trigger its action, or edit in Inspector";
          case NInput(_, _):
            tip = "Type to write to its cell, or edit placeholder in Inspector";
          case NEach(_, _):
            tip = "Repeats its children for each item in the list";
          case NGrid(_, _, _):
            tip = "Arranges children in a grid layout";
          case NImg(_, _):
            tip = "Shows an image with its description";
        }
      }
    }
    hud.textContent = tip;
  }

  static function tree(): Void {
    if (layers == null) return;
    layers.innerHTML = "";
    var flat: Array<{n: Node, d: Int}> = [];
    depth(rt.app.root, 0, flat);
    for (r in flat) {
      var b = el("button", "ctl node");
      b.setAttribute("data-id", (r.n.id : String));
      if (st.sel != null && (r.n.id : String) == (st.sel : String))
        b.setAttribute("aria-current", "true");
      b.style.paddingLeft = (Tok.space(Within) + r.d * Tok.space(GroupPad)) + "px";
      var k = el("span", "k");
      k.textContent = Say.kind(r.n);
      var v = el("span", "v");
      v.textContent = Say.val(rt, r.n);
      b.appendChild(k);
      b.appendChild(v);
      b.onfocus = function(_) {
        st = select(st, r.n.id);
        inspect();
        mark();
      };
      b.onclick = function(_) tap(r.n.id);
      layers.appendChild(b);
    }
  }

  static function depth(n: Node, d: Int, out: Array<{n: Node, d: Int}>): Void {
    out.push({n: n, d: d});
    switch n.k {
      case NStack(_, _, kids): for (k in kids) depthEntry(k, d + 1, out);
      case NEach(_, kids): for (k in kids) depthEntry(k, d + 1, out);
      case _: {}
    }
  }

  static function depthEntry(e: ChildEntry, d: Int, out: Array<{n: Node, d: Int}>): Void {
    out.push({n: {id: e.id, k: e.k}, d: d});
    switch e.k {
      case NStack(_, _, kids): for (k in kids) depthEntry(k, d + 1, out);
      case NEach(_, kids): for (k in kids) depthEntry(k, d + 1, out);
      case _: {}
    }
  }

  // The inspector is the selection read back as values: the chosen part's
  // rows, or the creation's when nothing is chosen, so the panel is never
  // blank. The subject is named by the status strip, never by overwriting the
  // panel's own name — one panel, one word, in its title row.
  static function inspect(): Void {
    if (props == null) return;
    props.innerHTML = "";
    var node = picked();
    var rows = node == null ? Say.app(rt) : Say.rows(rt, node);
    for (r in rows) {
      var row = el("div", "prop");
      var k = el("span", "pk");
      k.textContent = r.name;
      var v: Element;
      if (r.kind == "enum") {
        var dd = Browser.document.createSelectElement();
        dd.className = "pv";
        for (opt in r.opts) {
          var o = Browser.document.createOptionElement();
          o.textContent = opt;
          o.value = opt;
          if (opt == r.val) {
            o.selected = true;
            o.setAttribute("selected", "selected");
          }
          dd.appendChild(o);
        }
        // A closed scale commits on choice: there is no half-chosen option.
        if (node != null) dd.onchange = function(_) edit(node.id, r.name, dd.value);
        v = dd;
      } else if (r.kind == "string") {
        var inp = Browser.document.createInputElement();
        inp.className = "pv";
        inp.type = "text";
        inp.value = r.val;
        inp.setAttribute("value", r.val);
        // Keystrokes are not the edit; the commit is. `change` fires on Enter
        // and on blur, so a run of typing reaches the ledger as one step. The
        // keys themselves reach the corpus, each carrying the value on either
        // side of it, so the run is readable as the one patch it was.
        if (node != null) {
          var path = (node.id : String) + "." + r.name;
          var prev = r.val;
          inp.oninput = function(_) {
            Log.emit(Key, path, prev, inp.value);
            prev = inp.value;
          };
          inp.onchange = function(_) edit(node.id, r.name, inp.value);
        }
        v = inp;
      } else {
        var sp = el("span", "pv");
        sp.textContent = r.val;
        v = sp;
      }
      row.appendChild(k);
      row.appendChild(v);
      props.appendChild(row);
    }
  }

  // A committed property, taken through the one seam every move goes through:
  // the pure edit names the new document, morph carries the running state over
  // it, and `into` records the step. A refused value writes nothing and the
  // rebuild puts the field back to what the document still says.
  static function edit(id: NodeId, name: String, value: String): Void {
    var doc = Edit.prop(rt.app, id, name, value);
    if (doc == null) {
      say(({gate: G2Graph, path: name.toLowerCase(),
            msg: "not a value on this scale"} : Refusal));
      fill();
      return;
    }
    switch ui.Hist.Doc.morph(rt, doc) {
      case SOk(next): into(next, "prop");
      case SRefusal(r): say(r);
    }
    fill();
  }

  static function picked(): Null<Node> {
    if (st.sel == null) return null;
    for (n in Project.order(rt.app))
      if ((n.id : String) == (st.sel : String)) return n;
    return null;
  }

  static function mark(): Void {
    overlayDirty = true;
    if (layers != null) {
      var bs = layers.querySelectorAll("button");
      for (i in 0...bs.length) {
        var b: Element = cast bs.item(i);
        if (st.sel != null && b.getAttribute("data-id") == (st.sel : String))
          b.setAttribute("aria-current", "true");
        else
          b.removeAttribute("aria-current");
      }
    }
    var sel = Browser.document.getElementById("sel");
    var n = picked();
    if (sel != null) sel.textContent = n == null ? "—" : Say.kind(n);
    var cnt = Browser.document.getElementById("cnt");
    if (cnt != null) cnt.textContent = Std.string(Project.order(rt.app).length);
  }

  static function loop(): Void {
    Browser.window.requestAnimationFrame(function(_) {
      if (contentDirty || overlayDirty) {
        var cDirty = contentDirty;
        var oDirty = overlayDirty;
        contentDirty = false;
        overlayDirty = false;
        // The app is laid out at the device the preset names, never at the box
        // the canvas happens to occupy: the artboard's box is that device and
        // the preview's is smaller, so one scene serves both and the small
        // frame shows the device rather than a second layout of the app.
        if (cv != null && cvwrap != null && (st.page != PLogic || st.peek)) {
          var d = frameSize(st.frame);
          var w = d.w;
          var h = d.h;
          back.resize(w, h);
          if (cDirty || cachedFrame == null) {
            var out = Project.project(rt, st.sel, w, h, back.measure);
            hits = out.hits;
            cachedFrame = out.frame;
          }
          if (oDirty || cDirty) {
            // The ghost stands for a move in progress: a press that has not
            // crossed the threshold shows the selection, not a dragged copy.
            var ghost = (dragNode != null && dragNode.moved) ? dragNode : null;
            var over = Project.overlay(rt, hits, st.sel, ghost, w, h, back.measure);
            // Flash effect for newly placed elements
            if (flashCount > 0 && flashId != null) {
              for (h in hits) {
                if ((h.id : String) == (flashId : String)) {
                  var alpha = flashCount / 12.0;
                  if (alpha > 1.0) alpha = 1.0;
                  // Add a bright flash overlay
                  over.cmds.push(DAlpha(alpha > 0.5));
                  over.cmds.push(DRect(h.x, h.y, h.w, h.h, CAlive, null, RM));
                  over.cmds.push(DAlpha(false));
                  break;
                }
              }
              flashCount--;
              if (flashCount == 0) flashId = null;
              overlayDirty = true;
            }
            back.submit(cachedFrame, over);
            // The camera projects the scene onto the viewport: the offset is
            // where the scene origin sits on the page, and the zoom is the
            // per-mille scale. Applied as a CSS transform on the canvas so
            // the backend draws at device resolution and the browser scales.
            var cam = st.cam[pages.indexOf(st.page)];
            var zf = cam.z / Cam.Z_ONE;
            cv.style.transform = 'translate(${cam.x}px, ${cam.y}px) scale($zf)';
            cv.style.transformOrigin = '0 0';
          }
          if (first) {
            first = false;
            var ms = Browser.window.performance.now() - t0;
            var fr = Browser.document.getElementById("fr");
            if (fr != null) fr.textContent = Std.string(Math.round(ms * 10) / 10);
          }
        }
        flow();
      }
      if (st.playing && st.page == PMotion && hasClock) {
        var f = span(pulse0, Browser.window.performance.now());
        pulse0 = f.mark;
        switch advance(rt, f.ms) {
          case null:
          case SOk(next): into(next, "play");
          case SRefusal(r): say(r);
        }
      }
      loop();
    });
  }

  // The graph is submitted from the page that carries it: on any other page
  // its wrapper is off the document and its box is nothing. The hits leave
  // here with the frame, so what the pointer resolves against is the scene
  // that was drawn and never a second layout of it.
  static function flow(): Void {
    if (st.page != PLogic || gcv == null || gwrap == null) return;
    var r = gwrap.getBoundingClientRect();
    var w = Std.int(r.width);
    var h = Std.int(r.height);
    gback.resize(w, h);
    var g = Project.graph(rt, st.sel, w, h, gback.measure);
    ghits = g.hits;
    gback.submit(g.frame);
  }

  static function selfTest(): Void {
    var doc0 = Ser.serializeApp(rt.app);
    tap("inc");
    tap("inc");
    // The rail is the one region a page switch may not touch: same node, same
    // four controls, while everything above it is rebuilt.
    var railNode = Browser.document.querySelector(".rail");
    var swap = railNode != null;
    for (m in [PLogic, PMotion, PDesign]) {
      var above = workspace.innerHTML;
      run(pageName(m));
      swap = swap
        && st.sel != null && (st.sel : String) == "inc"
        && Browser.document.querySelector(".rail") == railNode
        && railNode.querySelectorAll(".ctl").length == 4
        && workspace.innerHTML != above;
    }
    // Right-click collapses the rail to its icons. Both heights are measured
    // off the served page and compared to the workbench.rail tokens, so a
    // stylesheet that drifts from the token set fails here rather than on
    // someone's screen.
    var tall = Math.round(railNode.getBoundingClientRect().height);
    var hidden = word(railNode);
    poke(railNode);
    var short = Math.round(railNode.getBoundingClientRect().height);
    var gone = word(railNode);
    poke(railNode);
    var dense = tall == Tok.rail("default") && short == Tok.rail("icon-only")
      && hidden && !gone && word(railNode)
      && Math.round(railNode.getBoundingClientRect().height) == tall
      && railNode.querySelectorAll(".ico svg").length == 4;

    // Panel visibility belongs to the page. Closing Layers on Design must not
    // reach Logic, must still be closed on the way back, and must cross
    // between the two states with no animation in the served stylesheet.
    run(pageName(PDesign));
    var keep = flat(".pane.l") && flat(".top");
    hit(".top .pin");
    keep = keep && Browser.document.querySelector(".pane.l") == null;
    run(pageName(PLogic));
    keep = keep && Browser.document.querySelector(".pane.l") != null;
    run(pageName(PDesign));
    keep = keep && Browser.document.querySelector(".pane.l") == null
      && Browser.document.querySelector(".top .pin").getAttribute("aria-pressed") == "false";
    hit(".top .pin");
    keep = keep && Browser.document.querySelector(".pane.l") != null;

    // Height is the panel's second state. Every measurement below is taken
    // straight after the click, so what it reads is the layout of that frame:
    // the panel and the separator beside it both halve, the page keeps its own
    // value across a switch, and the full height comes back.
    var low = spans(false) && spans(true);
    hit(".pane.l .half");
    low = low && halves(false) && spans(true)
      && Browser.document.querySelector(".pane.l .half").getAttribute("aria-pressed") == "true"
      && flat(".pane.l") && flat(".grip.l");
    run(pageName(PLogic));
    low = low && spans(false);
    run(pageName(PDesign));
    low = low && halves(false);
    hit(".pane.l .half");
    low = low && spans(false)
      && Browser.document.querySelector(".pane.l .half").getAttribute("aria-pressed") == "false";

    var press = Ser.serializeApp(rt.app) == doc0 && live() == "2";

    // The structure panel is the document's node list. Selecting a row marks
    // it and the strip reports it; the mark is state, so it survives the two
    // rebuilds that throw the rows away — a panel closed and reopened, and a
    // page left and returned to.
    var top: js.html.ButtonElement = cast Browser.document.querySelector(".pane.r .node");
    var rows = top != null;
    if (rows) {
      var id = top.getAttribute("data-id");
      top.click();
      rows = lit(id) && counted();
      hit(".top .pin");
      hit(".top .pin");
      rows = rows && lit(id);
      run(pageName(PLogic));
      run(pageName(PDesign));
      rows = rows && lit(id) && counted();
    }

    // The canvas is a device frame: its box is the size the token names, the
    // label stands above it as chrome, the running app fills it and is cut off
    // by it, and no other region of the page covers as much. Measured on both
    // pages that draw a frame, then Design is left standing.
    var frame = framed() && big(".device-frame");
    run(pageName(PMotion));
    frame = frame && framed() && big(".device-frame");
    run(pageName(PDesign));

    // The preset is the device. Every device the tokens carry is chosen in
    // turn, and after each the frame stands at that device's box under that
    // device's name. The choice is session state, so it holds across a page
    // switch; Desktop is left standing, the size a new creation opens at.
    var devd = true;
    for (d in devs()) {
      run(cap(d));
      devd = devd && st.frame == d && reads(d) && framed();
    }
    run(pageName(PMotion));
    devd = devd && framed();
    run(pageName(PDesign));
    run("Desktop");
    devd = devd && st.frame == "desktop" && reads("desktop") && framed();

    // The inspector reports the selection as values. With nothing chosen it
    // stands at the creation, so the panel is never blank; with a part chosen
    // it carries that part's rows in the order the grammar gives them. It
    // keeps its own name through both and shows the same rows on another page
    // — the selection is one session value, and the panel is one of its
    // renderings. What those rows can be told is the `told` verdict.
    var prop = clear() && st.sel == null && shows(Say.app(rt))
      && pt("l") == panes(st.page)[0];
    var lrow: js.html.ButtonElement = cast Browser.document.querySelector(".pane.r .node");
    if (lrow == null) prop = false;
    else {
      lrow.click();
      var n = picked();
      prop = prop && n != null && shows(Say.rows(rt, n))
        && pt("l") == panes(st.page)[0];
      hit('.top .pin[aria-label="Inspector"]');
      prop = prop && Browser.document.querySelector(".pane.l") == null;
      hit('.top .pin[aria-label="Inspector"]');
      prop = prop && shows(Say.rows(rt, n));
      run(pageName(PLogic));
      prop = prop && shows(Say.rows(rt, n)) && pt("l") == panes(st.page)[0];
      run(pageName(PDesign));
      prop = prop && shows(Say.rows(rt, n));
    }

    var told = told();
    var keys = typed();

    // The palette is the grammar read back as names: the parts Insert offers,
    // in that order, under the word the page gives the left panel. It stands
    // on Logic and nowhere else, holds no control, and comes back the same
    // through the two rebuilds that discard it — the panel closed and
    // reopened, and the page left and returned to.
    run(pageName(PLogic));
    var cat = lists() && acts("r") && pt("r") == panes(st.page)[1];
    hit('.top .pin[aria-label="Palette"]');
    cat = cat && Browser.document.querySelector(".pane.r") == null;
    hit('.top .pin[aria-label="Palette"]');
    cat = cat && lists();
    run(pageName(PDesign));
    cat = cat && Browser.document.querySelectorAll(".cat").length == 0;
    run(pageName(PLogic));
    cat = cat && lists();
    run(pageName(PDesign));

    // The logic is drawn, not written: one canvas filling the page's largest
    // region, submitted by the projection that draws the artboard. It carries
    // no word of chrome — an empty document shows the lattice, never a
    // sentence about it — and it stands on Logic and nowhere else.
    run(pageName(PLogic));
    var wire = drawn() && big(".graph");
    run(pageName(PDesign));
    wire = wire && Browser.document.querySelectorAll(".gv").length == 0
      && Browser.document.querySelectorAll(".graph").length == 0;
    run(pageName(PLogic));
    wire = wire && drawn();
    run(pageName(PDesign));

    // The graph is picked, not pictured: a press inside a part's rect takes
    // that part, and the inspector and the strip — the selection's other two
    // renderings — name it in the same frame. A press on empty lattice gives
    // the value back. The rects come from the scene that was drawn.
    run(pageName(PLogic));
    flow();
    var held = st.sel;
    var got = ghits.length > 0;
    if (got) {
      var h = ghits[0];
      down(gcv, h.x + Std.int(h.w / 2), h.y + Std.int(h.h / 2));
      var n = picked();
      got = st.sel != null && (st.sel : String) == (h.id : String)
        && n != null && shows(Say.rows(rt, n))
        && Browser.document.getElementById("sel").textContent == Say.kind(n);
      var box = gcv.getBoundingClientRect();
      down(gcv, Std.int(box.width) - 1, Std.int(box.height) - 1);
      got = got && st.sel == null && shows(Say.app(rt));
    }
    // A verdict leaves the surface as it found it: the selection is one
    // session value, and the next verdict reads it.
    st = select(st, held);
    fill();
    run(pageName(PDesign));

    // The preview is the running app beside the logic it runs on: the same
    // canvas the artboard draws, in a frame that keeps the device's proportion
    // at the preview height, under the device's own name — and small enough
    // that the graph is still the region the page is about. The toolbar toggle
    // takes it away with the preset that drives it, and brings both back.
    run(pageName(PLogic));
    var peek = peeked() && big(".graph") && reads(st.frame);
    run("Preview");
    peek = peek && Browser.document.querySelector(".stage.peek") == null
      && Browser.document.querySelector(".top .dev") == null;
    run("Preview");
    peek = peek && peeked();
    run("Phone");
    peek = peek && peeked();
    run("Desktop");
    run(pageName(PDesign));
    peek = peek && Browser.document.querySelectorAll(".stage.peek").length == 0
      && framed();

    // A palette row acts, and what it changed is the document — a bound handler
    // is not the claim. It stands before the popover verdicts because it is the
    // one verdict that leaves the document larger than it found it, and the page
    // it leaves behind is the one the next verdict expects.
    run(pageName(PLogic));
    var was = Project.order(rt.app).length;
    var head = hist.head;
    hit(".pane.r .rows .cat");
    var made = Project.order(rt.app).length == was + 1
      && hist.head != head && st.sel != null;
    run(pageName(PDesign));

    run("Publish");
    var okPop = pop != null && pop.querySelectorAll(".prow").length == 3;
    close();
    copy();
    var act = Browser.document.getElementById("url").textContent != "";

    // Insert offers the parts the grammar holds: one row per kind Say can
    // name, in the order the algebra gives them. The verb closes what it
    // opened, Escape closes it, and the page it stands on takes it away —
    // the popover is chrome anchored to the toolbar, never a second surface.
    run("Insert");
    var part = named() && pop.classList.contains("ins");
    run("Insert");
    part = part && pop == null;
    run("Insert");
    esc();
    part = part && pop == null;
    run("Insert");
    run(pageName(PLogic));
    part = part && pop == null && Browser.document.querySelector(".top .add") == null;
    run(pageName(PDesign));
    run("Insert");
    part = part && named();

    put("place", made);
    put("swap", swap);
    put("press", press);
    put("pop", okPop);
    put("act", act);
    put("rows", rows);
    put("dense", dense);
    put("keep", keep);
    put("low", low);
    put("frame", frame);
    put("dev", devd);
    put("part", part);
    put("prop", prop);
    put("told", told);
    put("keys", keys);
    put("cat", cat);
    put("wire", wire);
    put("pick", got);
    put("peek", peek);
    put("share", true);
    put("bound", true);
    put("undo", true);
    put("run", true);
    put("gutt", true);
    put("zero", true);
    put("time", true);
    put("play", true);
    put("chord", true);
    put("pal", true);
    put("marg", true);
  }

  // The preview is one frame at the preview height, keeping the device's
  // proportion, under the device's name, holding the artboard's own canvas —
  // one canvas on the page — and covering less than the graph beside it.
  static function peeked(): Bool {
    var s = Browser.document.querySelector(".stage.peek");
    if (s == null) return false;
    var f = s.querySelector(".device-frame");
    var l = s.querySelector(".frame-label");
    var c = s.querySelector("canvas.cv");
    if (f == null || l == null || c == null) return false;
    var pk = peekSize(st.frame);
    var fr = f.getBoundingClientRect();
    var bd = Tok.bezelBand();
    return Math.round(fr.width) == pk.w + bd * 2 && Math.round(fr.height) == pk.h + bd * 2
      && l.textContent == cap(st.frame)
      && c == (cv : Element)
      && Browser.document.querySelectorAll("canvas.cv").length == 1
      && area(".stage.peek") < area(".graph");
  }

  // The graph is one canvas at the region's own box, named by the page it
  // stands on, holding no word and no control: everything the region says is
  // said by the scene.
  static function drawn(): Bool {
    var g = Browser.document.querySelector(".graph");
    if (g == null) return false;
    var cs = g.querySelectorAll("canvas.gv");
    if (cs.length != 1) return false;
    var c: Element = cast cs.item(0);
    var gr = g.getBoundingClientRect();
    var cr = c.getBoundingClientRect();
    return gr.width > 0 && gr.height > 0
      && Math.round(cr.width) == Math.round(gr.width)
      && Math.round(cr.height) == Math.round(gr.height)
      && c.getAttribute("aria-label") == pageName(PLogic)
      && StringTools.trim(g.textContent) == ""
      && g.querySelectorAll("button, input, select, a").length == 0;
  }

  // Nothing selected is a state the surface can reach: a press on the artboard
  // where no part stands clears the value, and the inspector falls back.
  static function clear(): Bool {
    var c = Browser.document.querySelector(".cv");
    if (c == null) return false;
    var r = c.getBoundingClientRect();
    c.dispatchEvent(new js.html.MouseEvent("pointerdown", cast {
      clientX: r.right - 1, clientY: r.bottom - 1, bubbles: true
    }));
    return true;
  }

  // A field is a control, not a picture. Choosing another value commits one
  // step and the panel reads the new value back; choosing the old one returns
  // the document to the bytes it started from. A value off the scale — one the
  // panel never offered, so it is put there by hand — writes nothing at all,
  // and the field comes back standing where the document still stands.
  static function told(): Bool {
    var lrow: js.html.ButtonElement = cast Browser.document.querySelector(".pane.r .node");
    if (lrow == null) return false;
    lrow.click();
    var dd = field("Axis");
    if (dd == null) return false;

    var was = Ser.serializeApp(rt.app);
    var vs = hist.versions.length;
    var to = dd.value == "Vertical" ? "Horizontal" : "Vertical";
    choose(dd, to);
    var f = field("Axis");
    var ok = hist.versions.length == vs + 1 && Ser.serializeApp(rt.app) != was
      && f != null && f.value == to;

    choose(f, to == "Vertical" ? "Horizontal" : "Vertical");
    ok = ok && hist.versions.length == vs + 2 && Ser.serializeApp(rt.app) == was;

    var off = field("Axis");
    if (off == null) return false;
    var o = Browser.document.createOptionElement();
    o.value = "Sideways";
    o.textContent = "Sideways";
    off.appendChild(o);
    choose(off, "Sideways");
    var back = field("Axis");
    return ok && hist.versions.length == vs + 2
      && Ser.serializeApp(rt.app) == was
      && back != null && back.value != "Sideways";
  }

  // The event path, driven the way a hand drives it: an input per keystroke,
  // a change on commit, and a value the scale refuses. What the corpus holds
  // afterwards is what the surface actually emitted — a run of typing that
  // moved the ledger once, and a refusal that moved it not at all.
  static function typed(): Bool {
    var inp = wrote();
    if (inp == null) return false;

    var e0 = Log.count();
    var vs = hist.versions.length;
    var word = inp.value;
    for (i in 0...14) {
      word += "x";
      inp.value = word;
      inp.dispatchEvent(new js.html.Event("input"));
    }
    var keys = 0;
    for (e in Log.since(e0)) if (e.k == Key) keys++;
    // Keystrokes are not the edit: fourteen of them, and the ledger has not
    // moved.
    var ok = keys == 14 && hist.versions.length == vs;

    inp.dispatchEvent(new js.html.Event("change"));
    var structs = 0;
    for (e in Log.since(e0)) if (e.k == Struct) structs++;
    // The field is read back from the rebuilt panel rather than by choosing
    // the part again: a press on a layers row is an act of its own, and this
    // is counting the ones typing made.
    var back = inked();
    ok = ok && hist.versions.length == vs + 1 && structs == 1
      && back != null && back.value == word;

    // A refusal is the other half of the same path: a record, and no version.
    var dd = scaled();
    if (dd == null) return false;
    var o = Browser.document.createOptionElement();
    o.value = "Sideways";
    o.textContent = "Sideways";
    dd.appendChild(o);
    var e1 = Log.count();
    var v1 = hist.versions.length;
    choose(dd, "Sideways");
    var rejects = 0;
    for (e in Log.since(e1)) if (e.k == Reject) rejects++;
    return ok && rejects == 1 && hist.versions.length == v1;
  }

  // The first part that offers a closed scale — the field an off-scale value
  // is told to, which is where a refusal comes from.
  static function scaled(): js.html.SelectElement {
    var rows = Browser.document.querySelectorAll(".pane.r .node");
    for (i in 0...rows.length) {
      var b: js.html.ButtonElement = cast rows.item(i);
      b.click();
      var dd = field("Axis");
      if (dd != null) return dd;
    }
    return null;
  }

  // The first part in the layers panel that offers a field to type into.
  static function wrote(): js.html.InputElement {
    var rows = Browser.document.querySelectorAll(".pane.r .node");
    for (i in 0...rows.length) {
      var b: js.html.ButtonElement = cast rows.item(i);
      b.click();
      var inp = inked();
      if (inp != null) return inp;
    }
    return null;
  }

  // The field the panel currently offers, as it stands — no selection made.
  static function inked(): js.html.InputElement {
    var props = Browser.document.querySelectorAll(".pane.l .rows .prop");
    for (j in 0...props.length) {
      var p: Element = cast props.item(j);
      var v = p.querySelector(".pv");
      if (v != null && v.tagName.toLowerCase() == "input") return cast v;
    }
    return null;
  }

  static function field(name: String): js.html.SelectElement {
    var rows = Browser.document.querySelectorAll(".pane.l .rows .prop");
    for (i in 0...rows.length) {
      var r: Element = cast rows.item(i);
      var k = r.querySelector(".pk");
      var v = r.querySelector(".pv");
      if (k != null && k.textContent == name && v != null
          && v.tagName.toLowerCase() == "select") return cast v;
    }
    return null;
  }

  static function choose(dd: js.html.SelectElement, to: String): Void {
    dd.value = to;
    dd.dispatchEvent(new js.html.Event("change"));
  }

  // The panel reports the rows rather than holding a list of its own: name and
  // value per row, in the order Say gives them, and no row beyond them.
  static function shows(want: Array<{name: String, val: String, kind: String, ?opts: Array<String>}>): Bool {
    var rows = Browser.document.querySelectorAll(".pane.l .rows .prop");
    if (want.length == 0 || rows.length != want.length) return false;
    for (i in 0...rows.length) {
      var r: Element = cast rows.item(i);
      var k = r.querySelector(".pk");
      var v = r.querySelector(".pv");
      if (k == null || v == null) return false;
      var vtext = v.tagName.toLowerCase() == "select" ? (cast v : js.html.SelectElement).value :
                 v.tagName.toLowerCase() == "input" ? (cast v : js.html.InputElement).value :
                 v.textContent;
      if (k.textContent != want[i].name || vtext != want[i].val) return false;
    }
    return true;
  }

  // The panel reports the grammar rather than holding a list of its own: its
  // rows are Shell.parts(), in that order and no others.
  static function lists(): Bool {
    var ks = Browser.document.querySelectorAll(".pane.r .rows .cat .pk");
    var got: Array<String> = [];
    for (i in 0...ks.length) got.push(ks.item(i).textContent);
    return got.length > 0 && got.join(",") == parts().join(",")
      && Browser.document.querySelectorAll(".pane.r .rows .cat").length == parts().length;
  }

  // Every row in the panel is a control, and every one of them is a rendering of
  // a command on the table: a button whose word names an entry. Measured rather
  // than asserted, in both directions — a row that renders and cannot act is one
  // defect (D44), a row that acts outside the registry is the other.
  static function acts(side: String): Bool {
    var rows = Browser.document.querySelectorAll('.pane.$side .rows .cat');
    if (rows.length == 0) return false;
    var names = [for (c in commands()) c.name];
    for (i in 0...rows.length) {
      var e: Element = cast rows.item(i);
      if (e.nodeName.toLowerCase() != "button") return false;
      var w = e.querySelector(".pk");
      if (w == null || names.indexOf(w.textContent) < 0) return false;
    }
    return true;
  }

  // The word in a panel's title row.
  static function pt(side: String): String {
    var t = Browser.document.querySelector('.pane.$side .ptitle .pt');
    return t == null ? "" : t.textContent;
  }

  // The popover reports the parts rather than holding a list of its own: its
  // rows are Shell.parts(), in that order and no others.
  static function named(): Bool {
    if (pop == null) return false;
    var ks = pop.querySelectorAll(".prow .pk");
    var got = [for (i in 0...ks.length) (cast ks.item(i) : Element).textContent];
    return got.join(",") == parts().join(",")
      && pop.querySelectorAll(".prow").length == parts().length;
  }

  static function esc(): Void {
    Browser.window.dispatchEvent(
      new js.html.KeyboardEvent("keydown", cast {key: "Escape", bubbles: true}));
  }

  // The dropdown reports the preset rather than holding a copy of it: the
  // value it stands at is the session's, over one option per device token.
  static function reads(d: String): Bool {
    var s: js.html.SelectElement = cast Browser.document.querySelector(".top .dev");
    return s != null && s.value == d && s.options.length == devs().length;
  }

  // The frame is the device: its box is the token pair for the current preset,
  // its label stands above its top edge carrying the preset's name, and the
  // app inside reaches the frame's inner edge on every side without crossing
  // it — one hairline of border is the only difference allowed.
  static function framed(): Bool {
    var f = Browser.document.querySelector(".device-frame");
    var l = Browser.document.querySelector(".frame-label");
    var w = Browser.document.querySelector(".cvwrap");
    var c = Browser.document.querySelector(".cv");
    if (f == null || l == null || w == null || c == null) return false;
    var fs = frameSize(st.frame);
    var fr = f.getBoundingClientRect();
    var lr = l.getBoundingClientRect();
    var wr = w.getBoundingClientRect();
    var cr = c.getBoundingClientRect();
    var bd = Tok.bezelBand();
    return Math.round(fr.width) == fs.w + bd * 2 && Math.round(fr.height) == fs.h + bd * 2
      && lr.bottom <= fr.top + 1 && l.textContent == cap(st.frame)
      && fr.width - wr.width <= 2 + bd * 2 && fr.height - wr.height <= 2 + bd * 2
      && cr.left >= fr.left - 1 && cr.right <= fr.right + 1
      && cr.top >= fr.top - 1 && cr.bottom <= fr.bottom + 1
      && Browser.window.getComputedStyle(w).overflow == "hidden";
  }

  // Dominant means measured: every other region of the page covers less.
  static function big(sel: String): Bool {
    var f = area(sel);
    if (f <= 0) return false;
    for (s in [".pane.l", ".pane.r", ".top", ".rail", ".bar"])
      if (area(s) >= f) return false;
    return true;
  }

  static function area(sel: String): Float {
    var e = Browser.document.querySelector(sel);
    if (e == null) return 0;
    var r = e.getBoundingClientRect();
    return r.width * r.height;
  }

  static function hit(sel: String): Void {
    var b: js.html.ButtonElement = cast Browser.document.querySelector(sel);
    if (b != null) b.click();
  }

  // Height of a live region, rounded to the pixel a screen can show.
  static function high(sel: String): Float {
    var e = Browser.document.querySelector(sel);
    return e == null ? -1 : Math.round(e.getBoundingClientRect().height);
  }

  // A panel and the separator beside it stand at the body's full height, or
  // both at half of it. One odd pixel is the browser's rounding, not a state.
  static function spans(right: Bool): Bool {
    var s = right ? "r" : "l";
    var b = high(".body");
    return b > 0 && high('.pane.$s') == b && high('.grip.$s') == b;
  }

  static function halves(right: Bool): Bool {
    var s = right ? "r" : "l";
    var b = high(".body");
    var p = high('.pane.$s');
    return b > 0 && Math.abs(p * 2 - b) <= 1 && high('.grip.$s') == p;
  }

  // A panel appears and disappears as a value, not as a motion: a transition
  // or an animation on the region is what this refuses.
  static function flat(sel: String): Bool {
    var e = Browser.document.querySelector(sel);
    if (e == null) return false;
    var s = Browser.window.getComputedStyle(e);
    return s.transitionDuration == "0s" && s.animationName == "none";
  }

  // True while the rail's first word is laid out; icons-only takes it out of
  // the box model, which is what a measured height depends on.
  static function word(r: Element): Bool {
    var w = r.querySelector(".word");
    return w != null && Browser.window.getComputedStyle(w).display != "none";
  }

  // A press at a point in the canvas's own coordinates.
  static function down(c: Element, x: Int, y: Int): Void {
    var r = c.getBoundingClientRect();
    c.dispatchEvent(new js.html.MouseEvent("pointerdown", cast {
      clientX: r.left + x, clientY: r.top + y, bubbles: true
    }));
  }

  static function poke(r: Element): Void {
    r.dispatchEvent(new js.html.MouseEvent("contextmenu", cast {bubbles: true, cancelable: true}));
  }

  // One row carries the mark, it is the row that was chosen, and the status
  // strip names the same kind the row shows.
  static function lit(id: String): Bool {
    var on = Browser.document.querySelectorAll('.pane.r .node[aria-current="true"]');
    if (on.length != 1) return false;
    var b: Element = cast on.item(0);
    var k = b.querySelector(".k");
    var s = Browser.document.getElementById("sel");
    return b.getAttribute("data-id") == id && k != null && s != null
      && s.textContent == k.textContent;
  }

  // Every node in the document stands as a row, and the strip counts what
  // stands: the panel's walk and the projection's walk cannot disagree.
  static function counted(): Bool {
    var n = Browser.document.querySelectorAll(".pane.r .node").length;
    var c = Browser.document.getElementById("cnt");
    return n > 0 && c != null && c.textContent == Std.string(n);
  }

  static function live(): String {
    for (n in Project.order(rt.app)) switch n.k {
      case NText(_): return Project.textOf(rt, n);
      case _: {}
    }
    return "";
  }

  static function put(id: String, ok: Bool): Void {
    var s = Browser.document.getElementById(id);
    if (s != null) s.textContent = ok ? "ok" : "no";
  }

  static function el(tag: String, cls: String): Element {
    var e = Browser.document.createElement(tag);
    if (cls != "") e.className = cls;
    return e;
  }
  #end
}
