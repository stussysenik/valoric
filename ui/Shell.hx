package ui;

import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.events.EventKind;
import kernel.golem.Golem;
import kernel.golem.Provider;
import ui.Backend;
import ui.Project;

#if js
import js.Browser;
import js.html.Element;
import js.html.CanvasElement;
#end

// One workspace, switched by the bottom rail.
enum PageKind { PDesign; PLogic; PMotion; }

// The ask, closed at three states: nothing asked, waiting on the wire, holding
// a parsed proposal. Every surface that shows the golem is a rendering of this
// one value, so a control cannot render while its act would do nothing.
enum Bid { BNone; BWait(at: Float); BHold(app: App); }

// A command is a name a person reads and an id everything else dispatches. One
// row here yields the control, the menu item, the palette row and the chord —
// a surface that acts without an id in this table is a second implementation.
typedef Cmd = {id: String, name: String};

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
  public var zoom: Int;     // stage display scale, percent
  public var tl: Int;       // timeline height on the page that draws time
}

class Shell {
  public static final chrome: Array<String> = [
    "Design", "Logic", "Motion", "Publish", "Reset", "Layers",
    "View", "Remix", "App", "Copy link", "Trigger", "Effect", "Track",
    "Run", "Play", "Insert", "Desktop", "Tablet", "Phone",
    "Inspector", "Palette", "Half", "Preview", "Zoom In", "Zoom Out",
    "Commands", "Undo", "Redo"
  ];

  static final MAX = 32;

