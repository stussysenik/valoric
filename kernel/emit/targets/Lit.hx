package kernel.emit.targets;

import kernel.emit.El;
import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Screen;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The IR rendered as one Lit web component. A cell is a reactive property, a
// derived cell a getter, an action a method, and the document is a TypeScript
// class that extends LitElement. The template is a `html` literal, so bindings
// are `${expr}` for text, `@event=${handler}` for events, and `.prop=${value}`
// for properties — the three seats a Lit template owns, and everything else
// composes from them.
//
// The class is a registry entry the way React and Svelte are: a component file
// the host mounts. What it adds over the JSX targets is the DOM seam — a Lit
// component is a custom element, so the same emitted file runs inside React,
// Vue, or a plain HTML page with no framework at all. That is why it is a
// separate target rather than a skin: the element boundary is a runtime fact,
// not a style decision.
class Lit implements Target {
  public function new() {}

  public function name(): String return "lit";
  public function ext(): String return ".ts";

  var sk: kernel.emit.Skin = new kernel.emit.skins.Inline();

  public function skin(k: kernel.emit.Skin): Void {
    this.sk = k;
  }

  // --- names ------------------------------------------------------------

  static function ident(id: CellId): String {
    return Web.ident(id);
  }

  static function up(s: String): String {
    return s.charAt(0).toUpperCase() + s.substr(1);
  }

  // --- template expression builder -------------------------------------
  // Lit template expressions use `${expr}` syntax. Haxe strings cannot produce
  // a literal `${` (no `\$` escape), so we build them from a constant and
  // concatenation. `$` is the dollar sign, `{` and `}` are the braces.

  static final DOLLAR = "$";
  static final LBRACE = "{";
  static final RBRACE = "}";

  // One template expression: `${expr}`.
  static function expr(e: String): String {
    return DOLLAR + LBRACE + e + RBRACE;
  }

  // --- expressions ------------------------------------------------------

  public function lit(v: Val): String return Web.lit(v);
  public function read(c: CellId): String return 'this.${ident(c)}';
  public function field(name: String): String return 'item${Web.member(name)}';

  // --- unit assembly ----------------------------------------------------

  public function state(id: CellId, ty: Ty, init: Val): String {
    return '@property() ${ident(id)} = ${lit(init)};';
  }

  public function derive(id: CellId, ty: Ty, from: String): String {
    return 'get ${ident(id)}() {\n  return $from;\n}';
  }

  public function handler(name: String, body: String, row: Bool): String {
    return '${name}(${row ? Web.ROW : ""}) {\n${Web.pad(body, 1)}\n}';
  }

  public function tree(unit: String): Array<Unit> {
    return [{path: "App" + ext(), body: unit}];
  }

  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String {
    var b = new StringBuf();
    b.add('import { LitElement, html, css } from \'lit\';\n');
    b.add('import { customElement } from \'lit/decorators.js\';\n\n');
    b.add('@customElement(\'app-root\')\n');
    b.add('export class AppRoot extends LitElement {\n');
    b.add('  static styles = css`${stylesheet()}`;\n');
    for (s in states) b.add('\n  ' + s);
    for (d in derives) {
      b.add('\n\n');
      for (line in d.split("\n")) b.add('  $line');
    }
    b.add('\n\n  render() {\n');
    b.add('    return html`\n');
    b.add(Web.pad(body, 2));
    b.add('\n    `;\n');
    b.add('  }');
    for (h in handlers) {
      b.add('\n');
      for (line in h.split("\n")) b.add('\n  $line');
    }
    b.add('\n}\n');
    return b.toString();
  }

  static function stylesheet(): String {
    return '';
  }

  // --- paint ------------------------------------------------------------

  function sty(id: NodeId, role: Role, st: Style, ?lead: String): String {
    var p = sk.paint(id, role, st, lead == null ? "" : lead);
    var out = "";
    if (p.cls != "") out += ' class="${Web.attr(p.cls)}"';
    if (p.css != "") out += ' style="${Web.attr(p.css)}"';
    return out;
  }

