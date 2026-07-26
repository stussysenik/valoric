# Spec: scale-ir (M13)

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are language-independent.
> Depends on: ir-core, valoric-ds. Implementation in a fresh student session —
> never this one.**

Module layout: `kernel/scale.nim` (scale enums, derivations, emission; the
private numeric token tables live here and nowhere else), `kernel/ir.nim`
(gains the style layer: `Style` on `Node`, style parsing, style
serialization), `kernel/tests/`, `kernel/verify_m13.sh`. Headless: zero DOM,
zero renderer knowledge; all bytes flow through `kernel/canonical.nim`;
integers only in all serialized forms. Refusal paths follow ir-core's path
grammar (`root.kids[2].gap`). Token values are normative from
`ds/tokens.json` (valoric-ds Face Law): space micro:2 · inline:4 ·
within-group:8 · group-pad:12 · between-groups:16 · between-sections:32 ·
page:64; type −2:9/12 · −1:11/16 · 0:13/20 · 1:17/24 · 2:23/32 · 3:31/40 ·
4:41/52 · mono−2:9/12 · mono−1:10.5/16 · mono0:12/20; radius s:4 · m:8 ·
l:12 · full:999; motion fast:80 · base:150 · slow:240 (ms).

## Public surface (normative)

```nim
type
  ColorRole* = enum          # semantic aliases ONLY — ramps and hex are unrepresentable
    crSurfaceDesk = "surface-desk", crTextPrimary = "text-primary",
    crGrammar = "grammar", crGrammarSoft = "grammar-soft",
    crGolem = "golem", crGolemSoft = "golem-soft",
    crAlive = "alive", crAliveSoft = "alive-soft",
    crRefusal = "refusal", crRefusalSoft = "refusal-soft"

  TypeStep* = enum           # names ARE tokens.json type keys; two families: sans, mono
    tsM2 = "-2", tsM1 = "-1", ts0 = "0", ts1 = "1", ts2 = "2",
    ts3 = "3", ts4 = "4",
    tsMonoM2 = "mono-2", tsMonoM1 = "mono-1", tsMono0 = "mono0"

  Radius* = enum raS = "s", raM = "m", raL = "l", raFull = "full"
  Motion* = enum moFast = "fast", moBase = "base", moSlow = "slow"

  Style* = object            # uniform property algebra (canon 4); every field optional
    bg*: Option[ColorRole]
    fg*: Option[ColorRole]
    motion*: Option[Motion]
    pad*: Option[SpaceRank]  # SpaceRank from ir-core, unchanged
    radius*: Option[Radius]
    step*: Option[TypeStep]

# ir-core's Node gains exactly one field, on every kind branch: style*: Style

# Composition closure — the ONLY style derivations in the kernel.
# Each is a pure total function enum → enum, saturating at scale endpoints.
func tighter*(r: SpaceRank): SpaceRank   # one rank down; micro stays micro
func looser*(r: SpaceRank): SpaceRank    # one rank up; page stays page
func smaller*(s: TypeStep): TypeStep     # one step down within its family
func larger*(s: TypeStep): TypeStep      # one step up within its family
func soften*(c: ColorRole): ColorRole    # crayon → its -soft; others fixed points

func cssOf*(s: Style): string            # deterministic declarations; var() refs only
```

## ADDED Requirements

### Requirement: The style layer is a closed algebra over Face Law tokens
The public surface above SHALL be implemented exactly: every enum closed, ids
of tokens carried only as enum members, optionality via `Option` — never
sentinels. `Node` (ir-core) gains a `style: Style` field on every kind
branch and nothing else changes in its shape. No public declaration in
`kernel/scale.nim` or the style layer exposes a numeric token value (no
px/ms/hex getters); the numeric tables are private to `kernel/scale.nim` and
reachable only through refusal rendering and `cssOf`. `case` statements over
the scale enums SHALL be exhaustive with no `else` branch.

#### Scenario: Off-scale values do not compile
- **GIVEN** test code assigning `13` to `pad`, a hex string to `fg`, or
  constructing `Style` with any non-enum payload
- **THEN** compilation fails (asserted via `not compiles(...)` in tests)

#### Scenario: Enum names cross-check against ds/tokens.json
- **GIVEN** `ds/tokens.json` exists in the repo
- **WHEN** the gate runs
- **THEN** it asserts: `TypeStep` values equal the `type` key set, `Radius`
  values equal the `radius` key set, `Motion` values equal the `motion`
  duration key set, and `ColorRole` values are a subset of the semantic alias
  key set; when the file is absent it prints
  `NOT PROVEN: scale enum names vs ds/tokens.json (file not present)`

