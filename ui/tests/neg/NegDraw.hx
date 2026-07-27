package ui.tests.neg;

import ui.Backend;

// MUST NOT COMPILE: the draw algebra is closed. A switch that forgets a
// command is a compile error, not a silently unpainted frame.
class NegDraw {
  static function main() {
    var c: DrawCmd = DLine(0, 0, 1, 1, CHair);
    var n = switch c {
      case DRect(_, _, _, _, _, _, _): 1;
      case DText(_, _, _, _, _): 2;
    }
    Sys.println(n);
  }
}
