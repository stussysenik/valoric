# Spec: creation-palette

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`),
> `typed-scale` (archived).

Chrome marks state; a creation wears colour. These are two vocabularies over
one token file, and the type system keeps them apart. `ColorRole` stays the
chrome's ten semantics. A creation's node names a tone from the ramps
`ds/tokens.json` already defines, and a tone the ramp lacks does not compile.

Module layout: `kernel/scale/Scale.hx` (the `Paint` sum, per-hue tone enums,
`cssOf` emission, wire names), `kernel/ir/Parse.hx` / `Ser.hx` (the one word
each `bg`/`fg` key carries), `ds/verify_ds.sh` (tone-table agreement with
`ds/tokens.json`).

## ADDED Requirements

### Requirement: A paint is a role or a tone, and nothing else
`Style.bg` and `Style.fg` SHALL be `Option<Paint>`, where `Paint` is the closed
sum `PRole | PInk | PPaper | PBlue | PAmber | PGreen | PRed`. Each hue
constructor SHALL carry its own tone enum whose members are exactly the keys
that hue defines in `ds/tokens.json`. No constructor SHALL admit a numeric
literal, a hex string, or a tone its hue does not define.

#### Scenario: An undefined tone is unrepresentable
- **GIVEN** `ds/tokens.json` defines `green` at `10`, `20`, `60`, `70` only
- **WHEN** source names a green at tone `40`
- **THEN** the Haxe compiler refuses the program, and no gate, refusal path, or runtime check exists for the case

#### Scenario: Chrome roles survive untouched
- **GIVEN** any surface that names `CrGrammar`, `CrAlive`, `CrGolem`, `CrRefusal`, or their softs
- **WHEN** this change lands
- **THEN** it compiles unedited and emits the same bytes, because `PRole` wraps the role the code already names

### Requirement: A paint emits a token reference, never a value
`Scale.cssOf` SHALL emit each paint as a `var()` reference to the custom
property `ds/valoric.css` already defines for that ramp key — `PBlue(T40)` as
`var(--blue-40)`, `PRole(CrGrammar)` as `var(--semantic-grammar)`. No numeric
or hex value SHALL appear in Haxe source for any paint.

#### Scenario: The raw-value lint stays green
- **GIVEN** `ds/lint.sh`, which fails on a hex literal or an off-lattice pixel in Haxe source
- **WHEN** it runs over the widened `Scale.hx`
- **THEN** it passes, and the dirty fixture still fails, naming its hex

#### Scenario: Every tone the type admits has a property to reference
- **GIVEN** the per-hue tone enums and `ds/tokens.json`
- **WHEN** the face gate walks every constructible `Paint`
- **THEN** each emits a `var(--…)` name that `ds/valoric.css` defines, with zero unmatched names in either direction

### Requirement: A paint's wire form is its ramp key
Serialization SHALL write a paint as one lowercase word: the ramp key verbatim
(`blue-40`, `paper-0`, `ink-100`) for a tone, and the role's existing spelling
for a `PRole`. Parsing SHALL accept exactly that closed set and refuse any
other word with a path-qualified reason naming the key that carried it. The
role and tone words SHALL NOT collide.

#### Scenario: A tone round-trips byte-identically
- **GIVEN** a document whose node carries `bg: "blue-40"` and `fg: "ink-100"`
- **WHEN** it is parsed and re-serialized on `--interp`, `--js`, and `--cpp`
- **THEN** the bytes are identical to the input on all three targets

#### Scenario: An unknown colour word is refused with its path
- **GIVEN** a document whose node carries `bg: "blue-35"`
- **THEN** gate 1 refuses at that node's `style.bg` path, naming the word it read

#### Scenario: Colourless documents do not move
- **GIVEN** `counter.json`, `kitchen.json`, and the parity golden
- **WHEN** each is parsed and re-serialized after this change
- **THEN** the bytes are identical to the committed fixtures

### Requirement: Chrome may not wear a creation's colour
The workspace chrome SHALL name only `PRole` paints. A gate SHALL prove this
by reading `ui/` source, so the neutral-chrome law is enforced by a check
rather than by prose.

#### Scenario: A toned chrome surface fails the gate
- **GIVEN** a chrome panel whose style names `PBlue(T40)`
- **WHEN** the canvas gate runs
- **THEN** it fails, naming the file and the paint

#### Scenario: The artboard is exempt
- **GIVEN** a document rendered onto the stage with toned nodes
- **WHEN** the same gate runs
- **THEN** it passes, because the paint is document data, not chrome source
