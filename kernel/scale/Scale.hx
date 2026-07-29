package kernel.scale;

import haxe.ds.Option;
import kernel.ir.Ir;
import kernel.ir.Ir.SpaceRank;

// Semantic aliases ONLY — ramps and hex are unrepresentable.
enum ColorRole {
  CrSurfaceDesk; CrTextPrimary;
  CrGrammar; CrGrammarSoft;
  CrGolem; CrGolemSoft;
  CrAlive; CrAliveSoft;
  CrRefusal; CrRefusalSoft;
}

// Tone ladders. Members are exactly the keys their ramp defines in
// ds/tokens.json, so a tone the design system lacks does not compile and needs
// no gate, refusal path, or runtime check.
enum InkTone { Ik30; Ik50; Ik70; Ik100; }
enum PaperTone { Pa0; Pa10; Pa20; Pa30; Pa40; Pa50; }
enum BlueTone { Bl10; Bl20; Bl40; Bl60; Bl70; Bl80; }
enum AmberTone { Am10; Am20; Am40; Am60; Am70; }
enum GreenTone { Gr10; Gr20; Gr60; Gr70; }
enum RedTone { Rd10; Rd40; Rd60; Rd70; }

// Chrome marks state with a role; a creation wears a tone. Two vocabularies
// over one token file, kept apart by the type rather than by prose — the
// chrome-neutrality gate reads `ui/` for a paint that is not a PRole.
enum Paint {
  PRole(r: ColorRole);
  PInk(t: InkTone);
  PPaper(t: PaperTone);
  PBlue(t: BlueTone);
  PAmber(t: AmberTone);
  PGreen(t: GreenTone);
  PRed(t: RedTone);
}

// Ladder order ascending, per family. Names map to ds/tokens.json type keys.
// Ts0..Ts4 is the chrome register; Ts5..Ts7 is the display register a
// document sets a hero line in. The chrome-neutrality gate refuses the
// display steps in ui/, so Face Law's editorial/chrome split is a compile
// error rather than a convention.
enum TypeStep {
  TsM2; TsM1; Ts0; Ts1; Ts2; Ts3; Ts4; Ts5; Ts6; Ts7;
  TsMonoM2; TsMonoM1; TsMono0;
}

enum Radius { RaS; RaM; RaL; RaFull; }

enum Motion { MoFast; MoBase; MoSlow; }

// A rule and a brutalist frame are one property at two ranks.
enum Stroke { SkHair; SkThin; SkThick; }

@:structInit class Border {
  public var w: Stroke;
  public var p: Paint;
}

// Three blurred elevations plus one hard offset; a blurred shadow cannot
// express an offset frame, and an offset cannot express depth.
enum Elev { ElSoft; ElMid; ElDeep; ElHard; }

enum Measure { MeNarrow; MeText; MeWide; MeFull; }

// One property for both axes: a centred block whose text stays left-aligned
// is a defect nobody intends.
enum Align { AlStart; AlCenter; AlEnd; }

enum Family { FaSans; FaSerif; FaMono; }

enum Weight { WtLight; WtBook; WtMed; WtBold; WtBlack; }

enum Track { TkTight; TkFlat; TkWide; }

// One property of the style algebra, as data: its name, its closed member
// list, and the pair of maps between Style and a member name. `set` answers
// null on a word the scale does not carry — the refusal is the reader's.
typedef Prop = {
  var name: String;
  var opts: Array<String>;
  var get: Style -> String;
  var set: (Style, String) -> Null<Style>;
}

// Uniform property algebra (canon 4); every field optional via the ADT,
// never via null or a sentinel member. All-None is the default so a bare
// node literal carries no style and serializes without one.
@:structInit class Style {
  public var align: Option<Align> = None;
  public var bg: Option<Paint> = None;
  public var border: Option<Border> = None;
  public var family: Option<Family> = None;
  public var fg: Option<Paint> = None;
  public var measure: Option<Measure> = None;
  public var motion: Option<Motion> = None;
  public var pad: Option<SpaceRank> = None;
  public var radius: Option<Radius> = None;
  public var shadow: Option<Elev> = None;
  public var step: Option<TypeStep> = None;
  public var track: Option<Track> = None;
  public var weight: Option<Weight> = None;
}

