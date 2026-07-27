package tests.neg;

import kernel.ir.Ir;

// MUST NOT COMPILE: no IR field admits a float.
class NegFloat {
  static function main() {
    var c: Cell = {id: "count", ty: TInt, init: VInt(1.5)};
    Sys.println(c.id);
  }
}
