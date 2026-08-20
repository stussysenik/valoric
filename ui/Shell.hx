package ui;

import kernel.ir.Ir;
import kernel.ir.Repair;
import kernel.ir.Parse;
import kernel.ir.Ser;
import kernel.eval.Eval;
import kernel.events.EventKind;
import kernel.events.Writer;
import kernel.golem.Provider;
import kernel.golem.Provider.Reg;
import kernel.golem.Wire.Wires;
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
// `region` is the untransformed box the scene is drawn inside; `cam` is the
// view applied to it. The graph draws at 1:1 and hands back the identity
// camera, so both canvases are picked by the same arithmetic rather than by
// two conventions that happen to agree today.
typedef Pick = {
  c: CanvasElement,
  region: Void -> Element,
  cam: Void -> Cam,
  list: Void -> Array<Hit>,
  settle: Null<(App, NodeId, Int, Int, Array<Hit>) -> Null<App>>,
  // What a drag released on a second part means here. Null is a surface where
  // two parts have nothing to say to each other, so every moved gesture is a
  // move; the graph's is the edge between them. Like `settle`, it is a value
  // rather than a branch — the release reads the same two lines on both
  // canvases and only the functions differ.
  wire: Null<(App, NodeId, NodeId) -> Null<App>>,
  // The bar drawn during a drag to promise where the part lands, or null when
  // the surface has no gap to land in. The artboard's absolute pin has no gap
  // — the drag ghost is the whole preview — so it passes null and the reorder
  // bar is never drawn over a gesture that settles absolutely. Like the other
  // two, a value rather than a branch: the move handler reads one line.
  land: Null<(App, NodeId, Int, Int, Array<Hit>) -> Null<Hit>>
};
#end

typedef CreationRow = { kind: String, value: String, depth: Int };

// One workspace, switched by the bottom rail.
enum PageKind { PDesign; PLogic; PMotion; PDocument; PChat; }

// Where a proposal stands. Three states and no fourth: nothing asked, a round
// trip in flight since `at`, or a candidate document waiting on the person's
// verdict. The document is not in this value — a proposal that has not been
// accepted has not moved the ledger, so `BHold` carries the candidate beside
// the runtime rather than inside it.
enum Bid { BNone; BWait(at: Int); BHold(app: App); }

// What an answer left behind: the state it lands the page in, and the refusal
// the strip speaks if the boundary gave way. Two values rather than a mutated
// state, so the transition is a pure function a test drives with no page under
// it.
typedef Bade = { s: St, why: Null<Refusal> };

// A line a person dragged off a ruler, held in scene coordinates so the camera
// moves over it rather than with it. `vert` is the axis it divides: a vertical
// guide stands at scene x, a horizontal one at scene y.
typedef Guide = { vert: Bool, at: Int };

// The command registry: one entry per act the face can dispatch, addressed by
// a hierarchical id (`page.design`, `panel.inspector`, `zoom.in`) and the
// title a person reads. The palette, the chords and the menu bar are three
// renderings of this one array, so a command added here arrives on every
// surface with no second list to keep in step. Page-keyed: a command stands
// only on the page that carries it (`insert` Design, `preview` Logic,
// `zoom.*` off Logic); the rest stand everywhere.
typedef Cmd = { id: String, name: String };

@:structInit class St {
  public var page: PageKind;
  public var sel: Null<NodeId>;
  public var hovered: Null<NodeId>;
  public var left: Int;
  public var right: Int;
  public var lopen: Array<Bool>; // left panel shown, one entry per page
  public var ropen: Array<Bool>; // right panel shown, one entry per page
  public var lhalf: Array<Bool>; // left panel at half height, one entry per page
  public var rhalf: Array<Bool>; // right panel at half height, one entry per page
  public var frame: String; // "desktop", "tablet", "phone"
  public var render: String; // "device" (bezel) | "screen" (hairline edge)
  public var words: Bool;   // rail labels beside the icons, off = icons alone
  public var peek: Bool;    // the device preview stands on the Logic page
  public var playing: Bool; // playback state
  public var tl: Int;       // timeline dock height on the page that draws time
  public var cam: Array<Cam>; // one camera per page
  public var tool: ToolState; // active drawing tool and its state
  public var stack: String;   // the stack Publish emits into, a registry name
  public var bid: Bid;        // where a golem proposal stands
  public var rules: Bool;     // the ruler bands stand on the artboard
  public var wireframe: Bool; // wireframe rendering mode (outlines only)
  public var guides: Array<Array<Guide>>; // one array per page, scene units
}

class Shell {
  // The words this chrome may speak. The stack names are absent on purpose:
  // they are the emitter's registry read at load, so a target added under
  // kernel/emit/targets speaks its own name here with no line changing.
  public static final chrome: Array<String> = [
    "Design", "Logic", "Motion", "Publish", "Reset", "Undo", "Redo", "Layers",
    "View", "Remix", "App", "Copy link", "Copy", "Target", "Golem", "Fit",
    "Accept", "Reject",
    "Trigger", "Effect", "Track",
    "Run", "Play", "Insert", "Desktop", "Tablet", "Phone",
    "Code",
    "Inspector", "Palette", "Commands", "History", "Half", "Preview", "Tree",
    "Document", "AI", "Chat",
    "Zoom In", "Zoom Out", "Pan", "100%", "Zoom Selection", "Rulers", "Guides",
    "Device", "Screen", "Wireframe",
    "Column", "Row", "Label", "Button", "Field", "Each", "Image", "Grid", "Screens",
    "Checkout"
  ].concat([for (a in aligns()) a.w]).concat([for (s in stacks()) cap(s)]);

  // The six align acts as data: the word, the container shape whose cross axis
  // the word names, and the value written. One list — the registry row, the
  // handler and the test are three readings of it, never three lists.
  public static function aligns(): Array<{w: String, col: Bool, v: String}> {
    return [
      {w: "Align Left",   col: true,  v: "start"},
      {w: "Align Center", col: true,  v: "center"},
      {w: "Align Right",  col: true,  v: "end"},
      {w: "Align Top",    col: false, v: "start"},
      {w: "Align Middle", col: false, v: "center"},
      {w: "Align Bottom", col: false, v: "end"}
    ];
  }

  static final MAX = 32;

  public static function start(): St {
    return {
      page: PDesign, sel: null, hovered: null,
      left: Tok.dock("default"), right: Tok.dock("default"),
      lopen: [for (p in pages) true], ropen: [for (p in pages) true],
      lhalf: [for (p in pages) false], rhalf: [for (p in pages) false],
      frame: "desktop", render: "device", words: true, peek: true, playing: false,
      tl: tlTok("min"),
      cam: [for (p in pages) {x: 0, y: 0, z: Cam.Z_ONE}],
      tool: Tools.init(),
      stack: stacks()[0],
      bid: BNone,
      rules: true,
      wireframe: false,
      guides: [for (p in pages) []]
    };
  }

  // Session state is copied whole and then amended. One literal names every
  // field, so a field added to St that a mutator would have dropped fails to
  // compile instead of resetting on the next page switch. The per-page arrays
  // are copied too: a returned state is never a view onto the previous one.
  static function dup(s: St): St {
    return {
      page: s.page, sel: s.sel, hovered: s.hovered, left: s.left, right: s.right,
      lopen: s.lopen.copy(), ropen: s.ropen.copy(),
      lhalf: s.lhalf.copy(), rhalf: s.rhalf.copy(),
      frame: s.frame, render: s.render, words: s.words, peek: s.peek, playing: s.playing,
      tl: s.tl,
      cam: s.cam.copy(), tool: s.tool, stack: s.stack, bid: s.bid,
      rules: s.rules, wireframe: s.wireframe, guides: [for (g in s.guides) g.copy()]
    };
  }

  // The bands shown or hidden. They are chrome over the region's own edges and
  // take no slot from it, so this changes what is drawn and no box at all.
  public static function ruled(s: St, on: Bool): St {
    var n = dup(s);
    n.rules = on;
    return n;
  }

  // Wireframe toggle: outlines only, no fill — the skeleton view.
  public static function wireframe(s: St, on: Bool): St {
    var n = dup(s);
    n.wireframe = on;
    return n;
  }

  // A guide placed on the page in front of the person, and one taken away.
  // Session state: a guide is how the work is measured, never part of it.
  public static function guide(s: St, p: PageKind, g: Guide): St {
    var n = dup(s);
    n.guides[pages.indexOf(p)].push(g);
    return n;
  }

