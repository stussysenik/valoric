package tests.neg;

import kernel.ir.Ir;

// MUST NOT COMPILE: a path step cannot be a position. Identity is a key.
class NegStep {
  static function main() {
    var s: Step = PIndex(0);
    Sys.println(s);
  }
}
