package tests;

import haxe.ds.Option;
import kernel.ir.Ir;
import kernel.ir.Ser;
import kernel.ir.Parse;
import kernel.scale.Scale;
import kernel.scale.Scale.Style;

class TestScale {
  static var passed = 0;
  static var failed = 0;

  static function assert(cond: Bool, msg: String) {
    if (cond) passed++ else { Sys.println('FAIL: $msg'); failed++; }
  }

  static function main() {
    closure();
    readers();
    refusals();
    applicability();
    sweep();
    roundTrip();
    emptyStyle();
    goldenStyled();
    goldenTracker();
    emission();
    scenarios();
    crossChecks();

    Sys.println('$passed passed, $failed failed');
    if (failed > 0) throw 'TESTS FAILED ($failed failures)';
  }

  // Every derivation is total, stays in its enum, saturates at ladder ends,
  // and holds its family and fixed-point laws under every composition ≤8.
  static function closure() {
    assert(Scale.tighter(Micro) == Micro, "micro stays micro");
    assert(Scale.looser(Page) == Page, "page stays page");
    assert(Scale.smaller(TsM2) == TsM2, "_2 stays _2");
    assert(Scale.larger(Ts7) == Ts7, "7 stays 7");
    assert(Scale.smaller(TsMonoM2) == TsMonoM2, "mono_2 stays mono_2");
    assert(Scale.larger(TsMono0) == TsMono0, "mono0 stays mono0");
    assert(Scale.soften(CrGrammar) == CrGrammarSoft, "grammar softens");
    assert(Scale.soften(CrGrammarSoft) == CrGrammarSoft, "soft is a fixed point");
    assert(Scale.soften(CrSurfaceDesk) == CrSurfaceDesk, "surface-desk is a fixed point");
    assert(Scale.soften(CrTextPrimary) == CrTextPrimary, "text-primary is a fixed point");

    // exhaustive composition, length ≤ 8, family held at every step
    var held = true;
    for (r in Ir.ranks) {
      for (seq in 0...256) {
        var cur = r;
        for (bit in 0...8) {
          cur = (seq >> bit) & 1 == 0 ? Scale.tighter(cur) : Scale.looser(cur);
          if (Ir.ranks.indexOf(cur) < 0) held = false;
        }
      }
    }
    assert(held, "space closure under 8-deep composition");

    var famHeld = true;
    for (t in Scale.steps) {
      var mono = StringTools.startsWith(Scale.stepName(t), "mono");
      for (seq in 0...256) {
        var cur = t;
        for (bit in 0...8) {
          cur = (seq >> bit) & 1 == 0 ? Scale.smaller(cur) : Scale.larger(cur);
          if (StringTools.startsWith(Scale.stepName(cur), "mono") != mono) famHeld = false;
        }
      }
    }
    assert(famHeld, "type family closed under 8-deep composition");

    var softHeld = true;
    for (c in Scale.roles) {
      var cur = c;
      for (_ in 0...8) {
        cur = Scale.soften(cur);
        if (Scale.roles.indexOf(cur) < 0) softHeld = false;
      }
      if (Scale.soften(cur) != cur) softHeld = false;
    }
    assert(softHeld, "soften reaches a fixed point and stays");
  }

