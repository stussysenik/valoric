package kernel.emit.skins;

import kernel.emit.Skin.Coat;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.ir.Ir.SpaceRank;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// A skin that emits Tachyons utility classes. Like `tailwind`, it writes one
// class per property value and generates no local CSS file — Tachyons is
// served from a single shared stylesheet (CDN or vendored), so the bytes are
// the same beside every project and a host serves one copy for all of them.
//
// The mapping is a simplified subset of Tachyons covering the most common
// utility classes. A production Tachyons skin would cover the full type scale,
// the complete color palette, and the responsive prefixes. Two properties the
// Scale carries have no Tachyons equivalent — `motion` (duration) and a
// non-default `track` — and are left to the frame's `lead`, which is where a
// skin that cannot express a value belongs.
class Tachyons implements kernel.emit.Skin {
  public function new() {}

  public function name(): String return "tachyons";

  // The frame's own declarations stay on the element; the scale's paint
  // becomes Tachyons utility classes. Empty classes (a Scale value Tachyons
  // has no utility for) are dropped so the attribute carries no double spaces.
  public function paint(id: NodeId, role: Role, st: Style, lead: String): Coat {
    return {css: lead, cls: [for (r in split(st)) r.cls].filter(x -> x != "").join(" ")};
  }

  // No local CSS file — Tachyons is one shared stylesheet.
  public function units(): Array<Unit> {
    return [];
  }

  // A style, as the Tachyons classes that carry it: one entry per set
  // property, each paired with the style that sets that property alone.
  public static function split(s: Style): Array<{cls: String, st: Style}> {
    var out: Array<{cls: String, st: Style}> = [];
    switch s.bg { case Some(p): out.push({cls: bgClass(p), st: {bg: Some(p)}}); case None: }
    switch s.fg { case Some(p): out.push({cls: fgClass(p), st: {fg: Some(p)}}); case None: }
    switch s.border {
      case Some(b): out.push({cls: borderClass(b.w) + " " + borderPaintClass(b.p), st: {border: Some(b)}});
      case None:
    }
    switch s.shadow { case Some(e): out.push({cls: shadowClass(e), st: {shadow: Some(e)}}); case None: }
    switch s.measure { case Some(m): out.push({cls: measureClass(m), st: {measure: Some(m)}}); case None: }
    switch s.align { case Some(a): out.push({cls: alignClass(a), st: {align: Some(a)}}); case None: }
    switch s.pad { case Some(r): out.push({cls: padClass(r), st: {pad: Some(r)}}); case None: }
    switch s.radius { case Some(r): out.push({cls: radiusClass(r), st: {radius: Some(r)}}); case None: }
    switch s.step { case Some(t): out.push({cls: stepClass(t), st: {step: Some(t)}}); case None: }
    switch s.family { case Some(f): out.push({cls: familyClass(f), st: {family: Some(f)}}); case None: }
    switch s.weight { case Some(w): out.push({cls: weightClass(w), st: {weight: Some(w)}}); case None: }
    return out;
  }

  // --- Tachyons class mappings --------------------------------------------

  static function padClass(r: SpaceRank): String {
    return switch r {
      case Micro: "pa1";
      case Inline: "pa2";
      case Within: "pa3";
      case GroupPad: "pa4";
      case Between: "pa5";
      case Sections: "pa6";
      case Page: "pa7";
    }
  }

  // Tachyons colors the surface with `bg-<color>`.
  static function bgClass(p: Paint): String {
    return "bg-" + colorClass(p);
  }

  // Tachyons colors the text with the bare color name, not `text-<color>`.
  static function fgClass(p: Paint): String {
    return colorClass(p);
  }

  // Tachyons colors the border with `b--<color>`.
  static function borderPaintClass(p: Paint): String {
    return "b--" + colorClass(p);
  }

  static function borderClass(w: Stroke): String {
    return switch w {
      case SkHair: "ba bw1";
      case SkThin: "ba bw2";
      case SkThick: "ba bw3";
    }
  }