### Requirement: Color is roles only — ramps and hex are unrepresentable
The IR SHALL admit color exclusively as `ColorRole` members — semantic
aliases carrying the four-crayon law (grammar, golem, alive, refusal, their
soft variants, surface-desk, text-primary). No ramp name (`blue-60`,
`paper-20`), no hex literal, and no numeric color form is representable in
any IR field, any serialized form, or any public kernel signature. The
role → concrete value resolution exists only in ds (tokens.json aliases),
never in the kernel.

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
Where a scale enum is expected and a JSON number appears, the parser SHALL
refuse (gate 1) with a message of the exact form
`<path>: <n> is not a <scale-name>; nearest: <token>(<value>), <token>(<value>)`
— the two tokens closest to `<n>` by absolute distance to their normative
numeric values (px for space and radius, size for type steps, ms for motion),
ties resolved toward the smaller token, printed in ascending value order
(type steps print `<name>(<size>/<line>)`). Where an unknown string appears
instead, the refusal SHALL list the closed set:
`<path>: "<s>" is not a <scale-name>; <scale-name>s: <all names, scale order>`.
Never coerce, never round, never default.

#### Scenario: The margin that does not compile
- **GIVEN** input whose third kid is a stack with `"gap":13`
- **WHEN** it is parsed
- **THEN** the result is a gate-1 refusal rendered exactly
  `root.kids[2].gap: 13 is not a space rank; nearest: group-pad(12), between-groups(16)`

#### Scenario: Off-scale type size teaches the ladder
- **GIVEN** input whose second kid carries `"style":{"step":15}`
- **THEN** parse refuses rendered exactly
  `root.kids[1].style.step: 15 is not a type step; nearest: 0(13/20), 1(17/24)`

#### Scenario: Off-scale radius and motion
- **GIVEN** `"style":{"radius":6}` on the root and `"style":{"motion":100}`
  on a button kid `kids[0]`
- **THEN** the radius refusal renders exactly
  `root.style.radius: 6 is not a radius; nearest: s(4), m(8)` and the motion
  refusal renders exactly
  `root.kids[0].style.motion: 100 is not a motion; nearest: fast(80), base(150)`

#### Scenario: Unknown rank name lists the lattice
- **GIVEN** a stack with `"gap":"cozy"`
- **THEN** the refusal message ends
  `"cozy" is not a space rank; space ranks: micro, inline, within-group, group-pad, between-groups, between-sections, page`

### Requirement: Style properties bind per node kind at gate 2
The parser SHALL enforce this applicability table as gate-2 rules — `bg`,
`pad`, `radius`: every node kind; `fg`, `step`: text-bearing kinds only
(`text`, `button`, `input`); `motion`: interactive kinds only (`button`,
`input`). A violation is a gate-2 refusal at the property's path whose
message names the node kind and the kinds that may bear the property.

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
`tighter`, `looser`, `smaller`, `larger`, `soften` SHALL be the only style
derivations in the kernel: each is pure, total over its enum, returns the
same enum, and saturates at scale endpoints (`tighter(micro) == micro`,
`looser(page) == page`, `larger(ts4) == ts4`, `larger(tsMono0) == tsMono0`).
`smaller`/`larger` SHALL stay within the step's family (sans steps never
become mono steps or vice versa). `soften` SHALL map each crayon to its
`-soft` variant and be a fixed point on `-soft`, `surface-desk`, and
`text-primary`. No kernel function performs arithmetic on token values to
produce a style — closure holds by type, not by runtime check.

#### Scenario: Closure under arbitrary composition
- **GIVEN** every enum member and every sequence of derivations up to length 8
  (exhaustive iteration in tests)
- **THEN** every result is a member of the same enum, and family/fixed-point
  laws hold at every intermediate step

#### Scenario: Arithmetic on scales does not compile
- **GIVEN** test code computing `someRank + 1`, `ord(rank) * 2` assigned back
  into a `Style`, or any `int → SpaceRank` conversion in user position
- **THEN** compilation fails (asserted via `not compiles(...)`)

### Requirement: Theme is a total mapping over color roles; the kernel is theme-blind
The light theme SHALL be v0's only theme, realized entirely in ds as the
tokens.json semantic-alias mapping, and it SHALL be total: every `ColorRole`
member resolves to a concrete value there. The kernel and the IR SHALL
contain no theme identifier, no theme parameter, and no conditional on
theme — so a dark theme arrives later as a second total mapping in ds with
zero IR or kernel change.

