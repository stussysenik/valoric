# Spec: face-law (valoric-ds)

> Emitter language: Nim — PROVISIONAL ON D1. All laws are language-independent.

## ADDED Requirements

### Requirement: Tokens are closed data with canonical serialization
`ds/tokens.json` SHALL hold exactly these sets (values normative, from the
proven mockup token layer), serialized canonically (sorted keys, no
insignificant whitespace):

- **paper**: 0:#FFFFFF · 10:#FDFCFA · 20:#F7F6F2 · 30:#EFEDE6 · 40:#E8E5DD · 50:#DDD9CE
- **ink**: 100:#1C1B17 · 70:#6E6A60 · 50:#A8A399 · 30:#C9C5BB
- **blue (grammar)**: 10:#F0F5FE · 20:#EAF1FE · 40:#9DC0F9 · 60:#2563EB · 70:#1D4ED8 · 80:#1E3A8A
- **amber (golem)**: 10:#FEF9E7 · 20:#FEF6DC · 40:#F9E08A · 60:#F5C518 · 70:#8A6203
- **green (alive)**: 10:#EAF8F0 · 20:#E5F6EC · 60:#22A559 · 70:#157A3F
- **red (refusal)**: 10:#FCEAE8 · 40:#F2B0A8 · 60:#E23D2E · 70:#B02A1E
- **grid-dot**: #E3E0D7
- **type** (weight size/line, 4px baseline; fonts: sans "IBM Plex Sans",
  mono "IBM Plex Mono", serif "Instrument Serif" — serif is display identity
  only): −2: 400 9/12 · −1: 400 11/16 · 0: 400 13/20 · 1: 500 17/24 ·
  2: 600 23/32 · 3: 600 31/40 · 4: 600 41/52 · mono−2: 400 9/12 ·
  mono−1: 400 10.5/16 · mono0: 400 12/20
- **space** (semantic ranks, lattice-only): micro:2 · inline:4 ·
  within-group:8 · group-pad:12 · between-groups:16 · between-sections:32 ·
  page:64 · unit:8
- **radius**: s:4 · m:8 · l:12 · full:999
- **elevation**: three levels exactly as the mockup's `--elev-1..3`
- **motion**: fast:80ms (state flips — under the 100ms CMN direct-manipulation
  bound) · base:150ms · slow:240ms · ease cubic-bezier(.3,.7,.4,1)
- **focus-ring**: 2px paper-10 + 4px blue-40

#### Scenario: Canonical regeneration
- **WHEN** tokens.json is parsed and re-serialized
- **THEN** bytes are identical

### Requirement: The four-crayon law
Color roles SHALL alias only as: grammar=blue (structure, validity, selection,
focus) · golem=amber (LLM voice ONLY, never elsewhere) · alive=green
(valid/accepted/running) · refusal=red (refusals only — the word "error" and
error semantics are unrepresentable in Valoric's surface). Semantic aliases
(`surface-desk`, `text-primary`, `grammar`, `golem`, `alive`, `refusal`, soft
variants) SHALL exist in tokens.json so consumers never touch ramps directly.

#### Scenario: Aliases stay inside their crayon
- **GIVEN** tokens.json
- **WHEN** `ds/verify_ds.sh` resolves every semantic alias to its ramp
- **THEN** golem aliases point only into amber, refusal only into red, grammar and focus only into blue, alive only into green — any cross-crayon alias fails the gate

### Requirement: Deterministic CSS emission
`ds/emit.nim` SHALL generate `ds/valoric.css` (custom properties only, no
selectors beyond `:root`, header comment naming the generator) such that
re-running the emitter is byte-identical. The generated file is committed;
hand edits to it are a lint failure (regeneration diff must be empty).

#### Scenario: Emission is byte-stable
- **WHEN** `nim r ds/emit.nim` runs twice on a clean tree
- **THEN** `git diff --stat ds/valoric.css` is empty both times

### Requirement: The anti-slop lint gate
`ds/lint.sh` SHALL scan all UI source files (everything outside `ds/tokens.json`,
`ds/valoric.css`, `reference/`) and fail on: (a) raw hex color literals;
(b) any `<number>px` literal not a member of the value set derivable from
tokens.json (sizes, line heights, spaces, radii — membership computed from the
data, never a hardcoded list); (c) `font-size` declarations outside the
emitted file. It SHALL print `NOT PROVEN:` lines for the 3–5-element
composition law and crayon-meaning misuse (human/user review gates).
`ds/verify_ds.sh` runs emission-stability, canonical round-trip, and lint.

#### Scenario: The gate can actually fail
- **GIVEN** a test fixture containing `color:#FF0000` and `margin:13px`
- **WHEN** lint runs against the fixture
- **THEN** it exits non-zero naming both violations with file:line

### Requirement: Workbench grammar constants (consumed by M11+)
tokens.json SHALL carry a `workbench` section — normative numbers, not
layouts: activity rail 48 · status bar 24 · panel title row 32 · side dock
default 280, min 200, max 400 · stage min 480 · all chrome dimensions
multiples of 8 (1px hairlines exempt) · pages (Resolve modality, closed enum
v0): `build | run | history` — a page switch replaces the whole workspace ·
refusal surface: inline, plain-language sentence, refusal-soft background,
never a modal, never the word "error".

#### Scenario: Chrome numbers sit on the lattice
- **GIVEN** the `workbench` section of tokens.json
- **WHEN** `ds/verify_ds.sh` checks each dimension
- **THEN** every value is a multiple of the unit token (1px hairlines exempt) and the page enum is exactly `build | run | history`
