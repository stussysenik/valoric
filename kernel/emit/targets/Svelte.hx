package kernel.emit.targets;

import kernel.emit.Target;
import kernel.emit.Target.Screen;
import kernel.emit.El;
import kernel.emit.Target.Built;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// The IR rendered as one Svelte 5 component. A cell is a `$state` rune, a
// derived cell a `$derived` rune, an action a function whose statements assign.
// The compiler tracks the assignment, so a write is the value it writes rather
// than a call — that seat and the read seat are the whole difference from the
// React target, and Web holds everything the two agree on.
//
// The template is HTML, so paint is the declaration block as Scale writes it and
// a field is bound rather than controlled: `bind:value` is the cell being the
// value, spelled in one attribute instead of a value and a change handler.
class Svelte implements Target {
  public function new() {}

  public function name(): String return "svelte";
  public function ext(): String return ".svelte";

  // The skin this emit writes through, handed over by the walk before the first
  // node. Held rather than passed because the seats below compute the container
  // declarations a skin has to see.
  var sk: kernel.emit.Skin = new kernel.emit.skins.Inline();

  public function skin(k: kernel.emit.Skin): Void {
    this.sk = k;
  }

  // The two seats. A rune is a plain variable to everything that reads it, so
  // the read is the identifier and the write is the assignment.
  final js = new Web(function(c) return Web.ident(c),
                     function(c, v) return '${Web.ident(c)} = $v;');

  // --- expressions ------------------------------------------------------

  public function lit(v: Val): String return Web.lit(v);
  public function read(c: CellId): String return Web.ident(c);
  public function field(name: String): String return Web.field(name);

  // --- unit assembly ----------------------------------------------------

  public function state(id: CellId, ty: Ty, init: Val): String {
    return 'let ${Web.ident(id)} = $$state(${Web.lit(init)});';
  }

  // A derived cell is the expression itself: the rune recomputes it and nothing
  // in the emitted unit assigns to it, which is the evaluator's write refusal
  // arriving as a value that has no statement to change it.
  public function derive(id: CellId, ty: Ty, from: String): String {
    return 'let ${Web.ident(id)} = $$derived($from);';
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
    var b = new StringBuf();
    if (states.length + derives.length + handlers.length > 0) {
      b.add("<script>\n");
      for (s in states) b.add(Web.pad(s, 1) + "\n");
      for (d in derives) b.add(Web.pad(d, 1) + "\n");
      if (states.length + derives.length > 0 && handlers.length > 0) b.add("\n");
      b.add([for (h in handlers) Web.pad(h, 1)].join("\n\n"));
      if (handlers.length > 0) b.add("\n");
      b.add("</script>\n\n");
    }
    b.add(body + "\n");
    return b.toString();
  }

  // --- paint ------------------------------------------------------------

  // The skin's answer, spelled as this frame's attributes. A class leads a
  // block the way it does in a hand-written template.
  function sty(id: NodeId, role: Role, st: Style, ?lead: String): String {
    var p = sk.paint(id, role, st, lead == null ? "" : lead);
    return (p.cls == "" ? "" : ' class="${Web.attr(p.cls)}"')
      + (p.css == "" ? "" : ' style="${Web.attr(p.css)}"');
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
  // stylesheet beside the component is a tree, which arrives with task 6.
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
    var open = '<$e${sty(id, role, st, lead)}>';
    if (kids.length == 0) return '$open</$e>';
    return '$open\n' + [for (k in kids) Web.pad(k.body, 1)].join("\n") + '\n</$e>';
  }

  public function text(id: NodeId, content: String, bound: Null<String>, st: Style,
                       role: Role): String {
    var e = El.tag(role, "span");
    return '<$e${sty(id, role, st)}>${slot(content, bound)}</$e>';
  }

  // A control keeps the element that makes it a control: a role names where the
  // control sits, so it wraps rather than replaces. RNone answers the empty tag,
  // which is no wrapper at all.
  static function wrap(inner: String, role: Role): String {
    var e = El.tag(role, "");
    return e == "" ? inner : '<$e>\n' + Web.pad(inner, 1) + '\n</$e>';
  }

  public function button(id: NodeId, label: String, bound: Null<String>, on: String, row: Bool,
                         st: Style, role: Role): String {
    var press = row ? '() => $on(${Web.ROW})' : on;
    return wrap('<button type="button" onclick={$press}${sty(id, role, st)}>${slot(label, bound)}</button>',
                role);
  }

  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>,
                           st: Style, role: Role): String {
    return wrap('<button type="button" onclick={() => checkout(${Web.str(id)})}${sty(id, role, st)}>'
                + '${slot(label, bound)}</button>',
                role);
  }

  // An edge is the slot's value; the authored content is what shows without one.
  static function slot(content: String, bound: Null<String>): String {
    return bound != null ? '{$bound}' : Web.markup(content) ? '{${Web.str(content)}}' : content;
  }

  // Bound, because the cell is the value: the field shows what the cell holds
  // and every keystroke is a write, so no second copy of the text exists.
  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style,
                        role: Role): String {
    return wrap('<input bind:value={${Web.ident(cell)}} '
      + 'placeholder="${Web.attr(placeholder)}"${sty(id, role, st)} />', role);
  }

  // The block's key is the kernel's, so the compiler's identity and the
  // document's are the same value — a reorder moves an element, it does not
  // rebuild one. The row's box is written even though the block does not need
  // one: the three targets emit the same box tree, so a document lays out the
  // same way whichever stack it is emitted into.
  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style,
                       role: Role): String {
    var rows = [for (k in kids) Web.pad(k.body, 3)].join("\n");
    return '<div${sty(id, role, st)}>\n'
      + '  {#each $src as ${Web.ROW} (${Web.ROW}.key)}\n'
      + '    <div>\n'
      + rows + "\n"
      + '    </div>\n'
      + '  {/each}\n'
      + '</div>';
  }

  // `{#if}` blocks in sequence rather than one `{:else if}` chain: the screens
  // are a list the walk hands over in order, and a chain would make the last
  // screen's spelling differ from the first's.
  public function screen(id: NodeId, at: CellId, kids: Array<Screen>, st: Style): String {
    var b = new StringBuf();
    b.add('<div${sty(id, RNone, st)}>\n');
    for (k in kids) {
      b.add('  {#if ${read(at)} === ${Web.str(k.name)}}\n');
      b.add(Web.pad(k.body, 2) + "\n");
      b.add('  {/if}\n');
    }
    b.add('</div>');
    return b.toString();
  }

  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String {
    return wrap('<img src="${Web.attr(src)}" alt="${Web.attr(alt)}"${sty(id, role, st)} />', role);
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
