# Spec: range-style

The design-range axes of the style algebra. Every requirement inherits the
`scale` laws unchanged: values are members of closed enums, token numerics are
private to `kernel/scale/Scale.hx`, and emission contains `var()` references
only.

## ADDED Requirements

### Requirement: Display register on the type ladder

The type ladder SHALL carry three display steps above the chrome register, so
a document can set a hero line at editorial size.

`TypeStep` gains `Ts5`, `Ts6`, `Ts7`, appended after `Ts4` and before the mono
family, preserving ascending ladder order within the sans family.

Token values, added to `ds/tokens.json` under `type.scale`:

| Step | name | size | line | weight |
| --- | --- | --- | --- | --- |
| `Ts5` | `5` | 32 | 40 | 600 |
| `Ts6` | `6` | 48 | 56 | 600 |
| `Ts7` | `7` | 72 | 76 | 600 |

#### Scenario: A display step emits its token reference
- **GIVEN** a node with `step: Some(Ts7)`
- **THEN** `cssOf` emits exactly `font:var(--type-7)`
- **AND** no numeral appears in the emitted declaration

#### Scenario: Display steps are refused in chrome
- **GIVEN** a `ui/` source carrying `Ts5`, `Ts6`, or `Ts7`
- **WHEN** the chrome-neutrality gate reads `ui/`
- **THEN** the gate fails, naming the step and the chrome register
  (`_2 _1 0 1 2 mono_2 mono_1 mono0`)

#### Scenario: The ladder stays closed
- **GIVEN** the integer `48`
- **WHEN** it appears where a type step belongs
- **THEN** the parser refuses with the nearest-token form of `scale`,
  which now includes the display steps

### Requirement: Border

`Style` SHALL carry `border: Option<Border>`, where `Border` is the pair of a
closed stroke width and a `Paint`. A rule and a brutalist frame are the same
property at two ranks.

```haxe
enum Stroke { SkHair; SkThin; SkThick; }
@:structInit class Border { public var w: Stroke; public var p: Paint; }
```

Tokens, added under `stroke`: `hair` = `var(--hairline-w)` (1px, 0.5px at
2dppx), `thin` = `2px`, `thick` = `6px`.

#### Scenario: A border emits width, style, and paint
- **GIVEN** `border: Some({w: SkThick, p: PInk(Ik100)})`
- **THEN** `cssOf` emits exactly
  `border:var(--stroke-thick) solid var(--ink-100)`

#### Scenario: A hairline rule follows the retina token
- **GIVEN** `border: Some({w: SkHair, p: PRole(CrHairline)})`
- **THEN** the emitted width is `var(--stroke-hair)`
- **AND** `--stroke-hair` resolves through `--hairline-w`, so the retina
  media query already in the emitted sheet halves it with no second rule

### Requirement: Elevation

`Style` SHALL carry `shadow: Option<Elev>` over the three blurred elevations
already tokenized plus one hard offset, which is what a brutalist surface
needs and a blurred shadow cannot express.

```haxe
enum Elev { ElSoft; ElMid; ElDeep; ElHard; }
```

`ElSoft|ElMid|ElDeep` map to `--elev-1|2|3`. `ElHard` maps to a new
`elevation.hard` token, `4px 4px 0 0 #141414`.

#### Scenario: Elevation emits a token reference
- **GIVEN** `shadow: Some(ElHard)`
- **THEN** `cssOf` emits exactly `box-shadow:var(--elev-hard)`

### Requirement: Measure

`Style` SHALL carry `measure: Option<Measure>` — the readable column width.
Without it every page is full-bleed, which is the single most template-like
property of the current output.

```haxe
enum Measure { MeNarrow; MeText; MeWide; MeFull; }
```

Tokens under `measure`: `narrow` = `34rem`, `text` = `44rem`,
`wide` = `64rem`, `full` = `none`.

#### Scenario: Measure emits a max-width token
- **GIVEN** `measure: Some(MeText)`
- **THEN** `cssOf` emits exactly `max-width:var(--measure-text)`

#### Scenario: Full is a member, not an absence
- **GIVEN** `measure: Some(MeFull)`
- **THEN** `cssOf` emits `max-width:var(--measure-full)`
- **AND** the token's value is `none`, so full-bleed is a stated choice
  distinguishable from an unset property

### Requirement: Align

`Style` SHALL carry `align: Option<Align>`, which sets both the cross-axis
placement of a stack's children and the text alignment beneath it. One
property, because a centred block whose text is left-aligned is a defect
nobody intends.

