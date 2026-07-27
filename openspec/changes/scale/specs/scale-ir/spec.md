# Spec: scale-ir

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `kernel`, `face`.
> Implementation in a fresh student session — never this one.

Module layout: `kernel/scale/Scale.hx` (package `kernel.scale`: scale enums,
derivations, emission; the private numeric token tables live here and nowhere
else), `kernel/ir/Ir.hx` (gains `Style` on `Node`), `kernel/ir/Parse.hx`
(style parsing and its refusals), `kernel/ir/Ser.hx` (style serialization),
`kernel/tests/TestScale.hx`, `kernel/tests/neg/NegScale*.hx`,
`kernel/verify_scale.sh`. Headless: zero DOM, zero renderer knowledge; all
bytes flow through `kernel/canonical/Canonical.hx`; integers only in all
serialized forms. Refusal paths follow the kernel's path grammar
(`root.kids[2].gap`).

**Normative token values** — read from `ds/tokens.json` at 2026-07-27 and
cross-checked by the gate, never copied into kernel source as literals outside
the private tables:

| scale | members (ascending ladder order) → numeric |
|---|---|
| space | micro 2 · inline 4 · within-group 8 · group-pad 12 · between-groups 16 · between-sections 32 · page 64 |
| radius | s 2 · m 4 · l 6 · full 999 |
| motion | fast 80ms · base 150ms · slow 240ms |
| type (sans) | `_2` 9/12/400 · `_1` 11/16/400 · `0` 13/20/400 · `1` 12/16/500 · `2` 14/20/600 · `3` 18/24/600 · `4` 24/32/600 |
| type (mono) | `mono_2` 9/12/400 · `mono_1` 10/16/400 · `mono0` 12/20/400 |

Type entries read *size/line/weight*. The type ladder is a **role ladder, not
a monotonic size ramp** — step `1` (12px, weight 500) is smaller than step `0`
(13px, weight 400) because `1` is a chrome label weight. `smaller`/`larger`
therefore walk the declared ladder position, never the pixel value; see
`NOTES.md` N2, which asks the user whether that is intended.

## Public surface (normative)

```haxe
package kernel.scale;

import haxe.ds.Option;
import kernel.ir.Ir.SpaceRank;

// Semantic aliases ONLY — ramps and hex are unrepresentable.
enum ColorRole {
  CrSurfaceDesk; CrTextPrimary;
  CrGrammar; CrGrammarSoft;
  CrGolem; CrGolemSoft;
  CrAlive; CrAliveSoft;
  CrRefusal; CrRefusalSoft;
}

// Ladder order ascending, per family. Names map to ds/tokens.json type keys.
enum TypeStep {
  TsM2; TsM1; Ts0; Ts1; Ts2; Ts3; Ts4;      // sans:  _2 _1 0 1 2 3 4
  TsMonoM2; TsMonoM1; TsMono0;              // mono:  mono_2 mono_1 mono0
}

enum Radius { RaS; RaM; RaL; RaFull; }
enum Motion { MoFast; MoBase; MoSlow; }

// Uniform property algebra (canon 4); every field optional via the ADT,
// never via null or a sentinel member.
@:structInit class Style {
  public var bg: Option<ColorRole>;
  public var fg: Option<ColorRole>;
  public var motion: Option<Motion>;
  public var pad: Option<SpaceRank>;
  public var radius: Option<Radius>;
  public var step: Option<TypeStep>;
}

// Composition closure — the ONLY style derivations in the kernel.
// Each is pure and total, enum -> same enum, saturating at ladder ends.
class Scale {
  public static function tighter(r: SpaceRank): SpaceRank;  // micro stays micro
  public static function looser(r: SpaceRank): SpaceRank;   // page stays page
  public static function smaller(s: TypeStep): TypeStep;    // within its family
  public static function larger(s: TypeStep): TypeStep;     // within its family
  public static function soften(c: ColorRole): ColorRole;   // crayon -> -soft

  public static function cssOf(s: Style): String;           // var() refs only

  // Token-name readers follow the kernel's existing reader idiom
  // (Ir.readRank / Ir.readDir): Null on unknown, never a default.
  public static function readRole(s: String): Null<ColorRole>;
  public static function readStep(s: String): Null<TypeStep>;
  public static function readRadius(s: String): Null<Radius>;
  public static function readMotion(s: String): Null<Motion>;
}
```

