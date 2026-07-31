## ADDED Requirements

### Requirement: Mount starts every cell at its initial value

The first generation SHALL mount. Every cell's value SHALL be its declared `init`. No
prior state SHALL be consulted.

#### Scenario: First generation is a clean mount
- **GIVEN** no running app
- **WHEN** a document is mounted
- **THEN** every cell holds its `init` value and the ledger records a mount event

### Requirement: Remount carries surviving cells forward

A later generation SHALL remount. A cell SHALL keep its current value if and only if its
id is present in both documents AND `Ir.eqTy(oldTy, newTy)` holds. A cell present only
in the new document SHALL start at `init`. A cell present only in the old document SHALL
be dropped. A cell whose id survives but whose type changed SHALL start at `init`; its
old value SHALL NOT be coerced.

#### Scenario: Overlapping state survives
- **GIVEN** a running app whose cell `items` holds three entries and whose cell `txt` holds "buy milk"
- **WHEN** a new document is remounted that still declares `items` and `txt` at the same types
- **THEN** `items` still holds three entries and `txt` still holds "buy milk"

#### Scenario: A new cell starts at init
- **GIVEN** a running app with no cell `notes`
- **WHEN** a new document declaring `notes: TStr` is remounted
- **THEN** `notes` holds `""`

#### Scenario: A dropped cell is gone
- **GIVEN** a running app with cell `draft`
- **WHEN** a new document that does not declare `draft` is remounted
- **THEN** no value for `draft` remains in state

#### Scenario: A retyped cell resets rather than coerces
- **GIVEN** a running app whose cell `count` is `TInt` holding `7`
- **WHEN** a new document declaring `count: TStr` is remounted
- **THEN** `count` holds `""`, not `"7"`, and no coercion occurs

#### Scenario: Structural type identity, not reference identity
- **GIVEN** a cell typed `TRec` whose fields are declared in a different order in the new document
- **WHEN** the document is remounted
- **THEN** `eqTy` reports the types identical and the value survives

### Requirement: A refused morph leaves the running app untouched

The candidate document SHALL pass gate 1 and gate 2 before any state is carried. On
refusal, the running app, its state, and the ledger head SHALL be byte-identical to
their pre-morph values.

#### Scenario: Invalid candidate changes nothing
- **GIVEN** a running app with user-entered state
- **WHEN** a morph is attempted with bytes that fail gate 2
- **THEN** the refusal is returned, the rendered app is unchanged, and every cell holds the value it held before

### Requirement: Morph is one ledger event and one undo

A morph SHALL be committed through `Ops.applyOp`. A single undo SHALL restore both the
previous document and the previous cell values.

#### Scenario: Undo restores document and values together
- **GIVEN** a morph that dropped cell `draft` and reshaped the tree
- **WHEN** the user undoes once
- **THEN** the previous document is head again and `draft` holds the value it held before the morph

### Requirement: Survival is reported, not silent

A morph SHALL return a survival record naming, for the operation, which cell ids
survived, which were added, which were dropped, and which reset on a type change. This
record is a value the interface may render and the gate may assert.

#### Scenario: Survival record is complete
- **GIVEN** a morph where `items` survives, `notes` is added, `draft` is dropped, and `count` is retyped
- **THEN** the returned record lists exactly those four ids under exactly those four outcomes, and their union equals the union of both documents' cell ids
