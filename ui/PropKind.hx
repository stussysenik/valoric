package ui;
enum PropKind {
  PStr;
  PEnum(opts: Array<String>);
  PInt;
}
typedef PropRow = {
  name: String,
  val: String,
  kind: PropKind,
  cell: Null<kernel.ir.Ir.CellId>
};
