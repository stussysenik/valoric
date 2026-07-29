package tests.neg;

import kernel.scale.Scale.Style;

// MUST NOT COMPILE: radii are enums, not integers.
class NegScaleInt {
  static function main() {
    var s: Style = {radius: Some(5)};
  }
}
