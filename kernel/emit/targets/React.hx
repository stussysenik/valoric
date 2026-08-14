package kernel.emit.targets;

import kernel.emit.Target;
import kernel.emit.Target.Screen;
import kernel.emit.El;
import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The IR rendered as one React component. Every method answers in JSX or in the
// statements a handler runs; nothing here reads the document, because the walk
// has already rendered every child, expression and edge into a string.
//
// The mapping is one line long: a cell is `useState`, a derived cell is a
// `const` that recomputes on render, an action is a function, a node is an
// element. What the evaluator refuses, the output cannot spell — a derived cell
// emits no setter, so a write to one is a name that does not exist.
//
// Every write is immutable. React compares by identity, so a mutated array is a
// change the renderer cannot see; the path updates below rebuild each container
// they address and share the rest, which is the same shape Ir.patchIn holds one
// layer down.
class React implements Target {
  public function new() {}

  public function name(): String return "react";
  public function ext(): String return ".jsx";

  // The skin this emit writes through, handed over by the walk before the first
  // node. Held rather than passed because the seats below compute the container
  // declarations a skin has to see.
  var sk: kernel.emit.Skin = new kernel.emit.skins.Inline();

  public function skin(k: kernel.emit.Skin): Void {
    this.sk = k;
  }

  // --- names ------------------------------------------------------------
  // A cell id is [a-z0-9-]; a JS identifier admits no hyphen, so a hyphen joins
  // the next word by capitalising it. The map is injective over that charset —
  // an id cannot carry an uppercase letter — so no two cells share a name.

  static function ident(id: CellId): String {
    var parts = (id : String).split("-");
    var out = parts[0];
    for (i in 1...parts.length) out += up(parts[i]);
    return out;
  }

  static function up(s: String): String {
    return s == "" ? "" : s.charAt(0).toUpperCase() + s.substr(1);
  }

  static function setter(id: CellId): String {
    return "set" + up(ident(id));
  }

  // A record field is written bare where JS admits it and subscripted where it
  // does not, so a field name outside the identifier charset still reads.
  static final BARE = ~/^[a-z][a-z0-9]*$/;

  static function member(name: String): String {
    return BARE.match(name) ? '.$name' : '[${str(name)}]';
  }

  static function key(name: String): String {
    return BARE.match(name) ? name : str(name);
  }

  // --- expressions ------------------------------------------------------

  public function lit(v: Val): String {
    return switch v {
      case VInt(i): Std.string(i);
      case VStr(s): str(s);
      case VBool(b): b ? "true" : "false";
      case VList(_, items): "[" + [for (i in items) lit(i)].join(", ") + "]";
      // A Map states no iteration order and the output must be byte-identical
      // across processes, so fields are written in sorted name order.
      case VRec(fields): {
        var names = [for (k in fields.keys()) k];
        names.sort(Reflect.compare);
        "{" + [for (n in names) '${key(n)}: ${lit(fields.get(n))}'].join(", ") + "}";
      }
    }
  }

  public function read(c: CellId): String return ident(c);

  public function field(name: String): String return ROW + member(name);

  // The name the repeater binds each row to. One word, because a nested
  // repeater has no wire spelling: the day a list of lists parses, the walk
  // hands the target a depth and this becomes a function of it.
  static final ROW = "item";

  // One escape for every string that reaches the output. JSON string syntax is
  // a subset of JS string syntax, so this is the whole rule.
  static function str(s: String): String {
    return haxe.Json.stringify(s);
  }

  // --- unit assembly ----------------------------------------------------

  public function state(id: CellId, ty: Ty, init: Val): String {
    return 'const [${ident(id)}, ${setter(id)}] = useState(${lit(init)});';
  }

  // A derived cell carries no setter: the evaluator's write refusal, expressed
  // as the absence of a name to call.
  public function derive(id: CellId, ty: Ty, from: String): String {
    return 'const ${ident(id)} = $from;';
  }

  // A press inside a repeater is a function of the row: the row is the argument,
  // so the handler stays one function of the component and the repeater passes
  // what it is iterating. Nothing closes over the list.
  public function handler(name: String, body: String, row: Bool): String {
    return 'function $name(${row ? ROW : ""}) {\n${pad(body, 1)}\n}';
  }

  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String {
    var b = new StringBuf();
    if (states.length > 0) b.add('import { useState } from "react";\n\n');
    b.add("export default function App() {\n");
    for (s in states) b.add(pad(s, 1) + "\n");
    for (d in derives) b.add(pad(d, 1) + "\n");
    if (states.length + derives.length > 0) b.add("\n");
    for (h in handlers) b.add(pad(h, 1) + "\n\n");
    b.add("  return (\n" + pad(body, 2) + "\n  );\n}\n");
    return b.toString();
  }