class Scale {
  public static final roles: Array<ColorRole> = [
    CrSurfaceDesk, CrTextPrimary, CrGrammar, CrGrammarSoft,
    CrGolem, CrGolemSoft, CrAlive, CrAliveSoft, CrRefusal, CrRefusalSoft
  ];
  public static final steps: Array<TypeStep> = [
    TsM2, TsM1, Ts0, Ts1, Ts2, Ts3, Ts4, Ts5, Ts6, Ts7,
    TsMonoM2, TsMonoM1, TsMono0
  ];
  public static final radii: Array<Radius> = [RaS, RaM, RaL, RaFull];
  public static final motions: Array<Motion> = [MoFast, MoBase, MoSlow];
  // The chrome register: what ui/ may set. Ts5..Ts7 are editorial.
  public static final chromeSteps: Array<TypeStep> = [
    TsM2, TsM1, Ts0, Ts1, Ts2, TsMonoM2, TsMonoM1, TsMono0
  ];
  public static final strokes: Array<Stroke> = [SkHair, SkThin, SkThick];
  public static final elevs: Array<Elev> = [ElSoft, ElMid, ElDeep, ElHard];
  public static final measures: Array<Measure> = [MeNarrow, MeText, MeWide, MeFull];
  public static final aligns: Array<Align> = [AlStart, AlCenter, AlEnd];
  public static final families: Array<Family> = [FaSans, FaSerif, FaMono];
  public static final weights: Array<Weight> =
    [WtLight, WtBook, WtMed, WtBold, WtBlack];
  public static final tracks: Array<Track> = [TkTight, TkFlat, TkWide];

  // The private numeric token tables — normative ds/tokens.json values at
  // 2026-07-27, cross-checked by the gate. Reachable only through refusal
  // rendering; no public declaration exposes a number.
  static final SPACE_PX = [2, 4, 8, 12, 16, 32, 64]; // Ir.ranks order
  static final RADIUS_PX = [2, 4, 6, 999];           // radii order
  static final MOTION_MS = [80, 150, 240];           // motions order
  static final STEP_SIZE = [9, 11, 13, 12, 14, 18, 24, 32, 48, 72, 9, 10, 12]; // steps order
  static final STEP_LINE = [12, 16, 20, 16, 20, 24, 32, 40, 56, 76, 12, 16, 20];

  // Composition closure — the ONLY style derivations in the kernel. Each is
  // pure and total, enum -> same enum, saturating at ladder ends.
  public static function tighter(r: SpaceRank): SpaceRank {
    return switch r {
      case Micro: Micro;
      case Inline: Micro;
      case Within: Inline;
      case GroupPad: Within;
      case Between: GroupPad;
      case Sections: Between;
      case Page: Sections;
    }
  }

  public static function looser(r: SpaceRank): SpaceRank {
    return switch r {
      case Micro: Inline;
      case Inline: Within;
      case Within: GroupPad;
      case GroupPad: Between;
      case Between: Sections;
      case Sections: Page;
      case Page: Page;
    }
  }

  // Ladder position within the step's family, never the pixel value: the
  // type ladder is a role ladder (spec header, NOTES N2).
  public static function smaller(s: TypeStep): TypeStep {
    return switch s {
      case TsM2: TsM2;
      case TsM1: TsM2;
      case Ts0: TsM1;
      case Ts1: Ts0;
      case Ts2: Ts1;
      case Ts3: Ts2;
      case Ts4: Ts3;
      case Ts5: Ts4;
      case Ts6: Ts5;
      case Ts7: Ts6;
      case TsMonoM2: TsMonoM2;
      case TsMonoM1: TsMonoM2;
      case TsMono0: TsMonoM1;
    }
  }