`Node` (in `kernel/ir/Ir.hx`) gains exactly one field: `style: Style`. Because
`Node` is a `@:structInit class` carrying `k: NodeKind`, the field is declared
once and is structurally present on every kind — the Nim-era requirement to
add it "on every kind branch" is satisfied by construction, with no branch to
forget.

## ADDED Requirements

### Requirement: The style layer is a closed algebra over Face Law tokens

The public surface above SHALL be implemented exactly: every enum closed, token identity carried only as enum members, optionality via `haxe.ds.Option` — never `null`, never a sentinel member. `Node` gains a `style: Style` field and nothing else changes in its shape. No public declaration in `kernel/scale/Scale.hx` exposes a numeric token value (no px/ms/hex getters); the numeric tables are private and reachable only through refusal rendering and `cssOf`. Every `switch` over a scale enum SHALL be exhaustive with no `default` branch.

#### Scenario: Off-scale values do not compile
- **GIVEN** `kernel/tests/neg/NegScaleInt.hx` assigning `13` to `pad`,
  `NegScaleHex.hx` assigning a hex string to `fg`, and `NegScaleNull.hx`
  assigning `null` to any `Style` field
- **WHEN** each is compiled with `haxe --class-path kernel --main
  tests.neg.<X> --interp`
- **THEN** each fails to compile, and the gate asserts the failure names the
  offending type (the kernel's existing `neg_test` mechanism — a negative
  test that compiles is a gate failure)

#### Scenario: Enum names cross-check against ds/tokens.json
- **GIVEN** `ds/tokens.json` exists in the repo
- **WHEN** the gate runs
- **THEN** it asserts: `TypeStep` token names equal the `type.scale` key set,
  `Radius` names equal the `radius` key set, `Motion` names equal the
  `motion` duration key set (`ease` excluded — it is a curve, not a
  duration), and `ColorRole` names are a subset of the `semantic` key set;
  when the file is absent it prints
  `NOT PROVEN: scale enum names vs ds/tokens.json (file not present)`

### Requirement: Color is roles only — ramps and hex are unrepresentable

The IR SHALL admit color exclusively as `ColorRole` members — semantic aliases carrying the four-crayon law (grammar, golem, alive, refusal, their soft variants, surface-desk, text-primary). No ramp name (`blue-60`, `paper-20`), no hex literal, and no numeric color form is representable in any IR field, any serialized form, or any public kernel signature. The role → concrete value resolution exists only in `ds` (the `semantic` aliases in tokens.json), never in the kernel.

#### Scenario: Hex refused with the roles-only law
- **GIVEN** input whose first kid carries `"style":{"fg":"#FF0000"}`
- **WHEN** it is parsed
- **THEN** the result is a gate-1 refusal rendered exactly
  `root.kids[0].style.fg: "#FF0000" is not a color role; color is roles only — hex and ramps are unrepresentable`

#### Scenario: Ramp names refused identically
- **GIVEN** input whose first kid carries `"style":{"bg":"blue-60"}`
- **THEN** parse returns a gate-1 refusal at `root.kids[0].style.bg` rendered
  `"blue-60" is not a color role; color is roles only — hex and ramps are unrepresentable`

### Requirement: Off-scale numbers are refused with nearest-token teaching

Where a scale enum is expected and a JSON number appears, the parser SHALL refuse (gate 1) with a message of the exact form `<path>: <n> is not a <scale-name>; nearest: <token>(<value>), <token>(<value>)` — the two tokens closest to `<n>` by absolute distance to their normative numeric values (px for space and radius, size for type steps, ms for motion), ties resolved toward the smaller value, printed in ascending value order (type steps print `<name>(<size>/<line>)`). Where an unknown string appears instead, the refusal SHALL list the closed set: `<path>: "<s>" is not a <scale-name>; <scale-name>s: <all names, ladder order>`. Never coerce, never round, never default.

#### Scenario: The margin that does not compile
- **GIVEN** input whose third kid is a stack with `"gap":13`
- **WHEN** it is parsed
- **THEN** the result is a gate-1 refusal rendered exactly
  `root.kids[2].gap: 13 is not a space rank; nearest: group-pad(12), between-groups(16)`

#### Scenario: Off-scale type size teaches the ladder
- **GIVEN** input whose second kid carries `"style":{"step":15}`
- **THEN** parse refuses rendered exactly
  `root.kids[1].style.step: 15 is not a type step; nearest: 0(13/20), 2(14/20)`

#### Scenario: Off-scale radius and motion
- **GIVEN** `"style":{"radius":5}` on the root and `"style":{"motion":100}`
  on a button kid `kids[0]`
