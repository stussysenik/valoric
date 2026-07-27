package tests.neg;

import kernel.ir.Ir;

// MUST NOT COMPILE: a Val payload cannot mismatch its type.
class NegVal {
  static function main() {
    var c: Cell = {id: "count", ty: TInt, init: VStr(0)};
    Sys.println(c.id);
  }
}
