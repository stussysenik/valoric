package tests.neg;

import kernel.scale.Scale.Style;

// MUST NOT COMPILE: colors are roles, not hex strings.
class NegScaleHex {
  static function main() {
    var s: Style = {fg: Some("#FF0000")};
  }
}
