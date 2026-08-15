package kernel.emit.skins;

import kernel.emit.Skin.Coat;
import kernel.emit.Target.Unit;
import kernel.ir.Ir;
import kernel.ir.Ir.SpaceRank;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

// A skin that emits actual Tailwind CSS classes. Like `util`, it writes one
// class per property value, but the classes are real Tailwind utilities
// (`p-4`, `text-lg`, `flex`, ...) rather than custom names. No local CSS file
// is generated — Tailwind is served via CDN or CLI, so the bytes are the same
// beside every project and a host serves one copy for all of them.
//
// The mapping is a basic subset of Tailwind covering the most common utility
// classes. A production Tailwind skin would need a complete mapping of every
// Scale value to its Tailwind equivalent.
class Tailwind implements kernel.emit.Skin {
  public function new() {}

  public function name(): String return "tailwind";

  // The frame's own declarations stay on the element: `display`, `gap` and
  // `grid-template-columns` are the frame's, not the scale's, so no Tailwind
  // class names them and no class can carry them. They collide with nothing
  // the table writes, so the element's block and its classes never contest a
  // property.
  public function paint(id: NodeId, role: Role, st: Style, lead: String): Coat {
    return {css: lead, cls: [for (r in split(st)) r.cls].join(" ")};
  }

  // No local CSS file — Tailwind is served via CDN or CLI.
  public function units(): Array<Unit> {
    return [];
  }

  // A style, as the Tailwind classes that carry it: one entry per set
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
    switch s.motion { case Some(m): out.push({cls: motionClass(m), st: {motion: Some(m)}}); case None: }
    switch s.pad { case Some(r): out.push({cls: padClass(r), st: {pad: Some(r)}}); case None: }
    switch s.radius { case Some(r): out.push({cls: radiusClass(r), st: {radius: Some(r)}}); case None: }
    switch s.step { case Some(t): out.push({cls: stepClass(t), st: {step: Some(t)}}); case None: }
    switch s.family { case Some(f): out.push({cls: familyClass(f), st: {family: Some(f)}}); case None: }
    switch s.weight { case Some(w): out.push({cls: weightClass(w), st: {weight: Some(w)}}); case None: }
    switch s.track { case Some(t): out.push({cls: trackClass(t), st: {track: Some(t)}}); case None: }
    return out;
  }

  // --- Tailwind class mappings --------------------------------------------

  static function padClass(r: SpaceRank): String {
    return switch r {
      case Micro: "p-1";
      case Inline: "p-2";
      case Within: "p-3";
      case GroupPad: "p-4";
      case Between: "p-6";
      case Sections: "p-8";
      case Page: "p-12";
    }
  }

  static function bgClass(p: Paint): String {
    return "bg-" + colorClass(p);
  }

  static function fgClass(p: Paint): String {
    return "text-" + colorClass(p);
  }

  static function borderPaintClass(p: Paint): String {
    return "border-" + colorClass(p);
  }

  static function borderClass(w: Stroke): String {
    return switch w {
      case SkHair: "border";
      case SkThin: "border-2";
      case SkThick: "border-4";
    }
  }

  static function shadowClass(e: Elev): String {
    return switch e {
      case ElSoft: "shadow-sm";
      case ElMid: "shadow";
      case ElDeep: "shadow-lg";
      case ElHard: "shadow-xl";
    }
  }

  static function measureClass(m: Measure): String {
    return switch m {
      case MeNarrow: "max-w-sm";
      case MeText: "max-w-md";
      case MeWide: "max-w-lg";
      case MeFull: "max-w-full";
    }
  }

  static function alignClass(a: Align): String {
    return switch a {
      case AlStart: "text-left";
      case AlCenter: "text-center";
      case AlEnd: "text-right";
    }
  }

  static function motionClass(m: Motion): String {
    return switch m {
      case MoFast: "duration-150";
      case MoBase: "duration-300";
      case MoSlow: "duration-500";
    }
  }

  static function radiusClass(r: Radius): String {
    return switch r {
      case RaS: "rounded-sm";
      case RaM: "rounded";
      case RaL: "rounded-lg";
      case RaFull: "rounded-full";
    }
  }

  static function stepClass(t: TypeStep): String {
    return switch t {
      case TsM2: "text-xs";
      case TsM1: "text-sm";
      case Ts0: "text-base";
      case Ts1: "text-lg";
      case Ts2: "text-xl";
      case Ts3: "text-2xl";
      case Ts4: "text-3xl";
      case Ts5: "text-4xl";
      case Ts6: "text-5xl";
      case Ts7: "text-6xl";
      case TsMonoM2: "text-xs font-mono";
      case TsMonoM1: "text-sm font-mono";
      case TsMono0: "text-base font-mono";
    }
  }

  static function familyClass(f: Family): String {
    return switch f {
      case FaSans: "font-sans";
      case FaSerif: "font-serif";
      case FaMono: "font-mono";
    }
  }

  static function weightClass(w: Weight): String {
    return switch w {
      case WtLight: "font-light";
      case WtBook: "font-normal";
      case WtMed: "font-medium";
      case WtBold: "font-bold";
      case WtBlack: "font-black";
    }
  }

  static function trackClass(t: Track): String {
    return switch t {
      case TkTight: "tracking-tight";
      case TkFlat: "tracking-normal";
      case TkWide: "tracking-wide";
    }
  }

  // Map Scale Paint to Tailwind color classes. This is a simplified mapping
  // that covers the most common colors. A production mapping would need to
  // cover all colors in the Scale.
  static function colorClass(p: Paint): String {
    return switch p {
      // Surface colors
      case PRole(CrSurfaceDesk): "white";
      // Text colors
      case PRole(CrTextPrimary): "gray-900";
      // Grammar colors
      case PRole(CrGrammar): "gray-700";
      case PRole(CrGrammarSoft): "gray-500";
      // Accent colors
      case PRole(CrGolem): "blue-600";
      case PRole(CrGolemSoft): "blue-400";
      // Status colors
      case PRole(CrAlive): "green-600";
      case PRole(CrAliveSoft): "green-400";
      case PRole(CrRefusal): "red-600";
      case PRole(CrRefusalSoft): "red-400";
      // Ink tones
      case PInk(Ik30): "gray-300";
      case PInk(Ik50): "gray-500";
      case PInk(Ik70): "gray-700";
      case PInk(Ik100): "gray-900";
      // Paper tones
      case PPaper(Pa0): "white";
      case PPaper(Pa10): "gray-50";
      case PPaper(Pa20): "gray-100";
      case PPaper(Pa30): "gray-200";
      case PPaper(Pa40): "gray-300";
      case PPaper(Pa50): "gray-400";
      // Blue tones
      case PBlue(Bl10): "blue-50";
      case PBlue(Bl20): "blue-100";
      case PBlue(Bl40): "blue-300";
      case PBlue(Bl60): "blue-500";
      case PBlue(Bl70): "blue-600";
      case PBlue(Bl80): "blue-700";
      // Amber tones
      case PAmber(Am10): "amber-50";
      case PAmber(Am20): "amber-100";
      case PAmber(Am40): "amber-300";
      case PAmber(Am60): "amber-500";
      case PAmber(Am70): "amber-600";
      // Green tones
      case PGreen(Gr10): "green-50";
      case PGreen(Gr20): "green-100";
      case PGreen(Gr60): "green-500";
      case PGreen(Gr70): "green-600";
      // Red tones
      case PRed(Rd10): "red-50";
      case PRed(Rd40): "red-300";
      case PRed(Rd60): "red-500";
      case PRed(Rd70): "red-600";
    }
  }
}