  static function readers() {
    for (c in Scale.roles) assert(Scale.readRole(Scale.roleName(c)) == c, 'role round-trip ${Scale.roleName(c)}');
    for (t in Scale.steps) assert(Scale.readStep(Scale.stepName(t)) == t, 'step round-trip ${Scale.stepName(t)}');
    for (r in Scale.radii) assert(Scale.readRadius(Scale.radiusName(r)) == r, 'radius round-trip ${Scale.radiusName(r)}');
    for (m in Scale.motions) assert(Scale.readMotion(Scale.motionName(m)) == m, 'motion round-trip ${Scale.motionName(m)}');
    assert(Scale.readRole("blue-60") == null, "a ramp is not a role");
    assert(Scale.readStep("8") == null, "an off-ladder step is null");
    assert(Scale.readRadius("xl") == null, "an off-scale radius is null");
    assert(Scale.readMotion("ease") == null, "the curve is not a duration");
    for (s in Scale.strokes) assert(Scale.readStroke(Scale.strokeName(s)) == s, 'stroke round-trip ${Scale.strokeName(s)}');
    for (e in Scale.elevs) assert(Scale.readElev(Scale.elevName(e)) == e, 'elev round-trip ${Scale.elevName(e)}');
    for (m in Scale.measures) assert(Scale.readMeasure(Scale.measureName(m)) == m, 'measure round-trip ${Scale.measureName(m)}');
    for (a in Scale.aligns) assert(Scale.readAlign(Scale.alignName(a)) == a, 'align round-trip ${Scale.alignName(a)}');
    for (f in Scale.families) assert(Scale.readFamily(Scale.familyName(f)) == f, 'family round-trip ${Scale.familyName(f)}');
    for (w in Scale.weights) assert(Scale.readWeight(Scale.weightName(w)) == w, 'weight round-trip ${Scale.weightName(w)}');
    for (t in Scale.tracks) assert(Scale.readTrack(Scale.trackName(t)) == t, 'track round-trip ${Scale.trackName(t)}');
    assert(Scale.readStroke("fat") == null, "off-scale stroke is null");
    assert(Scale.readElev("max") == null, "off-scale elev is null");
    assert(Scale.readMeasure("big") == null, "off-scale measure is null");
    assert(Scale.readAlign("left") == null, "start is the alignment word, not left");
    assert(Scale.readFamily("hand") == null, "off-scale family is null");
    assert(Scale.readWeight("900") == null, "off-scale weight is null");
    assert(Scale.readTrack("loose") == null, "off-scale track is null");
  }

  static function refuse(bytes: String): String {
    return switch Parse.parseApp(bytes) {
      case PApp(_): "ACCEPTED";
      case PRefusal(r): r.render();
    }
  }

  static function gateOf(bytes: String): String {
    return switch Parse.parseApp(bytes) {
      case PApp(_): "ok";
      case PRefusal(r): r.gate == G1Shape ? "g1" : "g2";
    }
  }

  // A minimal valid skeleton: one int cell, no edges, a v-stack root.
  static function doc(kids: String, rootExtra: String = ""): String {
    return '{"cells":[{"id":"count","init":0,"ty":"int"}],"edges":[],'
      + '"root":{"dir":"v","gap":"within-group","id":"col","k":"stack","kids":[$kids]$rootExtra},"v":0}';
  }

  static final T1 = '{"content":"x","id":"t1","k":"text","pos":"a0"}';
  static final T2 = '{"content":"y","id":"t2","k":"text","pos":"aG"}';