  public static function start(): St {
    return {
      page: PDesign, sel: null,
      left: Tok.dock("default"), right: Tok.dock("default"),
      lopen: [for (p in pages) true], ropen: [for (p in pages) true],
      lhalf: [for (p in pages) false], rhalf: [for (p in pages) false],
      frame: "desktop", words: true, peek: true, playing: false, zoom: 100,
      tl: tlTok("min")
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
      zoom: s.zoom, tl: s.tl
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

  public static function zoom(s: St, step: Int): St {
    var n = dup(s);
    n.zoom = Std.int(Math.min(200, Math.max(25, s.zoom + step)));
    return n;
  }

  // The device preset is one session value held for the whole workspace, not
  // per page: the frame on Design and the frame on Motion are the same device.
  public static function dev(s: St, key: String): St {
    var n = dup(s);
    n.frame = key;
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

  // The timeline is the third dock and its height is one workspace value: it
  // stands on the page that draws time and on no other, so there is no second
  // page whose height could differ from it.
  public static function resizeT(s: St, h: Int): St {
    var n = dup(s);
    n.tl = fit(h, tlTok("min"), tlTok("max"));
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
      case "Zoom Out": '<circle cx="7" cy="7" r="4.5"/><path d="M4.5 7h5"/><path d="M10.5 10.5l3 3"/>';
      case "Reset": '<path d="M13 8a5 5 0 1 1-1.8-3.8"/><path d="M13 2.5V6H9.5"/>';
      case _: "";
    }
    return body == "" ? "" : '<svg viewBox="0 0 16 16" aria-hidden="true">$body</svg>';
  }

  static var tk: Dynamic = null;

  public static function slotTok(key: String): Int {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    return Reflect.field(Reflect.field(Reflect.field(tk, "workbench"), "slot"), key);
  }

  public static function tlTok(key: String): Int {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    return Reflect.field(Reflect.field(Reflect.field(tk, "workbench"), "timeline"), key);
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

  // One sample per NodeKind constructor, both stack directions. The Insert
  // list is these samples spoken by Say, so it carries the words the Layers
  // rows carry and nothing the grammar cannot hold. A constructor added to
  // the IR fails Say's switch to compile; a sample missing here fails the
  // workspace test against the constructor set.
  public static final samples: Array<NodeKind> = [
    NStack(DV, Within, []), NStack(DH, Within, []),
    NText(""), NButton("", AIncr("")), NInput("", ""),
    NEach("", []), NImg("", ""), NGrid(C2, Within, []), NScreen("", [])
  ];

  public static function parts(): Array<String> {
    var out: Array<String> = [];
    for (k in samples) {
      var w = Say.kind(({id: "", k: k} : Node));
      if (out.indexOf(w) < 0) out.push(w);
    }
    return out;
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

  public static final menus: Array<String> = ["File", "Edit", "Page", "View"];

  // The registry: every named act a page carries, derived from the sources
  // that already say what exists — the page list, the page's own two panels,
  // the device tokens. A panel or a device added to its source is dispatched
  // by construction, so no second list can fall out of step with the first.
  // Page-specific verbs stand in their own page's registry alone; what the
  // shell can do anywhere stands in every one.
  public static function commands(p: PageKind): Array<Cmd> {
    var out: Array<Cmd> = [
      for (q in pages) {id: "page." + pageName(q).toLowerCase(), name: pageName(q)}
    ];
    for (s in panes(p)) out.push({id: "panel." + s.toLowerCase(), name: s});
    for (d in devs()) out.push({id: "dev." + d, name: cap(d)});
    switch p {
      case PDesign: out.push({id: "insert", name: "Insert"});
      case PLogic: out.push({id: "preview", name: "Preview"});
      case PMotion:
    }
    if (p != PLogic) {
      out.push({id: "zoom.in", name: "Zoom In"});
      out.push({id: "zoom.out", name: "Zoom Out"});
    }
    out.push({id: "reset", name: "Reset"});
    out.push({id: "edit.undo", name: "Undo"});
    out.push({id: "edit.redo", name: "Redo"});
    out.push({id: "publish", name: "Publish"});
    out.push({id: "palette", name: "Commands"});
    return out;
  }

  // The menu a command hangs in, read off its id. The bar is a rendering of
  // the registry, so the grouping is a function of the id and never a field
  // a row could carry a second, differing answer in.
  public static function group(id: String): String {
    if (id.indexOf("page.") == 0) return "Page";
    if (id.indexOf("panel.") == 0 || id.indexOf("dev.") == 0
        || id.indexOf("zoom.") == 0 || id == "preview" || id == "palette")
      return "View";
    if (id == "publish") return "File";
    return "Edit";
  }

  // The chord a menu bar can draw beside a command: the host's equivalent is
  // ⌘ and one key, so a chord carrying any further modifier draws none rather
  // than a shortcut that is not the one bound.
  public static function chordKey(id: String): String {
    for (b in binds)
      if (b.cmd == id)
        return b.chord.indexOf("shift+") >= 0 ? "" : b.chord.substr(4);
    return "";
  }

  // The page's registry read as a menu bar: titles and shortcuts only, since
  // the host holds no handler of its own and hands every activation back.
  public static function table(p: PageKind): Array<{name: String, key: String, menu: String}> {
    return [
      for (c in commands(p)) {name: c.name, key: chordKey(c.id), menu: group(c.id)}
    ];
  }

  public static function menu(p: PageKind): Array<{name: String, items: Array<{name: String, key: String}>}> {
    var t = table(p);
    return [
      for (m in menus)
        {name: m, items: [for (c in t) if (c.menu == m) {name: c.name, key: c.key}]}
    ];
  }

  // The ask's state and its clock. The clock is bound to the wall by the shell
  // and to a counter by a test, so elapsed time is a value the gate can read.
  public static var bid: Bid = BNone;
  public static var clock: Void->Float = function() return 0;

  // Which ask an answer belongs to. A continuation that lands after its ask was
  // abandoned — a reject, a second ask, a document step — carries a stale mark
  // and is discarded unread rather than painting over what replaced it.
  static var era = 0;

  // Submit. The golem is handed what was asked of it together with the
  // document's own canonical bytes, so one path serves a creation and a change
  // to what is on screen. Whatever it answers is driven through the kernel's
  // repair loop: the two-invocation bound, the identical-bytes stop and the
  // trail order are the kernel's and are not duplicated here.
  public static function fire(g: Provider, w: kernel.golem.Wire, said: String, doc: String,
      no: Refusal->Void, hold: App->Void): Void {
    var mine = ++era;
    bid = BWait(clock());
    Golem.spawn(g, w, said + "\n" + doc, a -> switch a {
      case ANo(r): landNo(mine, no, r);
      case ABytes(b): kernel.ir.Repair.parseAsync(b, Golem.ask(g, w), r -> switch r {
        case RTrail(t): landNo(mine, no, t[t.length - 1]);
        case RApp(app, _): if (mine == era) { bid = BHold(app); hold(app); }
      });
    });
  }

  // Abandon whatever stands: a rejected proposal, an ask in flight, a document
  // step that moved on. The era advances, so an answer still on its way lands
  // stale and changes nothing.
  public static function drop(): Void {
    era++;
    bid = BNone;
  }

  static function landNo(mine: Int, no: Refusal->Void, r: Refusal): Void {
    if (mine != era) return;
    bid = BNone;
    no(r);
  }

  // The keymap is data: a chord and the id it aims at. Nothing here holds a
  // body, so a binding cannot drift from the command it names, and a rebound
  // chord is one row changed rather than a handler moved.
  public static final binds: Array<{chord: String, cmd: String}> = [
    {chord: "cmd+1", cmd: "page.design"},
    {chord: "cmd+2", cmd: "page.logic"},
    {chord: "cmd+3", cmd: "page.motion"},
    {chord: "cmd+k", cmd: "palette"},
    {chord: "cmd+z", cmd: "edit.undo"},
    {chord: "cmd+shift+z", cmd: "edit.redo"},
    {chord: "cmd+=", cmd: "zoom.in"},
    {chord: "cmd+-", cmd: "zoom.out"}
  ];

  // Ranking is pure so the palette's order is a value, not a rendering: a
  // whole query early in the title beats one late, and a title that only
  // holds the letters in order beats every whole match by nothing. -1 refuses.
  public static function score(q: String, name: String): Int {
    if (q == "") return 0;
    var s = name.toLowerCase();
    var t = q.toLowerCase();
    var at = s.indexOf(t);
    if (at >= 0) return at;
    var i = 0;
    var first = -1;
    var last = -1;
    for (k in 0...s.length) {
      if (i < t.length && s.charAt(k) == t.charAt(i)) {
        if (first < 0) first = k;
        last = k;
        i++;
      }
    }
    return i == t.length ? 100 + (last - first) : -1;
  }

  // The rows a query leaves standing, best first and stable in registry order
  // where two rank alike — an empty query lists the whole registry, so the
  // commands no chord reaches are still one keystroke from being read.
  public static function sift(q: String, cs: Array<Cmd>): Array<Cmd> {
    var hit = [for (c in cs) if (score(q, c.name) >= 0) c];
    haxe.ds.ArraySort.sort(hit, function(a, b) return score(q, a.name) - score(q, b.name));
    return hit;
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
  static var pal: Element;

  static var t0: Float = 0;
  static var first = true;

  #if editharness
  // The falsifier's two reads, behind the flag so the release face carries
  // neither. `painted` fires inside the frame that submitted, which is what
  // makes a latency a measurement of confirmed feedback rather than of the
  // call that asked for it; `probe` hands out the geometry the parts stand at,
  // since a gesture aimed anywhere else would measure a miss.
  public static var painted: Null<Void -> Void> = null;

  public static function probe(): {app: App, hits: Array<Hit>, sel: Null<NodeId>,
      frame: String, versions: Int} {
    return {app: rt.app, hits: hits, sel: st.sel, frame: st.frame,
            versions: hist.versions.length};
  }
  #end

  public static function mount(d: App, appName: String, started: Float): Void {
    rt = Eval.init(d);
    hist = ui.Hist.Doc.start(rt);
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
      menu: function() return haxe.Json.stringify(menu(st.page)),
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
    if (Browser.window.location.search.indexOf("selftest") >= 0) selfTest();
  }

  // The bodies, dispatched by id. Group ids are resolved against the same
  // derivations the registry is built from, so a panel or a device added to
  // its source arrives here already carrying an act. An id off the page's
  // registry never reaches this: `run` refuses it first.
  static function perform(id: String): Void {
    for (p in pages)
      if (id == "page." + pageName(p).toLowerCase()) { st = go(st, p); buildPage(); return; }
    for (s in panes(st.page))
      if (id == "panel." + s.toLowerCase()) {
        var right = panes(st.page)[1] == s;
        st = show(st, right, !shown(st, right));
        buildPage();
        return;
      }
    // Swapping the device is an act like any other: one row in the registry,
    // and the dropdown is a rendering of it rather than a second body.
    for (d in devs())
      if (id == "dev." + d) { st = dev(st, d); buildPage(); return; }
    switch id {
      case "reset": into(Eval.init(rt.app), "reset"); fill();
      case "preview": st = peek(st, !st.peek); buildPage();
      case "zoom.in": st = zoom(st, 25); buildPage();
      case "zoom.out": st = zoom(st, -25); buildPage();
      case "insert": insert();
      case "publish": toggle();
      case "palette": openPal();
      case "edit.undo": walk(ui.Hist.Doc.undo(hist), "undo");
      case "edit.redo": walk(ui.Hist.Doc.redo(hist), "redo");
      case _: throw 'command "$id" is in the registry with no act';
    }
  }

  // Undo and redo are one act: the history moves and the document becomes the
  // state it moved to. A walk that moved nothing, or one the grammar refuses,
  // leaves both standing — the ledger is never ahead of what is on screen.
  static function walk(next: Hist, act: String): Void {
    if (next.head == hist.head) return;
    switch ui.Hist.Doc.restore(rt, next.cur) {
      case SOk(back):
        hist = next;
        land(back);
        // A version the walk left behind may have held the selected part; the
        // selection is one value, so it is cleared rather than left naming
        // something the document no longer has.
        if (st.sel != null && picked() == null) st = select(st, null);
        Log.emit(Struct, patched(), act);
        contentDirty = true; overlayDirty = true;
        hush();
        fill();
      case SRefusal(r): say(r);
    }
  }

  // The one reader of the keymap. The event is normalized to the chord grammar
  // the table is written in, so a binding is compared as data instead of each
  // command carrying a key of its own.
  static function key(e: js.html.KeyboardEvent): Void {
    if (e.key == "Escape") {
      if (pal != null) { shut(); return; }
      if (pop != null) { close(); return; }
    }
    if (!e.metaKey) return;
    var chord = "cmd+" + (e.shiftKey ? "shift+" : "") + e.key.toLowerCase();
    for (b in binds)
      if (b.chord == chord) {
        e.preventDefault();
        run(b.cmd);
        return;
      }
  }

  // One dispatch seam. An id resolves in the page's registry; a title resolves
  // too, since the native menu bar and the older verdicts name commands the
  // way a person reads them. Anything else is not a command here and refuses.
  static function run(cmd: String): Void {
    for (c in commands(st.page))
      if (c.id == cmd || c.name == cmd) { perform(c.id); return; }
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
      b.onclick = function(_) run("page." + pageName(p).toLowerCase());
      seg.appendChild(b);
    }
    r.appendChild(seg);

    var pub = ctl("ctl cmd pub", "Publish");
    pub.onclick = function(e) { e.stopPropagation(); run("publish"); };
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
    b.onclick = function(_) run("panel." + name.toLowerCase());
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
    b.onclick = function(_) run("preview");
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
    s.onchange = function(e: Dynamic) run("dev." + e.target.value);
    return s;
  }

  static function zoomCtl(name: String, id: String): Element {
    var b = ctl("ctl cmd zoom", name);
    b.onclick = function(_) run(id);
    return b;
  }

  static function zoomVal(): Element {
    var z = el("span", "zv");
    z.textContent = st.zoom + "%";
    return z;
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
      cv.onpointerdown = function(e) {
        var r = cv.getBoundingClientRect();
        var fs = frameSize(st.frame);
        var x = Std.int((e.clientX - r.left) * fs.w / r.width);
        var y = Std.int((e.clientY - r.top) * fs.h / r.height);
        var id = Project.at(hits, x, y);
        var h = null;
        if (id != null)
          for (hit in hits) if ((hit.id : String) == (id : String)) { h = hit; break; }
        // A part is taken on the first press, the way every direct-manipulation
        // tool takes one — selecting first would cost a second gesture. What
        // the press MEANT is read on release: a pointer that never moved is a
        // press, one that moved is a move.
        if (h != null) {
          // The press opens a gesture, and a mark is what closes the group
          // before it: whatever was being typed is one op, and what this
          // gesture becomes is another.
          Log.emit(Mark, (id : String));
          st = select(st, id);
          dragNode = {id: id, ox: x - h.x, oy: y - h.y, px: h.x, py: h.y,
                      sx: x, sy: y, moved: false};
          cv.setPointerCapture(e.pointerId);
          fill();
        } else {
          tap(null);
        }
      };
      cv.onpointermove = function(e) {
        if (dragNode != null) {
          var r = cv.getBoundingClientRect();
          var fs = frameSize(st.frame);
          var x = Std.int((e.clientX - r.left) * fs.w / r.width);
          var y = Std.int((e.clientY - r.top) * fs.h / r.height);
          var nx = x - dragNode.ox;
          var ny = y - dragNode.oy;
          var u = Tok.unit();
          var px = Math.round(nx / u) * u;
          var py = Math.round(ny / u) * u;
          if (Edit.moved(dragNode.sx, dragNode.sy, x, y, u)) dragNode.moved = true;
          dragNode.px = px;
          dragNode.py = py;
          overlayDirty = true;
          fill();
        }
      };
      cv.onpointerup = function(e) {
        if (dragNode == null) return;
        var d = dragNode;
        dragNode = null;
        cv.releasePointerCapture(e.pointerId);
        overlayDirty = true;
        if (!d.moved) { tap(d.id); return; }
        // The ghost's own corner is where the part was let go — the pointer
        // may sit anywhere inside it.
        var doc = Edit.drop(rt.app, d.id, d.px + d.ox, d.py + d.oy, hits);
        // A drop the tree cannot hold is a refusal, not a no-op: the ghost
        // goes back to where the part still stands, and the reason is told
        // once — silence would read as the gesture having landed.
        if (doc == null) {
          say(({gate: G2Graph, path: (d.id : String),
                msg: "nothing here can hold it"} : Refusal));
          fill();
          return;
        }
        switch ui.Hist.Doc.morph(rt, doc) {
          case SOk(next): into(next, "move");
          case SRefusal(r): say(r);
        }
        fill();
      };
    }
    cvwrap.appendChild(cv);
    df.appendChild(cvwrap);
    s.appendChild(df);
    if (cls == "stage") {
      var z = st.zoom / 100;
      df.style.width = Math.round((w + bd * 2) * z) + "px";
      df.style.height = Math.round((h + bd * 2) * z) + "px";
    }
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
      t.appendChild(zoomCtl("Zoom Out", "zoom.out"));
      t.appendChild(zoomVal());
      t.appendChild(zoomCtl("Zoom In", "zoom.in"));
    }

    if (st.page == PLogic) t.appendChild(eye());

    // Insert offers what the artboard can hold, so it stands on the page that
    // draws the artboard.
    if (st.page == PDesign) {
      var add = ctl("ctl cmd add", "Insert");
      add.onclick = function(e) { e.stopPropagation(); run("insert"); };
      t.appendChild(add);
    }

    // The Logic page's subject is the app running, so the act that returns it
    // to its start stands there. The control is a rendering of the command the
    // menu and the palette already carry — one body, dispatched through run().
    if (st.page == PLogic) {
      var rst = ctl("ctl cmd rst", "Reset");
      rst.onclick = function(e) { e.stopPropagation(); run("reset"); };
      t.appendChild(rst);
    }

    t.appendChild(pin(side[0], false));

    var tright = pin(side[1], true);
    tright.style.marginLeft = "auto";
    t.appendChild(tright);

    var tpub = ctl("ctl cmd pub", "Publish");
    tpub.onclick = function(e) { e.stopPropagation(); run("publish"); };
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
            gcv.setAttribute("role", "img");
            gcv.setAttribute("aria-label", pageName(PLogic));
            gback = Backend.make(BkCanvas2d, gcv);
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

    // The timeline is a dock of the page, not of the artboard region: it runs
    // the width the panels and the stage together occupy, so the separator
    // above it divides the whole body from it.
    if (st.page == PMotion) {
        var tl = buildTimeline();
        workspace.appendChild(gripH(tl));
        workspace.appendChild(tl);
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
      grade("Remix", "—", false);
      grade("App", "—", false);
    });
  }

  // The parts the grammar can hold, named the way the Layers rows name them.
  // v0 reports the list; a row is a value, never a control that does nothing.
  static function insert(): Void {
    popover("ins", "add", function() {
      for (p in parts()) {
        var row = el("div", "prow");
        var k = el("span", "pk");
        k.textContent = p;
        row.appendChild(k);
        pop.appendChild(row);
      }
    });
  }

  // The palette names what the grammar can hold, off the same derivation the
  // Insert verb reads, so the two surfaces cannot name different vocabularies.
  // v0 states the parts; placing one belongs to the editor change, and a row
  // that acted here would be a second way to do it.
  static function cats(into: Element): Void {
    for (p in parts()) {
      var row = el("div", "cat");
      var k = el("span", "pk");
      k.textContent = p;
      row.appendChild(k);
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

  // The registry read as a surface: one field over the rows it leaves standing.
  // The rows are the panel's own block, so the palette is an arrangement of the
  // library rather than a second kind of list. They belong to the page that was
  // standing when it opened, which is why the page's rebuild takes it away.
  static function openPal(): Void {
    if (pal != null) { shut(); return; }
    close();
    var t = Browser.document.querySelector(".top");
    if (t == null) return;
    pal = el("div", "pal");
    pal.onpointerdown = function(e) e.stopPropagation();
    var q: js.html.InputElement = cast el("input", "ctl cmd");
    q.setAttribute("aria-label", "Commands");
    q.setAttribute("type", "text");
    var rows = el("div", "rows");
    pal.appendChild(q);
    pal.appendChild(rows);
    t.appendChild(pal);
    // The field is the whole control: what is typed is a query, Enter takes
    // the row the ranking put first, and the rows are rewritten in place so
    // the box never changes the geometry of the toolbar it hangs from.
    var draw = function() {
      rows.innerHTML = "";
      for (c in sift(q.value, commands(st.page))) {
        var b = el("button", "ctl node");
        b.setAttribute("data-id", c.id);
        b.textContent = c.name;
        b.onclick = function(_) { shut(); run(c.id); };
        rows.appendChild(b);
      }
    };
    draw();
    q.oninput = function(_) draw();
    q.onkeydown = function(e: js.html.KeyboardEvent) {
      if (e.key != "Enter") return;
      var hit = sift(q.value, commands(st.page));
      if (hit.length == 0) return;
      var id = hit[0].id;
      shut();
      run(id);
    };
    q.focus();
  }

  static function shut(): Void {
    if (pal == null) return;
    pal.remove();
    pal = null;
  }

  static function close(): Void {
    shut();
    if (pop == null) return;
    pop.remove();
    pop = null;
  }

  static function away(e: js.html.PointerEvent): Void {
    if (pal != null && !pal.contains(cast e.target)) shut();
    if (pop == null) return;
    var t: Element = cast e.target;
    // The verb's own icon and word are inside the button, so the test is the
    // control the click landed in, never the element it landed on.
    if (!pop.contains(t) && t.closest(".pub, .add") == null) close();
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

  // The one place the runtime moves after mount. A step lands here and so does
  // a walk back through the versions the ledger already holds, so no surface
  // can reach the document except through the history.
  static function land(next: Rt): Void {
    rt = next;
  }

  static function into(next: Rt, act: String): Void {
    land(next);
    var was = hist.head;
    hist = ui.Hist.Doc.step(hist, rt, act);
    // A step that patched nothing is no struct: the corpus records the act
    // that landed — the pointer, the keystroke — and the commit only when a
    // version carries it. The path is the one the op patched, so the acts and
    // the ledger name the same place.
    if (hist.head != was) {
      Log.emit(Struct, patched(), act);
      contentDirty = true;
      hush();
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
    if (bar != null) {
      bar.textContent = r.render();
      bar.classList.add("bad");
    }
  }

  // The sentence stands until the document moves again: a refusal about a
  // value nobody is telling any more is noise, and a strip that keeps it
  // reads as the state of the document rather than of the last gesture.
  static function hush(): Void {
    var bar = Browser.document.getElementById("note");
    if (bar != null) {
      bar.textContent = "";
      bar.classList.remove("bad");
    }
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

  // The timeline's separator. The dock is pinned to the bottom of the window,
  // so what the drag sets is the distance from the pointer to that edge — the
  // same shape the right dock's separator has, measured on the other axis.
  static function gripH(dock: Element): Element {
    var g = el("div", "ctl grip h");
    g.setAttribute("role", "separator");
    g.setAttribute("aria-label", "Track");
    g.setAttribute("aria-orientation", "horizontal");
    g.setAttribute("tabindex", "0");
    var set = function(h: Int) {
      st = resizeT(st, h);
      dock.style.height = st.tl + "px";
      contentDirty = true; overlayDirty = true;
    };
    var cur = function() return st.tl;
    var pos = function(e: js.html.PointerEvent)
      return Std.int(Browser.window.innerHeight - e.clientY);
    drag(g, set, cur, pos);
    return g;
  }

  // Time read as a structure. The ruler is the motion token's scale, the track
  // column is what carries motion, and a document that carries none shows the
  // column with zero rows under it — the empty region is the real shape of the
  // thing, never a sentence about what will be here later.
  static function buildTimeline(): Element {
    var tl = el("div", "timeline");
    tl.style.height = st.tl + "px";

    var ru = el("div", "tl-ruler");
    for (t in ruler()) {
      var k = el("span", "tl-tick");
      k.textContent = t;
      ru.appendChild(k);
    }
    tl.appendChild(ru);

    var tr = el("div", "tl-tracks");
    var hd = el("div", "tl-header");
    hd.textContent = "Track";
    tr.appendChild(hd);
    for (n in tracks(rt)) {
      var r = el("div", "tl-row");
      r.textContent = n;
      tr.appendChild(r);
    }
    tl.appendChild(tr);
    return tl;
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
  }

  static function tree(): Void {
    if (layers == null) return;
    layers.innerHTML = "";
    var flat: Array<{n: Node, d: Int}> = [];
    depth(rt.app.root, 0, flat);
    var on = Project.shown(rt);
    for (r in flat) {
      var b = el("button", "ctl node");
      b.setAttribute("data-id", (r.n.id : String));
      if (on.exists(r.n.id)) b.setAttribute("data-shown", "true");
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
      // Every screen is listed, shown or not; the mark says which is on.
      case NScreen(_, kids): for (k in kids) depthEntry(k, d + 1, out);
      case _: {}
    }
  }

  static function depthEntry(e: ChildEntry, d: Int, out: Array<{n: Node, d: Int}>): Void {
    out.push({n: {id: e.id, k: e.k}, d: d});
    switch e.k {
      case NStack(_, _, kids): for (k in kids) depthEntry(k, d + 1, out);
      case NEach(_, kids): for (k in kids) depthEntry(k, d + 1, out);
      // Every screen is listed, shown or not; the mark says which is on.
      case NScreen(_, kids): for (k in kids) depthEntry(k, d + 1, out);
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
            back.submit(cachedFrame, over);
          }
          if (first) {
            first = false;
            var ms = Browser.window.performance.now() - t0;
            var fr = Browser.document.getElementById("fr");
            if (fr != null) fr.textContent = Std.string(Math.round(ms * 10) / 10);
          }
        }
        // The graph is submitted from the page that carries it: on any other
        // page its wrapper is off the document and its box is nothing.
        if (st.page == PLogic && gcv != null && gwrap != null) {
          var r = gwrap.getBoundingClientRect();
          var w = Std.int(r.width);
          var h = Std.int(r.height);
          gback.resize(w, h);
          gback.submit(Project.graph(rt, w, h, gback.measure));
        }
        #if editharness
        // Last inside the frame that drew: the work above has been submitted,
        // so a clock read here is the feedback's own moment.
        if (painted != null) painted();
        #end
      }
      loop();
    });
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
    var hush = hushed();

    // The palette is the grammar read back as names: the parts Insert offers,
    // in that order, under the word the page gives the left panel. It stands
    // on Logic and nowhere else, holds no control, and comes back the same
    // through the two rebuilds that discard it — the panel closed and
    // reopened, and the page left and returned to.
    run(pageName(PLogic));
    var cat = lists() && quiet("r") && pt("r") == panes(st.page)[1];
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

    // The keymap is what the hand reaches the registry through. Each chord is
    // dispatched as the event a keyboard sends, so what is proved is the
    // binding and the command together: the three pages walk under their
    // numbers, and ⌘Z / ⇧⌘Z move the ledger back and forward over a real edit.
    chord("2", false);
    var walked = st.page == PLogic;
    chord("3", false);
    walked = walked && st.page == PMotion;
    chord("1", false);
    walked = walked && st.page == PDesign;
    // A press moves the running app, not its document, so what undo has to put
    // back is the value on screen — read off the projection, never off state
    // the walk could have left standing.
    var vs = hist.versions.length;
    var was = live();
    tap("inc");
    var stepped = hist.versions.length == vs + 1 && live() != was;
    chord("z", false);
    stepped = stepped && live() == was && hist.versions.length == vs + 1;
    chord("z", true);
    stepped = stepped && live() != was;
    chord("z", false);
    var chords = walked && stepped && live() == was;

    // ⌘K is the registry read as a surface. An empty query stands for the
    // whole of the page's registry, a query leads with what it names, Enter
    // runs that row, and Escape leaves the page exactly as it found it.
    chord("k", false);
    var box = Browser.document.querySelector(".pal");
    var okPal = box != null
      && box.querySelector('input.ctl.cmd[aria-label="Commands"]') != null
      && box.querySelectorAll(".rows .ctl.node").length == commands(st.page).length;
    var q: js.html.InputElement = cast box.querySelector("input");
    q.value = "log";
    q.dispatchEvent(new js.html.Event("input", cast {bubbles: true}));
    var lead: Element = cast box.querySelector(".rows .ctl.node");
    okPal = okPal && lead != null && lead.getAttribute("data-id") == "page.logic";
    q.dispatchEvent(new js.html.KeyboardEvent("keydown", cast {key: "Enter", bubbles: true}));
    okPal = okPal && st.page == PLogic && Browser.document.querySelector(".pal") == null;
    chord("k", false);
    okPal = okPal && Browser.document.querySelector(".pal") != null;
    esc();
    okPal = okPal && Browser.document.querySelector(".pal") == null;

    // Reset is the logic page's verb and genesis is the document's own initial
    // state, never a stored snapshot: the target is evaluated fresh from the
    // same document, presses move the value off it, and the verb puts it back
    // while the document's bytes stand still and the ledger gains a version.
    // The control is page-specific, so the other two toolbars must not carry it.
    run("page.logic");
    // The bytes are read here rather than at the top of the walk: the blocks
    // above commit real edits, so what this one owes is that Reset moves the
    // document not at all — not that the document is the one it started at.
    var docR = Ser.serializeApp(rt.app);
    var zero = valOf(Eval.init(rt.app));
    var runv = Browser.document.querySelector(".top .rst") != null;
    tap("inc");
    tap("inc");
    runv = runv && live() != zero;
    var rvs = hist.versions.length;
    hit(".top .rst");
    runv = runv && live() == zero && hist.versions.length > rvs
      && Ser.serializeApp(rt.app) == docR;
    for (p in [PDesign, PMotion]) {
      run("page." + pageName(p).toLowerCase());
      runv = runv && Browser.document.querySelector(".top .rst") == null;
    }

    // The timeline is a structure with nothing written in it: the ruler is the
    // token's scale tick for tick, the track column stands with as many rows as
    // the document has motion — zero today — and the region measures the height
    // the session holds it at. It belongs to the page that draws time, so the
    // other two must not carry it, and the separator above it is what resizes
    // it: one drag on the lattice, both bounds honoured.
    run("page.motion");
    var tlEl = Browser.document.querySelector(".timeline");
    var ticks = ruler();
    var time = tlEl != null
      && tlEl.querySelectorAll(".tl-ruler .tl-tick").length == ticks.length
      && tlEl.querySelector(".tl-ruler .tl-tick").textContent == ticks[0]
      && tlEl.querySelector(".tl-tracks .tl-header").textContent == "Track"
      && tlEl.querySelectorAll(".tl-row").length == tracks(rt).length
      && Math.round(tlEl.getBoundingClientRect().height) == st.tl;
    var grip = Browser.document.querySelector(".grip.h");
    var tl0 = st.tl;
    time = time && grip != null;
    if (grip != null) {
      grip.dispatchEvent(new js.html.KeyboardEvent("keydown",
        cast {key: "ArrowUp", bubbles: true}));
      time = time && st.tl == tl0 + Tok.unit()
        && Math.round(tlEl.getBoundingClientRect().height) == st.tl;
      // The floor is the token's, not the pointer's: a walk far below it stops
      // there rather than closing the region by drag.
      for (i in 0...40)
        grip.dispatchEvent(new js.html.KeyboardEvent("keydown",
          cast {key: "ArrowDown", bubbles: true}));
      time = time && st.tl == tlTok("min");
    }
    for (p in [PDesign, PLogic]) {
      run("page." + pageName(p).toLowerCase());
      time = time && Browser.document.querySelector(".timeline") == null
        && Browser.document.querySelector(".grip.h") == null;
    }

    // Navigation moves the artboard and nothing else. A two-screen document
    // is opened, every chrome region's box is dumped, the link on the
    // artboard is pressed through the pointer path, and the dump must come
    // back byte for byte (D68). ⌘Z then returns the prior screen — the set
    // is a step like any other, so the walk has no navigation code — and a
    // second ⌘Z hands the counter document back for the blocks that follow.
    // Both dumps are left on the verdict's element so the audit compares
    // bytes itself instead of trusting this page's word.
    run("page.design");
    var okNav = false;
    switch kernel.ir.Parse.parseApp('{
      "cells": [{"id":"nat","init":"one","ty":"str"}],
      "edges": [],
      "root": {"id":"nroot","k":"screen","at":"nat","kids":[
        {"id":"one","pos":"a0","k":"stack","dir":"v","gap":"within-group","kids":[
          {"id":"fwd","pos":"a0","k":"button","label":"Two","act":{"a":"set","cell":"nat","to":"two"}}
        ]},
        {"id":"two","pos":"a1","k":"text","content":"Two"}
      ]},
      "v": 0
    }') {
      case PApp(napp):
        into(Eval.init(napp), "open");
        fill();
        var opened = Project.shown(rt).exists("one")
          && Browser.document.querySelector('.node[data-id="one"][data-shown]') != null;
        var was = boxes();
        tap("fwd");
        var now = boxes();
        var movedTo = Project.shown(rt).exists("two")
          && Browser.document.querySelector('.node[data-id="two"][data-shown]') != null;
        chord("z", false);
        var came = Project.shown(rt).exists("one");
        chord("z", false);
        // The walk through a foreign document dropped the selection (its node
        // is not in that tree), so the row the audit expects marked is chosen
        // again — the block leaves the page as it found it.
        var top: js.html.ButtonElement = cast Browser.document.querySelector(".pane.r .node");
        if (top != null) top.click();
        okNav = opened && movedTo && came && was != "" && was == now;
        var s = Browser.document.getElementById("nav");
        if (s != null) {
          s.setAttribute("data-was", was);
          s.setAttribute("data-now", now);
        }
      case PRefusal(_):
    }
    put("nav", okNav);

    // The page edge is the margin token and nothing inside a panel out-pads
    // it (D40): the edge is editorial, the panel is dense. Padding is read
    // computed, so a rule holding a literal fails against the token file.
    var pm = Tok.margin("page");
    var marg = true;
    var ce = Browser.document.querySelector(".center");
    if (ce == null) marg = false
    else {
      var c = Browser.window.getComputedStyle(ce);
      marg = c.paddingLeft == pm + "px" && c.paddingRight == pm + "px"
        && c.paddingTop == pm + "px" && c.paddingBottom == pm + "px";
    }
    for (sel in [".top", ".ptitle", ".rows", ".node", ".prop"]) {
      var e = Browser.document.querySelector(sel);
      if (e == null) { marg = false; continue; }
      var c = Browser.window.getComputedStyle(e);
      marg = marg && pad(c.paddingLeft) <= pm && pad(c.paddingRight) <= pm;
    }
    put("marg", marg);

    // Space is conserved (D68): a panel toggle moves the panel, its separator
    // and the slot it releases — nothing else — and the round trip returns
    // every region to its bytes. Both dumps are left on the verdict's element
    // so the audit compares the round trip instead of trusting this page.
    var hb = boxes();
    var hold = true;
    for (side in [false, true]) {
      var pn = side ? ".pane.r" : ".pane.l";
      var g = side ? ".grip.r" : ".grip.l";
      var id = "panel." + panes(st.page)[side ? 1 : 0].toLowerCase();
      run(id);
      hold = hold && Browser.document.querySelector(pn) == null
        && still(hb, boxes(), [pn, g, ".cvwrap"]);
      run(id);
      hold = hold && boxes() == hb;
      hit(pn + " .half");
      hold = hold && halved(st, side) && boxes() != hb
        && still(hb, boxes(), [pn, g]);
      hit(pn + " .half");
      hold = hold && boxes() == hb;
    }
    var ha = boxes();
    hold = hold && ha == hb;
    var hs = Browser.document.getElementById("hold");
    if (hs != null) {
      hs.setAttribute("data-hb", hb);
      hs.setAttribute("data-ha", ha);
    }
    put("hold", hold);

    // A value never resizes its container (D68 rule 3): the inspector at the
    // document's widest row stands in the box it has with nothing selected,
    // and a value pushed past any width truncates instead of moving it. The
    // pushed dump is taken before the word is put back, and both dumps are
    // left on the verdict's element for the audit's own compare.
    clear();
    var wb = boxOf(".pane.l");
    var wid: Null<NodeId> = null;
    var wlen = -1;
    for (n in Project.order(rt.app))
      for (r in Say.rows(rt, n))
        if (r.val.length > wlen) { wlen = r.val.length; wid = n.id; }
    var wrow: js.html.ButtonElement =
      cast Browser.document.querySelector('.pane.r .node[data-id="$wid"]');
    var wide = wb != "" && wrow != null;
    if (wrow != null) {
      wrow.click();
      wide = wide && boxOf(".pane.l") == wb;
    }
    var wa = "";
    var pv = Browser.document.querySelector(".pane.l .prop span.pv");
    if (pv == null) wide = false
    else {
      var kept = pv.textContent;
      var push = StringTools.rpad("", "M", 80);
      pv.textContent = push;
      wa = boxOf(".pane.l");
      wide = wide && wa == wb;
      pv.textContent = kept;
    }
    var ws = Browser.document.getElementById("wide");
    if (ws != null) {
      ws.setAttribute("data-wb", wb);
      ws.setAttribute("data-wa", wa);
    }
    put("wide", wide);

    // The dump the audit reads is taken with the page as the walk left it, so
    // the verb that was standing when this block began is standing at the end.
    run("page.design");
    run("insert");

    put("chord", chords);
    put("pal", okPal);
    put("run", runv);
    put("time", time);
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
    put("hush", hush);
    put("cat", cat);
    put("wire", wire);
    put("peek", peek);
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

  // The refusal surface. A value off the scale paints the strip in the refusal
  // token — read back from the token file, so a literal fails here — records
  // one reject, and moves the ledger not at all. The sentence stands until a
  // step lands, and then it is gone: nothing else takes it away, and nothing
  // about it is a window over the work.
  static function hushed(): Bool {
    var bar = Browser.document.getElementById("note");
    var off = scaled();
    if (bar == null || off == null) return false;
    var o = Browser.document.createOptionElement();
    o.value = "Sideways";
    o.textContent = "Sideways";
    off.appendChild(o);

    var e0 = Log.count();
    var vs = hist.versions.length;
    choose(off, "Sideways");
    var rejects = 0;
    for (e in Log.since(e0)) if (e.k == Reject) rejects++;
    var ok = rejects == 1 && hist.versions.length == vs
      && bar.textContent != "" && bar.classList.contains("bad")
      && Browser.window.getComputedStyle(bar).backgroundColor
         == rgb(Tok.color(CRefuseSoft));

    var dd = field("Axis");
    if (dd == null) return false;
    choose(dd, dd.value == "Vertical" ? "Horizontal" : "Vertical");
    return ok && hist.versions.length == vs + 1
      && bar.textContent == "" && !bar.classList.contains("bad");
  }

  // A token's colour as the page reports one. Comparing paint to the token
  // file needs the two in one notation, and computed style gives this one.
  static function rgb(hex: String): String {
    var n = Std.parseInt("0x" + hex.substr(1));
    return 'rgb(${n >> 16 & 255}, ${n >> 8 & 255}, ${n & 255})';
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

  // Read-only is measured, not asserted: a control standing among the values
  // is what this refuses. Acting on a part goes through a named command.
  static function quiet(side: String): Bool {
    var p = Browser.document.querySelector('.pane.$side .rows');
    return p != null
      && p.querySelectorAll("button, input, select, a, [role=button]").length == 0;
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

  // One chord as a keyboard sends it: what is walked is the binding table, so
  // a verdict here cannot pass by calling the body the chord is meant to reach.
  static function chord(k: String, shift: Bool): Void {
    Browser.window.dispatchEvent(new js.html.KeyboardEvent("keydown",
      cast {key: k, metaKey: true, shiftKey: shift, bubbles: true, cancelable: true}));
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
    return valOf(rt);
  }

  // The first value the projection speaks, read off a given runtime — one walk
  // for the running state and for a genesis evaluated beside it, so a verdict
  // about Run compares against the document rather than against Run's own
  // last answer.
  static function valOf(r: Rt): String {
    for (n in Project.order(r.app)) switch n.k {
      case NText(_): return Project.textOf(r, n);
      case _: {}
    }
    return "";
  }

  // Every chrome region's box, one line of bytes. A region a page does not
  // carry reads as its absence, so a panel appearing on navigation fails the
  // byte compare exactly as a panel moving would (D68).
  static function boxes(): String {
    var b = new StringBuf();
    for (sel in [".top", ".pane.l", ".pane.r", ".grip.l", ".grip.r",
                 ".cvwrap", ".rail", ".bar", ".timeline", ".grip.h"]) {
      var e = Browser.document.querySelector(sel);
      if (e == null) { b.add(sel + ":none;"); continue; }
      var r = e.getBoundingClientRect();
      b.add(sel + ":" + r.left + "," + r.top + "," + r.width + "," + r.height + ";");
    }
    return b.toString();
  }

  // One region's box, the same bytes boxes() would give it.
  static function boxOf(sel: String): String {
    var e = Browser.document.querySelector(sel);
    if (e == null) return sel + ":none;";
    var r = e.getBoundingClientRect();
    return sel + ":" + r.left + "," + r.top + "," + r.width + "," + r.height + ";";
  }

  // Two dumps agree everywhere but the regions the act names: a byte moved
  // in any other segment is a neighbour paying for the toggle (D68).
  static function still(a: String, b: String, free: Array<String>): Bool {
    var xs = a.split(";");
    var ys = b.split(";");
    if (xs.length != ys.length) return false;
    for (i in 0...xs.length) {
      if (xs[i] == ys[i]) continue;
      if (free.indexOf(xs[i].split(":")[0]) < 0) return false;
    }
    return true;
  }

  static function pad(v: String): Float {
    return Std.parseFloat(v);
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
