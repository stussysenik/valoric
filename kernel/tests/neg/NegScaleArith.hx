package tests.neg;

import kernel.scale.Scale;
import kernel.scale.Scale.Radius;

// MUST NOT COMPILE: arithmetic is unrepresentable on scales.
class NegScaleArith {
  static function main() {
    var r: Radius = RaM;
    var x = r + 1;
  }
}