  // Every pinned refusal message, byte-exact.
  static function refusals() {
    assert(refuse(doc('{"content":"x","id":"t1","k":"text","pos":"a0","style":{"fg":"#FF0000"}}'))
      == 'root.kids[0].style.fg: "#FF0000" is not a color; color is roles and ramp tones — hex is unrepresentable',
      "hex refused: a creation names tones, never values");
    // A tone the ramp defines is a colour a creation may wear; only a tone the
    // ramp lacks is refused, and it is refused as an unknown word.
    assert(refuse(doc('{"content":"x","id":"t1","k":"text","pos":"a0","style":{"bg":"blue-35"}}'))
      .indexOf('root.kids[0].style.bg: "blue-35" is not a color; colors: ') == 0,
      "a tone outside the ramp is refused, path-qualified");
    assert(refuse(doc('$T1,$T2,{"dir":"h","gap":13,"id":"s1","k":"stack","kids":[],"pos":"az"}'))
      == 'root.kids[2].gap: 13 is not a space rank; nearest: group-pad(12), between-groups(16)',
      "the margin that does not compile");
    assert(refuse(doc('$T1,{"content":"y","id":"t2","k":"text","pos":"aG","style":{"step":15}}'))
      == 'root.kids[1].style.step: 15 is not a type step; nearest: 0(13/20), 2(14/20)',
      "off-scale type size teaches the ladder");
    assert(refuse(doc(T1, ',"style":{"radius":5}'))
      == expectRadius(), "off-scale radius");
    assert(refuse(doc('{"act":{"a":"incr","cell":"count"},"id":"b1","k":"button","label":"+","pos":"a0","style":{"motion":100}}'))
      == 'root.kids[0].style.motion: 100 is not a motion; nearest: fast(80), base(150)',
      "off-scale motion");
    var cozy = '{"cells":[],"edges":[],"root":{"dir":"v","gap":"cozy","id":"col","k":"stack","kids":[]},"v":0}';
    assert(refuse(cozy)
      == 'root.gap: "cozy" is not a space rank; space ranks: micro, inline, within-group, group-pad, between-groups, between-sections, page',
      "unknown rank name lists the lattice");
    assert(refuse(doc(T1, ',"style":{}'))
      == 'root.style: "style":{} is not canonical; an absent style is the canonical form',
      "empty style is not canonical");
    assert(refuse(doc('{"content":"x","id":"t1","k":"text","pos":"a0","style":{"pad":13}}'))
      == 'root.kids[0].style.pad: 13 is not a space rank; nearest: group-pad(12), between-groups(16)',
      "off-scale pad on a style");
  }

  #if skew
  static function expectRadius(): String {
    return 'root.style.radius: 5 is not a radius; nearest: m(4), l(7)';
  }
  #else
  static function expectRadius(): String {
    return 'root.style.radius: 5 is not a radius; nearest: m(4), l(6)';
  }
  #end

  // Gate 2: fg/step bind to text-bearing kinds, motion to interactive kinds.
  static function applicability() {
    var stackStep = doc(T1, ',"style":{"step":"1"}');
    assert(refuse(stackStep)
      == 'root.style.step: a stack bears no type; steps belong to text-bearing nodes (text, button, input)',
      "a stack bears no type");
    assert(gateOf(stackStep) == "g2", "step applicability is gate 2");
    var textFlip = doc('$T1,{"content":"y","id":"t2","k":"text","pos":"aG","style":{"motion":"fast"}}');
    assert(refuse(textFlip)
      == 'root.kids[1].style.motion: a text node has no state flips; motion belongs to interactive nodes (button, input)',
      "text does not flip");
    assert(gateOf(textFlip) == "g2", "motion applicability is gate 2");
    assert(refuse(doc(T1, ',"style":{"fg":"grammar"}'))
      == 'root.style.fg: a stack bears no type; fg belongs to text-bearing nodes (text, button, input)',
      "a stack bears no fg");
  }

  // The allowed combinations all parse: every kind with every applicable prop.
  static function sweep() {
    var frag = [
      "bg" => '"bg":"grammar-soft"', "fg" => '"fg":"text-primary"',
      "motion" => '"motion":"base"', "pad" => '"pad":"micro"',
      "radius" => '"radius":"m"', "step" => '"step":"mono0"',
      "border" => '"border":{"w":"hair","p":"grammar"}',
      "shadow" => '"shadow":"hard"',
      "measure" => '"measure":"text"',
      "align" => '"align":"start"',
      "family" => '"family":"sans"',
      "weight" => '"weight":"book"',
      "track" => '"track":"tight"'
    ];
    var allowed = [
      "stack" => ["bg", "pad", "radius", "border", "shadow", "measure", "align", "family", "weight", "track"],
      "text" => ["bg", "fg", "pad", "radius", "step", "border", "shadow", "measure", "align", "family", "weight", "track"],
      "button" => ["bg", "fg", "motion", "pad", "radius", "step", "border", "shadow", "measure", "align", "family", "weight", "track"],
      "input" => ["bg", "fg", "motion", "pad", "radius", "step", "border", "shadow", "measure", "align", "family", "weight", "track"]
    ];
    for (kind in ["stack", "text", "button", "input"]) {
      for (prop in allowed.get(kind)) {
        var s = ',"style":{${frag.get(prop)}}';
        var kid = switch kind {
          case "stack": '{"dir":"h","gap":"micro","id":"s1","k":"stack","kids":[]$s,"pos":"a0"}';
          case "text": '{"content":"x","id":"t1","k":"text","pos":"a0"$s}';
          case "button": '{"act":{"a":"incr","cell":"count"},"id":"b1","k":"button","label":"+","pos":"a0"$s}';
          default: '{"cell":"txt","id":"i1","k":"input","placeholder":"p","pos":"a0"$s}';
        };
        var cells = '{"id":"count","init":0,"ty":"int"},{"id":"txt","init":"","ty":"str"}';
        var bytes = '{"cells":[$cells],"edges":[],'
          + '"root":{"dir":"v","gap":"within-group","id":"col","k":"stack","kids":[$kid]},"v":0}';
        assert(refuse(bytes) == "ACCEPTED", '$kind bears $prop, got ${refuse(bytes)}');
      }
    }
  }