  // A component is a project of one file: it is a default export, so the owner
  // mounts it wherever their app already builds. Next (targets/Next.hx) is this
  // target with a route tree around it and no rendering of its own.
  public function tree(unit: String): Array<Unit> {
    return [{path: "App" + ext(), body: unit}];
  }

  // Two spaces per level, every line of the fragment. Emitted source is read by
  // whoever owns the project, so it is indented the way they would indent it.
  static function pad(s: String, n: Int): String {
    var lead = "";
    for (_ in 0...n) lead += "  ";
    return [for (line in s.split("\n")) line == "" ? "" : lead + line].join("\n");
  }

  // --- paint ------------------------------------------------------------

  // The skin's answer, spelled as JSX: a declaration block camelised into an
  // object, because JSX takes no block. The values stay var() references to the
  // token sheet, so a creation wears its own tokens wherever it runs.
  function paint(id: NodeId, role: Role, st: Style, ?lead: String): String {
    var p = sk.paint(id, role, st, lead == null ? "" : lead);
    var cls = p.cls == "" ? "" : ' className={${str(p.cls)}}';
    if (p.css == "") return cls;
    var props = [for (d in p.css.split(";")) if (d != "") decl(d)];
    return cls + ' style={{' + props.join(", ") + '}}';
  }

  static function decl(d: String): String {
    var i = d.indexOf(":");
    return '${camel(d.substr(0, i))}: ${str(d.substr(i + 1))}';
  }

  static function camel(p: String): String {
    var parts = p.split("-");
    var out = parts[0];
    for (i in 1...parts.length) out += up(parts[i]);
    return out;
  }

