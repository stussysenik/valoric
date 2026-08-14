package kernel.emit.targets;

import kernel.emit.El;
import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Screen;
import kernel.emit.Target.Unit;
import kernel.eval.Site;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The served page, as a registry entry. Every other target emits source someone
// builds; this one emits the page itself, so its expression seats are unused and
// its state seats answer nothing — a static page has no cells, because
// Eval.fold already spent them.
//
// What varies per served page and not per document is held on the instance:
// `runtime` says whether the evaluator rides along, and `vals` the strings the
// inputs it draws start at. The registry's entry takes the defaults, so a
// document emitted through the picker is the static page.
class Html implements kernel.emit.Target {
  final runtime: Bool;
  final vals: Map<String, String>;

  // A navigation is a link between the pages the screens were emitted as, and
  // `button` is handed a handler name, not an action. The walk calls `handler`
  // for a button immediately before `button`, so the screen the press sets is
  // written here and read one call later; a name with no entry is a control the
  // static page has no rules for and draws nothing.
  final nav = new Map<String, String>();

  // The skin this emit writes through, handed over by the walk before the first
  // node. Held rather than passed because the seats below compute the container
  // declarations a skin has to see.
  var sk: kernel.emit.Skin = new kernel.emit.skins.Inline();

  public function new(runtime: Bool = false, ?vals: Map<String, String>) {
    this.runtime = runtime;
    this.vals = vals == null ? new Map() : vals;
  }

  public function name(): String return "html";
  public function ext(): String return ".html";

  public function skin(k: kernel.emit.Skin): Void {
    this.sk = k;
  }

  // --- expressions ------------------------------------------------------
  // A served page shows a value, never an expression: Eval.fold resolved every
  // slot before the walk started. These answer the literal so a document emitted
  // without a fold still renders text rather than syntax.

  public function lit(v: Val): String {
    return switch v {
      case VStr(s): s;
      case VInt(i): Std.string(i);
      case VBool(b): b ? "true" : "false";
      case VList(_, _) | VRec(_): "";
    };
  }

  public function read(c: CellId): String return "";
  public function field(name: String): String return "";

  // --- unit assembly ----------------------------------------------------
  // The page's envelope — doctype, the language attributes, the title and the
  // token sheet — stays with Site: `css` needs the token pack, and handing a
  // target one to serve a single target is the widening this fold removes. What
  // assembles here is the body.

  public function state(id: CellId, ty: Ty, init: Val): String return "";
  public function derive(id: CellId, ty: Ty, from: String): String return "";

  public function handler(name: String, body: String, row: Bool): String {
    if (body != "") nav.set(name, body);
    return "";
  }

  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String {
    return body;
  }

  public function tree(unit: String): Array<Unit> {
    return [{path: "index" + ext(), body: unit}];
  }

  // --- nodes ------------------------------------------------------------