  // parse(serialize(a)) == a and serialize(parse(b).app) == b over ≥1000
  // generated styled apps.
  static function roundTrip() {
    var g = new Gen(424242);
    var ok = 0;
    for (i in 0...1000) {
      var a = g.app();
      var bytes = Ser.serializeApp(a);
      switch Parse.parseApp(bytes) {
        case PApp(b):
          if (Ser.serializeApp(b) == bytes) ok++
          else Sys.println('FAIL: styled round-trip drifts at case $i');
        case PRefusal(r):
          Sys.println('FAIL: generated styled app refused at case $i: ${r.render()}');
      }
    }
    assert(ok == 1000, 'styled round-trip holds for 1000 cases, got $ok');
  }

  static function emptyStyle() {
    var bare: App = {
      v: 0, cells: [], edges: [],
      root: {id: "t", k: NText("x"), style: {}}
    };
    assert(Ser.serializeApp(bare).indexOf("style") == -1, "an all-None style has no key");
  }

  // The palette's artefact: a document that wears ramp tones and no chrome
  // semantic. If this refuses, a creation cannot have colour of its own.
  static function goldenTracker() {
    var bytes = Ser.serializeApp(Fix.tracker());
    var path = "kernel/corpus/tracker.json";
    switch Parse.parseApp(bytes) {
      case PApp(b): assert(Ser.serializeApp(b) == bytes, "the tracker round-trips byte-identically");
      case PRefusal(r): assert(false, 'the tracker refused: ${r.render()}');
    }
    assert(bytes.indexOf("#") == -1, "no resolved color in the tracker bytes");
    for (w in ["grammar", "golem", "alive", "refusal", "surface-desk", "text-primary"]) {
      assert(bytes.indexOf('"$w"') == -1, 'the tracker wears no chrome semantic ($w)');
    }
    for (w in ["blue-70", "green-60", "amber-20", "red-60", "ink-100", "paper-0"]) {
      assert(bytes.indexOf('"$w"') >= 0, 'the tracker wears $w');
    }
    if (!sys.FileSystem.exists(path)) {
      sys.io.File.saveContent(path, bytes);
      Sys.println('  wrote $path');
    }
    assert(sys.io.File.getContent(path) == bytes, 'the tracker matches $path');
  }

  static function goldenStyled() {
    var bytes = Ser.serializeApp(Fix.styled());
    var path = "kernel/tests/golden/styled.json";
    if (!sys.FileSystem.exists(path)) {
      Sys.println('NOT PROVEN: styled golden vs $path (file not present)');
      return;
    }
    var golden = sys.io.File.getContent(path);
    assert(bytes == golden, 'styled doc matches golden\n  got: $bytes');
    // no theme leaks into the schema
    assert(bytes.indexOf("#") == -1, "no resolved color in the styled bytes");
    assert(bytes.indexOf("light") == -1 && bytes.indexOf("dark") == -1, "no theme name in the styled bytes");
    switch Parse.parseApp(bytes) {
      case PApp(b): assert(Ser.serializeApp(b) == bytes, "styled golden round-trips byte-identically");
      case PRefusal(r): assert(false, 'styled golden refused: ${r.render()}');
    }
  }

