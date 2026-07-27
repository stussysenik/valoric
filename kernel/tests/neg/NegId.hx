package tests.neg;

import kernel.ir.Ir;

// MUST NOT COMPILE: NodeId and CellId are separate namespaces.
class NegId {
  static function main() {
    var n: NodeId = "cnt";
    var e: EdgeData = {src: n, fn: FShowInt, dst: "cnt", slot: SText};
    Sys.println(e.src);
  }
}
