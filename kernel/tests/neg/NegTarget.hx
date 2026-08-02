package tests.neg;

import kernel.emit.Target;
import kernel.emit.Target.Kid;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.scale.Scale.Style;

// MUST NOT COMPILE: a target that does not render NEach. Every method of
// tests.Stub is present here except `each`, so the compiler names the one
// missing case rather than the output silently losing a repeater.
class NegTarget implements Target {
  public function new() {}

  public function name(): String return "neg";
  public function ext(): String return ".txt";

  public function lit(v: Val): String return "";
  public function read(c: CellId): String return "";
  public function field(name: String): String return "";

  public function state(id: CellId, ty: Ty, init: Val): String return "";
  public function derive(id: CellId, ty: Ty, from: String): String return "";
  public function handler(name: String, body: String, row: Bool): String return "";
  public function file(states: Array<String>, derives: Array<String>,
                       handlers: Array<String>, body: String): String return "";
  public function tree(unit: String): Array<Unit> return [];

  public function stack(id: NodeId, dir: Dir, gap: SpaceRank, kids: Array<Kid>, st: Style, role: Role): String return "";
  public function text(id: NodeId, content: String, bound: Null<String>, st: Style, role: Role): String return "";
  public function button(id: NodeId, label: String, bound: Null<String>, on: String, row: Bool, st: Style, role: Role): String return "";
  public function input(id: NodeId, cell: CellId, placeholder: String, st: Style, role: Role): String return "";
  public function img(id: NodeId, src: String, alt: String, st: Style, role: Role): String return "";
  public function grid(id: NodeId, cols: Cols, gap: SpaceRank, kids: Array<Kid>, st: Style, role: Role): String return "";

  public function set(cell: CellId, to: Val): String return "";
  public function toggle(p: Path): String return "";
  public function incr(cell: CellId): String return "";
  public function append(list: CellId, seq: CellId, row: Array<Built>,
                         resets: Array<Built>): String return "";
  public function drop(list: CellId, key: String): String return "";
  public function patch(p: Path, to: Val): String return "";
  public function move(from: CellId, to: CellId, key: String, before: Null<String>): String return "";

  static function main() {
    Sys.println(new NegTarget().name());
  }
}