  // cssOf: deterministic, sorted key order, var() refs only — no px, no ms,
  // no hex anywhere in any emission.
  static function emission() {
    var full: Style = {
      bg: Some(PRole(CrSurfaceDesk)), fg: Some(PRole(CrTextPrimary)), motion: Some(MoFast),
      pad: Some(GroupPad), radius: Some(RaS), step: Some(Ts0)
    };
    assert(Scale.cssOf(full)
      == "background-color:var(--semantic-surface-desk);color:var(--semantic-text-primary);"
       + "transition-duration:var(--motion-fast);transition-timing-function:var(--motion-ease);"
       + "padding:var(--space-group-pad);border-radius:var(--radius-s);font:var(--type-0)",
      'full style emits in sorted key order, got ${Scale.cssOf(full)}');
    assert(Scale.cssOf(({} : Style)) == "", "an all-absent style emits the empty string");

    // A creation wears a tone; the chrome's ten roles are untouched by it.
    assert(Scale.cssOf({bg: Some(PBlue(Bl40)), fg: Some(PInk(Ik100))})
      == "background-color:var(--blue-40);color:var(--ink-100)",
      'a tone emits its ramp key, got ${Scale.cssOf({bg: Some(PBlue(Bl40)), fg: Some(PInk(Ik100))})}');
    assert(Scale.cssOf({bg: Some(PRole(CrGrammar))}) == "background-color:var(--semantic-grammar)",
      "a role still emits through the semantic layer");

    // The vocabulary is closed and round-trips: one word names one paint, and
    // role words and tone words do not collide.
    var seen = new Map<String, Bool>();
    for (p in Scale.paints) {
      var w = Scale.paintName(p);
      assert(!seen.exists(w), 'paint word $w is used twice');
      seen.set(w, true);
      assert(Std.string(Scale.readPaint(w)) == Std.string(p), 'paint round-trip $w');
    }
    assert(Scale.paints.length == 39, 'the palette is 10 roles + 29 tones, got ${Scale.paints.length}');
    assert(Scale.readPaint("blue-35") == null, "a tone the ramp lacks is not a paint");
    assert(Scale.readPaint("#FF0000") == null, "a hex is not a paint");

    // exhaustive: every member of every enum, twice, literal-free
    var all: Array<String> = [];
    for (c in Scale.roles) all.push(Scale.cssOf({bg: Some(PRole(c))}));
    for (c in Scale.roles) all.push(Scale.cssOf({fg: Some(PRole(c))}));
    for (m in Scale.motions) all.push(Scale.cssOf({motion: Some(m)}));
    for (r in Ir.ranks) all.push(Scale.cssOf({pad: Some(r)}));
    for (r in Scale.radii) all.push(Scale.cssOf({radius: Some(r)}));
    for (t in Scale.steps) all.push(Scale.cssOf({step: Some(t)}));
    for (s in Scale.strokes) all.push(Scale.cssOf({border: Some({w: s, p: PRole(Scale.roles[0])})}));
    for (e in Scale.elevs) all.push(Scale.cssOf({shadow: Some(e)}));
    for (m in Scale.measures) all.push(Scale.cssOf({measure: Some(m)}));
    for (a in Scale.aligns) all.push(Scale.cssOf({align: Some(a)}));
    for (f in Scale.families) all.push(Scale.cssOf({family: Some(f)}));
    for (w in Scale.weights) all.push(Scale.cssOf({weight: Some(w)}));
    for (t in Scale.tracks) all.push(Scale.cssOf({track: Some(t)}));
    var joined = all.join("\n");
    var again = [
      for (c in Scale.roles) Scale.cssOf({bg: Some(PRole(c))})
    ].concat([for (c in Scale.roles) Scale.cssOf({fg: Some(PRole(c))})])
     .concat([for (m in Scale.motions) Scale.cssOf({motion: Some(m)})])
     .concat([for (r in Ir.ranks) Scale.cssOf({pad: Some(r)})])
     .concat([for (r in Scale.radii) Scale.cssOf({radius: Some(r)})])
     .concat([for (t in Scale.steps) Scale.cssOf({step: Some(t)})])
     .concat([for (s in Scale.strokes) Scale.cssOf({border: Some({w: s, p: PRole(Scale.roles[0])})})])
     .concat([for (e in Scale.elevs) Scale.cssOf({shadow: Some(e)})])
     .concat([for (m in Scale.measures) Scale.cssOf({measure: Some(m)})])
     .concat([for (a in Scale.aligns) Scale.cssOf({align: Some(a)})])
     .concat([for (f in Scale.families) Scale.cssOf({family: Some(f)})])
     .concat([for (w in Scale.weights) Scale.cssOf({weight: Some(w)})])
     .concat([for (t in Scale.tracks) Scale.cssOf({track: Some(t)})]).join("\n");
    assert(joined == again, "emission is byte-identical across runs");
    assert(!new EReg("[0-9]+px", "").match(joined), "no pixel value in any emission");
    assert(!new EReg("[0-9]+ms", "").match(joined), "no millisecond value in any emission");
    assert(!new EReg("#[0-9a-fA-F]", "").match(joined), "no hex in any emission");

    // every emitted var name exists in the ds emission
    var css = "ds/valoric.css";
    if (!sys.FileSystem.exists(css)) {
      Sys.println('NOT PROVEN: emitted var names vs $css (file not present)');
      return;
    }
    var sheet = sys.io.File.getContent(css);
    var missing: Array<String> = [];
    var re = new EReg("var\\((--[A-Za-z0-9_-]+)\\)", "");
    var rest = joined;
    while (re.match(rest)) {
      var name = re.matched(1);
      if (sheet.indexOf('$name:') == -1) missing.push(name);
      rest = re.matchedRight();
    }
    assert(missing.length == 0, 'every emitted var exists in ds/valoric.css, missing: ${missing.join(",")}');
  }