```haxe
enum Align { AlStart; AlCenter; AlEnd; }
```

#### Scenario: Align emits both axes
- **GIVEN** `align: Some(AlCenter)`
- **THEN** `cssOf` emits exactly `align-items:center;text-align:center`

#### Scenario: Start and end are writing-mode relative
- **GIVEN** `align: Some(AlEnd)` and a document with `dir="rtl"`
- **THEN** the emitted values are `flex-end` and `right`
- **AND** because the emitted `text-align` is the logical keyword `right`
  only under `ltr`, the emitter SHALL use `start`/`end` logical keywords so
  the Arabic renders mirror the Latin ones without a second document

### Requirement: Family, weight, and tracking

`Style` SHALL carry `family`, `weight`, and `track`, the three typographic
axes a design direction varies independently of size.

```haxe
enum Family { FaSans; FaSerif; FaMono; }
enum Weight { WtLight; WtBook; WtMed; WtBold; WtBlack; }
enum Track  { TkTight; TkFlat; TkWide; }
```

`family` maps to the existing `--type-sans|serif|mono`. `track` maps to the
existing `--track-tight|flat|wide`. `weight` needs new tokens under `weight`:
`light` = 300, `book` = 400, `med` = 500, `bold` = 700, `black` = 900.

#### Scenario: The typographic overrides follow the shorthand
- **GIVEN** a style carrying `step`, `family`, `weight`, and `track`
- **THEN** `cssOf` emits `font:var(--type-N)` **before**
  `font-family`, `font-weight`, and `letter-spacing`
- **BECAUSE** the `font` shorthand resets family and weight, an override
  emitted before it would be silently discarded

#### Scenario: Emission order is fixed and total
- **GIVEN** any two styles with the same set of `Some` fields
- **THEN** their emitted declarations appear in the same order
- **AND** the order is the declared emission order, not alphabetical

### Requirement: Image node

`NodeKind` SHALL gain `NImg(src: String, alt: String)`. A work index without
imagery is not a portfolio, and every target-class reference is image-led.

#### Scenario: An image renders with its alternative text
- **GIVEN** `NImg("/w/signal.jpg", "Signal, identity system")`
- **THEN** the emitted element is `<img>` carrying `src` and `alt`
- **AND** both attribute values are escaped by the emitter's existing `esc`

#### Scenario: Empty alternative text is refused
- **GIVEN** `NImg("/w/signal.jpg", "")`
- **WHEN** gate 2 checks the document
- **THEN** it refuses, path-qualified, naming the node id and the rule that
  an image carries a description

#### Scenario: An image is a styled node like any other
- **GIVEN** an `NImg` with `radius`, `border`, and `measure`
- **THEN** those properties emit exactly as they do on a stack

### Requirement: Grid node

`NodeKind` SHALL gain `NGrid(cols: Cols, gap: SpaceRank, kids)` over a closed
column count. A work grid is the one layout a row-or-column stack cannot
express, and it is the layout every reference uses for its index.

```haxe
enum Cols { C2; C3; C4; C6; }
```

#### Scenario: A grid emits equal tracks and a scale gap
- **GIVEN** `NGrid(C3, Between, kids)`
- **THEN** the emitted style is
  `display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:var(--space-between-groups)`
- **AND** the column count is the only integer in the declaration, sourced
  from the enum rather than authored

#### Scenario: Grid children carry the stack ordering law
- **GIVEN** a grid whose children have `pos` values
- **THEN** they render in the same deterministic order `NStack` produces,
  through the emitter's existing `ordered`

### Requirement: A mode is a total token mapping

A named look SHALL be a token pack that co-varies the typographic, stroke,
radius, and elevation groups together — not a palette override. `Site.themed`
and `Site.pack` already merge packs; this requirement fixes what a pack must
cover to be legal.

#### Scenario: A mode pack is total over the varied groups
- **GIVEN** a mode pack in `ds/modes/`
- **WHEN** the gate merges it over the base tokens
- **THEN** every key it names resolves to an existing base key
- **AND** a key naming no base token fails the gate, so a typo cannot
  silently render as the base look

#### Scenario: Modes differ beyond colour
- **GIVEN** the shipped mode packs
- **WHEN** the gate diffs each against the base pack
- **THEN** each varies at least one non-colour group
- **BECAUSE** a pack that only remaps colour produces a recolouring of one
  page, which is the failure this change exists to remove
