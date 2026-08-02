package kernel.emit;

import kernel.emit.Target.Kid;
import kernel.ir.Ir;

// The role-to-element table for the HTML-family frames, in one module because
// five targets must not disagree about what a heading is. A target hands its own
// element for `RNone` — `<p>` where a served page writes a paragraph, `<span>`
// where a component writes an inline slot — so a document naming no role emits
// the bytes it emitted before the parameter existed.
//
// The switch is exhaustive with no default branch, and every target reaches it,
// so a tenth `Role` constructor fails to compile in all five. One table rather
// than five copies is what makes that failure mean the same thing everywhere: a
// per-target copy could be repaired five different ways.
//
// No entry here answers `span` or a bare `div`. Naming a part and rendering it
// as a nameless box is the absence this parameter exists to close.
class El {
  public static function tag(r: Role, none: String): String {
    return switch r {
      case RHead: "h1";
      case RSub: "h2";
      case RBody: "p";
      case RNote: "small";
      case RNav: "nav";
      case RItem: "li";
      case RMedia: "figure";
      case RVal: "data";
      case RNone: none;
    }
  }

  // A container that names no role and holds nothing but items is the list they
  // sit in: `list` is not a word in the domain, and what makes a box a list is
  // its contents, not a second name for it. A container that does name a role
  // keeps it — an authored `nav` outranks the inference.
  public static function box(kids: Array<Kid>, r: Role, none: String): String {
    if (r != RNone || kids.length == 0) return tag(r, none);
    for (k in kids) if (k.role != RItem) return none;
    return "ul";
  }
}