  public static function larger(s: TypeStep): TypeStep {
    return switch s {
      case TsM2: TsM1;
      case TsM1: Ts0;
      case Ts0: Ts1;
      case Ts1: Ts2;
      case Ts2: Ts3;
      case Ts3: Ts4;
      case Ts4: Ts5;
      case Ts5: Ts6;
      case Ts6: Ts7;
      case Ts7: Ts7;
      case TsMonoM2: TsMonoM1;
      case TsMonoM1: TsMono0;
      case TsMono0: TsMono0;
    }
  }

  public static function soften(c: ColorRole): ColorRole {
    return switch c {
      case CrGrammar: CrGrammarSoft;
      case CrGolem: CrGolemSoft;
      case CrAlive: CrAliveSoft;
      case CrRefusal: CrRefusalSoft;
      case CrSurfaceDesk | CrTextPrimary
         | CrGrammarSoft | CrGolemSoft | CrAliveSoft | CrRefusalSoft: c;
    }
  }

  // Every constructible paint, in wire order: roles first, then each ramp
  // ascending. One list feeds emission, reading, refusal text and the gates,
  // so a tone cannot exist in the type and be missing from the vocabulary.
  public static final paints: Array<Paint> =
    [for (c in roles) PRole(c)]
    .concat([for (t in [Ik30, Ik50, Ik70, Ik100]) PInk(t)])
    .concat([for (t in [Pa0, Pa10, Pa20, Pa30, Pa40, Pa50]) PPaper(t)])
    .concat([for (t in [Bl10, Bl20, Bl40, Bl60, Bl70, Bl80]) PBlue(t)])
    .concat([for (t in [Am10, Am20, Am40, Am60, Am70]) PAmber(t)])
    .concat([for (t in [Gr10, Gr20, Gr60, Gr70]) PGreen(t)])
    .concat([for (t in [Rd10, Rd40, Rd60, Rd70]) PRed(t)]);

  // The custom property a paint references, without the leading dashes. A role
  // reads the semantic layer; a tone reads its ramp key directly.
  public static function paintVar(p: Paint): String {
    return switch p {
      case PRole(c): "semantic-" + roleName(c);
      case PInk(t): "ink-" + toneOf(t);
      case PPaper(t): "paper-" + toneOf(t);
      case PBlue(t): "blue-" + toneOf(t);
      case PAmber(t): "amber-" + toneOf(t);
      case PGreen(t): "green-" + toneOf(t);
      case PRed(t): "red-" + toneOf(t);
    }
  }

  // A tone's key is the digits in its constructor: one spelling, no table to
  // drift. Enum names are the lexicon (D53), so this stays a grep away.
  static function toneOf(t: EnumValue): String {
    var n = Type.enumConstructor(t);
    var i = 0;
    while (i < n.length && (n.charCodeAt(i) < "0".code || n.charCodeAt(i) > "9".code)) i++;
    return n.substr(i);
  }

  // The wire word: a role keeps the spelling it has today, a tone is its ramp
  // key. The two sets do not collide, so one word names one paint.
  public static function paintName(p: Paint): String {
    return switch p {
      case PRole(c): roleName(c);
      case _: paintVar(p);
    }
  }

  public static function readPaint(s: String): Null<Paint> {
    for (p in paints) if (paintName(p) == s) return p;
    return null;
  }

  public static function badPaint(s: String): String {
    if (hexish(s)) return '"$s" is not a color; color is roles and ramp tones — hex is unrepresentable';
    return '"$s" is not a color; colors: ${[for (p in paints) paintName(p)].join(", ")}';
  }

  public static function roleName(c: ColorRole): String {
    return switch c {
      case CrSurfaceDesk: "surface-desk";
      case CrTextPrimary: "text-primary";
      case CrGrammar: "grammar";
      case CrGrammarSoft: "grammar-soft";
      case CrGolem: "golem";
      case CrGolemSoft: "golem-soft";
      case CrAlive: "alive";
      case CrAliveSoft: "alive-soft";
      case CrRefusal: "refusal";
      case CrRefusalSoft: "refusal-soft";
    }
  }