  static function shadowClass(e: Elev): String {
    return switch e {
      case ElSoft: "shadow-1";
      case ElMid: "shadow-2";
      case ElDeep: "shadow-3";
      case ElHard: "shadow-4";
    }
  }

  static function measureClass(m: Measure): String {
    return switch m {
      case MeNarrow: "mw5";
      case MeText: "mw7";
      case MeWide: "mw8";
      case MeFull: "mw-100";
    }
  }

  static function alignClass(a: Align): String {
    return switch a {
      case AlStart: "tl";
      case AlCenter: "tc";
      case AlEnd: "tr";
    }
  }

  static function radiusClass(r: Radius): String {
    return switch r {
      case RaS: "br1";
      case RaM: "br2";
      case RaL: "br3";
      case RaFull: "br-100";
    }
  }

  static function stepClass(t: TypeStep): String {
    return switch t {
      case TsM2: "f7";
      case TsM1: "f6";
      case Ts0: "f5";
      case Ts1: "f4";
      case Ts2: "f3";
      case Ts3: "f2";
      case Ts4 | Ts5 | Ts6 | Ts7: "f1";
      case TsMonoM2: "f7";
      case TsMonoM1: "f6";
      case TsMono0: "f5";
    }
  }

  static function familyClass(f: Family): String {
    return switch f {
      case FaSans: "sans-serif";
      case FaSerif: "serif";
      case FaMono: "monospace";
    }
  }

  static function weightClass(w: Weight): String {
    return switch w {
      case WtLight: "fw3";
      case WtBook: "fw4";
      case WtMed: "fw5";
      case WtBold: "fw7";
      case WtBlack: "fw9";
    }
  }

  // Map Scale Paint to Tachyons color names. A simplified mapping covering the
  // most common colors; a production mapping would cover the full palette.
  static function colorClass(p: Paint): String {
    return switch p {
      // Surface colors
      case PRole(CrSurfaceDesk): "white";
      // Text colors
      case PRole(CrTextPrimary): "near-black";
      // Grammar colors
      case PRole(CrGrammar): "dark-gray";
      case PRole(CrGrammarSoft): "mid-gray";
      // Accent colors
      case PRole(CrGolem): "blue";
      case PRole(CrGolemSoft): "light-blue";
      // Status colors
      case PRole(CrAlive): "green";
      case PRole(CrAliveSoft): "light-green";
      case PRole(CrRefusal): "red";
      case PRole(CrRefusalSoft): "light-red";
      // Ink tones
      case PInk(Ik30): "light-gray";
      case PInk(Ik50): "mid-gray";
      case PInk(Ik70): "dark-gray";
      case PInk(Ik100): "near-black";
      // Paper tones
      case PPaper(Pa0): "white";
      case PPaper(Pa10): "near-white";
      case PPaper(Pa20): "silver";
      case PPaper(Pa30): "moon-gray";
      case PPaper(Pa40): "gray";
      case PPaper(Pa50): "mid-gray";
      // Blue tones
      case PBlue(Bl10): "washed-blue";
      case PBlue(Bl20): "light-blue";
      case PBlue(Bl40): "blue";
      case PBlue(Bl60): "blue";
      case PBlue(Bl70): "dark-blue";
      case PBlue(Bl80): "dark-blue";
      // Amber tones
      case PAmber(Am10): "washed-yellow";
      case PAmber(Am20): "light-yellow";
      case PAmber(Am40): "yellow";
      case PAmber(Am60): "orange";
      case PAmber(Am70): "orange";
      // Green tones
      case PGreen(Gr10): "washed-green";
      case PGreen(Gr20): "light-green";
      case PGreen(Gr60): "green";
      case PGreen(Gr70): "dark-green";
      // Red tones
      case PRed(Rd10): "washed-red";
      case PRed(Rd40): "light-red";
      case PRed(Rd60): "red";
      case PRed(Rd70): "red";
    }
  }
}
