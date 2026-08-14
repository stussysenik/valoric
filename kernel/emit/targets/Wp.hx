package kernel.emit.targets;

import kernel.emit.El;
import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Screen;
import kernel.emit.Target.Unit;
import kernel.eval.Site;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The WordPress division, as a registry entry. WordPress is the migration
// on-ramp: a creator meets a user where the user already is — inside WP — and
// the IR holds the canonical structure the theme was generated from, so the same
// document reaches the web target and the WordPress target without a second
// authoring.
//
// A WordPress theme is a directory of PHP template files plus a `style.css`
// carrying the theme header, so `tree()` answers several units — the one seat a
// project target overrides. Like the served page it is a static emitter: WP
// runs no Valoric evaluator, so a control that does not navigate is not drawn
// (D44) and a navigation is a link to the page the screen was emitted as.
class Wp implements kernel.emit.Target {
  // A navigation is a link between the pages the screens were emitted as. The
  // walk calls `handler` for a button immediately before `button`, so the
  // screen the press sets is written here and read one call later; a name with
  // no entry is a control the static theme has no rules for and draws nothing.
  final nav = new Map<String, String>();

  // The skin this emit writes through, handed over by the walk before the first
  // node. Held rather than passed because the seats below compute the container
  // declarations a skin has to see.
  var sk: kernel.emit.Skin = new kernel.emit.skins.Inline();

  public function new() {}

  public function name(): String return "wordpress";
  public function ext(): String return ".php";

  public function skin(k: kernel.emit.Skin): Void {
    this.sk = k;
  }

  // --- expressions ------------------------------------------------------
  // A WordPress theme shows a value, never an expression: these answer the
  // literal so a document emitted without a fold still renders text rather
  // than syntax.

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
  // A cell is the evaluator's state, which a WP theme has none of. What
  // assembles here is the body; the theme's files are answered by `tree`.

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

  // The theme: the stylesheet (header + tokens + skin rules), the PHP
  // envelope, and the index that mounts the IR's body. The token pack is read
  // from the repo's token store — the same source the web build embeds — so a
  // token added once reaches the served page and the WordPress theme together.
  public function tree(unit: String): Array<Unit> {
    return [
      {path: "style.css", body: style()},
      {path: "functions.php", body: functions()},
      {path: "header.php", body: header()},
      {path: "footer.php", body: footer()},
      {path: "index.php", body: index(unit)}
    ];
  }