  public static function stepName(s: TypeStep): String {
    return switch s {
      case TsM2: "_2";
      case TsM1: "_1";
      case Ts0: "0";
      case Ts1: "1";
      case Ts2: "2";
      case Ts3: "3";
      case Ts4: "4";
      case Ts5: "5";
      case Ts6: "6";
      case Ts7: "7";
      case TsMonoM2: "mono_2";
      case TsMonoM1: "mono_1";
      case TsMono0: "mono0";
    }
  }

  public static function radiusName(r: Radius): String {
    return switch r {
      case RaS: "s";
      case RaM: "m";
      case RaL: "l";
      case RaFull: "full";
    }
  }

  public static function motionName(m: Motion): String {
    return switch m {
      case MoFast: "fast";
      case MoBase: "base";
      case MoSlow: "slow";
    }
  }

  public static function strokeName(s: Stroke): String {
    return switch s {
      case SkHair: "hair";
      case SkThin: "thin";
      case SkThick: "thick";
    }
  }

  public static function elevName(e: Elev): String {
    return switch e {
      case ElSoft: "1";
      case ElMid: "2";
      case ElDeep: "3";
      case ElHard: "hard";
    }
  }

  public static function measureName(m: Measure): String {
    return switch m {
      case MeNarrow: "narrow";
      case MeText: "text";
      case MeWide: "wide";
      case MeFull: "full";
    }
  }

  public static function alignName(a: Align): String {
    return switch a {
      case AlStart: "start";
      case AlCenter: "center";
      case AlEnd: "end";
    }
  }

  public static function familyName(f: Family): String {
    return switch f {
      case FaSans: "sans";
      case FaSerif: "serif";
      case FaMono: "mono";
    }
  }

  public static function weightName(w: Weight): String {
    return switch w {
      case WtLight: "light";
      case WtBook: "book";
      case WtMed: "med";
      case WtBold: "bold";
      case WtBlack: "black";
    }
  }

  public static function trackName(t: Track): String {
    return switch t {
      case TkTight: "tight";
      case TkFlat: "flat";
      case TkWide: "wide";
    }
  }

  public static function readStroke(s: String): Null<Stroke> {
    for (k in strokes) if (strokeName(k) == s) return k;
    return null;
  }

  public static function readElev(s: String): Null<Elev> {
    for (e in elevs) if (elevName(e) == s) return e;
    return null;
  }

  public static function readMeasure(s: String): Null<Measure> {
    for (m in measures) if (measureName(m) == s) return m;
    return null;
  }

  public static function readAlign(s: String): Null<Align> {
    for (a in aligns) if (alignName(a) == s) return a;
    return null;
  }

  public static function readFamily(s: String): Null<Family> {
    for (f in families) if (familyName(f) == s) return f;
    return null;
  }

  public static function readWeight(s: String): Null<Weight> {
    for (w in weights) if (weightName(w) == s) return w;
    return null;
  }

  public static function readTrack(s: String): Null<Track> {
    for (t in tracks) if (trackName(t) == s) return t;
    return null;
  }

  // Token-name readers in the kernel's Ir.readRank idiom: Null on unknown,
  // never a default.
  public static function readRole(s: String): Null<ColorRole> {
    for (c in roles) if (roleName(c) == s) return c;
    return null;
  }

  public static function readStep(s: String): Null<TypeStep> {
    for (t in steps) if (stepName(t) == s) return t;
    return null;
  }

  public static function readRadius(s: String): Null<Radius> {
    for (r in radii) if (radiusName(r) == s) return r;
    return null;
  }

  public static function readMotion(s: String): Null<Motion> {
    for (m in motions) if (motionName(m) == s) return m;
    return null;
  }