  public function text(id: NodeId, content: String, bound: Null<String>, st: Style,
                       role: Role): String {
    var e = El.tag(role, "p");
    return '<$e id="${eid(id)}"${sty(id, role, st)}>${Site.esc(content)}</$e>\n';
  }

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<Kid>,
                        st: Style, role: Role): String {
    var e = El.box(kids, role, "div");
    return box('<$e id="${eid(id)}"${sty(id, role, st, flex(dir, gap))}>\n', kids, e);
  }

  // The column count rides on the class, not on the declaration: an inline
  // grid-template-columns outranks every rule, so a page carrying one could not
  // narrow. Gap stays inline — it is spacing, and spacing does not collapse.
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>,
                       st: Style, role: Role): String {
    var lead = 'gap:var(--space-${Ir.rankName(gap)})';
    var e = El.box(kids, role, "div");
    // The column class goes *through* the skin's answer, never beside it: two
    // `class` attributes on one element is the first one, and a parser dropping
    // the skin's class silently unstyles the node.
    return box('<$e id="${eid(id)}"${sty(id, role, st, lead, "g" + Ir.colsName(cols))}>\n',
               kids, e);
  }

  // Eval.fold expands a repeater into the rows it holds, so a folded document
  // never reaches here. An unfolded one draws the template in the same box the
  // rows would have stood in.
  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style,
                       role: Role): String {
    var e = El.box(kids, role, "div");
    return box('<$e id="${eid(id)}"${sty(id, role, st, flex(DV, Within))}>\n', kids, e);
  }

  // One screen stands and the rest are absent. Eval.fold already chose it, so
  // the list is at most one long; empty is a router whose cell names no screen,
  // which draws nothing rather than an empty box.
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    if (kids.length == 0) return "";
    return box('<div id="${eid(id)}"${sty(id, RNone, st, flex(DV, Within))}>\n',
               [{role: RNone, body: kids[0].body}], "div");
  }

  // An `img` is void, so a role that names a wrapper wraps it: `media` is a
  // `<figure>` around the image, not an image spelled `<figure>`.
  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String {
    return wrap('<img id="${eid(id)}" src="${Site.esc(src)}" alt="${Site.esc(alt)}"${sty(id, role, st)}>\n',
                role);
  }

  // A static page has no evaluator, so a control that does not act is not drawn
  // (D44) — except a navigation, which is a link between the pages the screens
  // were emitted as and needs no script. A runtime page carries the evaluator,
  // so every control stands and the link becomes the button it was authored as.
  // A control keeps the element that makes it a control: a role names where the
  // control sits, so it wraps rather than replaces. A press on an `<h1>` is not
  // a press.
  public function button(id: NodeId, label: String, bound: Null<String>, on: String,
                         row: Bool, st: Style, role: Role): String {
    if (runtime)
      return wrap('<button id="${eid(id)}"${sty(id, role, st)}>${Site.esc(label)}</button>\n', role);
    var to = nav.get(on);
    return to == null
      ? ""
      : wrap('<a id="${eid(id)}" href="${Site.esc(to)}.html"${sty(id, role, st)}>'
             + '${Site.esc(label)}</a>\n',
             role);
  }

  // Checkout has no nav target and no handler body — it needs a live endpoint,
  // so a static export degrades to a visible, inert button rather than vanishing
  // (vanishing would be the invisible degradation the portability rule refuses).
  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>,
                           st: Style, role: Role): String {
    return wrap('<button id="${eid(id)}"${sty(id, role, st)}>${Site.esc(label)}</button>\n', role);
  }

  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style,
                        role: Role): String {
    if (!runtime) return "";
    var v = vals.exists(cell) ? Site.esc(vals.get(cell)) : "";
    return wrap('<input id="${eid(id)}" placeholder="${Site.esc(placeholder)}" '
      + 'value="$v"${sty(id, role, st)}>\n', role);
  }

  // The wrapper a void or interactive element takes instead of a rename. RNone
  // answers the empty tag, which is no wrapper at all — the bytes of a roleless
  // document, unchanged.
  static function wrap(inner: String, role: Role): String {
    var e = El.tag(role, "");
    return e == "" ? inner : '<$e>\n' + Web.pad(inner, 1) + '</$e>\n';
  }

  // --- actions ----------------------------------------------------------
  // A press has nothing to run on a page with no evaluator, so the only thing an
  // action answers is where it goes: a set of a string is the screen a link
  // points at. Every other action is a control the static page does not draw,
  // and the empty string is what says so.

  public function set(cell: CellId, to: Val): String {
    return switch to { case VStr(s): s; case _: ""; };
  }

  public function toggle(p: Path): String return "";
  public function incr(cell: CellId): String return "";
  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String return "";
  public function drop(list: CellId, key: String): String return "";
  public function patch(p: Path, to: Val): String return "";
  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String
    return "";

  // --- shared -----------------------------------------------------------

  static function eid(id: NodeId): String {
    return Site.esc(id);
  }

  // Children arrive rendered at the root's indent and are pushed down one level
  // here, which composes to the tree's own depth.
  static function box(open: String, kids: Array<Kid>, e: String): String {
    var b = new StringBuf();
    b.add(open);
    for (kid in kids) b.add(Web.pad(kid.body, 1));
    b.add('</$e>\n');
    return b.toString();
  }

  // A row wraps. Side by side is the author's intent while the width holds; past
  // it the alternative is a page that scrolls sideways, which no document
  // intends. A pair that fits never reaches the second line.
  static function flex(dir: Dir, gap: SpaceRank): String {
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    return 'display:flex;flex-direction:$d;gap:var(--space-${Ir.rankName(gap)})';
  }

  // The skin's answer, spelled as this frame's attributes. A class leads a
  // block the way it does in a hand-written page.
  // `own` is the frame's own class — the grid's column count, which rides on a
  // class because an inline grid-template-columns outranks every rule. It joins
  // the skin's names here so the element carries one class attribute.
  function sty(id: NodeId, role: Role, st: Style, ?lead: String, ?own: String): String {
    var p = sk.paint(id, role, st, lead == null ? "" : lead);
    var cls = own == null ? p.cls : (p.cls == "" ? own : '$own ${p.cls}');
    return (cls == "" ? "" : ' class="${Site.esc(cls)}"')
      + (p.css == "" ? "" : ' style="${Site.esc(p.css)}"');
  }
}