  // The declaration each range property emits, byte for byte, and the one
  // ordering constraint the shorthand imposes.
  static function scenarios() {
    inline function css(s: Style) return Scale.cssOf(s);

    assert(css({border: Some({w: SkThick, p: PInk(Ik100)})})
      == "border:var(--stroke-thick) solid var(--ink-100)",
      'a border emits width, style and paint, got ${css({border: Some({w: SkThick, p: PInk(Ik100)})})}');
    // The spec writes this scenario over `PRole(CrHairline)`; ColorRole has no
    // such member (ten roles, and the paint count is asserted at 39), so the
    // stroke half is proven over an existing paint. Recorded in NOTES.
    assert(css({border: Some({w: SkHair, p: PInk(Ik30)})})
      == "border:var(--stroke-hair) solid var(--ink-30)",
      'a hairline rule emits the hair stroke, got ${css({border: Some({w: SkHair, p: PInk(Ik30)})})}');
    assert(css({shadow: Some(ElHard)}) == "box-shadow:var(--elev-hard)", "hard elevation emits its token");
    assert(css({measure: Some(MeText)}) == "max-width:var(--measure-text)", "measure emits a max-width token");
    assert(css({measure: Some(MeFull)}) == "max-width:var(--measure-full)",
      "full is a member, not an absence");
    assert(css({align: Some(AlCenter)}) == "align-items:center;text-align:center",
      'align emits both axes, got ${css({align: Some(AlCenter)})}');
    // start/end are logical, so an RTL document mirrors with no second pass.
    assert(css({align: Some(AlEnd)}) == "align-items:flex-end;text-align:end",
      'end is writing-mode relative, got ${css({align: Some(AlEnd)})}');
    assert(css({align: Some(AlStart)}) == "align-items:flex-start;text-align:start",
      'start is writing-mode relative, got ${css({align: Some(AlStart)})}');
    assert(css({step: Some(Ts7)}) == "font:var(--type-7)", "a display step emits its token reference");
    for (n in ["72", "76"])
      assert(css({step: Some(Ts7)}).indexOf(n) == -1, 'no size numeral in the display declaration ($n)');

    // The font shorthand resets family and weight, so an override emitted
    // before it would be discarded: step precedes all three.
    var typo = css({step: Some(Ts6), family: Some(FaSerif), weight: Some(WtBlack), track: Some(TkTight)});
    assert(typo == "font:var(--type-6);font-family:var(--type-serif);"
                 + "font-weight:var(--weight-black);letter-spacing:var(--track-tight)",
      'the typographic overrides follow the shorthand, got $typo');

    // The hair stroke resolves through the retina token, so the media query
    // already in the sheet halves it with no second rule.
    var css5 = "ds/valoric.css";
    if (!sys.FileSystem.exists(css5)) {
      Sys.println('NOT PROVEN: --stroke-hair resolves through --hairline-w (${css5} not present)');
      return;
    }
    var sheet = sys.io.File.getContent(css5);
    assert(sheet.indexOf("--stroke-hair: var(--hairline-w)") >= 0,
      "--stroke-hair resolves through --hairline-w");
  }