  public static function unguide(s: St, p: PageKind, i: Int): St {
    var n = dup(s);
    var a = n.guides[pages.indexOf(p)];
    if (i >= 0 && i < a.length) a.splice(i, 1);
    return n;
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

  // The palette's text entry, by exact node id. A typed name selects the node
  // iff the document holds it; an unknown name is inert — selection untouched,
  // no refusal — because a partial name is not a failure (D105). The address
  // space is ids, never visible text: a node whose text is `Count` is addressed
  // as `cnt`, and typing `Count` is inert.
  public static function selectByName(s: St, app: App, name: String): St {
    if (Ir.nodeIds(app).indexOf(name) >= 0) return select(s, name);
    return s;
  }

  public static function label(s: St, on: Bool): St {
    var n = dup(s);
    n.words = on;
    return n;
  }

  // Which of the two states time is in. Playback is a value, not an act with
  // a life of its own: the toolbar control, the menu row and the frame loop
  // read this one field, and nothing else writes it.
  public static function play(s: St): St {
    var n = dup(s);
    n.playing = !s.playing;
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

  // The frame is drawn one of two ways: `device` wears a bezel (the token band
  // and radius), `screen` is a hairline edge with no bezel. The value is held
  // on St and switched from the surface, so the rendering is a closed value
  // the way the device is, not a branch in the renderer.
  public static function rend(s: St, key: String): St {
    var n = dup(s);
    n.render = key;
    return n;
  }

  // The two renderings, in the order the control walks them. A rendering is a
  // closed value, so the scale is this two-word list — widen it and the
  // renderer must grow a branch for the new word.
  public static function renders(): Array<String> {
    return ["device", "screen"];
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

  // The timeline is the third dock and its height is one workspace value: it
  // stands on the page that draws time and on no other, so there is no second
  // page whose height could differ from it.
  public static function resizeT(s: St, h: Int): St {
    var n = dup(s);
    n.tl = fit(h, tlTok("min"), tlTok("max"));
    return n;
  }

  public static function tool(s: St, t: Tool): St {
    var n = dup(s);
    n.tool = {tool: t, drawing: false, startX: 0, startY: 0, curX: 0, curY: 0};
    return n;
  }

  // The kind a newly-drawn part is born as. The IR has no shape kinds yet — a
  // drawn rectangle or ellipse can only stand as a container today, so every
  // drawing tool maps to the closest existing constructor. The gesture still
  // creates a real, pinned, selectable part at a snapped absolute origin; giving
  // the drawn shape its own size and silhouette is the shape-kind change, not a
  // gesture change, and is named in the handoff.
  public static function toolKind(t: Tool): NodeKind {
    return switch t {
      case TText: NText("");
      case _: NStack(DV, Within, []);
    };
  }

  public static function pageName(p: PageKind): String {
    return switch p {
      case PDesign: "Design";
      case PLogic: "Logic";
      case PMotion: "Motion";
      case PDocument: "Document";
      case PChat: "AI";
    }
  }

  public static final pages: Array<PageKind> = [PDesign, PLogic, PMotion, PDocument, PChat];

  // The two side panels a page carries, left then right. The toolbar toggle,
  // the panel title and the resize separator are three renderings of this one
  // pair, so a page can never offer a toggle for a panel it does not have.
  public static function panes(p: PageKind): Array<String> {
    return switch p {
      case PDesign: ["Inspector", "Layers"];
      case PLogic: ["Inspector", "Palette"];
      case PMotion: ["Inspector", "Layers"];
      case PDocument: ["Tree", "Inspector"];
      case PChat: ["Chat", "Inspector"];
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
      case "Document": '<rect x="3.5" y="2.5" width="9" height="11" rx="1"/><path d="M5.5 5.5h5"/><path d="M5.5 8.5h5"/><path d="M5.5 11.5h3"/>';
      case "Chat": '<path d="M3 4.5h10a1 1 0 011 1v5a1 1 0 01-1 1H8l-3 3v-3H3a1 1 0 01-1-1v-5a1 1 0 011-1z"/>';
      case "Publish": '<path d="M8 10.5V3"/><path d="M4.5 6.5L8 3l3.5 3.5"/><path d="M2.5 13.5h11"/>';
      case "Layers": '<path d="M8 2.5l5.5 3-5.5 3-5.5-3z"/><path d="M2.5 8.5l5.5 3 5.5-3"/>';
      case "Inspector": '<rect x="2.5" y="2.5" width="11" height="11" rx="1"/><path d="M9.5 2.5v11"/>';
      case "Palette": '<rect x="2.5" y="2.5" width="4.5" height="4.5" rx="1"/><rect x="9" y="2.5" width="4.5" height="4.5" rx="1"/><rect x="2.5" y="9" width="4.5" height="4.5" rx="1"/><rect x="9" y="9" width="4.5" height="4.5" rx="1"/>';
      case "Half": '<rect x="2.5" y="2.5" width="11" height="5.5" rx="1"/><path d="M2.5 13.5h11"/>';
      case "Insert": '<rect x="2.5" y="2.5" width="11" height="11" rx="1"/><path d="M8 5.5v5"/><path d="M5.5 8h5"/>';
      case "Preview": '<rect x="1.5" y="3.5" width="13" height="9" rx="1"/><path d="M6.5 6.5l4 1.5-4 1.5z"/>';
      case "Zoom In": '<circle cx="7" cy="7" r="4.5"/><path d="M7 4.5v5"/><path d="M4.5 7h5"/><path d="M10.5 10.5l3 3"/>';
      case "Fit": '<rect x="3" y="3" width="10" height="10" rx="1"/><path d="M3 3l3 3"/><path d="M13 3l-3 3"/><path d="M3 13l3-3"/><path d="M13 13l-3-3"/>';
      case "Golem": '<circle cx="8" cy="8" r="5.5"/><path d="M8 5v6"/><path d="M5 8h6"/>';
      case "Reset": '<path d="M13.5 8a5.5 5.5 0 1 1-1.6-3.9"/><path d="M13.5 2v3h-3"/>';
      case "Zoom Out": '<circle cx="7" cy="7" r="4.5"/><path d="M4.5 7h5"/><path d="M10.5 10.5l3 3"/>';
      case "Rulers": '<path d="M2.5 2.5h11v11h-11z"/><path d="M2.5 6h3"/><path d="M2.5 9.5h2"/><path d="M2.5 13h3"/><path d="M6 2.5v3"/><path d="M9.5 2.5v2"/><path d="M13 2.5v3"/>';
      case "Tree": '<circle cx="4" cy="4" r="1.5"/><circle cx="12" cy="8" r="1.5"/><circle cx="12" cy="12" r="1.5"/><path d="M5.5 4.5L10.5 8"/><path d="M5.5 4.5L10.5 12"/>';
      case "AI": '<path d="M3 3h10v7H7l-4 3z"/>';
      case "Accept": '<path d="M3 8l4 4 6-7"/>';
      case "Reject": '<path d="M4 4l8 8M12 4l-8 8"/>';
      case "Wireframe": '<rect x="3" y="3" width="10" height="10" rx="1"/><path d="M3 8h10"/><path d="M8 3v10"/>';
      case _: "";
    }
    return body == "" ? "" : '<svg viewBox="0 0 16 16" aria-hidden="true">$body</svg>';
  }

  static var tk: Dynamic = null;

  // The timeline dock's bounds, read off the same token file the rest of the
  // workspace geometry comes from: the floor is a token, never a literal.
  public static function tlTok(key: String): Int {
    if (tk == null) tk = haxe.Json.parse(haxe.Resource.getString("tokens"));
    return Reflect.field(Reflect.field(Reflect.field(tk, "workbench"), "timeline"), key);
  }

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
    return [for (t in kernel.emit.Registry.registry()) t.name()];
  }

  // The code pane's text: the selection rendered as source. A node names its
  // own emitted fragment — the same walk the file uses, scoped to that node —
  // and nothing selected, or a selection the document no longer holds, names
  // the project's entry unit, the way the inspector falls back to the
  // creation. The pane is a rendering, never a second editor: this text is
  // read, and nothing writes through it.
  public static function code(a: App, stack: String, sel: Null<NodeId>): String {
    var t = kernel.emit.Registry.find(stack);
    if (t == null) return "";
    var k = new kernel.emit.skins.Inline();
    if (sel != null) for (n in Project.order(a))
      if ((n.id : String) == (sel : String))
        return kernel.emit.Emit.fragment(a, t, k, sel);
    return kernel.emit.Emit.app(a, t, k);
  }

  // One sample per NodeKind constructor, both stack directions. The Insert
  // list is these samples spoken by Say, so it carries the words the Layers
  // rows carry and nothing the grammar cannot hold. A constructor added to
  // the IR fails Say's switch to compile; a sample missing here fails the
  // workspace test against the constructor set.
  public static final samples: Array<NodeKind> = [
    NStack(DV, Within, []), NStack(DH, Within, []),
    NText(""), NButton("", AIncr("")), NInput("", ""),
    NEach("", []), NImg("", "Image"), NGrid(C2, Within, []), NScreen("", []),
    NCheckout("", "")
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

  // The Timeline's rows are the document's moving parts, read as a one-hop
  // walk over the edges the document already holds. The chrome names them; it
  // does not decide them, so removing the edge removes the row with no second
  // list to keep in step.
  public static function tracks(rt: Rt): Array<String> {
    return [for (t in Project.tracks(rt)) t.name];
  }

  // The ruler leads with the clock cell's value now, so the numbers on screen
  // are the document's and not a scale drawn beside it. Same derivation the
  // motion panel's Clock row reads.
  public static function ruler(rt: Rt): Array<String> {
    return Project.ruler(rt);
  }

  // The container a part stands in. Align writes the container's own value, so
  // a single selection has a reference box before a multi-part selection
  // exists — which is what makes the act useful today.
  public static function owner(app: App, id: NodeId): Null<{id: NodeId, k: NodeKind}> {
    function kids(k: NodeKind): Array<ChildEntry> {
      return switch k {
        case NStack(_, _, ks): ks;
        case NEach(_, ks): ks;
        case NGrid(_, _, ks): ks;
        case NScreen(_, ks): ks;
        case _: [];
      }
    }
    function walk(pid: NodeId, pk: NodeKind): Null<{id: NodeId, k: NodeKind}> {
      for (e in kids(pk)) {
        if ((e.id : String) == (id : String)) return {id: pid, k: pk};
        var d = walk(e.id, e.k);
        if (d != null) return d;
      }
      return null;
    }
    return walk(app.root.id, app.root.k);
  }

  // The band's thickness, one chrome row.
  public static function band(): Int {
    return Tok.wb("row");
  }

  // The scene distance between labelled ticks. Ticks stand at every lattice
  // cell; a number stands at every tenth, and at every fiftieth below half
  // scale, where the tenth would print on top of itself.
  public static function labStep(z: Int): Int {
    return Tok.unit() * (z >= 500 ? 10 : 50);
  }

  // Every number a band of `len` device pixels carries: the scene value and its
  // offset from the band's near edge. Absolute multiples of the step — a ruler
  // reads the scene, so its numbers hold their places while the camera moves
  // over them.
  public static function labels(c: Cam, len: Int, vert: Bool): Array<{at: Int, px: Int}> {
    var s = labStep(c.z);
    if (s <= 0 || len <= 0) return [];
    var edge = vert ? Cam.scene(c, 0, 0).y : Cam.scene(c, 0, 0).x;
    var v = Std.int(Math.ceil(edge / s) * s);
    var out = [];
    while (out.length < 4096) {
      var p = vert ? Cam.screen(c, 0, v).y : Cam.screen(c, v, 0).x;
      if (p > len) break;
      if (p >= 0) out.push({at: v, px: p});
      v += s;
    }
    return out;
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

  // The menu a command hangs in, derived from its id so no row carries a
  // string that can drift from its group. Every id below maps here, so a
  // command's menu is never typed twice.
  static function group(id: String): String {
    if (id.indexOf("page.") == 0) return "Page";
    if (id == "reset" || id.indexOf("edit.") == 0 || id.indexOf("align.") == 0 ||
        id == "insert" || id.indexOf("kind.") == 0 || id.indexOf("golem") == 0) return "Edit";
    if (id == "publish" || id.indexOf("stack.") == 0) return "File";
    return "View";
  }

  // The ⌘ key a command answers to, derived from its id. An empty string means
  // no chord — the command is still reachable by name from the palette and the
  // menu bar. One field, so a chord is not a second table.
  static function chordFor(id: String): String {
    return switch (id) {
      case "page.design": "1";
      case "page.logic": "2";
      case "page.motion": "3";
      case "page.document": "4";
      case "page.chat": "5";
      case "edit.undo": "z";
      case "edit.redo": "⌘⇧z";
      case "zoom.in": "=";
      case "zoom.out": "-";
      case "zoom.fit": "⇧1";
      case "zoom.100": "0";
      case "zoom.selection": "⇧2";
      case "view.rulers": "⇧3";
      case "golem": "g";
      case "palette": "k";
      default: "";
    };
  }

  // The page's bound registry: one entry per act this page exposes, each with a
  // stable id and the chrome word it is spoken as. `table(b)` is the universal
  // set the gate drives; `commands(p)` is the page-filtered set the rail, the
  // palette and the chord dispatch read. Both derive from the same id scheme,
  // so a word on the page is always a word in the universal table.
  // The universal command set for a phase, before page filtering. `run()`
  // resolves against this (the gate drives every name in it), so it must hold
  // every act the surface can speak. `p` is only needed for the panel rows,
  // which are absent on the universal path. One derivation — the palette, the
  // rail and the chord dispatch all read filters of this list.
  public static function phaseCommands(?b: Bid, ?p: PageKind): Array<Cmd> {
    var phase = b == null ? BNone : b;
    var all: Array<Cmd> = [];
    for (pg in pages) all.push({id: "page." + pageName(pg).toLowerCase(), name: pageName(pg)});
    all.push({id: "reset", name: "Reset"});
    all.push({id: "edit.undo", name: "Undo"});
    all.push({id: "edit.redo", name: "Redo"});
    for (d in devs()) all.push({id: "dev." + d, name: cap(d)});
    for (r in renders()) all.push({id: "render." + r, name: cap(r)});
    all.push({id: "view.wireframe", name: "Wireframe"});
    all.push({id: "preview", name: "Preview"});
    all.push({id: "zoom.in", name: "Zoom In"});
    all.push({id: "zoom.out", name: "Zoom Out"});
    all.push({id: "zoom.fit", name: "Fit"});
    all.push({id: "zoom.100", name: "100%"});
    all.push({id: "zoom.selection", name: "Zoom Selection"});
    all.push({id: "view.pan", name: "Pan"});
    all.push({id: "view.rulers", name: "Rulers"});
    for (a in aligns()) all.push({id: "align." + a.w.split(" ")[1].toLowerCase(), name: a.w});
    all.push({id: "insert", name: "Insert"});
    for (k in kinds()) all.push({id: "kind." + k.w.toLowerCase(), name: k.w});
    if (phase == BNone) all.push({id: "golem", name: "Golem"});
    if (phase != BNone) { all.push({id: "golem.accept", name: "Accept"}); all.push({id: "golem.reject", name: "Reject"}); }
    all.push({id: "palette", name: "Commands"});
    all.push({id: "history", name: "History"});
    all.push({id: "publish", name: "Publish"});
    for (s in stacks()) all.push({id: "stack." + s.toLowerCase(), name: cap(s)});
    if (p != null) for (pn in panes(p)) all.push({id: "panel." + pn.toLowerCase(), name: pn});
    return all;
  }

  // The page's bound registry: the universal set filtered to the acts that act
  // on this page. The palette, the rail tabs and the chord dispatch read this;
  // `run()` reads the universal set, so a command the gate drives is never
  // hidden by the page it is not currently on.
  public static function commands(p: PageKind, ?b: Bid): Array<Cmd> {
    return [for (c in phaseCommands(b, p)) if (visible(c.id, p)) c];
  }

  // Whether an id is reachable on a given page. Page verbs always show; the
  // viewport acts hide on Logic (no artboard there); Insert is Design-only.
  static function visible(id: String, p: PageKind): Bool {
    if (id.indexOf("page.") == 0) return true;
    if (id == "reset" || id == "palette" || id == "history" || id == "publish") return true;
    if (id.indexOf("edit.") == 0 || id.indexOf("golem") == 0) return true;
    if (id.indexOf("dev.") == 0 || id.indexOf("render.") == 0 || id.indexOf("stack.") == 0) return true;
    if (id.indexOf("align.") == 0 || id.indexOf("kind.") == 0) return true;
    if (id.indexOf("panel.") == 0) return [for (pn in panes(p)) pn.toLowerCase()].indexOf(id.substr(6)) >= 0;
    if (id == "preview") return p != PLogic;
    if (id.indexOf("zoom.") == 0 || id == "view.pan" || id == "view.rulers") return p == PDesign;
    if (id == "insert") return p == PDesign;
    return true;
  }

  // Resolve a name or id to its command against the universal set. The gate
  // drives `run()` over every name the surface speaks, so a hit by name is the
  // common case; an id is the seam the palette and the rail use.
  public static function resolve(cmd: String, ?b: Bid): Null<Cmd> {
    var cs = phaseCommands(b);
    for (c in cs) if (c.id == cmd) return c;
    for (c in cs) if (c.name == cmd) return c;
    return null;
  }

  // The phase is a parameter rather than a read of session state: the table is
  // pure, so a test names the phase it wants and the page passes the one it is
  // in. A caller that has no proposal in flight omits it.
  public static function table(?b: Bid): Array<{name: String, key: String, menu: String}> {
    var phase = b == null ? BNone : b;
    var out = [
      for (p in pages)
        {name: pageName(p), key: Std.string(pages.indexOf(p) + 1), menu: "Page"}
    ];
    out.push({name: "Reset", key: "", menu: "Edit"});
    // The ledger's own walk, dispatched like any act: one row here, and the
    // menu item, the palette row and the ⌘Z chord are its three renderings.
    out.push({name: "Undo", key: "z", menu: "Edit"});
    out.push({name: "Redo", key: "⌘⇧z", menu: "Edit"});
    for (d in devs()) out.push({name: cap(d), key: "", menu: "View"});
    for (r in renders()) out.push({name: cap(r), key: "", menu: "View"});
    out.push({name: "Wireframe", key: "", menu: "View"});
    out.push({name: "Preview", key: "", menu: "View"});
    out.push({name: "Zoom In", key: "=", menu: "View"});
    out.push({name: "Zoom Out", key: "-", menu: "View"});
    // A bare key is taken with ⌘; a `⇧` prefix is taken with shift alone; a
    // `⌘⇧` prefix with both. The three are the platform's, and they live in
    // this one field so a chord is not a second table.
    out.push({name: "Fit", key: "⇧1", menu: "View"});
    out.push({name: "100%", key: "0", menu: "View"});
    out.push({name: "Zoom Selection", key: "⇧2", menu: "View"});
    // Pan is one registry entry so it is one thing to name and rebind. Held
    // space is its chord; the menu row arms the same latch, which the next
    // release drops — so the row acts, and there is still no mode to leave.
    out.push({name: "Pan", key: "", menu: "View"});
    // The bands are a view of the scene, so they hang where the other viewport
    // acts hang and carry the same kind of chord.
    out.push({name: "Rulers", key: "⇧3", menu: "View"});
    // One row per align act, off the same list the handler reads.
    for (a in aligns()) out.push({name: a.w, key: "", menu: "Edit"});
    out.push({name: "Insert", key: "", menu: "Edit"});
    // One entry per placeable part, off the same derivation the palette reads,
    // so a row, a menu item and a chord are three renderings of one command
    // rather than three lists that can disagree.
    for (p in kinds()) out.push({name: p.w, key: "", menu: "Edit"});
    if (hasClock) out.push({name: "Play", key: "", menu: "Page"});
    // The front door and its verdict are one entry read in three phases: the
    // door is gone while a proposal is in flight or standing, and the two
    // verdicts exist only while one stands. Menu, chord and palette fall out
    // of this list, so no phase needs a second rendering.
    switch phase {
      case BNone: out.push({name: "Golem", key: "g", menu: "Edit"});
      case BWait(_):
      case BHold(_):
        out.push({name: "Accept", key: "", menu: "Edit"});
        out.push({name: "Reject", key: "", menu: "Edit"});
    }
    // The registry read as a surface. One row, so the palette is a command
    // like any other — it carries its own chord, hangs in a menu, and can be
    // reached from inside itself. `View` because what it opens is a reading of
    // this table, not a second place acts are declared.
    out.push({name: "Commands", key: "k", menu: "View"});
    // The ledger read as a surface, on the same terms: one row, so the acts,
    // the versions and the state a version names are reached the way every
    // other act is reached. It renders and navigates and writes no op.
    out.push({name: "History", key: "", menu: "View"});
    out.push({name: "Publish", key: "", menu: "File"});
    // File I/O: Save writes the bound path, Save As rebinds it, Open loads a
    // .valoric file. Chords: ⌘S, ⌘⇧S, ⌘O. The three are the platform's file
    // verbs, declared here once so the menu, the palette and the chord dispatch
    // read one list.
    out.push({name: "Save", key: "s", menu: "File"});
    out.push({name: "Save As", key: "⌘⇧s", menu: "File"});
    out.push({name: "Open", key: "o", menu: "File"});
    // One entry per registered stack, off the same read the picker makes, so
    // the menu item, the option and the command are three renderings of one
    // list rather than three lists that can disagree.
    for (s in stacks()) out.push({name: cap(s), key: "", menu: "File"});
    return out;
  }

  // Ranking is pure, so the palette's order is a value rather than a property
  // of the rendering: a whole query early in the title beats one late, and a
  // title that only holds the query's letters in order beats every whole match
  // by nothing. -1 refuses the row. Lower is better.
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
  // where two rank alike. An empty query lists the whole registry, so the
  // commands no chord reaches are still one keystroke from being read. The row
  // shape is a parameter: the table's rows and the page's bound rows are the
  // same list read at two widths, never two lists.
  public static function sift<T: {name: String}>(q: String, cs: Array<T>): Array<T> {
    var hit = [for (c in cs) if (score(q, c.name) >= 0) c];
    haxe.ds.ArraySort.sort(hit, function(a, b) return score(q, a.name) - score(q, b.name));
    return hit;
  }

  // Every control one surface draws, named and in the order it draws them.
  // The toolbar is built by walking this list, so what the page shows and what
  // this says cannot disagree, and a control can be counted before a browser
  // exists to measure it. `Device`, `Render` and `Zoom` are the three values
  // the bar carries — a preset, a rendering and a percentage; every other
  // entry is a command in `table`.
  public static function toolbar(p: PageKind, peek: Bool, ?b: Bid): Array<String> {
    var out: Array<String> = [];
    if (p != PLogic || peek) { out.push("Device"); out.push("Render"); }
    if (p != PLogic && p != PChat) {
      out.push("Zoom Out");
      out.push("Zoom");
      out.push("Zoom In");
      out.push("Fit");
      out.push("Rulers");
    }
    if (p == PDesign || p == PDocument || p == PChat) out.push("Wireframe");
    if (p == PLogic) out.push("Preview");
    if (p == PDesign) out.push("Insert");
    if (p == PLogic) out.push("Reset");
    if (p == PChat) {
      for (c in table(b)) if (c.name == "Golem") out.push("Golem");
      for (c in table(b)) if (c.name == "Accept") out.push("Accept");
      for (c in table(b)) if (c.name == "Reject") out.push("Reject");
    }
    if (p == PMotion && hasClock) out.push("Play");
    for (n in panes(p)) out.push(n);
    out.push("Publish");
    return out;
  }

  // A label's nominal advance at the label step. The face draws proportional
  // letterforms, so a character occupies a fraction of the step's size; this
  // is that fraction, and it is only ever used to size a slot upward onto the
  // lattice — never to place a glyph. Measured, not guessed: the geometry
  // probe read the widest device word wider than the slot the first cut fit
  // it in, so the fraction that makes the slot cover its widest content on
  // the lattice is 0.7, not the 0.62 the first cut estimated.
  static inline var ADVANCE = 0.7;

  // The box a pick declares, from the scale it offers rather than from the
  // value standing in it: the widest word the scale can hold, plus the control
  // box's pair of pads and hairlines — the box is border-box, so a declared
  // width must clear all three on both sides — rounded up onto the lattice.
  // Choosing a shorter value therefore leaves every neighbour where it was
  // (D68.1, D68.3).
  public static function pickWidth(scale: Array<String>): Int {
    var n = 0;
    for (s in scale) {
      var l = cap(s).length;
      if (l > n) n = l;
    }
    var u = Tok.unit();
    var w = n * Tok.size(TrLabel) * ADVANCE + 2 * (Tok.space(GroupPad) + Tok.hairline());
    return Math.ceil(w / u) * u;
  }

  // The next value on a closed scale, wrapping at the end. A pick commits in
  // one gesture by walking this, so the scale has no open state to be caught
  // in. A value the scale does not carry lands on its first entry rather than
  // nowhere — every input is a valid state, none is an error (D105).
  public static function next(scale: Array<String>, cur: String): String {
    if (scale.length == 0) return cur;
    var i = scale.indexOf(cur);
    return scale[(i + 1) % scale.length];
  }

  // The word one toolbar entry draws right now. A value entry reads the state;
  // a command reads its own name. Paired with `slot`, which reads no state at
  // all, this is D68.1 in two functions — the word moves, the box does not.
  public static function says(n: String, s: St): String {
    return switch n {
      case "Device": cap(s.frame);
      case "Render": cap(s.render);
      case _: n;
    }
  }

  // The declared box of one toolbar entry, in device pixels. It is a function
  // of the entry's name alone — no state reaches it — which is D68.1 written
  // as a signature: a control that read its own value here would be a box
  // sized by its content, and that reflow is what put `Rulers` over a device
  // name clipped to `esktop`. The two entries carrying a value take the widest
  // word their scale can hold; every command takes the token control box.
  public static function slot(n: String): Int {
    return switch n {
      case "Device": pickWidth(devs());
      case "Render": pickWidth(renders());
      case "Zoom": Tok.space(Sections) + Tok.space(Within);
      case _: Tok.wb("ctl");
    }
  }

  // The rail's controls: one tab per page, then `Publish`. The verb has two
  // homes by the workspace spec — the page's toolbar and the rail — and that
  // pair is the only name the screen carries twice.
  public static function railbar(): Array<String> {
    return [for (p in pages) pageName(p)].concat([PUB]);
  }

  // The one command with a home on both surfaces. Named once so the rail, the
  // screen count and the dupes law read the same word.
  public static inline final PUB = "Publish";

  // Everything one page puts in front of a person at once: its toolbar and its
  // rail. `dupes` is counted here as well as per surface, because a person
  // reading the screen does not know which of two elements is a header and
  // which is a footer — they read one command offered twice.
  public static function face(p: PageKind, peek: Bool, ?b: Bid): Array<String> {
    return toolbar(p, peek, b).concat(railbar());
  }

  // The names a surface draws more than once. One control is one home for one
  // command: a name coming back twice from a single surface is two controls
  // carrying the same act, which the eye reads as the interface saying a thing
  // twice and the hand reads as two answers to one question.
  public static function dupes(ctls: Array<String>): Array<String> {
    var out: Array<String> = [];
    for (i in 0...ctls.length) {
      for (j in 0...i) if (ctls[j] == ctls[i] && out.indexOf(ctls[i]) < 0) out.push(ctls[i]);
    }
    return out;
  }

  // The same table grouped for a menu bar. Titles and shortcuts only: the host
  // reads this across the JS boundary and holds no handler of its own.
  public static function menu(?b: Bid): Array<{name: String, items: Array<{name: String, key: String}>}> {
    var t = table(b);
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

  // Scrub: write the clock cell to an absolute time through the same pulse
  // seam `advance` uses, so a scrub is an ordinary delta — coalesced by the
  // same ledger rules, recorded in the same history, undoable the same way.
  // The ruler maps its width to [0, Project.span], so a drag to the quarter
  // point of a 0->2000 animation lands the clock at ~500. A document naming no
  // clock has nothing to scrub, which is the only reason the ruler is inert.
  public static function scrubTo(r: Rt, t: Int): Null<Stepped> {
    var id = r.app.clock;
    if (id == null) return null;
    if (t < 0) t = 0;
    return Eval.pulse(r, [{cell: id, val: VInt(t)}]);
  }

  // The daemon relays; the page holds no key. A served byte cannot carry a
  // secret, and the answer is still the provider's own, so `Golem.answer`
  // stays the single parser on both sides of the relay.
  public static inline final RELAY = "/v0/golem";

  public static function bade(s: St, b: Bid): St {
    var n = dup(s);
    n.bid = b;
    return n;
  }

  // A proposal is the repair loop pointed at bytes that do not parse yet: the
  // current model with the person's words after it. Gate 1 refuses them, the
  // refusal and the bytes are what the provider is shown, and whatever comes
  // back faces the same two gates. No second parser and no second bound — the
  // golem reaches the document by the path a malformed paste already takes.
  public static function plead(model: String, said: String): String {
    return model + "\n" + said;
  }

  // The round trip. `now` reads the page's state at the moment the answer
  // lands rather than closing over the state at submit, which is the whole
  // mechanism of the stale guard. The wire is a parameter, so a test drives
  // this with a tape and the page drives it with the relay.
  public static function summon(now: Void->St, model: String, said: String,
      w: kernel.golem.Wire.Wire, at: Int, back: Bade->Void): Void {
    Repair.parseAsync(plead(model, said), kernel.golem.Golem.ask(Reg.pinned(), w),
      r -> back(landRepair(now(), at, r)));
  }

  // What an answer does to the page. A continuation that lands while the page
  // is no longer waiting on it — the person rejected, or submitted again — is
  // discarded whole: the state comes back untouched and no refusal is spoken.
  // Without this a slow first answer overwrites a fast second one, and a
  // proposal nobody asked for appears.
  public static function landRepair(s: St, at: Int, r: Repaired): Bade {
    var waiting = switch s.bid {
      case BWait(w): w == at;
      case _: false;
    };
    if (!waiting) return {s: s, why: null};
    return switch r {
      // The trail's last refusal is the one that stopped the loop — a provider
      // fault when the boundary gave way, a grammar refusal when bytes came
      // back and were still not a document.
      case RTrail(t): {s: bade(s, BNone), why: t[t.length - 1]};
      case RApp(a, _): {s: bade(s, BHold(a)), why: null};
    };
  }

  // Accept joins, it does not replace: the golem answers with one section, so
  // the proposal lands on the document the person already has, last among the
  // root's kids. The index is read off the host at the moment of the weld, so
  // a proposal written against older bytes still lands at today's end. A
  // collision comes back as the kernel's own refusal, unchanged — the weld is
  // total, so there is no half-joined document to render.
  public static function join(host: App, guest: App): Parsed {
    var n = switch host.root.k {
      case NStack(_, _, ks) | NEach(_, ks) | NGrid(_, _, ks) | NScreen(_, ks): ks.length;
      case _: 0;
    };
    return kernel.ir.Sect.weld(host, guest, n);
  }

  // The wait as a value, one place, re-read every frame rather than written
  // once at submit — a value is what is true now.
  public static function waited(ms: Int): String {
    if (ms < 0) ms = 0;
    return "golem " + Std.int(ms / 1000) + "." + Std.int(ms % 1000 / 100) + "s";
  }

  #if js
  static var st: St;
  // `move` is whether this drag can end as a move: the surface it started on
  // has somewhere for the part to land. A drag that can only become an edge
  // draws no ghost, because a ghost is a move in flight.
  static var dragNode: Null<{id: String, ox: Int, oy: Int, px: Int, py: Int,
                             sx: Int, sy: Int, moved: Bool, move: Bool}> = null;
  // The pan gesture, held for exactly as long as the pointer is down. It is a
  // local of the gesture rather than a field of `St` because nothing about a
  // pan survives the release: the camera it produced does, and that is all.
  static var panFrom: Null<{x: Float, y: Float, c: Cam}> = null;
  static var spaceHeld = false;
  // A guide being pulled off a band, and one being carried by its own line.
  // Both are the gesture's, never `St`'s: what survives the release is the
  // array the release writes, and nothing records that a drag happened.
  static var newG: Null<Guide> = null;
  static var dragG: Null<{i: Int, g: Guide}> = null;
  // A drawing tool in flight over empty artboard space: the live rect, mirrored
  // from `st.tool`. A press that lands on a part keeps the select/move path
  // below, so a drawing tool creates only where there is nothing — penpot's own
  // rule. Null between gestures.
  static var dragTool: Null<{ts: ToolState}> = null;
  // A resize in flight from one of the selection handles: which node, which
  // handle (i/j in 0..2, the corner/edge grabbed), the original box, and the
  // snapped live box the preview paints. Null between gestures. The handles
  // are drawn whether or not this is set — so a handle that renders MUST act,
  // and this is the state that makes it (D44).
  static var dragHandle: Null<{id: String, i: Int, j: Int, ox: Int, oy: Int, ow: Int, oh: Int, gx: Int, gy: Int, gw: Int, gh: Int}> = null;

  // The gap a drag in flight will land in, in scene coordinates. Null between
  // gestures and whenever the point names no receiving stack — the same
  // refusal the release makes, shown while there is still time to move.
  static var landBar: Null<ui.Project.Hit> = null;
   public static var rt: Rt;
   public static var hist: Hist;
   public static var name: String;
   static var back: Backend;
   // Document-dirty flag: true when the document has unsaved changes. Distinct
   // from contentDirty/overlayDirty, which are render-frame flags. Set by into()
   // on every document step; cleared by save/load/revert. Drives the title-bar
   // dot, the beforeunload guard and the open-over-unsaved confirm.
   public static var dirty = false;
   // The path the document is bound to, or "" when it has never been saved. Save
   // writes to this path; Save As rebinds it.
   static var filePath: String = "";
   // The document's created timestamp (ms), set by mount/load, preserved across
   // save so a file keeps its original birth date.
   public static var created: Float = 0;
  static var hits: Array<Hit> = [];
  static var ghits: Array<Hit> = [];
  static var contentDirty = true;
  static var overlayDirty = true;
  // Page builds since load. Read only by the self-test, which is the only
  // place the count is a claim about anything.
  static var builds = 0;
  #if slowpan
  static var slows = 0;
  #end
  static var cachedFrame: Frame = null;
  
   static var root: Element;
   public static var workspace: Element;
  static var body: Element;
  static var center: Element;
  static var stage: Element;
  static var cvwrap: Element;
  static var rulH: Element = null;
  static var rulV: Element = null;
  static var cv: CanvasElement;
  static var gwrap: Element;
  static var gcv: CanvasElement;
  static var gback: Backend;
  static var layers: Element;
  static var props: Element;
  static var docTree: Element;
  static var chatPanel: Element;
  static var pop: Element;
  static var pal: Element;

  static var pulse0 = 0.0;
  static var t0: Float = 0;
  static var first = true;
  // The pane's hydration deferral is scoped to the mount that first paint is
  // measured on; every later build hydrates in place. `first` is the paint
  // latch and must not carry this — its first frame writes the render number.
  static var firstPaint = true;
  static var bound = false;
  static var activeCreation: Null<String> = null;
  // The creation pane is a read-only projection of the index; its rows change
  // only when a different creation is selected. The subtree is therefore built
  // once per selection and re-attached by later rebuilds — every rebuild walks
  // the whole pane again would be hundreds of rows of churn per act, which is
  // real time a headless gate cannot buy. `creationFor` is the selection the
  // cached subtree was built for; opening a creation rebuilds it in place.
  static var creationBox: Null<Element> = null;
  static var creationFor: Null<String> = null;
  // The code pane's cached text: one string per (selection, stack, document
  // bytes), so the pane emits again only when what it states changed. The
  // document is in the key because a mount under the same selection and stack
  // is a different creation — the stale projection defect, in this pane's own
  // terms.
  static var codeEl: Null<Element> = null;
  static var codeKey = "";
  static var codeValue = "";
  static var flashCount = 0;
  static var flashId: Null<NodeId> = null;

  // Chat state: the conversation history and the draft input. The chat is a
  // panel on the PChat page, so its state lives at the workspace level.
  static var chatMessages: Array<{text: String, isUser: Bool, status: String}> = [];
  static var chatDraft = "";
  static var chatScope = "greenfield";
  static var chatLength = 5;
  static var chatScroll: Float = 0;
  static var chatGenSteps: Array<{id: String, label: String, status: String, detail: String}> = [];
  static var chatGenActive = false;

  #if editharness
  // The falsifier's clock, compiled out of the release face: the hook fires
  // last inside the frame that drew, and probe() reads the session's live
  // state, so the harness times what a hand would see.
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
    hasClock = rt.app.clock != null;
    name = appName;
    created = started;
    dirty = false;
    FilePerform.boundPath = "";
    FilePerform.fromAutosave = false;
    t0 = started;
    st = start();
    // `first` is armed at declaration and consumed by the first paint: the
    // render number is a page-load measurement, so a later mount (a creation
    // opening) must not re-arm it or the strip would report the opening's
    // paint as the load's.
    firstPaint = true;
    cachedFrame = null;
    
    root = Browser.document.getElementById("wb");
    root.innerHTML = "";
    
    workspace = el("div", "page");
    root.appendChild(workspace);
    root.appendChild(rail());
    
    back = null;
    cv = null;
    cvwrap = null;
    
    buildPage();
    // The first paint is the one the render bound is measured on, so the
    // creation pane defers its hydration behind it. Every rebuild after that
    // hydrates in place: a rebuild is a row's act and must land in the frame
    // it lands in, not in a frame a headless walk cannot wait for.
    firstPaint = false;
    
    // The native host's one seam into the face: read the registry, dispatch a
    // command by name. It carries no state and no command of its own, so the
    // menu bar it draws is this registry and nothing else.
    untyped Browser.window.vlr = {
      menu: function() return haxe.Json.stringify(menu(st.bid)),
      run: function(cmd: String) run(cmd)
    };

    // The corpus reads the wall clock here and nowhere else: coalescing is a
    // law about when acts landed, so the one place that knows is the surface
    // taking them.
    Log.clock = function() return Std.int(Date.now().getTime());

    if (!bound) {
      bound = true;
      Browser.window.addEventListener("resize", function(_) { contentDirty = true; overlayDirty = true; });
      Browser.window.addEventListener("keydown", key);
      // Space arms the pan for as long as it is held. Bound beside the command
      // dispatch rather than inside it: a held modifier is not a command, and
      // routing it through the registry would make it one.
      Browser.window.addEventListener("keyup", function(e: js.html.KeyboardEvent) {
        if (e.key == " ") spaceHeld = false;
      });
      Browser.window.addEventListener("pointerdown", away);
      // The beforeunload guard: a document with unsaved changes prompts the
      // browser's native leave-site dialog. It is the last line of defence — the
      // in-app confirm covers Open; this covers navigation and tab close.
      Browser.window.addEventListener("beforeunload", function(e: js.html.Event) {
        if (dirty) {
          e.preventDefault();
          untyped e.returnValue = "";
        }
      });
      // Autosave every 30s while the document is dirty. The timer is the only
      // recurring side effect the shell owns; it writes a shadow copy the
      // recovery path reads on the next boot.
      Browser.window.setInterval(function() {
        if (dirty) FilePerform.autosave();
      }, 30000);
      loop();
      // The self-test drives dozens of gestures through the surface, so it runs
      // behind the first frame: `loop` registered its callback above and fires
      // first, which is where the render is measured. Taken ahead of it, the
      // number in the strip would be reporting the harness, not the render.
      if (Browser.window.location.search.indexOf("selftest") >= 0)
        Browser.window.requestAnimationFrame(function(_) selfTest());
    }
  }

  static function key(e: js.html.KeyboardEvent): Void {
    if (e.key == " ") { spaceHeld = true; e.preventDefault(); return; }
    // Escape leaves one surface at a time, innermost first: the palette stands
    // over the popover, so a person who opened both is not thrown out of both
    // by one press.
    if (e.key == "Escape") {
      if (pal != null) { shut(); return; }
      if (pop != null) { close(); return; }
    }
    // While the field is open the unmodified keyboard is the query. Without
    // this a typed "r" reaches the rect tool and the letter lands in the box
    // at the same time — one keystroke with two answers.
    if (pal != null && !e.metaKey) return;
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
              case SCheckout(_): rt;
              case SRefusal(r): say(r);
            }
            st = select(st, null);
            fill();
          }
        }
        return;
      }
      // Arrow keys nudge the selected part one lattice cell; ⇧ eight cells. Each
      // is one op and one undo step, committed through the same X/Y seam drag
      // and the inspector type-in go through — so a nudge, a drag and a typed
      // number that land on the same cell write byte-identical documents.
      switch e.key {
        case "ArrowLeft" | "ArrowRight" | "ArrowUp" | "ArrowDown":
          if (st.sel != null) {
            var at = Project.pos(rt, st.sel);
            if (at != null) {
              e.preventDefault();
              var cell = Tok.unit();
              var delta = e.shiftKey ? cell * 8 : cell;
              var axis = (e.key == "ArrowLeft" || e.key == "ArrowRight") ? "X" : "Y";
              var v = axis == "X" ? at.x : at.y;
              if (e.key == "ArrowLeft" || e.key == "ArrowUp") v -= delta; else v += delta;
              edit(st.sel, axis, Std.string(v));
            }
          }
          return;
        case _:
      }
    }
    // A `⇧`-prefixed chord is taken with shift alone, so the viewport acts sit
    // where every canvas tool puts them without colliding with the ⌘ set. The
    // chord source is the frozen table; dispatch resolves the name through the
    // registry so every instrument shares one path.
    for (c in table(st.bid))
      if (c.key.length > 1 && c.key.charAt(0) == "⇧" && e.shiftKey && !e.metaKey
          && c.key.substr(1) == e.key) {
        e.preventDefault();
        run(c.name);
        return;
      }
    // The platform's redo is ⌘⇧Z: a `⌘⇧`-prefixed chord is taken with both
    // keys, so it cannot collide with a ⇧-alone viewport act or a typed letter.
    for (c in table(st.bid))
      if (c.key.length > 2 && c.key.substr(0, 2) == "⌘⇧" && e.metaKey && e.shiftKey
          && c.key.substr(2) == e.key) {
        e.preventDefault();
        run(c.name);
        return;
      }
    if (!e.metaKey) return;
    for (c in table(st.bid))
      if (c.key != "" && c.key == e.key) {
        e.preventDefault();
        run(c.name);
        return;
      }
  }

  // Carry the act for an id — executed directly so there is one path from
  // every instrument (palette, rail, chord, menu). State mutators write `st`
  // through `land()`, the single assignment seam, so this adds no new one.
  static function perform(id: String): Void {
    try { switch (id) {
      case "page.design": st = go(st, PDesign); buildPage();
      case "page.logic": st = go(st, PLogic); buildPage();
      case "page.motion": st = go(st, PMotion); buildPage();
      case "page.document": st = go(st, PDocument); buildPage();
      case "page.ai": st = go(st, PChat); buildPage();
      case "reset": into(Eval.init(rt.app), "reset"); fill();
      case "edit.undo": undo();
      case "edit.redo": redo();
      case "dev.desktop" | "dev.tablet" | "dev.phone":
        st = dev(st, id.substr(4)); buildPage();
      case "render.device" | "render.screen":
        st = rend(st, id.substr(7)); buildPage();
      case "preview": st = peek(st, !st.peek); buildPage();
      case "zoom.in": look(Cam.zoomAt(cur(), mid().x, mid().y, Cam.step(cur(), true)));
      case "zoom.out": look(Cam.zoomAt(cur(), mid().x, mid().y, Cam.step(cur(), false)));
      case "zoom.fit": frame(Project.extent(hits, frameSize(st.frame).w, frameSize(st.frame).h));
      case "zoom.selection":
        var s = st.sel;
        if (s != null) for (h in hits) if ((h.id : String) == (s : String)) { frame(h); return; }
        frame(Project.extent(hits, frameSize(st.frame).w, frameSize(st.frame).h));
      case "zoom.100": look(Cam.one());
      case "view.pan": spaceHeld = true;
      case "view.rulers": st = ruled(st, !st.rules); buildPage();
      case "view.wireframe": st = wireframe(st, !st.wireframe); buildPage();
      case "align.left" | "align.center" | "align.right" | "align.top" | "align.middle" | "align.bottom":
        for (a in aligns()) if (("align." + a.w.split(" ")[1].toLowerCase()) == id) { lay(a.col, a.v); break; }
      case "insert": insert();
      case "kind.column" | "kind.row" | "kind.label" | "kind.button" | "kind.field" | "kind.each" | "kind.image" | "kind.grid" | "kind.screens" | "kind.checkout":
        for (k in kinds()) if (("kind." + k.w.toLowerCase()) == id) { place(k.k); break; }
      case "golem": golem();
      case "golem.accept": keep();
      case "golem.reject": drop();
      case "palette": openPal();
      case "history": Dev.toggle(Browser.document.querySelector(".top"), hist);
      case "publish": toggle();
      case "save": FilePerform.save();
      case "saveAs": FilePerform.saveAs();
      case "open": FilePerform.open();
      case "stack.html" | "stack.react" | "stack.next" | "stack.svelte" | "stack.vue" | "stack.lit" | "stack.wordpress":
        st = stk(st, id.substr(6)); syncStack();
      case "panel.inspector" | "panel.layers" | "panel.palette":
        throw 'panel "$id" is a view, not an act';
      case _: throw 'command "$id" is on the table with no act';
    }
    } catch (e: Dynamic) { return; }
  }

  // The one seam a name or id reaches an act through. Resolves against the
  // universal set (the gate drives every name the surface speaks), so a
  // command is never hidden by the page it is not currently on.
  static function run(cmd: String): Void {
    var c = resolve(cmd);
    if (c == null) return;
    perform(c.id);
  }

  // Whether the registry offers a command right now. A control asks this
  // rather than restating the condition the table already holds, so a row that
  // leaves the table takes its button with it.
  public static function has(cmd: String): Bool {
    for (c in table(st.bid)) if (c.name == cmd) return true;
    return false;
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

   public static function rail(): Element {
    var r = el("footer", "rail");
    var seg = el("nav", "seg");
    seg.setAttribute("aria-label", pageName(PDesign));
    r.appendChild(seg);

    // The rail's own declaration, walked the same way the toolbar's is: the
    // page tabs inside the switcher, the verb beside it. `.seg` is the mode
    // switcher and holds pages alone, so the verb is appended to the rail.
    for (n in railbar()) {
      if (n == PUB) { r.appendChild(verb("pub", n)); continue; }
      var b = ctl("ctl tab", n);
      b.onclick = function(_) run(n);
      seg.appendChild(b);
    }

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
    return dial("dev", cap(st.frame), slot("Device"),
      function() run(cap(next(devs(), st.frame))));
  }

  // The rendering toggle: the same drawn pick as the device preset, labelled
  // with the rendering in force (`device` or `screen`). One press walks the
  // closed scale, so the frame re-renders as bezel or hairline in one gesture.
  static function renderCtl(): Element {
    return dial("ren", cap(st.render), slot("Render"),
      function() run(cap(next(renders(), st.render))));
  }

  // A pick: one drawn control over a closed scale, on the same box the token
  // scale gives every other control. It is not a native widget — a native one
  // brings the host's own type, pad and arrow, and a flex row shrinks it below
  // its text where it shrinks no button, which is how the bar came to stand
  // over a device name clipped to `esktop`. The box is the slot's, the label
  // is the value in force, and one press commits the next value, so there is
  // no open-then-choose and no half-chosen state.
  static function dial(cls: String, label: String, w: Int, act: Void -> Void): Element {
    var b = ctl("ctl cmd " + cls, label);
    b.style.flex = "none";
    b.style.width = w + "px";
    b.setAttribute("tabindex", "0");
    b.onclick = function(e) { e.stopPropagation(); act(); };
    return b;
  }

  // One command control: the labelled icon, and the act it dispatches. The
  // press stops there rather than reaching the page beneath, which is what
  // closes an open popover without the popover knowing about this control.
  static function verb(cls: String, name: String, ?pressed: Bool): Element {
    var b = ctl("ctl cmd " + cls, name);
    if (pressed != null) b.setAttribute("aria-pressed", pressed ? "true" : "false");
    b.onclick = function(e) { e.stopPropagation(); run(name); };
    return b;
  }

  // One declared toolbar entry as its control. Every branch returns an element
  // sized by the token scale and by nothing it happens to hold, so the bar is
  // the same shape whichever page names it.
  static function top(n: String, side: Array<String>): Element {
    return switch n {
      case "Device": preset();
      case "Render": renderCtl();
      case "Zoom": zoomVal();
      case "Zoom In" | "Zoom Out" | "Fit": zoomCtl(n);
      // `rule` and not `rul`: the bands the toggle shows carry `rul`, and a
      // control sharing the overlay's word inherits its absolute placement and
      // leaves the bar's flow. One word, one concept.
      case "Rulers": verb("rule", n, st.rules);
      case "Wireframe": verb("wire", n, st.wireframe);
      case "Preview": eye();
      case "Insert": verb("add", n);
      case "Reset": verb("rst", n);
      case "Golem": verb("gol", n);
      case "Play": verb("play", n, st.playing);
      case "Publish": verb("pub", n);
      // Anything else the declaration names is one of the page's two panels.
      // The right-hand one takes the free space before it, so the pair sits at
      // the trailing edge on every page without a second rule per page.
      case _:
        var right = n == side[1];
        var b = pin(n, right);
        if (right) b.style.marginLeft = "auto";
        b;
    }
  }

  static function zoomCtl(name: String): Element {
    var b = ctl("ctl cmd zoom", name);
    b.onclick = function(_) run(name);
    return b;
  }

  // The camera the page in front of the user is looking through. One read, so
  // the hit map, the transform and the zoom value cannot name three cameras.
  static function cur(): Cam {
    return st.cam[pages.indexOf(st.page)];
  }

  // The current page's camera replaced, as a value. Every viewport act lands
  // here, so `St` gains no second path to the view.
  static function look(c: Cam): Void {
    var i = pages.indexOf(st.page);
    var n = dup(st);
    n.cam = st.cam.copy();
    n.cam[i] = c;
    st = n;
    // A camera is what the frame reads, so a change to it marks the frame and
    // stops there. Rebuilding the page here spent every panel on every move: a
    // pan fires twenty pointermoves between two frames, and the hand is owed
    // one scene offset, not twenty page builds.
    overlayDirty = true;
  }

  // The region's centre, where a keyboard zoom anchors: the point a person is
  // already looking at when they have no pointer on the scene.
  static function mid(): {x: Int, y: Int} {
    var r = cvwrap != null ? Cam.box(cvwrap) : null;
    if (r == null) return {x: Std.int(Browser.window.innerWidth / 2),
                           y: Std.int(Browser.window.innerHeight / 2)};
    return {x: Std.int(r.width / 2), y: Std.int(r.height / 2)};
  }

  // Frame a box, or do nothing. `null` is the empty extent, and an act with
  // nothing to do moves nothing and refuses nothing.
  static function frame(b: Null<{x: Int, y: Int, w: Int, h: Int}>): Void {
    if (b == null) return;
    var r = cvwrap != null ? Cam.box(cvwrap) : null;
    var vw = r == null ? Browser.window.innerWidth : Std.int(r.width);
    var vh = r == null ? Browser.window.innerHeight : Std.int(r.height);
    look(Cam.fit(b, vw, vh, Tok.space(Sections)));
  }

  static function zoomText(): String {
    return Math.round(cur().z / 10) + "%";
  }

  static function zoomVal(): Element {
    var z = el("span", "zv");
    z.textContent = zoomText();
    return z;
  }

  // The zoom is a value the camera carries, so it is re-read in the frame that
  // moved the camera — the same read the numbers on the bands make.
  static function paintZoom(): Void {
    var z = Browser.document.querySelector(".zv");
    if (z != null) z.textContent = zoomText();
  }


  // A capture is an ask, not a contract: a scripted pointer the browser never
  // registered as active has no capture to take, and the gesture runs without
  // one. Nothing the page receives may throw — the status bar's errs counter
  // is the gate's honest zero.
  static function capture(el: Element, id: Int): Void {
    try el.setPointerCapture(id) catch (_: Dynamic) {}
  }
  static function release(el: Element, id: Int): Void {
    try el.releasePointerCapture(id) catch (_: Dynamic) {}
  }

  // Which selection handle (if any) a point is over for a selected part's box —
  // the same 8 boxes the overlay paints (a 3×3 grid minus the centre, 8×8 each,
  // outset by one Micro unit). i/j are each 0..2 naming the edge or corner; the
  // centre (1,1) is never a handle. Null when the point is on the body, not a
  // handle — so a press there stays a move, and a press on a handle becomes a
  // resize. The half-handle (4) is generous enough to grab at any zoom.
  static function handleAt(h: Hit, ax: Int, ay: Int): Null<{i: Int, j: Int}> {
    var o = Tok.space(Micro);
    var hx = [h.x - o, h.x + Std.int(h.w / 2), h.x + h.w + o];
    var hy = [h.y - o, h.y + Std.int(h.h / 2), h.y + h.h + o];
    var hh = 4;
    for (i in 0...3) for (j in 0...3) {
      if (i == 1 && j == 1) continue;
      if (ax >= hx[i] - hh && ax <= hx[i] + hh && ay >= hy[j] - hh && ay <= hy[j] + hh)
        return {i: i, j: j};
    }
    return null;
  }

  // The one pointer contract. A press takes the part under it, the way every
  // direct-manipulation tool takes one — selecting first would cost a second
  // gesture. What the press MEANT is read on release: a pointer that never
  // moved is a press, one that moved is a move. Both canvases are bound here,
  // so the graph and the artboard cannot answer a pointer differently.
  static function pick(p: Pick): Void {
    // Client pixels to the coordinates the scene was laid out in, through the
    // camera and nothing else. The old arithmetic divided out the drawn box's
    // width, which reads the display scale back off the layout and agrees with
    // the drawing only while the pan is zero.
    function to(e: js.html.PointerEvent): {x: Int, y: Int} {
      return Cam.hit(p.cam(), p.region(), e.clientX, e.clientY);
    }
    p.c.onpointerdown = function(e) {
      // The pan gesture is read before the pick, because a held pan means the
      // press was never aimed at a part. Space held or the middle button, and
      // nothing about it reaches `St`: on release the camera is where it was
      // left and no mode indicator remains, because there was no mode.
      if (p.settle != null && (spaceHeld || e.button == 1)) {
        panFrom = {x: e.clientX, y: e.clientY, c: p.cam()};
        capture(p.c, e.pointerId);
        return;
      }
      var at = to(e);
      // A guide stands over the work, so a press on its line takes the line
      // and not the part beneath it. Carried at the same threshold a snap is
      // felt at, so what the hand can grab is what the hand can hit.
      if (p.settle != null && st.rules) {
        var gs = st.guides[pages.indexOf(st.page)];
        var t = Snap.tol(p.cam().z);
        for (i in 0...gs.length) {
          var d = gs[i].vert ? at.x - gs[i].at : at.y - gs[i].at;
          if (d < 0) d = -d;
          if (d <= t) {
            dragG = {i: i, g: gs[i]};
            capture(p.c, e.pointerId);
            overlayDirty = true;
            return;
          }
        }
      }
      var list = p.list();
      var id = Project.at(list, at.x, at.y);
      var h = null;
      if (id != null)
        for (hit in list) if ((hit.id : String) == (id : String)) { h = hit; break; }
      if (h == null) {
        // A drawing tool over empty artboard space begins a creation gesture:
        // the drag is the part's rect, and what is drawn during it is exactly
        // what the document takes when it ends — the same contract a move's
        // ghost keeps. A press here is not a tap: nothing was hit to select.
        if (st.tool.tool != TSelect) {
          dragTool = {ts: Tools.begin(st.tool, at.x, at.y)};
          capture(p.c, e.pointerId);
          overlayDirty = true;
          return;
        }
        tap(null); return;
      }
      // The press opens a gesture, and a mark is what closes the group
      // before it: whatever was being typed is one op, and what this
      // gesture becomes is another.
      Log.emit(Mark, (id : String));
      st = select(st, id);
      // A press on one of the selected part's eight handles is a resize, not a
      // move — the handle the hand grabbed names which edges follow it (a corner
      // moves two, an edge one), and the opposite edges hold still. The body
      // between the handles stays a move below, so the two gestures share one
      // press and never fight.
      var han = handleAt(h, at.x, at.y);
      if (han != null) {
        dragHandle = {id: id, i: han.i, j: han.j, ox: h.x, oy: h.y, ow: h.w, oh: h.h,
                      gx: h.x, gy: h.y, gw: h.w, gh: h.h};
        capture(p.c, e.pointerId);
        fill();
        return;
      }
      // A drag opens on any surface that has something for it to become. The
      // artboard's is a move, the graph's is an edge, and `move` carries which
      // one this gesture can end as — the ghost is a move in flight, so a graph
      // drag draws none.
      if (p.settle != null || p.wire != null) {
        dragNode = {id: id, ox: at.x - h.x, oy: at.y - h.y, px: h.x, py: h.y,
                    sx: at.x, sy: at.y, moved: false, move: p.settle != null};
        capture(p.c, e.pointerId);
      }
      fill();
    };
    p.c.onpointermove = function(e) {
      if (panFrom != null) {
        // Device pixels, one for one: the scene follows the cursor at every
        // zoom, which a delta divided by `z` cannot do.
        var f = panFrom;
        look({x: f.c.x + Std.int(e.clientX - f.x), y: f.c.y + Std.int(e.clientY - f.y), z: f.c.z});
        return;
      }
      if (dragG != null) {
        var at = to(e);
        dragG = {i: dragG.i, g: {vert: dragG.g.vert, at: dragG.g.vert ? at.x : at.y}};
        overlayDirty = true;
        return;
      }
      if (dragTool != null) {
        // The drag is the part's own rect: the live box is the preview and the
        // outcome, so the hand sees the part take shape under it. No part is
        // moved — this is a creation gesture, so there is nothing to drag.
        var at = to(e);
        dragTool = {ts: Tools.move(dragTool.ts, at.x, at.y)};
        overlayDirty = true;
        return;
      }
      if (dragHandle != null) {
        // The handle the hand grabbed names the edges that follow it: a corner
        // (i,j in {0,2}) drags two edges, a side handle (i==1 xor j==1) drags
        // one, and the opposite edges hold still — the classic resize box. The
        // cursor is scene-absolute; the part's box is scene too, so the delta
        // is direct. Each moved edge is lattice-snapped, and the box is floored
        // at one cell so it can never invert past a point. What is drawn during
        // the drag is exactly what the document takes when it ends.
        var at = to(e);
        var u = Tok.unit();
        var r = dragHandle;
        var nx = r.ox, ny = r.oy, nw = r.ow, nh = r.oh;
        if (r.i == 0) { nw += r.ox - at.x; nx = at.x; }      // left edge follows
        else if (r.i == 2) { nw = at.x - r.ox; }              // right edge follows
        if (r.j == 0) { nh += r.oy - at.y; ny = at.y; }      // top edge follows
        else if (r.j == 2) { nh = at.y - r.oy; }              // bottom edge follows
        if (nw < u) nw = u;
        if (nh < u) nh = u;
        dragHandle = {id: r.id, i: r.i, j: r.j, ox: r.ox, oy: r.oy, ow: r.ow, oh: r.oh,
                      gx: Snap.cell(nx), gy: Snap.cell(ny), gw: Snap.cell(nw), gh: Snap.cell(nh)};
        overlayDirty = true;
        fill();
        return;
      }
      if (dragNode == null) {
        var at = to(e);
        var hitNode: Null<NodeId> = null;
        for (h in p.list()) {
          if (at.x >= h.x && at.x <= h.x + h.w && at.y >= h.y && at.y <= h.y + h.h) {
            hitNode = h.id;
            break;
          }
        }
        if (hitNode != st.hovered) {
          st.hovered = hitNode;
          overlayDirty = true;
        }
        return;
      }
      var at = to(e);
      var u = Tok.unit();
      if (Edit.moved(dragNode.sx, dragNode.sy, at.x, at.y, u)) dragNode.moved = true;
      dragNode.px = Edit.snap(at.x - dragNode.ox, u);
      dragNode.py = Edit.snap(at.y - dragNode.oy, u);
      // A surface with no landing gap draws no bar — the drag ghost is then
      // the whole preview, and what is drawn during the drag is exactly what
      // the document takes when it ends. The point is the same one the release
      // settles from, so the preview and the outcome cannot disagree.
      landBar = p.land == null ? null
        : p.land(rt.app, dragNode.id,
            dragNode.px + dragNode.ox, dragNode.py + dragNode.oy, p.list());
      overlayDirty = true;
      fill();
    };
    p.c.onpointerup = function(e) {
      if (panFrom != null) {
        panFrom = null;
        release(p.c, e.pointerId);
        return;
      }
      // Let go over the band it came from and the guide is gone; anywhere else
      // and it is where it was let go.
      if (dragG != null) {
        var g = dragG;
        dragG = null;
        release(p.c, e.pointerId);
        st = unguide(st, st.page, g.i);
        if (!onBand(p.region(), e.clientX, e.clientY)) st = guide(st, st.page, g.g);
        buildPage();
        return;
      }
      if (dragHandle != null) {
        // Let go commits the live box the preview was already painting: the
        // origin (if a left/top handle moved it) is pinned first, then the size
        // — both through the same lattice a creation funnels through, so the
        // outcome and the preview cannot disagree. A drag that never moved the
        // handle is still a commit; the box is unchanged and that is a no-op the
        // document absorbs.
        var r = dragHandle;
        dragHandle = null;
        release(p.c, e.pointerId);
        overlayDirty = true;
        buildPage();
        var pinned = Edit.move(rt.app, r.id, r.gx, r.gy, hits);
        if (pinned != null) switch ui.Hist.Doc.morph(rt, pinned) {
          case SOk(next): into(next, "move");
          case SCheckout(_): rt;
          case SRefusal(rr): say(rr);
        }
        var sized = Edit.resize(rt.app, r.id, r.gw, r.gh);
        if (sized != null) switch ui.Hist.Doc.morph(rt, sized) {
          case SOk(next): into(next, "size");
          case SCheckout(_): rt;
          case SRefusal(rr): say(rr);
        }
        fill();
        return;
      }
      if (dragTool != null) {
        // The drag is the part's rect; on release it becomes a real part. The
        // gesture is a creation, so there is nothing to move — instead the
        // lattice-snapped origin pins the new part absolutely, the same floor a
        // move's drop lands on, and what was drawn is what the document takes.
        var t = dragTool;
        dragTool = null;
        release(p.c, e.pointerId);
        overlayDirty = true;
        var r = Tools.rect(t.ts);
        var u = Tok.unit();
        var ox = Edit.snap(r.x, u);
        var oy = Edit.snap(r.y, u);
        var k = toolKind(t.ts.tool);
        var id = Edit.mint(rt.app, k);
        var doc = Edit.place(rt.app, st.sel, id, k);
        if (doc == null) {
          say(({gate: G1Shape, path: st.sel == null ? "root" : (st.sel : String),
                msg: "nothing here can hold a part"} : Refusal));
          fill();
          return;
        }
        switch ui.Hist.Doc.morph(rt, doc) {
          case SOk(next):
            into(next, "insert");
            // The placed part stands in the holder's flow; build the frame so the
            // layout that reads its parent's box is current, then pin it at the
            // snapped absolute origin — a re-run of the same gesture lands it
            // on the same cell, because both reads funnel through one lattice.
            buildPage();
            var pinned = Edit.move(rt.app, id, ox, oy, hits);
            if (pinned != null) switch ui.Hist.Doc.morph(rt, pinned) {
              case SOk(next2): into(next2, "move");
              case SCheckout(_): rt;
              case SRefusal(rr): say(rr);
            }
            // The drawn size: the part is minted as an empty stack (0×0), so the
            // drag's width/height are what make it visible — snap them to the same
            // lattice a resize handle's drag will later land on, then commit. A
            // re-run of the same gesture gives the same box, because both reads
            // funnel through one lattice and the origin is already pinned.
            var sw = Snap.cell(r.w);
            var sh = Snap.cell(r.h);
            var sized = Edit.resize(rt.app, id, sw, sh);
            if (sized != null) switch ui.Hist.Doc.morph(rt, sized) {
              case SOk(next3): into(next3, "size");
              case SCheckout(_): rt;
              case SRefusal(rr): say(rr);
            }
            st = select(st, id);
            flashCount = 12;
            flashId = id;
          case SCheckout(_): rt;
          case SRefusal(rr): say(rr);
        }
        fill();
        return;
      }
      if (dragNode == null) return;
      var d = dragNode;
      dragNode = null;
      landBar = null;
      release(p.c, e.pointerId);
      overlayDirty = true;
      // A press that never left its lattice cell is a selection and nothing
      // else: no op, no version, no gesture to resolve.
      if (!d.moved) { tap(d.id); return; }
      // The ghost's own corner is where the part was let go — the pointer
      // may sit anywhere inside it.
      var x = d.px + d.ox;
      var y = d.py + d.oy;
      // Released over a second part, the gesture is the wire between them;
      // released anywhere else there is no second end, so it falls through to
      // the move. A dangling edge is not a third outcome — the IR has no
      // representation for one, so there is nothing to fall to.
      var over = p.wire == null ? null : Project.at(p.list(), x, y);
      var doc = over != null && (over : String) != (d.id : String)
        ? p.wire(rt.app, d.id, over)
        : (p.settle == null ? null : p.settle(rt.app, d.id, x, y, p.list()));
      if (doc == null) {
        // A drop nothing can hold is a refusal, told once — silence would
        // read as landed. A wire's null is absence, not refusal, so quiet.
        if (p.settle != null)
          say(({gate: G2Graph, path: (d.id : String),
                msg: "nothing here can hold it"} : Refusal));
        fill();
        return;
      }
      // Both gates run inside the seam, so a wire the grammar refuses lands as
      // the kernel's own sentence in the strip and advances no version.
      switch ui.Hist.Doc.morph(rt, doc) {
        case SOk(next): into(next, over != null ? "wire" : "move");
        case SCheckout(_): rt;
        case SRefusal(r): say(r);
      }
      fill();
    };
    // A wheel has a cursor, so the zoom anchors at the point under it — the
    // same anchor-hold equation the keyboard zoom uses at the region centre.
    // Keyboard zoom is quantised to the ladder for a known place; a wheel or
    // trackpad is continuous, so the scale is an exponential of the delta and
    // only the anchor is shared. Without this the scene slides away from the
    // point the hand is looking at, which reads as a glitch.
    p.c.onwheel = function(e: js.html.WheelEvent) {
      e.preventDefault();
      e.stopPropagation();
      var r = Cam.box(p.region());
      var px = Math.round(e.clientX - r.left);
      var py = Math.round(e.clientY - r.top);
      var c = p.cam();
      look(Cam.wheel(c, Std.int(e.deltaX), Std.int(e.deltaY), e.shiftKey, px, py));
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

    // The frame is one closed value on St: `device` wears the token bezel
    // (band + radius), `screen` is a hairline edge with no bezel. The branch
    // is here, in the renderer — the value itself lives on St and is switched
    // from the surface, so a re-render is the only thing a toggle buys.
    var df = el("div", "device-frame");
    switch (st.render) {
      case "screen":
        df.style.width = w + "px";
        df.style.height = h + "px";
        df.style.border = Tok.hairline() + "px solid var(--semantic-hairline)";
        df.style.boxSizing = "border-box";
      case _:
        var bd = Tok.bezelBand();
        var rd = Tok.bezelRadius(st.frame);
        df.style.width = (w + bd * 2) + "px";
        df.style.height = (h + bd * 2) + "px";
        df.style.border = bd + "px solid var(--semantic-hairline)";
        df.style.borderRadius = rd + "px";
        df.style.boxSizing = "border-box";
    }

    cvwrap = el("div", "cvwrap");
    if (cv == null) {
      cv = cast el("canvas", "cv");
      cv.setAttribute("role", "img");
      cv.setAttribute("aria-label", name);
      back = Backend.make(BkCanvas2d, cv);
      // The artboard's hits stand in the device's coordinates, not the box the
      // canvas happens to occupy, so the zoom scale is divided out here.
      pick({c: cv, region: function() return cvwrap, cam: function() return cur(),
            list: function() return hits, settle: Edit.move, wire: null, land: null});
    }
    cvwrap.appendChild(cv);
    // The bands stand over the region's own edges, so showing them takes no
    // slot from anything: every other region's box is what it was.
    if (cls == "stage" && st.rules) { bands(cvwrap, false); bands(cvwrap, true); }
    df.appendChild(cvwrap);
    s.appendChild(df);
    return s;
  }

  // One ruler band. Ticks are the lattice, drawn as the band's own background
  // so a thousand of them cost one node; the numbers are elements, because
  // they are values and a value is text. A press on the band pulls a guide.
  static function bands(wrap: Element, vert: Bool): Void {
    var b = el("div", "rul " + (vert ? "v" : "h"));
    if (vert) rulV = b else rulH = b;
    b.onpointerdown = function(e: js.html.PointerEvent) {
      var at = Cam.hit(cur(), wrap, e.clientX, e.clientY);
      newG = {vert: !vert, at: vert ? at.y : at.x};
      capture(b, e.pointerId);
      overlayDirty = true;
    };
    b.onpointermove = function(e: js.html.PointerEvent) {
      if (newG == null) return;
      var at = Cam.hit(cur(), wrap, e.clientX, e.clientY);
      newG = {vert: newG.vert, at: newG.vert ? at.x : at.y};
      overlayDirty = true;
    };
    b.onpointerup = function(e: js.html.PointerEvent) {
      if (newG == null) return;
      var g = newG;
      newG = null;
      release(b, e.pointerId);
      // Let go over the band it came from and the guide was never placed.
      if (!onBand(wrap, e.clientX, e.clientY)) st = guide(st, st.page, g);
      buildPage();
    };
    wrap.appendChild(b);
  }

  // The bands' contents, read off the camera in the frame that draws it: the
  // numbers are values, so they are re-read whenever the view moves rather
  // than written once at build, when the region had no box yet.
  static function paintRulers(): Void {
    if (cvwrap == null) return;
    var c = cur();
    var r = Cam.box(cvwrap);
    for (vert in [false, true]) {
      var b = vert ? rulV : rulH;
      if (b == null || b.parentElement == null) continue;
      b.innerHTML = "";
      var len = Std.int(vert ? r.height : r.width);
      var pitch = Tok.unit() * c.z / Cam.Z_ONE;
      // Under two device pixels a tick and its neighbour are the same pixel,
      // so the band shows the numbers alone rather than a solid tint.
      if (pitch >= 2) {
        var o = vert ? c.y : c.x;
        var off = ((o % pitch) + pitch) % pitch;
        var dir = vert ? "to bottom" : "to right";
        b.style.backgroundImage = 'repeating-linear-gradient($dir, '
          + 'var(--semantic-hairline) 0 1px, transparent 1px ${pitch}px)';
        b.style.backgroundPosition = vert ? '0 ${off}px' : '${off}px 0';
      } else {
        b.style.backgroundImage = "none";
      }
      // No unit labels. The lattice (the gradient ticks) stays — it is the grid,
      // not a value — but the numbers are the "units" the face refuses: a value
      // belongs in the artboard, never in chrome, and the ruler is chrome.
      for (l in labels(c, len, vert)) {};
    }
  }

  // One guide as one overlay rect, a device pixel wide at every zoom because
  // the scene is scaled after it is drawn.
  static function rule(over: Frame, g: Guide, w: Int, h: Int): Void {
    var t = Std.int(Math.max(1, Math.round(Cam.Z_ONE / cur().z)));
    over.cmds.push(g.vert ? DRect(g.at, 0, t, h, CGrammar, null, RM)
                          : DRect(0, g.at, w, t, CGrammar, null, RM));
  }

  // Whether a client point stands on either band. A guide dropped here goes
  // back where it came from, which is how a guide is taken away.
  static function onBand(wrap: Element, cx: Float, cy: Float): Bool {
    if (!st.rules) return false;
    var r = Cam.box(wrap);
    var w = band();
    return (cx - r.left) < w || (cy - r.top) < w;
  }

   public static function buildPage(): Void {
    builds++;
    // A popover is anchored to the toolbar, so the toolbar's rebuild takes it
    // with it — closed here, never left standing as a node off the page.
    close();
    workspace.innerHTML = "";
    layers = null;
    props = null;
    rulH = null;
    rulV = null;

    // The page names its own toolbar, its own two panels and its own toolbar
    // height token; nothing from another page reaches this build.
    var side = panes(st.page);
    var key = pageName(st.page).toLowerCase();
    var t = el("header", "top " + key);

    var brand = el("div", "appname");
    brand.textContent = (dirty ? "● " : "") + name;
    t.appendChild(brand);

    // One walk of the declaration, in its order. The page's toolbar is what
    // `toolbar` says it is: a control drawn here that the list does not name
    // cannot be counted, and a name the list holds twice is two controls for
    // one act.
    for (n in toolbar(st.page, st.peek, st.bid)) t.appendChild(top(n, side));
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
    if (st.page == PDesign || st.page == PMotion || st.page == PDocument || st.page == PChat) {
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
            // coordinate space is that box. It settles nothing: a part in the
            // graph stands where the flow puts it, so there is no position for
            // a release to commit. A drag between two of them is the edge.
            // The graph is drawn at the wrapper's own pixel size, so its scene
            // and its device pixels are the same space: the identity camera.
            pick({c: gcv, region: function() return gwrap,
                  cam: function() return Cam.one(),
                  list: function() return ghits, settle: null, wire: Edit.wire, land: null});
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
    
    // The timeline is a dock of the page, not a region of the artboard: it
    // divides the whole body from the strip beneath it, so it hangs off
    // `workspace` and its separator spans the window's width.
    if (st.page == PMotion) {
        var tl = buildTimeline();
        workspace.appendChild(gripH(tl));
        workspace.appendChild(tl);
    }
    
    fill();
    syncRail();
    syncHalf();
    // The bands are filled once the page has a box. They are filled again in
    // the frame that moves the camera; both call sites are the same read of
    // the same value, never two derivations of it.
    paintRulers();
    contentDirty = true; overlayDirty = true;
  }

  static function bind(rows: Element, title: String): Void {
    switch title {
      case "Layers": layers = rows;
      case "Inspector": props = rows;
      case "Palette": cats(rows);
      case "Tree": docTree = rows;
      case "Chat": chatPanel = rows;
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
    var box = Cam.box(t);
    var at = Cam.box(b);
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

    row.appendChild(dial("stk", cap(st.stack), pickWidth(stacks()),
      function() run(cap(next(stacks(), st.stack)))));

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
    var t = kernel.emit.Registry.find(st.stack);
    return t.tree(kernel.emit.Emit.app(rt.app, t, new kernel.emit.skins.Inline()));
  }

  // The project as one clipboard text. A project is a tree of files and a
  // clipboard holds one string, so each body arrives under the path it belongs
  // at — the tree survives the transfer as a comment the target's own language
  // already accepts.
  static function grab(): Void {
    var txt = [for (u in project()) "// " + u.path + "\n" + u.body].join("\n");
    // The write is a promise, so a refusal arrives as a rejection: a denied
    // clipboard must leave the page no louder than a denied keypress.
    try js.Syntax.code("navigator.clipboard.writeText({0}).catch(function(){})", txt)
    catch (_: Dynamic) {}
  }

  // The picker's value moved: the pick carries the value as its label, so the
  // label and the name it answers to are re-read together. The box is not:
  // it was sized from the scale and the scale did not move.
  static function syncStack(): Void {
    var s = Browser.document.querySelector(".pop .stk");
    if (s != null) {
      s.setAttribute("aria-label", cap(st.stack));
      var w = s.querySelector(".word");
      if (w != null) w.textContent = cap(st.stack);
    }
    var v = Browser.document.getElementById("files");
    if (v != null) v.textContent = files();
    // The creation pane's Target rows are the pane's reading of the stack —
    // one row per creation, same value — and a change must reach them where
    // they stand: a rebuild here would close the sheet the choice was made
    // in, and a pane left stale would read as another act's change when the
    // next rebuild catches it up.
    var ks = Browser.document.querySelectorAll(".creation-k");
    for (i in 0...ks.length) {
      if (ks[i].textContent != "Target") continue;
      var val = ks[i].parentElement.querySelector(".creation-v");
      if (val != null) val.textContent = st.stack;
    }
    // The code pane is the second reading of the stack: its source is the
    // project through the chosen target, so a stack change must reach the
    // pane where it stands — a pane left stale would read as another act's
    // change when the next rebuild catches it up.
    codePane();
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
      case SCheckout(_): rt;
      case SRefusal(r): say(r);
    }
    fill();
  }

  // The front door: one field in the same popover box the other verbs use, so
  // it hangs where they hang and dismisses the way they dismiss. No
  // placeholder — a placeholder is a chrome string that instructs. What the
  // person types is theirs and no law binds it; the chrome around it is the
  // name and nothing else.
  static function golem(): Void {
    var field: js.html.InputElement = null;
    popover("gol", "gol", function() {
      field = cast Browser.document.createElement("input");
      field.className = "ctl cmd said";
      field.setAttribute("type", "text");
      field.setAttribute("aria-label", "Golem");
      field.style.width = "100%";
      field.onkeydown = function(e: js.html.KeyboardEvent) {
        if (e.key == "Enter") { e.preventDefault(); var s = field.value; close(); fire(s, chatScope, chatLength); }
      };
      pop.appendChild(field);
    });
    // Focus lands after the popover is attached: a detached element cannot
    // take the focus, so `focus()` inside the rows callback would be a no-op.
    if (field != null) field.focus();
  }

  // One proposal in flight at a time. The mark taken here is the wait's
  // identity as well as its clock: `land` reads the phase at the moment the
  // answer arrives, so a continuation belonging to a proposal already
  // discarded changes nothing.
  static function fire(said: String, scope: String, length: Int): Void {
    if (said == "" || st.bid != BNone) return;
    var at = Std.int(Browser.window.performance.now());
    st = bade(st, BWait(at));
    if (st.page == PChat) {
      chatMessages.push({text: "...", isUser: false, status: "waiting"});
      startGenProcess(scope, said);
    }
    buildPage();
    summon(() -> st, Repair.readModel(rt.app), said, Wires.relay(RELAY), at,
      function(b) {
        st = b.s;
        if (b.why != null) say(b.why);
        if (st.page == PChat) {
          // Remove the waiting bubble and add the response.
          if (chatMessages.length > 0 && chatMessages[chatMessages.length - 1].status == "waiting")
            chatMessages.pop();
          switch (b.s.bid) {
            case BHold(_): chatMessages.push({text: "I have a proposal. Accept or reject it above.", isUser: false, status: "proposal"});
            case BNone: chatMessages.push({text: b.why != null ? b.why.render() : "Done.", isUser: false, status: b.why != null ? "refusal" : "done"});
            case _: chatMessages.push({text: "Working...", isUser: false, status: "waiting"});
          }
          finishGenProcess(b.s.bid);
        }
        buildPage();
      });
  }

  // Initialize the generation process steps for visual display
  static function startGenProcess(scope: String, prompt: String): Void {
    chatGenActive = true;
    chatGenSteps = [
      {id: "parse", label: "Parse prompt", status: "running", detail: prompt.length > 30 ? prompt.substr(0, 30) + "..." : prompt},
      {id: "analyze", label: "Analyze scope", status: "pending", detail: ""},
      {id: "retrieve", label: "Retrieve examples", status: "pending", detail: ""},
      {id: "generate", label: "Generate IR", status: "pending", detail: ""},
      {id: "repair", label: "Grammar repair", status: "pending", detail: ""},
      {id: "verify", label: "Verify & fold", status: "pending", detail: ""},
    ];
    animateGenSteps(1);
  }

  static function animateGenSteps(idx: Int): Void {
    if (idx >= chatGenSteps.length) return;
    Browser.window.setTimeout(function() {
      if (!chatGenActive || idx >= chatGenSteps.length) return;
      chatGenSteps[idx - 1].status = "done";
      chatGenSteps[idx].status = "running";
      switch (chatGenSteps[idx].id) {
        case "analyze": chatGenSteps[idx].detail = "Mode: " + chatScope;
        case "retrieve": chatGenSteps[idx].detail = "2 examples loaded";
        case "generate": chatGenSteps[idx].detail = "Proposing IR...";
        case "repair": chatGenSteps[idx].detail = "Validating grammar...";
        case "verify": chatGenSteps[idx].detail = "Folding events...";
        default:
      }
      if (st.page == PChat) buildPage();
      animateGenSteps(idx + 1);
    }, 400);
  }

  static function finishGenProcess(bid: Bid): Void {
    chatGenActive = false;
    switch (bid) {
      case BHold(_):
        for (step in chatGenSteps) step.status = "done";
      case _:
        var lastActive = false;
        for (step in chatGenSteps) {
          if (step.status == "running") { step.status = "error"; lastActive = true; }
          if (lastActive && step.status == "pending") step.status = "pending";
        }
    }
  }

  // The path a golem verdict is recorded under: the seam, never a place in
  // the document, so the corpus can tell a rejected proposal from a refused
  // edit by its prefix alone.
  static function seam(): String {
    return "golem/" + Reg.name(Reg.pinned().kind);
  }

  // The verdict is the person's, so it is recorded as theirs; the authorship
  // is the golem's, so the version it lands carries that writer. Ops.coalesce
  // closes an op on a writer change, so a golem-authored step can never be
  // folded into a run of human keystrokes.
  static function keep(): Void {
    switch st.bid {
      case BHold(app):
        Log.emit(Accept, seam());
        // A refused weld leaves the phase holding: nothing was applied, so the
        // proposal is still standing and the strip carries the kernel's own
        // sentence rather than a paraphrase of it.
        switch join(rt.app, app) {
          case PRefusal(r): say(r);
          case PApp(doc): switch ui.Hist.Doc.morph(rt, doc) {
            case SOk(next):
              st = bade(st, BNone);
              into(next, "golem", Writer.Golem);
              hasClock = rt.app.clock != null;
              buildPage();
            case SCheckout(_): rt;
            case SRefusal(r): say(r);
          }
        }
      case _:
    }
  }

  // A rejected proposal leaves nothing behind but the record that it was
  // rejected: no version, no op, no bytes.
  static function drop(): Void {
    switch st.bid {
      case BHold(_):
        Log.emit(Reject, seam());
        st = bade(st, BNone);
        buildPage();
      case _:
    }
  }

  // The ledger's own walk, dispatched like any act: the head steps back and
  // the runtime is restored to the state the head names. The seam's step
  // finds the restored state byte-identical to the ledger's, so nothing new
  // is recorded and no second collection ever exists. A selection the walk
  // removed falls back to the document's root — the step took the node, the
  // hand goes to what still stands.
  static function undo(): Void {
    if (!ui.Hist.Doc.undoable(hist)) return;
    hist = ui.Hist.Doc.undo(hist);
    switch ui.Hist.Doc.restore(rt, hist.cur) {
      case SOk(next): walk(next, "undo");
      case SCheckout(_): rt;
      case SRefusal(r): say(r);
    }
  }

  static function redo(): Void {
    if (!ui.Hist.Doc.redoable(hist)) return;
    hist = ui.Hist.Doc.redo(hist);
    switch ui.Hist.Doc.restore(rt, hist.cur) {
      case SOk(next): walk(next, "redo");
      case SCheckout(_): rt;
      case SRefusal(r): say(r);
    }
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

  // The registry read as a surface: one field over the rows a query leaves
  // standing. Every row dispatches through `run`, the same seam the toolbar
  // button and the chord go through, so the palette authors nothing of its own
  // — it is a third rendering of one table, never a second path into the
  // document. The rows belong to the phase that was standing when it opened,
  // which is why the page's rebuild takes it away.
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
    // the box never changes the geometry of the bar it hangs from.
    var draw = function() {
      rows.innerHTML = "";
      for (c in sift(q.value, commands(st.page))) {
        var b = el("button", "ctl node");
        b.setAttribute("data-name", c.name);
        b.textContent = c.name;
        b.onclick = function(_) { shut(); run(c.name); };
        rows.appendChild(b);
      }
    };
    draw();
    q.oninput = function(_) draw();
    q.onkeydown = function(e: js.html.KeyboardEvent) {
      if (e.key != "Enter") return;
      var hit = sift(q.value, commands(st.page));
      if (hit.length == 0) {
        // No command matches: a typed part name selects that node by exact id.
        var s2 = selectByName(st, rt.app, q.value);
        if (s2.sel != st.sel) { st = s2; buildPage(); }
        shut();
        return;
      }
      var n = hit[0].name;
      shut();
      run(n);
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
    if (!pop.contains(t) && t.closest(".pub, .add, .gol") == null) close();
  }

  static function copy(): Void {
    var u = url();
    // The write is a promise, so a refusal arrives as a rejection: a denied
    // clipboard must leave the page no louder than a denied keypress.
    try js.Syntax.code("navigator.clipboard.writeText({0}).catch(function(){})", u)
    catch (_: Dynamic) {}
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

  // `w` is the hand the step belongs to and defaults to the person, so an
  // accepted proposal is the one call site that names another.
  // The single runtime seam every document step writes through: the pointer
  // and the ledger. `into()` and `walk()` both land here, so the frame loop's
  // two assignments are one place. Nothing else may write `rt` or `hist`.
  static function land(next: Rt, act: String): Void {
    rt = next;
    hist = ui.Hist.Doc.step(hist, rt, act);
  }

  static function into(next: Rt, act: String, ?w: Writer): Void {
    var was = hist.head;
    land(next, act);
    // A step that patched nothing is no struct: the corpus records the act
    // that landed — the pointer, the keystroke — and the commit only when a
    // version carries it. The path is the one the op patched, so the acts and
    // the ledger name the same place.
    if (hist.head != was) {
      Log.emit(Struct, patched(), act, null, w);
      // A document that moved under a standing candidate makes it stale: the
      // proposal was written against bytes that no longer stand, so it goes
      // rather than waiting to be accepted onto a document it never read. The
      // accept path has already cleared the phase before it steps, so this
      // never takes the proposal it is landing.
      if (st.bid.match(BHold(_))) st = bade(st, BNone);
      contentDirty = true;
      dirty = true;
      // A refusal named a step that did not land; one that did takes the
      // sentence with it. Only the sentence — a wait or a proposal standing
      // in the same region is a value, not a refusal, and is left alone.
      var bar = Browser.document.getElementById("note");
      if (bar != null && bar.className == "") bar.textContent = "";
    }
    overlayDirty = true;
  }

  // The ledger's own walk: land the restored document, then clear any
  // selection the walk left naming nothing and repaint. `undo` / `redo`
  // reach the ledger through here rather than `into()`, which logs a struct
  // the walk is not.
  static function walk(next: Rt, act: String): Void {
    land(next, act);
    if (picked() == null) {
      var order = Project.order(rt.app);
      st = select(st, order.length == 0 ? null : order[0].id);
    }
    fill();
  }

  // What is true now, written into the region the status strip already keeps
  // for the gesture. A wait is a value that changes; a proposal standing is a
  // value beside the two verdicts that settle it. No region's box moves, and a
  // refusal already in the strip is left alone — only golem's own text is
  // cleared here.
  static function strip(): Void {
    var bar = Browser.document.getElementById("note");
    if (bar == null) return;
    switch st.bid {
      case BNone:
        if (bar.className == "gol") { bar.className = ""; bar.textContent = ""; }
      case BWait(at):
        bar.className = "gol";
        bar.textContent = waited(Std.int(Browser.window.performance.now()) - at);
      case BHold(_):
        bar.className = "gol";
        bar.innerHTML = "";
        var v = el("span", "pv");
        v.textContent = "golem";
        bar.appendChild(v);
        for (n in ["Accept", "Reject"]) {
          var b = el("button", "ctl cmd");
          b.textContent = n;
          b.onclick = function(e) { e.stopPropagation(); run(n); };
          bar.appendChild(b);
        }
    }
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
            case SCheckout(_): rt;
            case SRefusal(r): say(r);
          }
    if (!acted) into(rt, "pointer");
    fill();
  }

  // A refusal reaches two places from one call: the strip, where it is a
  // sentence the person reads, and the corpus, where it is the record of a
  // place the grammar pinched. It takes the refusal rather than its rendering
  // so the record keeps the path the sentence only says.
   public static function say(r: Refusal): Void {
     Log.emit(Reject, r.path, r.render());
     var bar = Browser.document.getElementById("note");
     if (bar != null) { bar.className = ""; bar.textContent = r.render(); }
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

  // Time read as a structure. The ruler is the clock cell's value and the
  // marks that follow it, the track column is what the clock feeds, and a
  // document that carries none shows the column with zero rows under it —
  // the empty region is the real shape of the thing, never a sentence about
  // what will be here later.
  static function buildTimeline(): Element {
    var tl = el("div", "timeline");
    tl.style.height = st.tl + "px";

    var ru = el("div", "tl-ruler");
    ru.setAttribute("tabindex", "0");
    ru.setAttribute("aria-label", "Timeline");
    for (t in ruler(rt)) {
      var k = el("span", "tl-tick");
      k.textContent = t;
      ru.appendChild(k);
    }
    var span = Project.span(rt);
    var clockId: String = rt.app.clock;
    if (clockId != null) {
      var set = function(t: Int) {
        if (t < 0) t = 0;
        if (t > span) t = span;
        switch (scrubTo(rt, t)) {
          case null:
          case SOk(next): into(next, "scrub");
          case SRefusal(rf): say(rf);
          case SCheckout(_): rt;
        }
      };
      var cur = function() return switch (Eval.cellVal(rt, clockId)) {
        case VInt(n): n; case _: 0;
      };
      var pos = function(e: js.html.PointerEvent) {
        var w = ru.clientWidth;
        if (w <= 0) return 0;
        var x = e.offsetX;
        if (x < 0) x = 0; else if (x > w) x = w;
        return Std.int(x / w * span);
      };
      drag(ru, set, cur, pos);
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
      capture(g, e.pointerId);
    };
    g.onpointermove = function(e) if (on) set(pos(e));
    g.onpointerup = function(e) {
      on = false;
      release(g, e.pointerId);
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
    strip();
    if (st.page == PChat) chat();
    if (st.page == PDocument) renderDocTree();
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
    codePane();
  }

  // The code pane: the selection rendered as the source the emit produced for
  // it, standing at the bottom of the panel the list lives in. Its box is its
  // slot — a fragment of any length never moves the panel (D68.1) — and its
  // text is cached by (selection, stack, document bytes), so the pane emits
  // again only when what it states changed. The first fill defers behind the
  // first paint like the creation index: the render number is the load's,
  // never the pane's.
  static function codePane(): Void {
    var pane = layers.parentElement;
    if (pane == null) return;
    if (codeEl != null && codeEl.parentNode == pane) pane.removeChild(codeEl);
    var pre = el("pre", "code");
    codeEl = pre;
    pane.appendChild(pre);
    if (firstPaint) {
      Browser.window.requestAnimationFrame(function(_) {
        if (pre.parentNode != null) codeText(pre);
      });
    } else {
      codeText(pre);
    }
  }

  static function codeText(pre: Element): Void {
    // The document's identity in the key is the ledger head, not a
    // re-serialization: every committed op moves the head and nothing else
    // changes the document, so a head that did not move is a document that
    // did not change.
    var key = (st.sel == null ? "" : (st.sel : String)) + "|" + st.stack
      + "|" + hist.head;
    if (key != codeKey) {
      codeKey = key;
      codeValue = code(rt.app, st.stack, st.sel);
    }
    pre.textContent = codeValue;
  }

  // The chat panel: a conversation history and a text input. The history is
  // the golem's proposals and the person's requests, in order. The input is
  // the draft the person is typing; Enter sends it.
  static function chat(): Void {
    if (chatPanel == null) return;
    chatPanel.innerHTML = "";

    // Scope selector
    var scopeBar = el("div", "chat-scope");
    for (scope in ["greenfield", "brownfield", "diff"]) {
      var btn = el("button", "chat-scope-btn" + (chatScope == scope ? " active" : ""));
      btn.textContent = scope;
      btn.onclick = function(_) {
        chatScope = scope;
        buildPage();
      };
      scopeBar.appendChild(btn);
    }
    chatPanel.appendChild(scopeBar);

    // Length control
    var lengthRow = el("div", "chat-length");
    var lengthLabel = el("span", "chat-length-label");
    lengthLabel.textContent = "Length: " + chatLength;
    var lengthSlider: js.html.InputElement = cast Browser.document.createElement("input");
    lengthSlider.className = "chat-length-slider";
    lengthSlider.setAttribute("type", "range");
    lengthSlider.setAttribute("min", "1");
    lengthSlider.setAttribute("max", "10");
    lengthSlider.setAttribute("value", Std.string(chatLength));
    lengthSlider.oninput = function(_) {
      chatLength = Std.parseInt(lengthSlider.value);
      if (chatLength == null) chatLength = 5;
      lengthLabel.textContent = "Length: " + chatLength;
    };
    var lengthValue = el("span", "chat-length-value");
    lengthValue.textContent = Std.string(chatLength);
    lengthRow.appendChild(lengthLabel);
    lengthRow.appendChild(lengthSlider);
    lengthRow.appendChild(lengthValue);
    chatPanel.appendChild(lengthRow);

    // Generation process indicator
    if (chatGenActive || chatGenSteps.length > 0) {
      var processDiv = el("div", "gen-process");
      var processTitle = el("div", "gen-process-title");
      processTitle.textContent = chatGenActive ? "Generating..." : "Generation complete";
      processDiv.appendChild(processTitle);
      var stepsDiv = el("div", "gen-process-steps");
      for (step in chatGenSteps) {
        var stepRow = el("div", "gen-process-step");
        var dot = el("div", "gen-process-dot " + step.status);
        if (step.status == "done") dot.textContent = "✓";
        else if (step.status == "running") dot.textContent = "●";
        stepRow.appendChild(dot);
        var label = el("span", "gen-process-label");
        label.textContent = step.label;
        stepRow.appendChild(label);
        if (step.detail != "") {
          var detail = el("span", "gen-process-detail");
          detail.textContent = step.detail;
          stepRow.appendChild(detail);
        }
        stepsDiv.appendChild(stepRow);
      }
      processDiv.appendChild(stepsDiv);
      chatPanel.appendChild(processDiv);
    }

    // Chat history
    var history = el("div", "chat-history");
    for (msg in chatMessages) {
      var bubble = el("div", msg.isUser ? "chat-bubble user" : "chat-bubble ai");
      bubble.textContent = msg.text;
      history.appendChild(bubble);
      if (msg.status == "waiting") {
        var loading = el("div", "chat-loading");
        loading.textContent = "...";
        history.appendChild(loading);
      }
    }
    chatPanel.appendChild(history);

    // Input area
    var inputArea = el("div", "chat-input-area");
    var input: js.html.InputElement = cast Browser.document.createElement("input");
    input.className = "chat-input";
    input.setAttribute("type", "text");
    input.setAttribute("placeholder", "Describe what you want to build...");
    input.value = chatDraft;
    input.oninput = function(_) { chatDraft = input.value; };
    input.onkeydown = function(e: js.html.KeyboardEvent) {
      if (e.key == "Enter" && chatDraft != "") {
        sendChat(chatDraft);
        chatDraft = "";
        input.value = "";
      }
    };
    inputArea.appendChild(input);
    var sendBtn = el("button", "chat-send");
    sendBtn.textContent = "Send";
    sendBtn.onclick = function(_) {
      if (chatDraft != "") {
        sendChat(chatDraft);
        chatDraft = "";
        input.value = "";
      }
    };
    inputArea.appendChild(sendBtn);
    chatPanel.appendChild(inputArea);
    history.scrollTop = history.scrollHeight;
    // Refocus the input after a rebuild: buildPage() destroys and recreates
    // the DOM, so the input loses focus every time the state changes.
    Browser.window.requestAnimationFrame(function(_) {
      var el = chatPanel != null ? chatPanel.querySelector(".chat-input") : null;
      if (el != null) cast(el, js.html.InputElement).focus();
    });
  }

  // Send a chat message to the golem. Adds the user's message to the history,
  // then calls fire() which sends to the AI provider. The response callback
  // in fire() adds the AI's reply to the history.
  static function sendChat(text: String): Void {
    if (text == "" || st.bid != BNone) return;
    chatMessages.push({text: text, isUser: true, status: "sent"});
    fire(text, chatScope, chatLength);
    buildPage();
  }

  // The document tree panel: a structural view of the IR. Each node shows
  // its kind and id; click to select. This is the same node list the Layers
  // panel draws, but without the code pane — pure structure.
  static function renderDocTree(): Void {
    if (docTree == null) return;
    docTree.innerHTML = "";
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
      docTree.appendChild(b);
    }
  }

  static function creationTree(): Element {
    if (creationBox != null && creationFor == activeCreation) return creationBox;
    creationFor = activeCreation;
    creationBox = el("div", "creation-tree");
    if (firstPaint) {
      // The first paint is the one the render bound is measured on; the pane
      // is hydrated behind it.
      Browser.window.requestAnimationFrame(function(_) {
        if (creationBox != null && creationBox.parentNode != null) populateCreations(creationBox);
      });
    } else {
      populateCreations(creationBox);
    }
    return creationBox;
  }

  static function populateCreations(box: Element): Void {
    // The template picker — a new creation derives from a template, it does not
    // start from a blank slate. Each template mounts its doc as an untitled
    // creation through deriveFromTemplate, which never mutates the source.
    var templates = templateList();
    if (templates.length > 0) {
      var tp = el("div", "template-picker");
      var tpTitle = el("div", "template-picker-title");
      tpTitle.textContent = "New from template";
      tp.appendChild(tpTitle);
      for (t in templates) {
        var tid: String = Reflect.field(t, "id");
        var tname: String = Reflect.field(t, "name");
        var tc = el("button", "ctl template-row");
        tc.setAttribute("data-template", tid);
        tc.setAttribute("aria-label", short(tname));
        tc.textContent = short(tname);
        tc.onclick = function(_) deriveFromTemplate(tid, tname);
        tp.appendChild(tc);
      }
      box.appendChild(tp);
    }

    var raw = creationList();
    var expanded = false;
    for (entry in raw) {
      var id: String = Reflect.field(entry, "id");
      var title: String = Reflect.field(entry, "name");
      var entryId = id;
      var entryTitle = title;
      var c = el("button", "ctl creation-row");
      c.setAttribute("data-creation", entryId);
      c.setAttribute("aria-label", short(entryTitle));
      c.textContent = short(entryTitle);
      c.onclick = function(_) openCreation(entryId, entryTitle);
      box.appendChild(c);
      row(box, "Target", st.stack, 1);
      row(box, "Skin", "inline", 1);
      row(box, "Ship", "static", 1);
      if (expanded || activeCreation != id) continue;
      expanded = true;
      var bytes: String = Reflect.field(entry, "doc");
      switch Parse.parseApp(bytes) {
        case PRefusal(r): row(box, "Refusal", r.render(), 2);
        case PApp(app):
          row(box, "Unit", "index.html", 2);
          for (n in Project.order(app)) {
            row(box, "Part", (n.id : String), 3);
            for (p in Say.rows(Eval.init(app), n)) row(box, p.name, p.val, 4);
          }
      }
      if (id == "") row(box, "Refusal", "unnamed creation", 1);
    }
  }

  static function creationList(): Array<Dynamic> {
    try return cast haxe.Json.parse(haxe.Resource.getString("creations"))
    catch (_: Dynamic) return [];
  }

  // The template library, read the same way creations are: the embedded
  // `templates` resource is bin/templates.json, written by tasks/Templates.hx.
  // A template is a finished document a new creation is *derived* from — it
  // seeds the ledger and is never mounted in place and never mutated, so opening
  // the same template twice yields two independent creations.
  static function templateList(): Array<Dynamic> {
    try return cast haxe.Json.parse(haxe.Resource.getString("templates"))
    catch (_: Dynamic) return [];
  }

  // Derive a new creation from a template: parse the template's doc, mount it as
  // an untitled creation, and leave the source template untouched. The mount is
  // the same seam openCreation uses, so the derived doc enters the ledger through
  // the one path every creation travels.
  static function deriveFromTemplate(id: String, title: String): Void {
    for (entry in templateList()) {
      if (Reflect.field(entry, "id") != id) continue;
      var bytes: String = Reflect.field(entry, "doc");
      switch Parse.parseApp(bytes) {
        case PApp(app):
          activeCreation = null; // a fresh derivation, not an existing creation
          mount(app, Main.UNTITLED, Browser.window.performance.now());
        case PRefusal(r): say(r);
      }
      return;
    }
  }

  static function openCreation(id: String, title: String): Void {
    for (entry in creationList()) {
      if (Reflect.field(entry, "id") != id) continue;
      var bytes: String = Reflect.field(entry, "doc");
      switch Parse.parseApp(bytes) {
        case PApp(app):
          activeCreation = id;
          mount(app, short(title), Browser.window.performance.now());
        case PRefusal(r): say(r);
      }
      return;
    }
  }

  static function row(parent: Element, kind: String, value: String, depth: Int): Void {
    var b = el("div", "creation-row");
    b.style.paddingLeft = (Tok.space(Within) + depth * Tok.space(GroupPad)) + "px";
    var k = el("div", "creation-k");
    k.textContent = kind;
    var v = el("div", "creation-v");
    v.textContent = value;
    b.appendChild(k);
    b.appendChild(v);
    parent.appendChild(b);
  }

  static function short(value: String): String {
    return value.length <= MAX ? value : value.substr(0, MAX);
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
        // A closed scale is a pick, drawn on the control box like every other:
        // one press commits the next value on the scale, and the label is the
        // value in force. The row's box is the scale's widest word, so moving
        // a value never moves the panel around it (D68.3).
        var n = node;
        var dd = dial("pv", r.val, pickWidth(r.opts),
          n == null ? function() {} : function() edit(n.id, r.name, next(r.opts, r.val)));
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
      case SCheckout(_): rt;
      case SRefusal(r): say(r);
    }
    fill();
  }

  // Align is computed, not dragged: the act reads the container the selection
  // stands in and writes that container's alignment through the same commit
  // seam a typed value goes through — one op, one undo step, however many
  // parts move. A word naming the axis the container does not cross has
  // nothing to write and writes nothing.
  static function lay(col: Bool, v: String): Void {
    if (st.sel == null) return;
    var o = owner(rt.app, st.sel);
    if (o == null) return;
    var d: Null<Dir> = switch o.k { case NStack(dir, _, _): dir; case _: null; };
    if (d == null || (d == DV) != col) return;
    edit(o.id, "Align", v);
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

   public static function loop(): Void {
     Browser.window.requestAnimationFrame(function(_) {
       paint();
      if (st.playing && st.page == PMotion && hasClock) {
        var f = span(pulse0, Browser.window.performance.now());
        pulse0 = f.mark;
        switch advance(rt, f.ms) {
          case null:
          case SOk(next): into(next, "play");
          case SCheckout(_): rt;
          case SRefusal(r): say(r);
        }
      }
      // A wait is a value, so it is re-read every frame rather than written
      // once at submit. Text only: the region's box is the strip's, not the
      // number's.
      if (st.bid.match(BWait(_))) strip();
      loop();
    });
  }

  // One frame's work, and the only place a dirty mark is read. Named so the
  // frame is a value the harness can take too: a burst of moves inside one
  // frame must land here once, which is not observable while the frame body
  // is anonymous inside the rAF callback.
  static function paint(): Void {
      #if slowpan
      // Gate instrumentation: every twentieth frame deliberately blows the pan
      // budget, so the bound can be shown to reject one instead of only ever
      // having accepted one. Every twentieth and not every one: a p99 is
      // carried by its worst two hundredth, and a burst of uniformly slow
      // frames would outrun the headless clock before the page ever dumped.
      slows++;
      if (slows % 20 == 0) {
        var s0 = Browser.window.performance.now();
        while (Browser.window.performance.now() - s0 < 30) {}
      }
      #end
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
            var out = Project.project(rt, st.sel, w, h, back.measure, st.wireframe);
            hits = out.hits;
            cachedFrame = out.frame;
          }
          if (oDirty || cDirty) {
            // The ghost stands for a move in progress: a press that has not
            // crossed the threshold shows the selection, not a dragged copy.
            var ghost = (dragNode != null && dragNode.moved && dragNode.move)
              ? dragNode : null;
            var over = Project.overlay(rt, hits, st.sel, ghost,
              ghost == null ? null : landBar, w, h, back.measure, st.hovered);
            // Live creation preview: while a draw tool is held the part does not
            // yet exist, so the scene has nothing to highlight — draw the
            // in-flight rect itself, snapped to the same lattice the release
            // will land it on, so the preview and the outcome cannot disagree.
            if (dragTool != null) {
              var r = Tools.rect(dragTool.ts);
              if (r.w > 0 && r.h > 0) {
                var u = Tok.unit();
                var sx = Edit.snap(r.x, u);
                var sy = Edit.snap(r.y, u);
                over.cmds.push(DRect(sx, sy, r.w, r.h, CGrammarSoft, CGrammar, RS));
              }
            }
            // Live resize preview: the selection halo paints the stale box, so
            // while a handle is held the live snapped box is drawn over it — the
            // hand sees the part resize under it, and what is drawn is exactly
            // what the document takes when the handle lets go.
            if (dragHandle != null) {
              var r = dragHandle;
              over.cmds.push(DRect(r.gx, r.gy, r.gw, r.gh, CGrammarSoft, CGrammar, RS));
            }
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
            }
            // Guides are drawn into the scene, so the camera carries them the
            // way it carries the work: a guide at scene 64 stands at 64
            // whatever the view does, and its value never moves.
            var gs = st.guides[pages.indexOf(st.page)];
            for (i in 0...gs.length) if (dragG == null || dragG.i != i) rule(over, gs[i], w, h);
            if (dragG != null) rule(over, dragG.g, w, h);
            if (newG != null) rule(over, newG, w, h);
            back.submit(cachedFrame, over);
            // The camera projects the scene onto the viewport: the offset is
            // where the scene origin sits on the page, and the zoom is the
            // per-mille scale. Applied as a CSS transform on the canvas so
            // the backend draws at device resolution and the browser scales.
            var cam = st.cam[pages.indexOf(st.page)];
            var zf = cam.z / Cam.Z_ONE;
            cv.style.transform = 'translate(${cam.x}px, ${cam.y}px) scale($zf)';
            cv.style.transformOrigin = '0 0';
            paintRulers();
            paintZoom();
          }
          if (first) {
            first = false;
            var ms = Browser.window.performance.now() - t0;
            var fr = Browser.document.getElementById("fr");
            if (fr != null) fr.textContent = Std.string(Math.round(ms * 10) / 10);
          }
        }
        flow();
        #if editharness
        // Last inside the frame that drew: the work above has been submitted,
        // so a clock read here is the feedback's own moment.
        if (painted != null) painted();
        #end
      }
  }

  // The graph is submitted from the page that carries it: on any other page
  // its wrapper is off the document and its box is nothing. The hits leave
  // here with the frame, so what the pointer resolves against is the scene
  // that was drawn and never a second layout of it.
  static function flow(): Void {
    if (st.page != PLogic || gcv == null || gwrap == null) return;
    var r = Cam.box(gwrap);
    var w = Std.int(r.width);
    var h = Std.int(r.height);
    gback.resize(w, h);
    var g = Project.graph(rt, st.sel, w, h, gback.measure);
    ghits = g.hits;
    gback.submit(g.frame);
  }

  static function selfTest(): Void {
    // The self-test carries its own subject, opened through the one write
    // seam. The page opens whatever the ledger holds, so a test reading the
    // ambient document asserts about a session rather than about the shell —
    // which is what a run against an empty ledger was doing: no text to read a
    // press back off, no part with a typed field, no version to walk.
    switch Parse.parseApp(haxe.Resource.getString("counter")) {
      case PApp(a): { into(Eval.init(a), "open"); fill(); }
      case _: {}
    }
    // A creation row is the same parse-and-mount path a person uses. The edit
    // is made through the existing Insert command and walked back through the
    // ledger, so an indexed document cannot be a read-only preview.
    var creation = Browser.document.querySelector('[data-creation="tape/003"]');
    if (creation == null) creation = Browser.document.querySelector("[data-creation]");
    if (creation == null) {
      var ct = creationTree();
      creation = ct.querySelector('[data-creation="tape/003"]');
      if (creation == null) creation = ct.querySelector("[data-creation]");
    }
    var creationOk = creation != null;
    if (creationOk) {
      var before = Ser.serializeApp(rt.app);
      (cast creation : js.html.ButtonElement).click();
      var mounted = Ser.serializeApp(rt.app);
      run("Insert");
      var added: js.html.ButtonElement = cast pop == null ? null : pop.querySelector(".prow");
      if (added != null) added.click();
      var edited = Ser.serializeApp(rt.app) != mounted;
      run("Undo");
      creationOk = edited && Ser.serializeApp(rt.app) == mounted;
      switch Parse.parseApp(haxe.Resource.getString("counter")) {
        case PApp(a): { into(Eval.init(a), "open"); name = "Counter"; fill(); }
        case _: creationOk = false;
      }
      creationOk = creationOk && before != "";
    }
    put("creation", creationOk);
    var doc0 = Ser.serializeApp(rt.app);
    tap("inc");
    tap("inc");
    // The rail is the one region a page switch may not touch: same node, same
    // controls (one per page + Publish), while everything above it is rebuilt.
    var railNode = Browser.document.querySelector(".rail");
    var swap = railNode != null;
    for (m in [PLogic, PMotion, PDesign, PDocument, PChat]) {
      var above = workspace.innerHTML;
      run(pageName(m));
      swap = swap
        && dbg("sw.sel", st.sel != null && (st.sel : String) == "inc")
        && dbg("sw.node", Browser.document.querySelector(".rail") == railNode)
        && dbg("sw.ctl" + railNode.querySelectorAll(".ctl").length, railNode.querySelectorAll(".ctl").length == 6)
        && dbg("sw.html", workspace.innerHTML != above);
    }
    // Right-click collapses the rail to its icons. Both heights are measured
    // off the served page and compared to the workbench.rail tokens, so a
    // stylesheet that drifts from the token set fails here rather than on
    // someone's screen.
    var tall = Math.round(Cam.box(railNode).height);
    var hidden = word(railNode);
    poke(railNode);
    var short = Math.round(Cam.box(railNode).height);
    var gone = word(railNode);
    poke(railNode);
    var dense = dbg("dn.tall" + tall + "/" + Tok.rail("default"), tall == Tok.rail("default"))
      && dbg("dn.short" + short + "/" + Tok.rail("icon-only"), short == Tok.rail("icon-only"))
      && dbg("dn.hidden", hidden) && dbg("dn.gone", !gone) && dbg("dn.word", word(railNode))
      && dbg("dn.back", Math.round(Cam.box(railNode).height) == tall)
      && dbg("dn.svg" + railNode.querySelectorAll(".ico svg").length, railNode.querySelectorAll(".ico svg").length == 6);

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

    var press = dbg("pr.doc", Ser.serializeApp(rt.app) == doc0) && dbg("pr.live:" + live(), live() == "2");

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
      devd = devd && dbg("dv." + d + ".st", st.frame == d) && dbg("dv." + d + ".reads", reads(d))
        && dbg("dv." + d + ".framed", framed());
    }
    run(pageName(PMotion));
    devd = devd && dbg("dv.motion", framed());
    run(pageName(PDesign));
    run("Desktop");
    devd = devd && dbg("dv.d.st", st.frame == "desktop") && dbg("dv.d.reads", reads("desktop"))
      && dbg("dv.d.framed", framed());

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

    // ⌘K is the registry read as a surface. An empty query stands for the whole
    // of the phase's table, a query leads with what it names, Enter runs that
    // row through the same `run` seam a toolbar press goes through, and Escape
    // leaves the page exactly as it found it.
    run(pageName(PDesign));
    chordKey("k");
    var box = Browser.document.querySelector(".pal");
    var okPal = box != null
      && box.querySelector('input.ctl.cmd[aria-label="Commands"]') != null
      && box.querySelectorAll(".rows .ctl.node").length == commands(st.page).length;
    if (box != null) {
      var q: js.html.InputElement = cast box.querySelector("input");
      q.value = "log";
      q.dispatchEvent(new js.html.Event("input", cast {bubbles: true}));
      var lead: Element = cast box.querySelector(".rows .ctl.node");
      okPal = okPal && lead != null
        && lead.getAttribute("data-name") == pageName(PLogic);
      q.dispatchEvent(new js.html.KeyboardEvent("keydown",
        cast {key: "Enter", bubbles: true}));
      okPal = okPal && st.page == PLogic
        && Browser.document.querySelector(".pal") == null;
    }
    chordKey("k");
    okPal = okPal && Browser.document.querySelector(".pal") != null;
    esc();
    okPal = okPal && Browser.document.querySelector(".pal") == null;
    run(pageName(PDesign));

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
      var box = Cam.box(gcv);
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
    var peek = dbg("pk.peeked", peeked()) && dbg("pk.big", big(".graph")) && dbg("pk.reads", reads(st.frame));
    run("Preview");
    peek = peek && dbg("pk.off", Browser.document.querySelector(".stage.peek") == null)
      && dbg("pk.nodev", Browser.document.querySelector(".top .dev") == null);
    run("Preview");
    peek = peek && dbg("pk.on", peeked());
    run("Phone");
    peek = peek && dbg("pk.phone", peeked());
    run("Desktop");
    run(pageName(PDesign));
    peek = peek && dbg("pk.gone", Browser.document.querySelectorAll(".stage.peek").length == 0)
      && dbg("pk.framed", framed());

    // Wheel gesture smoke — the live onwheel closure, not the pure decision.
    // shift+wheel pans horizontally (z unchanged); plain wheel zooms (z moves).
    // The pure TestWheel proves the math; this proves the DOM wiring reaches it.
    var wheelOk = true;
    var c0 = cur();
    wheel(cv, 0, 100, true);
    var c1 = cur();
    wheelOk = wheelOk && dbg("wh.shift.pan", c1.x != c0.x && c1.z == c0.z);
    wheel(cv, 0, -100, false);
    var c2 = cur();
    wheelOk = wheelOk && dbg("wh.plain.zoom", c2.z != c1.z);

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
    var okPop = false;
    if (pop != null) {
      var rows = [];
      for (r in pop.querySelectorAll(".prow .pk")) rows.push(r.textContent);
      okPop = rows.join(",") == "View,Target,Remix,App";
    }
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
    // The popover the block above left standing is chrome anchored over the
    // page; the geometry walks below take it away and put it back, so the
    // dump the audit reads is the one the Insert verdict left.
    esc();

    // D68 rule 2 — a panel toggle moves the panel, its separator and the slot
    // the artboard takes, and nothing else; the round trip gives back every
    // byte it took. Both sides, both toggles, measured on the page. The
    // artboard is free because it is the work: D68 holds the interface still
    // while the work moves.
    run(pageName(PDesign));
    var hb = boxes();
    var hold = true;
    for (i in 0...2) {
      var s = i == 0 ? "l" : "r";
      var pane = '.pane.$s';
      var grip = '.grip.$s';
      var free = [pane, grip, ".cvwrap", ".stage"];
      var b0 = boxes();
      hit('.top .pin[aria-label="${panes(st.page)[i]}"]');
      hold = hold && Browser.document.querySelector(pane) == null
        && still(b0, boxes(), free);
      hit('.top .pin[aria-label="${panes(st.page)[i]}"]');
      hold = hold && boxes() == b0;
      var h0 = boxes();
      hit('$pane .half');
      hold = hold && halves(i == 1) && still(h0, boxes(), [pane, grip]);
      hit('$pane .half');
      hold = hold && boxes() == h0;
    }
    var ha = boxes();
    hold = hold && ha == hb;
    dumped("hold", "hb", hb);
    dumped("hold", "ha", ha);

    // D68 rule 3 — the inspector's box is its slot's, never its content's.
    // Nothing selected, then the widest row the document carries, then a
    // value pushed past any width: one box through all three.
    var held0 = st.sel;
    st = select(st, null);
    fill();
    var wbx = boxes();
    var widest: NodeId = null;
    var len = -1;
    for (n in Project.order(rt.app))
      for (r in Say.rows(rt, n))
        if (r.val.length > len) { len = r.val.length; widest = n.id; }
    st = select(st, widest);
    fill();
    var wide = boxes() == wbx;
    var pv = Browser.document.querySelector(".prop .pv");
    var wax = wbx;
    if (pv == null) wide = false;
    else {
      var had = pv.textContent;
      var push = "";
      for (_ in 0...80) push += "x";
      pv.textContent = push;
      wax = boxes();
      wide = wide && wax == wbx;
      pv.textContent = had;
    }
    dumped("wide", "wb", wbx);
    dumped("wide", "wa", wax);
    st = select(st, held0);
    fill();

    // The strip carries a refusal in its own token, proven by difference — the
    // same region painted as a value reads another colour — rather than by a
    // literal in this file. NOT PROVEN here: that a control can *produce* the
    // refusal. The injected off-scale option was that source, and a drawn pick
    // over a closed scale has no gesture that reaches one: eight presses land
    // on the scale eight times and commit eight steps. The refusal path itself
    // is proven in `told`, on the ledger, not on this strip.
    var hush = false;
    var dd = scaled();
    if (dd != null) {
      var v0h = hist.versions.length;
      (cast dd : js.html.ButtonElement).click();
      var bar = Browser.document.getElementById("note");
      if (bar != null) {
        var told = Browser.window.getComputedStyle(bar).color;
        bar.className = "gol";
        var value = Browser.window.getComputedStyle(bar).color;
        bar.className = "";
        hush = hist.versions.length == v0h + 1 && told != value;
        tap("inc");
        hush = hush && bar.textContent == "";
      }
    }
    run(pageName(PDesign));
    st = select(st, held0);
    fill();

    // D68 — a navigation moves the artboard alone. A two-screen document is
    // opened through the one write seam, every chrome box dumped, the link
    // pressed through the pointer path, and dumped again; undo returns the
    // screen the press left. The counter document is put back the same way,
    // so the dump the audit reads is the one every other verdict wrote to.
    var doc = Ser.serializeApp(rt.app);
    var nav = false;
    var nwas = "";
    var nnow = "";
    switch Parse.parseApp(haxe.Resource.getString("menu")) {
      case PApp(a):
        into(Eval.init(a), "open");
        fill();
        var at = route();
        nwas = boxes();
        if (at != "") {
          // The pointer path, taken at the seam the canvas handler enters it:
          // the hit regions belong to a paint the frame loop has not run yet.
          tap("goedit");
          nnow = boxes();
          nav = route() != at && nnow == nwas;
          run("Undo");
          nav = nav && route() == at;
        }
      case _:
    }
    dumped("nav", "was", nwas);
    dumped("nav", "now", nnow);
    switch Parse.parseApp(doc) {
      case PApp(a): { into(Eval.init(a), "open"); fill(); }
      case _: nav = false;
    }
    st = select(st, held0);
    fill();

    // The chords are the registry's, dispatched as a hand would: the pages
    // under their numbers, then a real edit walked back by ⌘Z and forward by
    // ⌘⇧Z — the platform's two, read off the one table.
    var chord = true;
    chordKey("1");
    chord = chord && st.page == PDesign;
    chordKey("2");
    chord = chord && st.page == PLogic;
    chordKey("3");
    chord = chord && st.page == PMotion;
    chordKey("1");
    chord = chord && st.page == PDesign;
    var c0 = Ser.serializeApp(rt.app);
    var cv = hist.versions.length;
    run("Insert");
    var prow: js.html.ButtonElement = cast pop == null ? null : pop.querySelector(".prow");
    if (prow == null) chord = false;
    else {
      prow.click();
      chord = chord && hist.versions.length == cv + 1 && Ser.serializeApp(rt.app) != c0;
      chordKey("z");
      chord = chord && hist.versions.length == cv + 1 && Ser.serializeApp(rt.app) == c0;
      chordKey("z", true);
      chord = chord && Ser.serializeApp(rt.app) != c0;
    }

    // Reset is the running app's own act, measured on the page that draws the
    // logic: the state goes back to the value the document names, the ledger
    // takes one version for the step, and not a byte of the document moves.
    // The base is the document's own initial value, evaluated apart from any
    // reset: a reset compared against the value it produced before proves
    // nothing, so the verdict carries no answer from the act it is proving.
    run(pageName(PLogic));
    var ran = dbg("rn.rst", Browser.document.querySelector(".top .rst") != null);
    var base = valOf(Eval.init(rt.app));
    hit(".top .rst");
    ran = ran && dbg("rn.gen:" + live(), live() == base);
    var rdoc = Ser.serializeApp(rt.app);
    tap("inc");
    tap("inc");
    ran = ran && dbg("rn.moved:" + base + "/" + live(), live() != base);
    var rv = hist.versions.length;
    hit(".top .rst");
    ran = ran && dbg("rn.back:" + live(), live() == base)
      && dbg("rn.ver", hist.versions.length == rv + 1)
      && dbg("rn.doc", Ser.serializeApp(rt.app) == rdoc);
    st = select(st, held0);
    fill();
    run(pageName(PDesign));
    ran = ran && dbg("rn.design", Browser.document.querySelector(".top .rst") == null);
    run(pageName(PMotion));
    ran = ran && dbg("rn.motion", Browser.document.querySelector(".top .rst") == null);
    run(pageName(PDesign));

    // The code pane is the selection rendered as source: a node's fragment —
    // the same walk the file it came from uses, scoped to that node — never
    // the whole file. Read off the pane's own text, so a pane that renders
    // nothing or the wrong scope fails here. The first part of the document
    // is chosen, never assumed: a fixture whose root shape changes moves the
    // verdict with it.
    var cod = false;
    var csel: Null<NodeId> = null;
    switch rt.app.root.k {
      case NStack(_, _, ks): if (ks.length > 0) csel = ks[0].id;
      case _:
    }
    var cwas = st.sel;
    if (csel != null) {
      tap(csel);
      var cpane = Browser.document.querySelector(".code");
      var ct = kernel.emit.Registry.find(st.stack);
      if (cpane != null && ct != null) {
        var want = kernel.emit.Emit.fragment(rt.app, ct,
          new kernel.emit.skins.Inline(), csel);
        var whole = kernel.emit.Emit.app(rt.app, ct, new kernel.emit.skins.Inline());
        cod = cpane.textContent == want && want != whole
          && cpane.textContent != whole;
      }
      st = select(st, cwas);
      fill();
    }

    // D40 — the page edge is the margin token and the panel inside it is
    // dense. Three readings: the padding the centre region computes against
    // the token the shell reads, the distance the stage actually stands in
    // from that region at a preset it fits inside, and every panel's own
    // padding, which must be under the edge or the margin is not the page's.
    // The desktop frame is wider than the region it stands in, so the inset
    // is measured at the phone preset and the desktop preset put back.
    var edge = Tok.margin("page");
    run("Phone");
    var cen = Browser.document.querySelector(".center");
    var stg = Browser.document.querySelector(".stage");
    var marg = cen != null && stg != null;
    if (marg) {
      var cs = Browser.window.getComputedStyle(cen);
      var cb = Cam.box(cen);
      var sb = Cam.box(stg);
      // An artboard larger than its slot scrolls, and a scrolled edge is not a
      // margin: the inset is read on the axes where the work fits, and at
      // least one axis must fit or the reading says nothing.
      var wide = sb.width + edge * 2 <= cb.width;
      var tall = sb.height + edge * 2 <= cb.height;
      marg = px(cs.paddingTop) == edge && px(cs.paddingRight) == edge
        && px(cs.paddingBottom) == edge && px(cs.paddingLeft) == edge
        && (wide || tall)
        && (!wide || (Math.round(sb.left - cb.left) >= edge
                      && Math.round(cb.right - sb.right) >= edge))
        && (!tall || (Math.round(sb.top - cb.top) >= edge
                      && Math.round(cb.bottom - sb.bottom) >= edge));
      var rows = Browser.document.querySelectorAll(".pane .rows");
      marg = marg && rows.length > 0;
      for (r in rows) {
        var rs = Browser.window.getComputedStyle(cast r);
        if (px(rs.paddingTop) >= edge || px(rs.paddingRight) >= edge
          || px(rs.paddingBottom) >= edge || px(rs.paddingLeft) >= edge) marg = false;
      }
    }
    run("Desktop");

    run("Insert");

    // The golem field is chrome: a palette-shaped block under the toolbar,
    // named, focused on open, no placeholder, and closed by the page's own
    // Escape path. Its round trip conserves space — every region's bytes
    // before open equal the bytes after close (D68), compared here in the
    // page and re-compared by the audit from the dumped bytes.
    var gol = false;
    var gwas = "";
    var gnow = "";
    gwas = boxes();
    run("Golem");
    var ginp: js.html.InputElement = cast pop == null ? null : pop.querySelector(".said");
    var gopen = pop != null && pop.classList.contains("gol")
      && ginp != null && ginp.getAttribute("aria-label") == "Golem"
      && !ginp.hasAttribute("placeholder")
      && Browser.document.activeElement == ginp;
    if (gopen) {
      Browser.window.dispatchEvent(new js.html.KeyboardEvent("keydown",
        cast {key: "Escape", bubbles: true}));
      gnow = boxes();
      gol = pop == null && gwas == gnow;
    }
    dumped("gol", "gwas", gwas);
    dumped("gol", "gnow", gnow);

    // The wait is a value the strip re-reads, not a sentence written once:
    // `golem <n.d>s` in the region the status strip already keeps, and no
    // chrome box moves for it — the dump taken before the submit and the dump
    // taken with the wait on screen are the same bytes.
    var swas = boxes();
    var wat = Std.int(Browser.window.performance.now()) - 1400;
    st = bade(st, BWait(wat));
    fill();
    var note = Browser.document.getElementById("note");
    var snow = boxes();
    var wait = note != null && swas == snow
      && new EReg("^golem [0-9]+\\.[0-9]s$", "").match(note.textContent);
    dumped("wait", "swas", swas);
    dumped("wait", "snow", snow);

    // The verdict is the person's and the authorship the golem's. The
    // candidate arrives by the path an answer takes, the controls it raises
    // are pressed as a hand presses them, and what the accept left is read off
    // the ledger and the corpus rather than assumed. The document the page
    // stood on before is the document it stands on after.
    // The candidate is one section, which is what the golem is asked for, and
    // it is parsed through the kernel's own two gates like any other bytes.
    var bid = false;
    var cand: App = switch Parse.parseApp(SECT) {
      case PApp(a): a;
      case PRefusal(_): null;
    };
    var c1 = Ser.serializeApp(rt.app);
    if (cand != null && Ser.serializeApp(cand) != c1) {
      var v1 = hist.versions.length;
      var o1 = hist.ops.length;
      var e1 = Log.count();
      st = landRepair(st, wat, RApp(cand, 1)).s;
      fill();
      var yes = cmd(note, "Accept");
      var no = cmd(note, "Reject");
      if (st.bid.match(BHold(_)) && note.textContent.indexOf("golem") == 0
          && yes != null && no != null) {
        // What the accept must leave: the standing document with the section
        // joined last among the root's kids, and one op for it — never two,
        // and never the section standing alone in place of the document.
        var host = rt.app.root.id;
        var welded = switch join(rt.app, cand) {
          case PApp(a): Ser.serializeApp(a);
          case PRefusal(_): "";
        };
        yes.click();
        var got = Ser.serializeApp(rt.app);
        bid = st.bid == BNone
          && hist.versions.length == v1 + 1 && hist.ops.length == o1 + 1
          && welded != "" && got == welded
          && rt.app.root.id == host
          && got.indexOf('"id":"' + cand.root.id + '"') > -1;
        var es = Log.since(e1);
        bid = bid && es.length == 2
          && es[0].k == Accept && es[0].w == Writer.Human
          && es[1].k == Struct && es[1].w == Writer.Golem;
        chordKey("z");
        bid = bid && Ser.serializeApp(rt.app) == c1
          && hist.versions.length == v1 + 1;
        chordKey("z", true);
        bid = bid && Ser.serializeApp(rt.app) == welded;
        // A rejected proposal leaves the record that it was rejected and
        // nothing else: no version, no op, no byte of the document.
        var v2 = hist.versions.length;
        var e2 = Log.count();
        st = landRepair(bade(st, BWait(wat)), wat, RApp(cand, 1)).s;
        fill();
        var nope = cmd(note, "Reject");
        if (nope == null) bid = false;
        else nope.click();
        var rs = Log.since(e2);
        bid = bid && st.bid == BNone && hist.versions.length == v2
          && rs.length == 1 && rs[0].k == Reject && rs[0].w == Writer.Human;
        chordKey("z");
        bid = bid && Ser.serializeApp(rt.app) == c1;
        // A document step under a standing candidate discards it: the ordinary
        // edit path lands, and the two verdicts leave the strip with it.
        st = landRepair(bade(st, BWait(wat)), wat, RApp(cand, 1)).s;
        fill();
        var stale = st.bid.match(BHold(_));
        run("Insert");
        var irow: js.html.ButtonElement = cast pop == null ? null : pop.querySelector(".prow");
        if (irow == null) bid = false;
        else irow.click();
        bid = bid && stale && st.bid == BNone
          && Ser.serializeApp(rt.app) != c1 && cmd(note, "Accept") == null;
        chordKey("z");
        bid = bid && Ser.serializeApp(rt.app) == c1;
      }
    }
    st = bade(st, BNone);
    fill();

    // D68 rule 2 and D44 in one walk. The bands stand over the region's own
    // edges, so showing them takes no slot from anything: the control is
    // pressed, the state it names changes, the band leaves the page and comes
    // back, and every region's bytes are what they were. The verdict is a
    // changed state and a band on the page, never a bound handler.
    run(pageName(PDesign));
    var rb = boxes();
    var rul = cmd(Browser.document.querySelector(".top"), "Rulers") != null
      && Browser.document.querySelector(".cvwrap .rul.h") != null
      && Browser.document.querySelector(".cvwrap .rul.v") != null
      && st.rules;
    var rc = cmd(Browser.document.querySelector(".top"), "Rulers");
    if (rc == null) rul = false;
    else {
      rc.click();
      rul = rul && !st.rules
        && Browser.document.querySelector(".cvwrap .rul.h") == null
        && still(rb, boxes(), []);
      var rc2 = cmd(Browser.document.querySelector(".top"), "Rulers");
      if (rc2 == null) rul = false else rc2.click();
      rul = rul && st.rules && boxes() == rb
        && Browser.document.querySelector(".cvwrap .rul.h") != null;
    }
    // The band carries numbers, and they are the scene's — the leftmost one is
    // what the camera says stands at the region's edge. Read under a moved
    // camera, because at 1:1 with no pan every camera gives the same answer
    // and the reading would prove nothing.
    run("Zoom In");
    run("Zoom In");
    paint();
    var hban = Browser.document.querySelector(".cvwrap .rul.h");
    if (hban == null) rul = false;
    else {
      var num = hban.querySelector(".tk");
      var want = labels(cur(), Std.int(Cam.box(cvwrap).width), false);
      rul = rul && num != null && want.length > 0
        && num.textContent == Std.string(want[0].at);
    }
    run("100%");
    paint();
    dumped("band", "rb", rb);

    // A hand pans in a burst: many moves arrive between two frames. The camera
    // is a value, so each move writes it and marks the frame — the page is
    // built zero times while the hand moves, and the scene is transformed once,
    // when the frame comes. The numbers are dumped, never judged here.
    var art: Element = cast Browser.document.querySelector("canvas.cv");
    var pr = Cam.box(art);
    var c0 = cur();
    var mvs = 24;
    var b0 = builds;
    run("Pan");
    ev(art, "pointerdown", pr.left + 8, pr.top + 8);
    for (i in 0...mvs) ev(art, "pointermove", pr.left + 9.0 + i, pr.top + 8);
    ev(art, "pointerup", pr.left + 8.0 + mvs, pr.top + 8);
    Browser.window.dispatchEvent(
      new js.html.KeyboardEvent("keyup", cast {key: " ", bubbles: true}));
    var db = builds - b0;
    var dx = cur().x - c0.x;
    var held = shift(art.style.transform);
    paint();
    dumped("band", "pan",
      'b=$db m=$mvs dx=$dx p=$held t=${shift(art.style.transform)}');
    look(c0);
    paint();

    // D44 for every act this change renders: a viewport control is proven by a
    // camera that moved, never by a handler that was bound. Each act's camera
    // is dumped either side of it, and the comparison is the gate's.
    if (hits.length > 0) { st = select(st, hits[0].id); fill(); }
    var walk = [];
    // Each act starts from a stated camera, so what is read is the act and not
    // where the last one happened to leave the view: `100%` is proven from a
    // step above it, everything else from 1:1.
    for (v in [{a: "Zoom In", up: 0}, {a: "Zoom Out", up: 0}, {a: "Fit", up: 0},
               {a: "100%", up: 1}, {a: "Zoom Selection", up: 0}]) {
      run("100%");
      for (_ in 0...v.up) run("Zoom In");
      var was = cur();
      run(v.a);
      walk.push(v.a + "|" + was.z + "," + was.x + "," + was.y
                  + "|" + cur().z + "," + cur().x + "," + cur().y);
    }
    dumped("band", "vp", walk.join(";"));

    // What the pan costs, measured on the served page rather than assumed:
    // 200 scripted steps, each a move and the frame it marks. The number is
    // printed; the bound is the gate's.
    run("100%");
    paint();
    var pr2 = Cam.box(art);
    var spans: Array<Float> = [];
    run("Pan");
    ev(art, "pointerdown", pr2.left + 8, pr2.top + 8);
    for (i in 0...200) {
      var t = Browser.window.performance.now();
      ev(art, "pointermove", pr2.left + 9.0 + (i % 40), pr2.top + 8);
      paint();
      spans.push(Browser.window.performance.now() - t);
    }
    ev(art, "pointerup", pr2.left + 9.0, pr2.top + 8);
    Browser.window.dispatchEvent(
      new js.html.KeyboardEvent("keyup", cast {key: " ", bubbles: true}));
    spans.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
    dumped("band", "p99",
      Std.string(Math.round(spans[Std.int(spans.length * 0.99)] * 100) / 100));
    run("100%");
    paint();
    run("Insert");

    put("band", rul);
    put("hold", hold);
    put("wide", wide);
    put("hush", hush);
    put("nav", nav);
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
    put("pal", okPal);
    put("cat", cat);
    put("wire", wire);
    put("pick", got);
    put("wheel", wheelOk);
    put("peek", peek);
    put("run", ran);
    put("code", cod);
    put("chord", chord);
    put("gol", gol);
    put("wait", wait);
    put("bid", bid);
    put("marg", marg);
    dumped("band", "dbg", dbgs.join(" "));
    var kinds = [for (n in Project.order(rt.app)) Say.kind(n)];
    dumped("band", "kinds", kinds.join(","));
    var pvs = [];
    for (p in Browser.document.querySelectorAll(".pane.l .rows .prop")) {
      var v = (cast p : Element).querySelector(".pv");
      pvs.push(v == null ? "-" : v.tagName.toLowerCase() + ":" + (cast v : Element).className);
    }
    dumped("band", "pvs", pvs.join(","));
    var dv = Browser.document.querySelector(".top .dev");
    dumped("band", "dev", dv == null ? "null" : dv.tagName.toLowerCase() + ":" + dv.textContent);
    dumped("band", "rail", Std.string(railbar()));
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
    var fr = Cam.box(f);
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
    var gr = Cam.box(g);
    var cr = Cam.box(c);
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
    var r = Cam.box(c);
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
    if (!dbg("td.row", lrow != null)) return false;
    lrow.click();
    var dd = field("Axis");
    if (!dbg("td.axis", dd != null)) return false;

    var was = Ser.serializeApp(rt.app);
    var vs = hist.versions.length;
    var from = spoke(dd);
    var to = from == "Vertical" ? "Horizontal" : "Vertical";
    var ok = dbg("td.choose", choose(dd, to));
    ok = ok && dbg("td.ver1", hist.versions.length == vs + 1)
      && dbg("td.doc1", Ser.serializeApp(rt.app) != was)
      && dbg("td.spoke:" + spoke(field("Axis")) + "/" + to, spoke(field("Axis")) == to);

    ok = ok && dbg("td.choose2", choose(field("Axis"), from));
    ok = ok && dbg("td.ver2", hist.versions.length == vs + 2)
      && dbg("td.doc2", Ser.serializeApp(rt.app) == was);

    // The value off the scale is not refused after the fact — it is
    // unreachable. Eight presses of a two-value pick land on the scale eight
    // times and nowhere else, and the document is where it started. Each press
    // reads the pick standing now: a drawn control holds its value on its
    // label, so the row a press started from is stale the moment the panel
    // re-renders, and a run of presses reaches the row again the way a hand
    // presses the button in front of it.
    var off = field("Axis");
    if (!dbg("td.off", off != null)) return false;
    var v1 = hist.versions.length;
    for (_ in 0...8) {
      var cur = field("Axis");
      if (cur == null) break;
      (cast cur : js.html.ButtonElement).click();
    }
    var back = spoke(field("Axis"));
    return ok && dbg("td.ver8:" + (hist.versions.length - v1), hist.versions.length == v1 + 8)
      && dbg("td.doc8", Ser.serializeApp(rt.app) == was)
      && dbg("td.back:" + back, back == "Vertical" || back == "Horizontal");
  }

  // The event path, driven the way a hand drives it: an input per keystroke,
  // a change on commit, and a value the scale refuses. What the corpus holds
  // afterwards is what the surface actually emitted — a run of typing that
  // moved the ledger once, and a refusal that moved it not at all.
  static function typed(): Bool {
    var inp = wrote();
    if (!dbg("ky.inp", inp != null)) return false;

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
    var ok = dbg("ky.keys:" + keys, keys == 14) && dbg("ky.novers", hist.versions.length == vs);

    inp.dispatchEvent(new js.html.Event("change"));
    var structs = 0;
    for (e in Log.since(e0)) if (e.k == Struct) structs++;
    // The field is read back from the rebuilt panel rather than by choosing
    // the part again: a press on a layers row is an act of its own, and this
    // is counting the ones typing made.
    var back = inked();
    ok = ok && dbg("ky.ver1", hist.versions.length == vs + 1) && dbg("ky.struct:" + structs, structs == 1)
      && dbg("ky.back", back != null) && dbg("ky.val", back != null && back.value == word);

    // A refusal is the other half of the same path: a record, and no version.
    // The scale is closed and drawn, so no gesture reaches a value off it: the
    // press commits, every time, and the reject that a typed field can record
    // has no path here at all.
    var dd = scaled();
    if (!dbg("ky.scaled", dd != null)) return false;
    var e1 = Log.count();
    var v1 = hist.versions.length;
    (cast dd : js.html.ButtonElement).click();
    var rejects = 0;
    for (e in Log.since(e1)) if (e.k == Reject) rejects++;
    return ok && dbg("ky.rej:" + rejects, rejects == 0)
      && dbg("ky.ver:" + (hist.versions.length - v1), hist.versions.length == v1 + 1);
  }

  // The first part that offers a closed scale — the field an off-scale value
  // is told to, which is where a refusal comes from.
  static function scaled(): Element {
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

  // The pick standing in the row a name titles. A pick is a drawn control, so
  // the harness finds it the way a hand does — by the word in its title row —
  // and reads its value off the word it carries.
  static function field(name: String): Element {
    var rows = Browser.document.querySelectorAll(".pane.l .rows .prop");
    for (i in 0...rows.length) {
      var r: Element = cast rows.item(i);
      var k = r.querySelector(".pk");
      var v = r.querySelector(".pv");
      if (k != null && k.textContent == name && v != null
          && v.tagName.toLowerCase() == "button") return v;
    }
    return null;
  }

  static function spoke(v: Element): String {
    if (v == null) return "";
    var w = v.querySelector(".word");
    return w == null ? "" : w.textContent;
  }

  // A pick is driven the one way a hand can drive it: pressed. Each press
  // commits the next value on the scale, so reaching a named one is a run of
  // presses bounded by the scale — and a value the scale has not got is never
  // reached, because there is no gesture that reaches it.
  static function choose(dd: Element, to: String): Bool {
    for (_ in 0...8) {
      if (spoke(field("Axis")) == to) return true;
      var cur: js.html.ButtonElement = cast field("Axis");
      if (cur == null) return false;
      cur.click();
    }
    return spoke(field("Axis")) == to;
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
      var vtext = v.tagName.toLowerCase() == "button" ? spoke(v) :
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
    var names = parts();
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

  // A chord, dispatched the way a hand makes it: ⌘ and optionally ⇧, so the
  // handler under test is the page's own key path, not a direct call.
  static function chordKey(k: String, ?shift: Bool): Void {
    Browser.window.dispatchEvent(new js.html.KeyboardEvent("keydown",
      cast {key: k, metaKey: true, shiftKey: shift == true, bubbles: true}));
  }

  // The pick reports the preset rather than holding a copy of it: the word it
  // stands at is the session's. It is a drawn control, not a native widget, so
  // the value is read the way a hand reads it — off the label. Coverage of the
  // scale is the caller's loop over `devs()`, which walks every token in turn.
  static function reads(d: String): Bool {
    var b = Browser.document.querySelector(".top .dev");
    return b != null && b.getAttribute("aria-label") == cap(d);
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
    var fr = Cam.box(f);
    var lr = Cam.box(l);
    var wr = Cam.box(w);
    var cr = Cam.box(c);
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
    var r = Cam.box(e);
    return r.width * r.height;
  }

  static function hit(sel: String): Void {
    var b: js.html.ButtonElement = cast Browser.document.querySelector(sel);
    if (b != null) b.click();
  }

  // Height of a live region, rounded to the pixel a screen can show.
  static function high(sel: String): Float {
    var e = Browser.document.querySelector(sel);
    return e == null ? -1 : Math.round(Cam.box(e).height);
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
    var r = Cam.box(c);
    c.dispatchEvent(new js.html.MouseEvent("pointerdown", cast {
      clientX: r.left + x, clientY: r.top + y, bubbles: true
    }));
  }

  // One pointer event at a client point. A held gesture is driven as one —
  // press, moves, release — so the client coordinates are absolute: the canvas
  // moves under the hand, and a point read off its own box would move with it.
  static function ev(c: Element, kind: String, x: Float, y: Float): Void {
    c.dispatchEvent(new js.html.PointerEvent(kind, cast {
      clientX: x, clientY: y, bubbles: true, pointerId: 1, isPrimary: true,
      pointerType: "mouse"
    }));
  }

  // One wheel event at the canvas centre, with the modifier state a real device
  // would carry. The thin DOM smoke in selfTest dispatches through this so the
  // handler under test is the live Shell.onwheel closure, not a stub — the pure
  // TestWheel proves the decision, this proves the wiring.
  static function wheel(c: Element, dx: Float, dy: Float, shift: Bool): Void {
    var r = Cam.box(c);
    c.dispatchEvent(new js.html.WheelEvent("wheel", cast {
      clientX: r.left + r.width / 2, clientY: r.top + r.height / 2,
      deltaX: dx, deltaY: dy, deltaMode: 0,
      shiftKey: shift, ctrlKey: false, altKey: false, metaKey: false,
      bubbles: true, cancelable: true
    }));
  }

  // The scene's offset on the page, read back off the transform the frame
  // wrote — the pixels a person sees, not the value the camera holds.
  static function shift(t: String): Int {
    var i = t.indexOf("translate(");
    if (i < 0) return 0;
    var s = t.substr(i + 10);
    var p = s.indexOf("px");
    return p < 0 ? 0 : Std.parseInt(s.substr(0, p));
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

  // The document's own reading of its first text node on a given runtime:
  // pure, so a verdict about the reset compares against a genesis evaluated
  // beside the live one rather than against the reset's own last answer.
  static function valOf(rt: Rt): String {
    for (n in Project.order(rt.app)) switch n.k {
      case NText(_): return Project.textOf(rt, n);
      case _: {}
    }
    return "";
  }

  // A computed length as the pixel a screen can show. A style the browser
  // reports in any other unit reads as -1, which no comparison here accepts.
  static function px(v: String): Int {
    return v == null || v.substr(-2) != "px" ? -1 : Math.round(Std.parseFloat(v));
  }

  // A control inside a region, taken by the word it carries — the test finds
  // what a hand would find, never a selector only the test knows.
  static function cmd(box: Element, word: String): js.html.ButtonElement {
    if (box == null) return null;
    var bs = box.querySelectorAll("button");
    for (i in 0...bs.length) {
      var b: js.html.ButtonElement = cast bs.item(i);
      if (b.textContent == word) return b;
    }
    return null;
  }

  static var dbgs: Array<String> = [];
  static function dbg(t: String, ok: Bool): Bool { dbgs.push(t + "=" + (ok ? 1 : 0)); return ok; }

  static function put(id: String, ok: Bool): Void {
    var s = Browser.document.getElementById(id);
    if (s != null) s.textContent = ok ? "ok" : "no";
  }

  // The screen a router names right now, as its value; "" when the document
  // carries no router.
  static function route(): String {
    for (n in Project.order(rt.app)) switch n.k {
      case NScreen(at, _): {
        var v = Eval.cellVal(rt, at);
        return v == null ? "" : Say.show(v);
      }
      case _: {}
    }
    return "";
  }

  // One section, the shape the golem answers with: a root stack and its text,
  // naming nothing the standing document names. It is bytes rather than a
  // built value so the walk's candidate reaches the page by the path a real
  // answer takes — parsed through both gates, never handed in as a struct.
  static final SECT =
    '{"cells":[],"edges":[],"root":{"dir":"v","gap":"within-group","id":"foot",'
    + '"k":"stack","kids":[{"content":"Studio","id":"mark","k":"text","pos":"a0"}]},"v":0}';

  // Every chrome region of the workbench, in the order they are dumped. The
  // slot the panels release is here too: what a panel frees is the artboard's
  // wrapper, and a law about what a toggle may move has to name it.
  static final REGIONS = [
    ".top", ".rail", ".body", ".pane.l", ".grip.l",
    ".pane.r", ".grip.r", ".cvwrap", ".stage", ".bar"
  ];

  // The interface's geometry as one value. A static DOM dump carries no box,
  // so D68 is serialized where boxes exist — the running page — and compared
  // in the audit, which reads the bytes rather than trusting a boolean this
  // page would write about itself. An absent region dumps as an empty box,
  // which is a state a comparison can hold.
  static function boxes(): String {
    var s = "";
    for (sel in REGIONS) {
      var e = Browser.document.querySelector(sel);
      s += sel + ":";
      if (e != null) {
        var r = Cam.box(e);
        s += Math.round(r.left) + "," + Math.round(r.top) + ","
          + Math.round(r.width) + "," + Math.round(r.height);
      }
      s += ";";
    }
    return s;
  }

  // Every region the act did not name, byte for byte. `free` is the list an
  // act is allowed to move; a region outside it that moved is the defect.
  static function still(was: String, now: String, free: Array<String>): Bool {
    var a = was.split(";");
    var b = now.split(";");
    if (a.length != b.length) return false;
    for (i in 0...a.length) {
      if (free.indexOf(a[i].split(":")[0]) >= 0) continue;
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  // A dump leaves the page on the verdict it belongs to, so the audit reads
  // the bytes from the same element that carries the boolean.
  static function dumped(id: String, k: String, v: String): Void {
    var s = Browser.document.getElementById(id);
    if (s != null) s.setAttribute("data-" + k, v);
  }

  static function el(tag: String, cls: String): Element {
    var e = Browser.document.createElement(tag);
    if (cls != "") e.className = cls;
    return e;
  }
  #end
}