  // --- nodes ------------------------------------------------------------
  // The HTML-family element table is `El`; these seats mirror the served page
  // exactly, so a document renders the same markup in both targets.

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

  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>,
                       st: Style, role: Role): String {
    var lead = 'gap:var(--space-${Ir.rankName(gap)})';
    var e = El.box(kids, role, "div");
    return box('<$e id="${eid(id)}"${sty(id, role, st, lead, "g" + Ir.colsName(cols))}>\n',
               kids, e);
  }

  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style,
                       role: Role): String {
    var e = El.box(kids, role, "div");
    return box('<$e id="${eid(id)}"${sty(id, role, st, flex(DV, Within))}>\n', kids, e);
  }

  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    if (kids.length == 0) return "";
    return box('<div id="${eid(id)}"${sty(id, RNone, st, flex(DV, Within))}>\n',
               [{role: RNone, body: kids[0].body}], "div");
  }

  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String {
    return wrap('<img id="${eid(id)}" src="${Site.esc(src)}" alt="${Site.esc(alt)}"${sty(id, role, st)}>\n',
                role);
  }

  // A static theme has no evaluator, so a control that does not navigate is not
  // drawn (D44) — except a navigation, which is a link between the pages the
  // screens were emitted as and needs no script. A control keeps the element
  // that makes it a control: it wraps rather than replaces.
  public function button(id: NodeId, label: String, bound: Null<String>, on: String,
                         row: Bool, st: Style, role: Role): String {
    var to = nav.get(on);
    return to == null
      ? ""
      : wrap('<a id="${eid(id)}" href="${Site.esc(to)}.html"${sty(id, role, st)}>'
             + '${Site.esc(label)}</a>\n',
             role);
  }

  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>,
                           st: Style, role: Role): String {
    return wrap('<button id="${eid(id)}"${sty(id, role, st)}>${Site.esc(label)}</button>\n', role);
  }

  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style,
                        role: Role): String {
    return "";
  }

  static function wrap(inner: String, role: Role): String {
    var e = El.tag(role, "");
    return e == "" ? inner : '<$e>\n' + Web.pad(inner, 1) + '</$e>\n';
  }

  // --- actions ----------------------------------------------------------
  // A press has nothing to run on a theme with no evaluator, so the only thing
  // an action answers is where it goes: a set of a string is the screen a link
  // points at.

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

  // --- theme files ------------------------------------------------------

  // The stylesheet. The comment block is the WordPress theme header — the piece
  // WP reads to list the theme — followed by the `:root` token pack that every
  // `var(--...)` reference below resolves against. The pack is generated from
  // the repo's token store, the single source the served page also reads.
  function style(): String {
    var out = new StringBuf();
    out.add("/*\n");
    out.add("Theme Name: Valoric\n");
    out.add("Theme URI: https://valoric.io\n");
    out.add("Author: Valoric\n");
    out.add("Author URI: https://valoric.io\n");
    out.add("Description: Generated by Valoric from a typed IR.\n");
    out.add("Version: 1.0.0\n");
    out.add("License: GNU General Public License v2 or later\n");
    out.add("License URI: https://www.gnu.org/licenses/gpl-2.0.html\n");
    out.add("Text Domain: valoric\n");
    out.add("*/\n\n");
    var tokens = #if js try haxe.Resource.getString("tokens") catch (e: Dynamic) "";
      #else try sys.io.File.getContent("ds/tokens.json") catch (e: Dynamic) ""; #end
    if (StringTools.trim(tokens) != "")
      out.add(Site.css(Site.themed(tokens, null)) + "\n");
    for (u in sk.units()) out.add(u.body + "\n");
    return out.toString();
  }

  // Enqueues the stylesheet and declares the theme features a modern theme is
  // expected to support. The version pins the sheet so a regeneration busts
  // the cache browsers keep.
  static function functions(): String {
    return '<?php\n'
      + 'add_action(\'after_setup_theme\', function () {\n'
      + '    add_theme_support(\'title-tag\');\n'
      + '    add_theme_support(\'post-thumbnails\');\n'
      + '    add_theme_support(\'html5\', [\'search-form\', \'comment-form\', \'comment-list\', \'gallery\', \'caption\', \'style\', \'script\']);\n'
      + '    add_theme_support(\'custom-logo\');\n'
      + '    register_nav_menus([\'primary\' => __(\'Primary Menu\', \'valoric\')]);\n'
      + '});\n'
      + 'add_action(\'wp_enqueue_scripts\', function () {\n'
      + '    wp_enqueue_style(\'valoric\', get_stylesheet_uri(), [], \'1.0.0\');\n'
      + '});\n'
      + '?>';
  }

  // The document head and the opening body. `wp_head()` is the hook plugins and
  // WP itself fill; omitting it breaks feeds, blocks and SEO meta. The body
  // class lets a user's own CSS target the generated page.
  static function header(): String {
    return '<!doctype html>\n'
      + '<html <?php language_attributes(); ?>>\n'
      + '<head>\n'
      + '<meta charset="<?php bloginfo(\'charset\'); ?>">\n'
      + '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
      + '<?php wp_head(); ?>\n'
      + '</head>\n'
      + '<body <?php body_class(); ?>>\n'
      + '<?php wp_body_open(); ?>';
  }

  // The closing body and document. `wp_footer()` is where WP prints its admin bar
  // and where scripts enqueued with the right dependency land.
  static function footer(): String {
    return '<?php wp_footer(); ?>\n'
      + '</body>\n'
      + '</html>';
  }

  // The template. The IR's rendered body is the page's static content, mounted
  // inside the WP envelope a user already knows how to extend.
  static function index(body: String): String {
    return '<?php get_header(); ?>\n'
      + '<main id="primary" class="site-main">\n'
      + body
      + '</main>\n'
      + '<?php get_footer(); ?>';
  }

  // --- shared -----------------------------------------------------------
  // Copied from the served page: the same markup generation, so a document's
  // HTML is byte-identical across the two targets.

  static function eid(id: NodeId): String {
    return Site.esc(id);
  }

  static function box(open: String, kids: Array<Kid>, e: String): String {
    var b = new StringBuf();
    b.add(open);
    for (kid in kids) b.add(Web.pad(kid.body, 1));
    b.add('</$e>\n');
    return b.toString();
  }

  static function flex(dir: Dir, gap: SpaceRank): String {
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    return 'display:flex;flex-direction:$d;gap:var(--space-${Ir.rankName(gap)})';
  }

  function sty(id: NodeId, role: Role, st: Style, ?lead: String, ?own: String): String {
    var p = sk.paint(id, role, st, lead == null ? "" : lead);
    var cls = own == null ? p.cls : (p.cls == "" ? own : '$own ${p.cls}');
    return (cls == "" ? "" : ' class="${Site.esc(cls)}"')
      + (p.css == "" ? "" : ' style="${Site.esc(p.css)}"');
  }
}
