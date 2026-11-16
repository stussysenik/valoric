package ui;

import kernel.ir.Ir;
import kernel.canonical.Canonical;
import kernel.ir.Ser;

// IrExt — UI-layer reads over the IR. Re-exports kernel.ir.Ir functions.
class Ir {
  public static function kindName(k: NodeKind): String return kernel.ir.Ir.kindName(k);
  public static function roleName(r: Role): String return kernel.ir.Ir.roleName(r);
  public static function readRole(s: String): Null<Role> return kernel.ir.Ir.readRole(s);
  public static function spaceName(g: SpaceRank): String return kernel.ir.Ir.rankName(g);
  public static function readSpace(s: String): Null<SpaceRank> return kernel.ir.Ir.readRank(s);
  public static function colsName(c: Cols): String return kernel.ir.Ir.colsName(c);
  public static function colsCount(c: Cols): Int return kernel.ir.Ir.colsCount(c);
  public static function readCols(s: String): Null<Cols> return kernel.ir.Ir.readCols(s);
  public static function dirName(d: Dir): String return kernel.ir.Ir.dirName(d);
  public static function readDir(s: String): Null<Dir> return kernel.ir.Ir.readDir(s);
  public static function actName(a: ActionData): String return kernel.ir.Ir.actName(a);
  public static function seat(id: String, s: Slot): String return kernel.eval.Eval.seat(id, s);
  public static function prettyNode(n: Node): String return Canonical.serialize(Ser.nodeJson(n));
}