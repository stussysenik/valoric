package kernel.emit;

import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// One name bound to a value already rendered in the target's expression
// language — a field of an appended record, or a cell that append resets. The
// walk renders the Expr; a target never sees one, so expression syntax lives in
// three primitives (lit/read/field) instead of in every action method.
typedef Built = {
  var name: String;
  var from: String;
}

// One file of an emitted project, at a path relative to the project root and
// spelled with "/" on every host. A target that emits a component answers one
// of these; a target that emits a tree answers several.
typedef Unit = {
  var path: String;
  var body: String;
}

// One screen of a router: the value the router's cell takes when this screen
// stands, and the screen's already-rendered body. The name is the screen node's
// id, which is what a navigation sets the cell to, so a target renders the
// choice without holding the tree.
typedef Screen = {
  var name: String;
  var body: String;
}

// A target is a rendering of the IR, in the same sense the canvas and the
// served page are renderings. The interface carries one method per NodeKind
// constructor and one per ActionData constructor, so a target that does not
// render a case fails to compile — the property that separates a compiler from
// a code generator. Nothing here takes the target's name: the walk holds the
// interface, never a switch over which target it is.
//
// Every method returns a fragment of the target's source language. The walk
// composes fragments bottom-up: children are rendered before their parent and
// arrive as strings, so a target never recurses and never sees the document.
interface Target {
  // The registry key. One lexicon word, lowercase: "react", "svelte", "vue".
  function name(): String;
  // The emitted unit's extension, leading dot included: ".jsx".
  function ext(): String;

  // --- expression primitives -------------------------------------------
  // The three seats where the frameworks actually differ. A literal is a value
  // written into the document; a read is a cell in expression position (`count`
  // / `$count` / `count.value`); a field is a field of the enclosing repeater's
  // item. Operators and λs compose from these in the walk, once.

  function lit(v: Val): String;
  function read(c: CellId): String;
  function field(name: String): String;

  // --- unit assembly ---------------------------------------------------
  // A cell becomes exactly one state unit, named by its id and typed by its ty.
  // A derived cell becomes the target's computed construct and carries no
  // setter, which is the evaluator's write refusal expressed in the output.

  function state(id: CellId, ty: Ty, init: Val): String;
  function derive(id: CellId, ty: Ty, from: String): String;
  // `row` is true where the press comes from inside a repeater: the handler is
  // a function of the row it was pressed in, and a row-scoped path or field
  // reads from it. The walk knows the nesting; a target holds no tree.
  function handler(name: String, body: String, row: Bool): String;
  function file(states: Array<String>, derives: Array<String>,
                handlers: Array<String>, body: String): String;
  // Where the assembled unit lives, and what the framework requires beside it.
  // `file` says how a component is written; this says what project it is written
  // into — the only seat a project target overrides, so a stack layout inherits
  // every element rendering instead of copying one.
  function tree(unit: String): Array<Unit>;

  // --- NodeKind, one per constructor -----------------------------------
  // `bound` is an edge's reactive read for the node's slot, or null when no
  // edge feeds it; the authored content is the fallback. `on` is the name of
  // the handler the walk emitted for the button's action.

  function stack(dir: Dir, gap: SpaceRank, kids: Array<String>, st: Style): String;
  function text(content: String, bound: Null<String>, st: Style): String;
  function button(label: String, bound: Null<String>, on: String, row: Bool, st: Style): String;
  function input(cell: CellId, placeholder: String, st: Style): String;
  function each(src: String, kids: Array<String>, st: Style): String;
  function img(src: String, alt: String, st: Style): String;
  function grid(cols: Cols, gap: SpaceRank, kids: Array<String>, st: Style): String;
  // A router. One cell names which screen stands; every other screen is absent
  // from the output rather than hidden by style, so an emitted app carries the
  // same navigation the evaluator performs.
  function screen(at: CellId, kids: Array<Screen>, st: Style): String;

  // --- ActionData, one per constructor ---------------------------------
  // Each returns a handler body — the statements that run on press. Keys and
  // list sources arrive rendered, so an action method holds no expression
  // syntax of its own.

  function set(cell: CellId, to: Val): String;
  function toggle(p: Path): String;
  function incr(cell: CellId): String;
  // `row` is the whole appended record in the element type's field order —
  // authored fields, the kernel-issued key, and the element type's zero for
  // every field the press does not name. `resets` are the cells the press
  // consumed, each with its type's zero. Both are the document's answers, not
  // the language's: a target holds no type table and cannot compute them.
  function append(list: CellId, seq: CellId, row: Array<Built>,
                  resets: Array<Built>): String;
  function drop(list: CellId, key: String): String;
  function patch(p: Path, to: Val): String;
  function move(from: CellId, to: CellId, key: String, before: Null<String>): String;
}

// The registry, as data. Adding a target adds one line here and one file under
// targets/, and touches no existing target. An array — not a Map — because the
// order the picker offers is the order written here, and Haxe's StringMap
// states no order; a Map plus a second array of names would be one fact with
// two homes.
private final reg: Array<Target> = [
  new kernel.emit.targets.React(),
  // Next sits beside React because it is React's project form: the picker
  // offers the component and the project it drops into, in that order.
  new kernel.emit.targets.Next(),
  new kernel.emit.targets.Svelte(),
  new kernel.emit.targets.Vue()
];

// A copy, so a caller cannot reorder or extend the registry by holding it.
function registry(): Array<Target> {
  return reg.copy();
}

function find(name: String): Null<Target> {
  for (t in reg) if (t.name() == name) return t;
  return null;
}