  // --- nodes ------------------------------------------------------------

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<Kid>, st: Style,
                        role: Role): String {
    // A row wraps: side by side is the author's intent while the width holds,
    // and past it the alternative is a page that scrolls sideways.
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    return box(id, role, 'display:flex;flex-direction:$d;${gapOf(gap)}', kids, st,
               El.box(kids, role, "div"));
  }

  // The column count is inline, so an emitted grid holds its shape at every
  // width. The served page carries media queries on a class instead; a
  // stylesheet beside the component needs the token pack no target is handed.
  // The served page answers it from its own envelope, which is why `html` can be
  // a registry entry without `Target` ever growing a token seat.
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>, st: Style,
                       role: Role): String {
    var t = 'repeat(${Ir.colsCount(cols)},minmax(0,1fr))';
    return box(id, role, 'display:grid;grid-template-columns:$t;${gapOf(gap)}', kids, st,
               El.box(kids, role, "div"));
  }

  static function gapOf(g: SpaceRank): String {
    return 'gap:var(--space-${Ir.rankName(g)})';
  }

  function box(id: NodeId, role: Role, lead: String, kids: Array<Kid>, st: Style,
               e: String): String {
    var open = '<$e${paint(id, role, st, lead)}>';
    if (kids.length == 0) return '$open</$e>';
    return '$open\n' + [for (k in kids) pad(k.body, 1)].join("\n") + '\n</$e>';
  }

  public function text(id: NodeId, content: String, bound: Null<String>, st: Style,
                       role: Role): String {
    var e = El.tag(role, "span");
    return '<$e${paint(id, role, st)}>${slot(content, bound)}</$e>';
  }

  // A control keeps the element that makes it a control: a role names where the
  // control sits, so it wraps rather than replaces.
  public function button(id: NodeId, label: String, bound: Null<String>, on: String, row: Bool,
                         st: Style, role: Role): String {
    var press = row ? '() => $on($ROW)' : on;
    return wrap('<button type="button" onClick={$press}${paint(id, role, st)}>${slot(label, bound)}</button>',
                role);
  }

  // No `on`: the served page owns the payment POST, so the generated handler is a
  // call the host wires to its own checkout. Emitted as a named call, not an
  // inline, so a missing wiring is a compile error in the host, not a silent no-op.
  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>,
                           st: Style, role: Role): String {
    return wrap('<button type="button" onClick={() => checkout(${str(id)})}${paint(id, role, st)}>'
                + '${slot(label, bound)}</button>',
                role);
  }

  // RNone answers the empty tag, which is no wrapper at all — the bytes a
  // roleless document carried before the parameter existed.
  static function wrap(inner: String, role: Role): String {
    var e = El.tag(role, "");
    return e == "" ? inner : '<$e>\n' + pad(inner, 1) + '\n</$e>';
  }

  // An edge is the slot's value; the authored content is what shows without one.
  static function slot(content: String, bound: Null<String>): String {
    return bound != null ? '{$bound}' : jsx(content);
  }

  // JSX reads `{`, `}` and `<` as syntax, so a string carrying one is written as
  // an expression. Plain text stays plain: the component reads like one a person
  // wrote, which is the point of emitting source rather than a bundle.
  static final MARKUP = ~/[{}<>&]/;

  static function jsx(s: String): String {
    return MARKUP.match(s) ? '{${str(s)}}' : s;
  }

  // Controlled, because the cell is the value: the field shows what the cell
  // holds and every keystroke is a write, so no second copy of the text exists.
  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style,
                        role: Role): String {
    return wrap('<input value={${ident(cell)}} placeholder={${str(placeholder)}} '
      + 'onChange={(e) => ${setter(cell)}(e.target.value)}${paint(id, role, st)} />', role);
  }

  // The row's key is the kernel's, so React's identity and the document's are
  // the same value — a reorder moves an element, it does not rebuild one.
  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style,
                       role: Role): String {
    var rows = [for (k in kids) pad(k.body, 3)].join("\n");
    return '<div${paint(id, role, st)}>\n'
      + '  {$src.map(($ROW) => (\n'
      + '    <div key={$ROW.key}>\n'
      + rows + "\n"
      + '    </div>\n'
      + '  ))}\n'
      + '</div>';
  }

  // A screen that does not stand renders nothing at all: `&&` on a false test
  // is `false`, which React drops from the tree. The screen that stands is the
  // only subtree mounted, so its inputs keep no state from the one before it.
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    var arms = [
      for (k in kids)
        '{${read(at)} === ${str(k.name)} && (\n' + pad(k.body, 1) + '\n)}'
    ];
    return box(id, RNone, '', [for (a in arms) {role: RNone, body: a}], st, "div");
  }

  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String {
    return wrap('<img src={${str(src)}} alt={${str(alt)}}${paint(id, role, st)} />', role);
  }

  // --- actions ----------------------------------------------------------

  public function set(cell: CellId, to: Val): String {
    return '${setter(cell)}(${lit(to)});';
  }

  public function incr(cell: CellId): String {
    return '${setter(cell)}(${ident(cell)} + 1);';
  }

  public function toggle(p: Path): String {
    return write(p, function(cur) return '!$cur');
  }

  public function patch(p: Path, to: Val): String {
    return write(p, function(_) return lit(to));
  }

  // One write to the path's root cell, rebuilt down to the step it addresses.
  static function write(p: Path, next: String -> String): String {
    return '${setter(p.root)}(${put(ident(p.root), p.steps, 0, next)});';
  }

  // Each step rebuilds the container it addresses and shares the rest. A key
  // step is a lookup by identity, never by position, so an address survives a
  // reorder — the property Step is shaped around.
  //
  // A row step names the item the press came from, so it is the key step with
  // the key read off the handler's row argument — Ir.bindRow's substitution,
  // resolved at press time instead of at emit time.
  static function put(cur: String, steps: Array<Step>, i: Int, next: String -> String): String {
    if (i >= steps.length) return next(cur);
    return switch steps[i] {
      case PField(n): '{...$cur, ${key(n)}: ${put(cur + member(n), steps, i + 1, next)}}';
      case PKey(k): at(cur, str(k), steps, i, next);
      case PRow: at(cur, ROW + ".key", steps, i, next);
    }
  }

  static function at(cur: String, k: String, steps: Array<Step>, i: Int,
                     next: String -> String): String {
    return '$cur.map((r) => (r.key === $k ? ${put("r", steps, i + 1, next)} : r))';
  }

  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String {
    var fields = [for (f in row) '${key(f.name)}: ${f.from}'].join(", ");
    var out = [
      '${setter(list)}([...${ident(list)}, {$fields}]);',
      '${setter(seq)}(${ident(seq)} + 1);'
    ];
    for (r in resets) out.push('${setter(r.name)}(${r.from});');
    return out.join("\n");
  }

  public function drop(list: CellId, key: String): String {
    return '${setter(list)}(${ident(list)}.filter((r) => r.key !== $key));';
  }

  // A move is a remove and an insert. Both lists are named at emit time, so the
  // same-list case is a branch here and not a test in the emitted code; a key
  // that names no row leaves both lists as they were, which is Eval's answer.
  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String {
    var k = str(key);
    var src = ident(from);
    var out = [
      'const moving = $src.find((r) => r.key === $k);',
      'const kept = $src.filter((r) => r.key !== $k);'
    ];
    if (from == to) {
      out.push('${setter(to)}(moving === undefined ? kept : ${insert("kept", before)});');
    } else {
      out.push('${setter(from)}(kept);');
      var dst = ident(to);
      out.push('${setter(to)}(moving === undefined ? $dst : ${insert(dst, before)});');
    }
    return out.join("\n");
  }

  static function insert(into: String, before: Null<String>): String {
    return before == null
      ? '[...$into, moving]'
      : '$into.flatMap((r) => (r.key === ${str(before)} ? [moving, r] : [r]))';
  }
}