  // The style vocabulary as data. Every property of the algebra appears here
  // once, carrying its closed member list and its reader/writer over Style.
  // Emission, the inspector, and the edit path are three renderings of this
  // one table, so an axis added to the algebra reaches the GUI, the wire and
  // the page together — a property listed twice is the drift this removes.
  // `NONE` leads every member list: an unset property is a value like any
  // other, so a row is always a closed choice.
  public static final NONE = "—";

  public static final props: Array<Prop> = [
    {name: "Fill", opts: withNone([for (p in paints) paintName(p)]),
     get: s -> switch s.bg { case Some(p): paintName(p); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.bg = None)
       : { var p = readPaint(v); p == null ? null : some(s, b -> b.bg = Some(p)); }},
    {name: "Ink", opts: withNone([for (p in paints) paintName(p)]),
     get: s -> switch s.fg { case Some(p): paintName(p); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.fg = None)
       : { var p = readPaint(v); p == null ? null : some(s, b -> b.fg = Some(p)); }},
    // A border is a pair, so it reads as two rows over one field: setting
    // either side keeps the other at its standing value.
    {name: "Rule", opts: withNone([for (k in strokes) strokeName(k)]),
     get: s -> switch s.border { case Some(b): strokeName(b.w); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.border = None)
       : { var k = readStroke(v); k == null ? null
           : some(s, b -> b.border = Some({w: k, p: ruleInk(s)})); }},
    {name: "Rule Ink", opts: withNone([for (p in paints) paintName(p)]),
     get: s -> switch s.border { case Some(b): paintName(b.p); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.border = None)
       : { var p = readPaint(v); p == null ? null
           : some(s, b -> b.border = Some({w: ruleWidth(s), p: p})); }},
    {name: "Shadow", opts: withNone([for (e in elevs) elevName(e)]),
     get: s -> switch s.shadow { case Some(e): elevName(e); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.shadow = None)
       : { var e = readElev(v); e == null ? null : some(s, b -> b.shadow = Some(e)); }},
    {name: "Measure", opts: withNone([for (m in measures) measureName(m)]),
     get: s -> switch s.measure { case Some(m): measureName(m); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.measure = None)
       : { var m = readMeasure(v); m == null ? null : some(s, b -> b.measure = Some(m)); }},
    {name: "Align", opts: withNone([for (a in aligns) alignName(a)]),
     get: s -> switch s.align { case Some(a): alignName(a); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.align = None)
       : { var a = readAlign(v); a == null ? null : some(s, b -> b.align = Some(a)); }},
    {name: "Size", opts: withNone([for (t in steps) stepName(t)]),
     get: s -> switch s.step { case Some(t): stepName(t); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.step = None)
       : { var t = readStep(v); t == null ? null : some(s, b -> b.step = Some(t)); }},
    {name: "Family", opts: withNone([for (f in families) familyName(f)]),
     get: s -> switch s.family { case Some(f): familyName(f); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.family = None)
       : { var f = readFamily(v); f == null ? null : some(s, b -> b.family = Some(f)); }},
    {name: "Weight", opts: withNone([for (w in weights) weightName(w)]),
     get: s -> switch s.weight { case Some(w): weightName(w); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.weight = None)
       : { var w = readWeight(v); w == null ? null : some(s, b -> b.weight = Some(w)); }},
    {name: "Track", opts: withNone([for (t in tracks) trackName(t)]),
     get: s -> switch s.track { case Some(t): trackName(t); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.track = None)
       : { var t = readTrack(v); t == null ? null : some(s, b -> b.track = Some(t)); }},
    {name: "Pad", opts: withNone([for (r in Ir.ranks) Ir.rankName(r)]),
     get: s -> switch s.pad { case Some(r): Ir.rankName(r); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.pad = None)
       : { var r = Ir.readRank(v); r == null ? null : some(s, b -> b.pad = Some(r)); }},
    {name: "Radius", opts: withNone([for (r in radii) radiusName(r)]),
     get: s -> switch s.radius { case Some(r): radiusName(r); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.radius = None)
       : { var r = readRadius(v); r == null ? null : some(s, b -> b.radius = Some(r)); }},
    {name: "Motion", opts: withNone([for (m in motions) motionName(m)]),
     get: s -> switch s.motion { case Some(m): motionName(m); case None: NONE; },
     set: (s, v) -> v == NONE ? some(s, b -> b.motion = None)
       : { var m = readMotion(v); m == null ? null : some(s, b -> b.motion = Some(m)); }}
  ];

