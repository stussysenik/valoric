package kernel.emit.targets;

import kernel.emit.Target.Built;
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

  public function new(runtime: Bool = false, ?vals: Map<String, String>) {
    this.runtime = runtime;
    this.vals = vals == null ? new Map() : vals;
  }

  public function name(): String return "html";
  public function ext(): String return ".html";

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

  public function text(id: NodeId, content: String, bound: Null<String>, st: Style): String {
    return '<p id="${eid(id)}"${sty(st)}>${Site.esc(content)}</p>\n';
  }

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<String>,
                        st: Style): String {
    return box('<div id="${eid(id)}"${sty(st, flex(dir, gap))}>\n', kids);
  }

  // The column count rides on the class, not on the declaration: an inline
  // grid-template-columns outranks every rule, so a page carrying one could not
  // narrow. Gap stays inline — it is spacing, and spacing does not collapse.
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<String>,
                       st: Style): String {
    var lead = 'gap:var(--space-${Ir.rankName(gap)})';
    return box('<div id="${eid(id)}" class="g${Ir.colsName(cols)}"${sty(st, lead)}>\n', kids);
  }

  // Eval.fold expands a repeater into the rows it holds, so a folded document
  // never reaches here. An unfolded one draws the template in the same box the
  // rows would have stood in.
  public function each(id: NodeId, src: String, kids: Array<String>, st: Style): String {
    return box('<div id="${eid(id)}"${sty(st, flex(DV, Within))}>\n', kids);
  }

  // One screen stands and the rest are absent. Eval.fold already chose it, so
  // the list is at most one long; empty is a router whose cell names no screen,
  // which draws nothing rather than an empty box.
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    if (kids.length == 0) return "";
    return box('<div id="${eid(id)}"${sty(st, flex(DV, Within))}>\n', [kids[0].body]);
  }

  public function img(id: NodeId, src: String, alt: String, st: Style): String {
    return '<img id="${eid(id)}" src="${Site.esc(src)}" alt="${Site.esc(alt)}"${sty(st)}>\n';
  }

  // A static page has no evaluator, so a control that does not act is not drawn
  // (D44) — except a navigation, which is a link between the pages the screens
  // were emitted as and needs no script. A runtime page carries the evaluator,
  // so every control stands and the link becomes the button it was authored as.
  public function button(id: NodeId, label: String, bound: Null<String>, on: String,
                         row: Bool, st: Style): String {
    if (runtime)
      return '<button id="${eid(id)}"${sty(st)}>${Site.esc(label)}</button>\n';
    var to = nav.get(on);
    return to == null
      ? ""
      : '<a id="${eid(id)}" href="${Site.esc(to)}.html"${sty(st)}>${Site.esc(label)}</a>\n';
  }

  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style): String {
    if (!runtime) return "";
    var v = vals.exists(cell) ? Site.esc(vals.get(cell)) : "";
    return '<input id="${eid(id)}" placeholder="${Site.esc(placeholder)}" value="$v"${sty(st)}>\n';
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
  static function box(open: String, kids: Array<String>): String {
    var b = new StringBuf();
    b.add(open);
    for (kid in kids) b.add(Web.pad(kid, 1));
    b.add("</div>\n");
    return b.toString();
  }

  // A row wraps. Side by side is the author's intent while the width holds; past
  // it the alternative is a page that scrolls sideways, which no document
  // intends. A pair that fits never reaches the second line.
  static function flex(dir: Dir, gap: SpaceRank): String {
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    return 'display:flex;flex-direction:$d;gap:var(--space-${Ir.rankName(gap)})';
  }

  static function sty(st: Style, ?lead: String): String {
    var all = Web.css(st, lead);
    return all == "" ? "" : ' style="${Site.esc(all)}"';
  }
}