#### Scenario: Light is total over the roles
- **GIVEN** `ds/tokens.json` exists
- **WHEN** the gate iterates every `ColorRole` member
- **THEN** each name is present as a semantic-alias key with a concrete
  value; when the file is absent the gate prints
  `NOT PROVEN: light-theme totality vs ds/tokens.json (file not present)`

#### Scenario: No theme leaks into the schema
- **GIVEN** the styled golden doc's canonical bytes
- **THEN** they contain no theme name and no resolved color value — grepping
  the serialized form for `#`, `light`, or `dark` finds nothing

### Requirement: Emitted style derives only from token resolution
`cssOf(s)` SHALL emit, deterministically and in `Style`'s sorted key order
(bg, fg, motion, pad, radius, step), only declarations whose values are
custom-property references named from tokens: bg →
`background-color:var(--<role>)` · fg → `color:var(--<role>)` · motion →
`transition-duration:var(--motion-<name>);transition-timing-function:var(--ease)`
· pad → `padding:var(--space-<rank>)` · radius →
`border-radius:var(--radius-<name>)` · step →
`font-size:var(--type-<step>-size);line-height:var(--type-<step>-line);font-weight:var(--type-<step>-weight)`.
Declarations join with `;`; an all-absent `Style` emits the empty string. No
pixel value, no millisecond value, no hex, and no numeric literal outside a
var name appears in the output (canon 13: CSS is an emission target). The run
projection (M11) takes `cssOf` as its only style source — it is consumer, not
subject, of this change.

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
Styled documents SHALL serialize through `kernel/canonical.nim` under
ir-core's shapes with one addition: a node whose `Style` has at least one
present field gains a `"style"` key (in sorted key position) holding an
object with only the present fields, sorted (bg, fg, motion, pad, radius,
step), each value the token's enum name string. An all-absent `Style`
serializes as no `style` key — `"style":{}` is not canonical. Token
references serialize as names, never resolved values; the integers-only law
is inherited unchanged (no float, and no token numeric, exists in any
serialized form). `parseApp(serializeApp(a)) == a` and
`serializeApp(parseApp(b).app) == b` SHALL hold for every valid styled `b`,
and `renderView` SHALL carry the `style` object through unchanged.

#### Scenario: Styled round-trip byte identity
- **GIVEN** generated valid styled apps (property-based, ≥1000 cases: every
  node kind, every applicable prop, every enum member reached)
- **WHEN** each is serialized, parsed, and re-serialized
- **THEN** the two byte sequences are identical

#### Scenario: Empty style is absent, not empty
- **GIVEN** input containing `"style":{}`
- **THEN** parse returns a gate-1 refusal at that path naming the empty style
  object as non-canonical (absent is the canonical form)

### Requirement: Dual-target byte parity for the style layer
Under `nim c` and `nim js`, the committed styled golden doc SHALL produce
byte-identical output for: `serializeApp`, every refusal rendering in this
spec, `renderView`, and the concatenated `cssOf` output of every node's
style.

#### Scenario: Parity on the styled golden doc
- **GIVEN** the committed styled golden app (the ir-core golden counter app
  extended with styles exercising every prop)
- **WHEN** the serialization, refusal, render, and emission fixtures run on
  both targets
- **THEN** the concatenated canonical outputs are byte-identical

### Requirement: Gates print what they did not prove
`kernel/verify_m13.sh` (invoked by root `verify.sh`) SHALL run:
negative-compile tests, enum-vs-tokens cross-checks, every exact refusal
message in this spec, applicability rules, closure properties, theme
totality, emission determinism and literal-freedom, var-name cross-check,
styled round-trip property, empty-style canonicality, and dual-target
parity — and SHALL print explicit `NOT PROVEN:` lines for: dark theme (a
second total mapping in ds; the zero-IR-diff claim untested until it
exists), user-defined scales (registry boundary is future work), UnoCSS
preset registry entry (D2 contested; would consume these tokens), and visual
quality (a human review gate — the scale bounds taste from below; it does
not prove taste).

#### Scenario: The gate can actually fail and is honest when green
- **GIVEN** a test build with one refusal message altered by one byte
- **WHEN** `kernel/verify_m13.sh` runs
- **THEN** it exits non-zero naming the mismatched scenario; on an unaltered
  build it exits zero and its output contains all four `NOT PROVEN:` lines