  static function withNone(a: Array<String>): Array<String> {
    return [NONE].concat(a);
  }

  // The standing half of a border when only the other half is being set.
  static function ruleInk(s: Style): Paint {
    return switch s.border { case Some(b): b.p; case None: PInk(Ik30); };
  }

  static function ruleWidth(s: Style): Stroke {
    return switch s.border { case Some(b): b.w; case None: SkHair; };
  }

  // Style is a value: a write returns a new record, never a mutated one.
  static function some(s: Style, f: Style -> Void): Style {
    var n: Style = {
      align: s.align, bg: s.bg, border: s.border, family: s.family, fg: s.fg,
      measure: s.measure, motion: s.motion, pad: s.pad, radius: s.radius,
      shadow: s.shadow, step: s.step, track: s.track, weight: s.weight
    };
    f(n);
    return n;
  }

  // Emission: var() refs only. The order is declared, not alphabetical —
  // `step` writes the `font` shorthand, which resets family and weight, so
  // its overrides must follow it. Fixed order keeps emission deterministic.
  // The var names are the ones ds/Emit.hx writes into ds/valoric.css.
  public static function cssOf(s: Style): String {
    var out: Array<String> = [];
    switch s.bg { case Some(p): out.push('background-color:var(--${paintVar(p)})'); case None: }
    switch s.fg { case Some(p): out.push('color:var(--${paintVar(p)})'); case None: }
    switch s.border {
      case Some(b): out.push('border:var(--stroke-${strokeName(b.w)}) solid var(--${paintVar(b.p)})');
      case None:
    }
    switch s.shadow { case Some(e): out.push('box-shadow:var(--elev-${elevName(e)})'); case None: }
    switch s.measure { case Some(m): out.push('max-width:var(--measure-${measureName(m)})'); case None: }
    // Logical keywords on both axes, so an RTL document mirrors without a
    // second authoring pass.
    switch s.align {
      case Some(a): {
        var f = switch a { case AlStart: "flex-start"; case AlCenter: "center"; case AlEnd: "flex-end"; };
        out.push('align-items:$f;text-align:${alignName(a)}');
      }
      case None:
    }
    switch s.motion {
      case Some(m): out.push('transition-duration:var(--motion-${motionName(m)});transition-timing-function:var(--motion-ease)');
      case None:
    }
    switch s.pad { case Some(r): out.push('padding:var(--space-${Ir.rankName(r)})'); case None: }
    switch s.radius { case Some(r): out.push('border-radius:var(--radius-${radiusName(r)})'); case None: }
    switch s.step { case Some(t): out.push('font:var(--type-${stepName(t)})'); case None: }
    switch s.family { case Some(f): out.push('font-family:var(--type-${familyName(f)})'); case None: }
    switch s.weight { case Some(w): out.push('font-weight:var(--weight-${weightName(w)})'); case None: }
    switch s.track { case Some(t): out.push('letter-spacing:var(--track-${trackName(t)})'); case None: }
    return out.join(";");
  }

  // Refusal rendering — the only path to the numeric tables. Two nearest
  // tokens by absolute distance, ties toward the smaller value, printed in
  // ascending value order.
  public static function offRank(n: Int): String {
    return '$n is not a space rank; nearest: ${near([for (r in Ir.ranks) {name: Ir.rankName(r), v: SPACE_PX[Ir.ranks.indexOf(r)]}], n, false)}';
  }

  public static function offStep(n: Int): String {
    return '$n is not a type step; nearest: ${near([for (i in 0...steps.length) {name: stepName(steps[i]), v: STEP_SIZE[i], line: STEP_LINE[i]}], n, true)}';
  }