- **THEN** the radius refusal renders exactly
  `root.style.radius: 5 is not a radius; nearest: m(4), l(6)` and the motion
  refusal renders exactly
  `root.kids[0].style.motion: 100 is not a motion; nearest: fast(80), base(150)`

#### Scenario: Unknown rank name lists the lattice
- **GIVEN** a stack with `"gap":"cozy"`
- **THEN** the refusal message ends
  `"cozy" is not a space rank; space ranks: micro, inline, within-group, group-pad, between-groups, between-sections, page`

### Requirement: Style properties bind per node kind at gate 2

The parser SHALL enforce this applicability table as gate-2 rules — `bg`, `pad`, `radius`: every node kind; `fg`, `step`: text-bearing kinds only (`text`, `button`, `input`); `motion`: interactive kinds only (`button`, `input`). A violation is a gate-2 refusal at the property's path whose message names the node kind and the kinds that may bear the property.

#### Scenario: A stack bears no type
- **GIVEN** a valid-shaped app whose root stack carries `"style":{"step":"1"}`
- **WHEN** it is parsed
- **THEN** the result is a gate-2 refusal rendered exactly
  `root.style.step: a stack bears no type; steps belong to text-bearing nodes (text, button, input)`

#### Scenario: Text does not flip
- **GIVEN** a text kid `kids[1]` carrying `"style":{"motion":"fast"}`
- **THEN** parse returns a gate-2 refusal rendered exactly
  `root.kids[1].style.motion: a text node has no state flips; motion belongs to interactive nodes (button, input)`

### Requirement: Composition closure — derived style stays on-scale by construction

`tighter`, `looser`, `smaller`, `larger`, `soften` SHALL be the only style derivations in the kernel: each pure, total over its enum, returning the same enum, and saturating at ladder ends (`tighter(Micro) == Micro`, `looser(Page) == Page`, `larger(Ts4) == Ts4`, `larger(TsMono0) == TsMono0`, `smaller(TsM2) == TsM2`, `smaller(TsMonoM2) == TsMonoM2`). `smaller`/`larger` SHALL move by declared ladder position within the step's family — sans steps never become mono steps or vice versa, and the traversal is by ladder index, never by comparing pixel values. `soften` SHALL map each crayon to its `-soft` variant and be a fixed point on `-soft`, `surface-desk`, and `text-primary`. No kernel function performs arithmetic on token values to produce a style — closure holds by type, not by runtime check.

#### Scenario: Closure under arbitrary composition
- **GIVEN** every enum member and every sequence of derivations up to length 8
  (exhaustive iteration in tests)
- **THEN** every result is a member of the same enum, and family/fixed-point
  laws hold at every intermediate step

#### Scenario: Arithmetic on scales does not compile
- **GIVEN** `kernel/tests/neg/NegScaleArith.hx` computing an ordinal on a
  scale enum and converting it back (`Type.createEnumIndex` in user position,
  or `cast (i: Int) : SpaceRank`)
- **THEN** it fails to compile under the gate's `neg_test`

### Requirement: Theme is a total mapping over color roles; the kernel is theme-blind

The light theme SHALL be v0's only theme, realized entirely in `ds` as the tokens.json `semantic` alias mapping, and it SHALL be total: every `ColorRole` member resolves to a concrete value there. The kernel and the IR SHALL contain no theme identifier, no theme parameter, and no conditional on theme — so a dark theme arrives later as a second total mapping in `ds` with zero IR or kernel change.

#### Scenario: Light is total over the roles
- **GIVEN** `ds/tokens.json` exists
- **WHEN** the gate iterates every `ColorRole` member
- **THEN** each name is present as a `semantic` key resolving through the
  ramps to a concrete value; when the file is absent the gate prints
  `NOT PROVEN: light-theme totality vs ds/tokens.json (file not present)`

#### Scenario: No theme leaks into the schema
- **GIVEN** the styled golden doc's canonical bytes
- **THEN** they contain no theme name and no resolved color value — grepping
  the serialized form for `#`, `light`, or `dark` finds nothing

### Requirement: Emitted style derives only from token resolution

`cssOf(s)` SHALL emit, deterministically and in `Style`'s sorted key order (bg, fg, motion, pad, radius, step), only declarations whose values are custom-property references named from tokens, matching the names `ds/Emit.hx` actually emits into `ds/valoric.css`:

