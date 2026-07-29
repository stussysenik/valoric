package tests.neg;

import kernel.scale.Scale.Style;

// MUST NOT COMPILE: options use None, never null.
@:nullSafety(Strict)
class NegScaleNull {
  static function main() {
    var o: haxe.ds.Option<kernel.scale.Scale.ColorRole> = null;
  }
}
