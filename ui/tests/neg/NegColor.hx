package ui.tests.neg;

import ui.Backend;

// MUST NOT COMPILE: the colour role set is closed. A role with no token
// behind it cannot reach the backend, because the mapping cannot be partial.
class NegColor {
  static function main() {
    var c: ColorRole = CRing;
    var name = switch c {
      case CDesk: "surface-desk";
      case CRaised: "surface-raised";
      case CText: "text-primary";
      case CTextDim: "text-secondary";
      case CGrammar: "grammar";
      case CGrammarSoft: "grammar-soft";
      case CAlive: "alive";
      case CRefuseSoft: "refusal-soft";
      case CDot: "grid-dot";
      case CHair: "hairline";
    }
    Sys.println(name);
  }
}