  // --- nodes ------------------------------------------------------------

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<Kid>,
                        st: Style, role: Role): String {
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    var lead = 'display:flex;flex-direction:$d;gap:var(--space-${Ir.rankName(gap)})';
    var e = El.box(kids, role, "div");
    return box('<$e${sty(id, role, st, lead)}>', kids, e);
  }

  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>,
                       st: Style, role: Role): String {
    var t = 'repeat(${Ir.colsCount(cols)},minmax(0,1fr))';
    var lead = 'display:grid;grid-template-columns:$t;gap:var(--space-${Ir.rankName(gap)})';
    var e = El.box(kids, role, "div");
    return box('<$e${sty(id, role, st, lead)}>', kids, e);
  }

  function box(open: String, kids: Array<Kid>, e: String): String {
    if (kids.length == 0) return '$open</$e>';
    return '$open\n' + [for (k in kids) Web.pad(k.body, 1)].join("\n") + '\n</$e>';
  }

  public function text(id: NodeId, content: String, bound: Null<String>, st: Style,
                       role: Role): String {
    var e = El.tag(role, "span");
    return '<$e${sty(id, role, st)}>${slot(content, bound)}</$e>';
  }

  public function button(id: NodeId, label: String, bound: Null<String>, on: String,
                         row: Bool, st: Style, role: Role): String {
    var handler = row ? '() => this.${on}(${Web.ROW})' : 'this.${on}';
    return wrap('<button type="button" @click=' + expr(handler) + sty(id, role, st) + '>'
      + slot(label, bound) + '</button>', role);
  }

  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>,
                           st: Style, role: Role): String {
    return wrap('<button type="button" @click=' + expr("() => checkout('" + id + "')")
      + sty(id, role, st) + '>' + slot(label, bound) + '</button>', role);
  }

  static function wrap(inner: String, role: Role): String {
    var e = El.tag(role, "");
    return e == "" ? inner : '<$e>\n' + Web.pad(inner, 1) + '\n</$e>';
  }

  // A slot is a Lit template expression when bound, plain text otherwise.
  static function slot(content: String, bound: Null<String>): String {
    return bound != null ? expr(bound) : content;
  }

  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style,
                        role: Role): String {
    return wrap('<input .value=' + expr(read(cell)) + ' placeholder="' + Web.attr(placeholder)
      + '" @input=' + expr('(e) => this.' + ident(cell) + ' = e.target.value')
      + sty(id, role, st) + ' />', role);
  }

  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style,
                       role: Role): String {
    var rows = [for (k in kids) Web.pad(k.body, 3)].join("\n");
    return '<div' + sty(id, role, st) + '>\n'
      + '  ' + expr(src + '.map((' + Web.ROW + ') => html`') + '\n'
      + '    <div>\n'
      + rows + '\n'
      + '    </div>\n'
      + '  `)}\n'
      + '</div>';
  }

  // Nested ternaries: each screen is a test on the router cell, and the
  // default is an empty template. Built inside-out so the first screen in the
  // list is the outermost test.
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    if (kids.length == 0) return "";
    var body = foldScreens(kids, at);
    return '<div' + sty(id, RNone, st) + '>\n  ' + body + '\n</div>\n';
  }

  static function foldScreens(kids: Array<Screen>, at: CellId): String {
    var out = "html``";
    for (k in kids) {
      var cond = read(at) + ' === ' + lit(k.name);
      var padded = Web.pad(k.body, 2);
      out = expr(cond + ' ? html`\n' + padded + '\n` : ' + out);
    }
    return out;
  }

  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String {
    return wrap('<img src="' + Web.attr(src) + '" alt="' + Web.attr(alt) + '"'
      + sty(id, role, st) + ' />', role);
  }

  // --- actions ----------------------------------------------------------

  public function set(cell: CellId, to: Val): String {
    return 'this.${ident(cell)} = ${lit(to)};';
  }

  public function incr(cell: CellId): String {
    return 'this.${ident(cell)} = this.${ident(cell)} + 1;';
  }

  public function toggle(p: Path): String {
    return put(p, function(cur) return '!$cur');
  }

  public function patch(p: Path, to: Val): String {
    return put(p, function(_) return lit(to));
  }

  static function put(p: Path, next: String -> String): String {
    var root = ident(p.root);
    var rebuilt = nextExpr('this.$root', p.steps, 0, next);
    return 'this.$root = $rebuilt;';
  }

  static function nextExpr(cur: String, steps: Array<Step>, i: Int,
                           next: String -> String): String {
    if (i >= steps.length) return next(cur);
    return switch steps[i] {
      case PField(n):
        '{...$cur, ${Web.key(n)}: ${nextExpr(cur + Web.member(n), steps, i + 1, next)}}';
      case PKey(k):
        at(cur, lit(k), steps, i, next);
      case PRow:
        at(cur, Web.ROW + '.key', steps, i, next);
    }
  }

  static function at(cur: String, k: String, steps: Array<Step>, i: Int,
                     next: String -> String): String {
    return '$cur.map((r) => (r.key === $k ? ${nextExpr('r', steps, i + 1, next)} : r))';
  }

  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String {
    var fields = [for (f in row) '${Web.key(f.name)}: ${f.from}'].join(", ");
    var out = [
      'this.${ident(list)} = [...this.${ident(list)}, {$fields}];',
      'this.${ident(seq)} = this.${ident(seq)} + 1;'
    ];
    for (r in resets) out.push('this.${ident(r.name)} = ${r.from};');
    return out.join("\n");
  }

  public function drop(list: CellId, key: String): String {
    return 'this.${ident(list)} = this.${ident(list)}.filter((r) => r.key !== ${lit(key)});';
  }

  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String {
    var k = lit(key);
    var fromIdent = ident(from);
    var toIdent = ident(to);
    var out = [
      'const moving = this.$fromIdent.find((r) => r.key === $k);',
      'const kept = this.$fromIdent.filter((r) => r.key !== $k);'
    ];
    if (from == to) {
      out.push('this.$toIdent = moving === undefined ? kept : ${insert("kept", before)};');
    } else {
      out.push('this.$fromIdent = kept;');
      out.push('this.$toIdent = moving === undefined ? this.$toIdent'
        + ' : ${insert("this." + toIdent, before)}');
    }
    return out.join("\n");
  }

  static function insert(into: String, before: Null<String>): String {
    return before == null
      ? '[...$into, moving]'
      : '$into.flatMap((r) => (r.key === ${lit(before)} ? [moving, r] : [r]))';
  }
}