  public static function offRadius(n: Int): String {
    return '$n is not a radius; nearest: ${near([for (i in 0...radii.length) {name: radiusName(radii[i]), v: RADIUS_PX[i]}], n, false)}';
  }

  public static function offMotion(n: Int): String {
    return '$n is not a motion; nearest: ${near([for (i in 0...motions.length) {name: motionName(motions[i]), v: MOTION_MS[i]}], n, false)}';
  }

  static function near(all: Array<Dynamic>, n: Int, typed: Bool): String {
    var best: Array<Dynamic> = [];
    for (e in all) {
      var d = e.v > n ? e.v - n : n - e.v;
      best.push({e: e, d: d});
    }
    best.sort((a, b) -> a.d != b.d ? a.d - b.d : a.e.v - b.e.v);
    var two: Array<Dynamic> = [best[0].e, best[1].e];
    two.sort((a, b) -> a.v - b.v);
    return [for (e in two) typed ? '${e.name}(${e.v}/${e.line})' : '${e.name}(${e.v})'].join(", ");
  }

  // Unknown-name refusals list the closed set in ladder order.
  public static function badRank(s: String): String {
    return '"$s" is not a space rank; space ranks: ${[for (r in Ir.ranks) Ir.rankName(r)].join(", ")}';
  }

  public static function badStep(s: String): String {
    return '"$s" is not a type step; type steps: ${[for (t in steps) stepName(t)].join(", ")}';
  }

  public static function badRadius(s: String): String {
    return '"$s" is not a radius; radii: ${[for (r in radii) radiusName(r)].join(", ")}';
  }

  public static function badMotion(s: String): String {
    return '"$s" is not a motion; motions: ${[for (m in motions) motionName(m)].join(", ")}';
  }

  public static function badStroke(s: String): String {
    return '"$s" is not a stroke; strokes: ${[for (k in strokes) strokeName(k)].join(", ")}';
  }

  public static function badElevation(s: String): String {
    return '"$s" is not an elevation; elevations: ${[for (e in elevs) elevName(e)].join(", ")}';
  }

  public static function badMeasure(s: String): String {
    return '"$s" is not a measure; measures: ${[for (m in measures) measureName(m)].join(", ")}';
  }

  public static function badAlign(s: String): String {
    return '"$s" is not an alignment; alignments: ${[for (a in aligns) alignName(a)].join(", ")}';
  }

  public static function badFamily(s: String): String {
    return '"$s" is not a family; families: ${[for (f in families) familyName(f)].join(", ")}';
  }

  public static function badWeight(s: String): String {
    return '"$s" is not a weight; weights: ${[for (w in weights) weightName(w)].join(", ")}';
  }

  public static function badTrack(s: String): String {
    return '"$s" is not a track; tracks: ${[for (t in tracks) trackName(t)].join(", ")}';
  }

  // Hex and ramp forms carry the roles-only law; any other unknown string
  // lists the closed role set.
  public static function badRole(s: String): String {
    if (hexish(s) || rampish(s)) {
      return '"$s" is not a color role; color is roles only — hex and ramps are unrepresentable';
    }
    return '"$s" is not a color role; color roles: ${[for (c in roles) roleName(c)].join(", ")}';
  }

  static function hexish(s: String): Bool {
    return s.length > 0 && s.charAt(0) == "#";
  }

  // <ramp>-<index>: a lowercase word, a dash, digits only.
  static function rampish(s: String): Bool {
    var dash = s.lastIndexOf("-");
    if (dash <= 0 || dash == s.length - 1) return false;
    for (i in 0...dash) {
      var c = StringTools.fastCodeAt(s, i);
      if (c < "a".code || c > "z".code) return false;
    }
    for (i in dash + 1...s.length) {
      var c = StringTools.fastCodeAt(s, i);
      if (c < "0".code || c > "9".code) return false;
    }
    return true;
  }
}
