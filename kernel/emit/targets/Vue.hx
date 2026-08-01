package kernel.emit.targets;

import kernel.emit.Target;
import kernel.emit.Target.Screen;
import kernel.emit.Target.Built;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The IR rendered as one Vue component with `<script setup>`. The document's
// cells are one `reactive` record, a derived cell is a `computed` inside it, and
// an action assigns a field of it.
//
// A ref is not emittable under this contract, and the reason is the contract:
// the walk renders a cell read once and the same string lands in the script and
// in the template. A ref reads `count.value` in the script and `count` in the
// template — Vue unwraps it there — so one of the two positions would be wrong.
// A field of a reactive record reads the same in both, and a `computed` stored
// as one of its fields is unwrapped on read, so the seat stays uniform for
// derived cells too. That is why the record exists and it is not a preference.
class Vue implements Target {
  public function new() {}

  public function name(): String return "vue";
  public function ext(): String return ".vue";

  // The record every cell is a field of. `state` rather than a letter, because
  // the name is read in every expression the emitted unit holds.
  static final REC = "state";

  static function of(c: CellId): String {
    return REC + "." + Web.ident(c);
  }

  // The two seats. A reactive field is read and written by name in both the
  // script and the template.
  final js = new Web(of, function(c, v) return '${of(c)} = $v;');

  // --- expressions ------------------------------------------------------

  public function lit(v: Val): String return Web.lit(v);
  public function read(c: CellId): String return of(c);
  public function field(name: String): String return Web.field(name);

  // --- unit assembly ----------------------------------------------------
  // A state unit here is one field of the record; `file` writes the record the
  // fields belong to. The initial value is a literal, so nothing in the record
  // reads a name the record itself declares.

  public function state(id: CellId, ty: Ty, init: Val): String {
    return '${Web.key(Web.ident(id))}: ${Web.lit(init)}';
  }

  // A derived cell is a computed field: readonly by construction, which is the
  // evaluator's write refusal expressed in the output. The λ is evaluated on
  // read, so a computed field may name a field declared after it.
  public function derive(id: CellId, ty: Ty, from: String): String {
    return '${Web.key(Web.ident(id))}: computed(() => $from)';
  }

  // A press inside a repeater is a function of the row: the row is the argument,
  // so the handler stays one function of the component and the repeater passes
  // what it is iterating. Nothing closes over the list.
  public function handler(name: String, body: String, row: Bool): String {
    return 'function $name(${row ? Web.ROW : ""}) {\n${Web.pad(body, 1)}\n}';
  }

  // One component, imported wherever the owner's app mounts it.
  public function tree(unit: String): Array<Unit> {
    return [{path: "App" + ext(), body: unit}];
  }

  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String {
    var fields = states.concat(derives);
    var b = new StringBuf();
    if (fields.length + handlers.length > 0) {
      b.add("<script setup>\n");
      if (fields.length > 0) {
        var names = derives.length > 0 ? "computed, reactive" : "reactive";
        b.add('import { $names } from "vue";\n\n');
        b.add('const $REC = reactive({\n');
        for (f in fields) b.add(Web.pad(f, 1) + ",\n");
        b.add("});\n");
      }
      if (fields.length > 0 && handlers.length > 0) b.add("\n");
      b.add(handlers.join("\n\n"));
      if (handlers.length > 0) b.add("\n");
      b.add("</script>\n\n");
    }
    b.add("<template>\n" + Web.pad(body, 1) + "\n</template>\n");
    return b.toString();
  }

  // --- paint ------------------------------------------------------------

  static function sty(st: Style, ?lead: String): String {
    var all = Web.css(st, lead);
    return all == "" ? "" : ' style="${Web.attr(all)}"';
  }

  // --- nodes ------------------------------------------------------------

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<String>, st: Style): String {
    // A row wraps: side by side is the author's intent while the width holds,
    // and past it the alternative is a page that scrolls sideways.
    var d = dir == DH ? "row;flex-wrap:wrap" : "column";
    return box('display:flex;flex-direction:$d;${gapOf(gap)}', kids, st);
  }

  // The column count is inline, so an emitted grid holds its shape at every
  // width. The served page carries media queries on a class instead; a
  // stylesheet beside the component is a tree, which arrives with task 6.
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<String>, st: Style): String {
    var t = 'repeat(${Ir.colsCount(cols)},minmax(0,1fr))';
    return box('display:grid;grid-template-columns:$t;${gapOf(gap)}', kids, st);
  }

  static function gapOf(g: SpaceRank): String {
    return 'gap:var(--space-${Ir.rankName(g)})';
  }

  static function box(lead: String, kids: Array<String>, st: Style): String {
    var open = '<div${sty(st, lead)}>';
    if (kids.length == 0) return '$open</div>';
    return '$open\n' + [for (k in kids) Web.pad(k, 1)].join("\n") + "\n</div>";
  }

  public function text(id: NodeId, content: String, bound: Null<String>, st: Style): String {
    return '<span${sty(st)}>${slot(content, bound)}</span>';
  }

  public function button(id: NodeId, label: String, bound: Null<String>, on: String, row: Bool,
                         st: Style): String {
    var press = row ? '$on(${Web.ROW})' : on;
    return '<button type="button" @click="$press"${sty(st)}>${slot(label, bound)}</button>';
  }

  // An edge is the slot's value; the authored content is what shows without one.
  static function slot(content: String, bound: Null<String>): String {
    return bound != null
      ? '{{ $bound }}'
      : Web.markup(content) ? '{{ ${Web.str(content)} }}' : content;
  }

  // Two-way bound, because the cell is the value: the field shows what the cell
  // holds and every keystroke is a write, so no second copy of the text exists.
  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style): String {
    return '<input v-model="${of(cell)}" '
      + 'placeholder="${Web.attr(placeholder)}"${sty(st)} />';
  }

  // The row's key is the kernel's, so the renderer's identity and the
  // document's are the same value — a reorder moves an element, it does not
  // rebuild one. The repeat sits on the row's own box, which is the box the
  // other targets write too: a document lays out the same way whichever stack
  // it is emitted into.
  public function each(id: NodeId, src: String, kids: Array<String>, st: Style): String {
    var rows = [for (k in kids) Web.pad(k, 2)].join("\n");
    return '<div${sty(st)}>\n'
      + '  <div v-for="${Web.ROW} in $src" :key="${Web.ROW}.key">\n'
      + rows + "\n"
      + '  </div>\n'
      + '</div>';
  }

  // `v-if` on one wrapper per screen. Vue drops a false branch from the DOM, so
  // the screen that does not stand keeps no inputs alive behind it.
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    var b = new StringBuf();
    b.add('<div${sty(st)}>\n');
    for (k in kids) {
      b.add('  <div v-if="${read(at)} === ${Web.attr(Web.str(k.name))}">\n');
      b.add(Web.pad(k.body, 2) + "\n");
      b.add('  </div>\n');
    }
    b.add('</div>');
    return b.toString();
  }

  public function img(id: NodeId, src: String, alt: String, st: Style): String {
    return '<img src="${Web.attr(src)}" alt="${Web.attr(alt)}"${sty(st)} />';
  }

  // --- actions ----------------------------------------------------------

  public function set(cell: CellId, to: Val): String return js.set(cell, to);
  public function incr(cell: CellId): String return js.incr(cell);
  public function toggle(p: Path): String return js.toggle(p);
  public function patch(p: Path, to: Val): String return js.patch(p, to);
  public function drop(list: CellId, key: String): String return js.drop(list, key);

  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String {
    return js.append(list, seq, row, resets);
  }

  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String {
    return js.move(from, to, key, before);
  }
}