  // Enum names against the live ds/tokens.json, and light-theme totality.
  static function crossChecks() {
    var path = "ds/tokens.json";
    if (!sys.FileSystem.exists(path)) {
      Sys.println("NOT PROVEN: scale enum names vs ds/tokens.json (file not present)");
      Sys.println("NOT PROVEN: light-theme totality vs ds/tokens.json (file not present)");
      return;
    }
    var data: Dynamic = haxe.Json.parse(sys.io.File.getContent(path));

    var typeKeys = Reflect.fields(Reflect.field(Reflect.field(data, "type"), "scale"));
    var stepNames = [for (t in Scale.steps) Scale.stepName(t)];
    typeKeys.sort(Reflect.compare);
    stepNames.sort(Reflect.compare);
    assert(typeKeys.join(",") == stepNames.join(","), 'TypeStep set equality: ds=${typeKeys.join(",")}');

    var radiusKeys = Reflect.fields(Reflect.field(data, "radius"));
    var radiusNames = [for (r in Scale.radii) Scale.radiusName(r)];
    radiusKeys.sort(Reflect.compare);
    radiusNames.sort(Reflect.compare);
    assert(radiusKeys.join(",") == radiusNames.join(","), 'Radius set equality: ds=${radiusKeys.join(",")}');

    // motion durations only: the ease curve is excluded by law
    var motionKeys = [for (k in Reflect.fields(Reflect.field(data, "motion"))) if (k != "ease") k];
    var motionNames = [for (m in Scale.motions) Scale.motionName(m)];
    motionKeys.sort(Reflect.compare);
    motionNames.sort(Reflect.compare);
    assert(motionKeys.join(",") == motionNames.join(","), 'Motion set equality: ds=${motionKeys.join(",")}');

    // ColorRole ⊆ semantic, and light is total: every role resolves through
    // a ramp to a concrete value
    var semantic = Reflect.field(data, "semantic");
    var total = true;
    for (c in Scale.roles) {
      var alias: Null<String> = Reflect.field(semantic, Scale.roleName(c));
      if (alias == null) { total = false; continue; }
      var dash = alias.lastIndexOf("-");
      var ramp = Reflect.field(data, alias.substring(0, dash));
      if (ramp == null || Reflect.field(ramp, alias.substr(dash + 1)) == null) total = false;
    }
    assert(total, "every ColorRole resolves through semantic to a concrete ramp value");

    // Set equality between the tone enums and the ramps themselves: a ramp key
    // added to the design system without a tone (or a tone without a key)
    // fails here, so the type cannot drift from tokens.json.
    var ramps = ["ink", "paper", "blue", "amber", "green", "red"];
    for (r in ramps) {
      var keys = Reflect.fields(Reflect.field(data, r));
      var tones = [for (p in Scale.paints) {
        var v = Scale.paintVar(p);
        if (v.indexOf(r + "-") == 0) v.substr(r.length + 1) else continue;
      }];
      keys.sort(Reflect.compare);
      tones.sort(Reflect.compare);
      assert(keys.join(",") == tones.join(","),
             '$r tone set equality: ds=${keys.join(",")} paints=${tones.join(",")}');
    }

    // Set equality: stroke vs the ds/tokens.json stroke group. The group is
    // named `stroke`; reading `border` here made the leg unreachable.
    if (Reflect.fields(data).indexOf("stroke") >= 0) {
      var borderKeys = Reflect.fields(Reflect.field(data, "stroke"));
      borderKeys.sort(Reflect.compare);
      var strokeNames = [for (s in Scale.strokes) Scale.strokeName(s)];
      strokeNames.sort(Reflect.compare);
      assert(borderKeys.join(",") == strokeNames.join(","),
             'Stroke set equality: ds=${borderKeys.join(",")} batch=${strokeNames.join(",")}');
    }

    if (Reflect.fields(data).indexOf("elevation") >= 0) {
      var elevKeys = Reflect.fields(Reflect.field(data, "elevation"));
      elevKeys.sort(Reflect.compare);
      var elevNames = [for (e in Scale.elevs) Scale.elevName(e)];
      elevNames.sort(Reflect.compare);
      assert(elevKeys.join(",") == elevNames.join(","),
             'Elev set equality: ds=${elevKeys.join(",")} batch=${elevNames.join(",")}');
    }

    if (Reflect.fields(data).indexOf("measure") >= 0) {
      var measureKeys = Reflect.fields(Reflect.field(data, "measure"));
      measureKeys.sort(Reflect.compare);
      var measureNames = [for (m in Scale.measures) Scale.measureName(m)];
      measureNames.sort(Reflect.compare);
      assert(measureKeys.join(",") == measureNames.join(","),
             'Measure set equality: ds=${measureKeys.join(",")} batch=${measureNames.join(",")}');
    }

    if (Reflect.fields(data).indexOf("align") >= 0) {
      var alignKeys = Reflect.fields(Reflect.field(data, "align"));
      alignKeys.sort(Reflect.compare);
      var alignNames = [for (a in Scale.aligns) Scale.alignName(a)];
      alignNames.sort(Reflect.compare);
      assert(alignKeys.join(",") == alignNames.join(","),
             'Align set equality: ds=${alignKeys.join(",")} batch=${alignNames.join(",")}');
    }

    if (Reflect.fields(data).indexOf("family") >= 0) {
      var familyKeys = Reflect.fields(Reflect.field(data, "family"));
      familyKeys.sort(Reflect.compare);
      var familyNames = [for (f in Scale.families) Scale.familyName(f)];
      familyNames.sort(Reflect.compare);
      assert(familyKeys.join(",") == familyNames.join(","),
             'Family set equality: ds=${familyKeys.join(",")} batch=${familyNames.join(",")}');
    }

    if (Reflect.fields(data).indexOf("weight") >= 0) {
      var weightKeys = Reflect.fields(Reflect.field(data, "weight"));
      weightKeys.sort(Reflect.compare);
      var weightNames = [for (w in Scale.weights) Scale.weightName(w)];
      weightNames.sort(Reflect.compare);
      assert(weightKeys.join(",") == weightNames.join(","),
             'Weight set equality: ds=${weightKeys.join(",")} batch=${weightNames.join(",")}');
    }

    if (Reflect.fields(data).indexOf("track") >= 0) {
      var trackKeys = Reflect.fields(Reflect.field(data, "track"));
      trackKeys.sort(Reflect.compare);
      var trackNames = [for (t in Scale.tracks) Scale.trackName(t)];
      trackNames.sort(Reflect.compare);
      assert(trackKeys.join(",") == trackNames.join(","),
             'Track set equality: ds=${trackKeys.join(",")} batch=${trackNames.join(",")}');
    }
  }
}
