package tests;

import kernel.emit.Target;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// A target that renders its own case names. It proves the interface is
// implementable and, once the walk exists, that every constructor reached the
// target exactly once — the count is the assertion, the strings are the trace.
class Stub implements Target {
  public var calls(default, null): Array<String> = [];

  public function new() {}

  function log(what: String): String {
    calls.push(what);
    return what;
  }

  public function name(): String return "stub";
  public function ext(): String return ".txt";

  // The stub renders case names, not attributes, so the skin it is handed is
  // recorded and never asked. The seat exists because the interface has it.
  public function skin(k: kernel.emit.Skin): Void {
    calls.push("skin " + k.name());
  }

  public function lit(v: Val): String return log("lit");
  public function read(c: CellId): String return log('read:$c');
  public function field(name: String): String return log('field:$name');

  public function state(id: CellId, ty: Ty, init: Val): String return log('state:$id');
  public function derive(id: CellId, ty: Ty, from: String): String return log('derive:$id');
  public function handler(name: String, body: String, row: Bool): String return log('handler:$name');
  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String return log("file");
  // Unlogged: the walk never calls it, so a call here would be the fixture's
  // and the trace would stop being the walk's own sequence.
  public function tree(unit: String): Array<Unit> return [{path: "stub" + ext(), body: unit}];

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<Kid>, st: Style, role: Role): String return log("stack");
  public function text(id: NodeId, content: String, bound: Null<String>, st: Style, role: Role): String return log("text");
  public function button(id: NodeId, label: String, bound: Null<String>, on: String, row: Bool, st: Style, role: Role): String return log("button");
  public function checkout(id: NodeId, label: String, list: CellId, bound: Null<String>, st: Style, role: Role): String return log("checkout");
  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style, role: Role): String return log("input");
  public function each(id: NodeId, src: String, kids: Array<Kid>, st: Style, role: Role): String return log("each");
  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String return log("img");
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>, st: Style, role: Role): String return log("grid");
  public function screen(id: NodeId, at: CellId, kids: Array<kernel.emit.Target.Screen>, st: Style): String return log("screen");

  public function set(cell: CellId, to: Val): String return log('set:$cell');
  public function toggle(p: Path): String return log("toggle");
  public function incr(cell: CellId): String return log('incr:$cell');
  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String return log("append");
  public function drop(list: CellId, key: String): String return log("drop");
  public function patch(p: Path, to: Val): String return log("patch");
  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String return log("move");
}