| field | emitted declaration |
|---|---|
| `bg` | `background-color:var(--semantic-<role>)` |
| `fg` | `color:var(--semantic-<role>)` |
| `motion` | `transition-duration:var(--motion-<name>);transition-timing-function:var(--motion-ease)` |
| `pad` | `padding:var(--space-<rank>)` |
| `radius` | `border-radius:var(--radius-<name>)` |
| `step` | `font:var(--type-<key>)` |

Declarations join with `;`; an all-absent `Style` emits the empty string. No pixel value, no millisecond value, no hex, and no numeric literal outside a var name appears in the output (canon 13: CSS is an emission target). The canvas projection takes `cssOf` as its only style source — it is consumer, not subject, of this change.

#### Scenario: Emission is deterministic and literal-free
- **WHEN** `cssOf` runs twice per fixture over fixtures covering every prop
  and every enum member
- **THEN** outputs are byte-identical per fixture, and the regexes
  `[0-9]+px`, `[0-9]+ms`, `#[0-9a-fA-F]` match nothing

#### Scenario: Emitted var names exist in the ds emission
- **GIVEN** `ds/valoric.css` exists
- **WHEN** the gate collects every var name `cssOf` can emit (exhaustive over
  the enums)
- **THEN** each appears as a custom property in `ds/valoric.css`; when the
  file is absent the gate prints
  `NOT PROVEN: emitted var names vs ds/valoric.css (file not present)`

### Requirement: Canonical serialization carries token names, never resolved values

Styled documents SHALL serialize through `kernel/canonical/Canonical.hx` under the kernel's existing shapes with one addition: a node whose `Style` has at least one `Some` field gains a `"style"` key (in sorted key position) holding an object with only the present fields, sorted (bg, fg, motion, pad, radius, step), each value the token's `ds/tokens.json` key as a string (`"_2"`, `"0"`, `"mono0"`, `"group-pad"`, `"s"`, `"fast"`). A `Style` whose fields are all `None` serializes as no `style` key — `"style":{}` is not canonical. Token references serialize as names, never resolved values; the integers-only law is inherited unchanged. `parse(serialize(a)) == a` and `serialize(parse(b).app) == b` SHALL hold for every valid styled `b`, and the view renderer SHALL carry the `style` object through unchanged.

#### Scenario: Styled round-trip byte identity
- **GIVEN** generated valid styled apps (property-based, ≥1000 cases: every
  node kind, every applicable prop, every enum member reached), produced by
  extending the existing `kernel/tests/Gen.hx`
- **WHEN** each is serialized, parsed, and re-serialized
- **THEN** the two byte sequences are identical

#### Scenario: Empty style is absent, not empty
- **GIVEN** input containing `"style":{}`
- **THEN** parse returns a gate-1 refusal at that path rendered exactly
  `root.style: "style":{} is not canonical; an absent style is the canonical form`

### Requirement: Three-way target parity for the style layer

Under `--interp`, `--js` and `--cpp`, the committed styled golden doc SHALL produce byte-identical output for: serialization, every refusal rendering in this spec, the view render, and the concatenated `cssOf` output of every node's style. This extends the parity the kernel already proves (`kernel/tests/Parity.hx`, golden `parity.txt`) rather than introducing a second mechanism.

#### Scenario: Parity on the styled golden doc
- **GIVEN** the committed styled golden app (`kernel/tests/golden/styled.json`
  — the golden counter app extended with styles exercising every prop)
- **WHEN** the serialization, refusal, render, and emission fixtures run on
  all three targets
- **THEN** the concatenated canonical outputs are byte-identical

### Requirement: Gates print what they did not prove

`kernel/verify_scale.sh` (invoked by root `verify.sh`) SHALL run: negative-compile tests, enum-vs-tokens cross-checks, every exact refusal message in this spec, applicability rules, closure properties, theme totality, emission determinism and literal-freedom, var-name cross-check, styled round-trip property, empty-style canonicality, and three-way parity — and SHALL print explicit `NOT PROVEN:` lines for: dark theme (a second total mapping in `ds`; the zero-IR-diff claim untested until it exists), user-defined scales (registry boundary is future work), UnoCSS preset registry entry (D2 contested; would consume these tokens), and visual quality (a human review gate — the scale bounds taste from below; it does not prove taste).

#### Scenario: The gate can actually fail and is honest when green
- **GIVEN** a test build with one refusal message altered by one byte
- **WHEN** `kernel/verify_scale.sh` runs
- **THEN** it exits non-zero naming the mismatched scenario; on an unaltered
  build it exits zero and its output contains all four `NOT PROVEN:` lines
