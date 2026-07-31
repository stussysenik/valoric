# property-edit Specification

## Purpose
TBD - created by archiving change editor. Update Purpose after archive.
## Requirements
### Requirement: Inspector shows editable fields for selected node
When a node is selected, the inspector panel SHALL project its properties
from the IR schema by type:
- Closed enum → fixed option set (dropdown)
- Integer → numeric stepper (buttons + direct type)
- String → text field
Each field SHALL display the current value from the IR snapshot.

#### Scenario: Inspector shows button properties
- **GIVEN** a selected `NButton` with `label = "Press me"` and `act = AIncr(cellId)`
- **THEN** the inspector shows a text field for `label` containing `"Press me"` and an enum field for `act` showing `Incr` with the target cell

### Requirement: Property edits emit key events, commit as one op
Typing in an inspector field SHALL emit one `key` event (writer `human`) per
keystroke. Commit (Enter or blur) SHALL emit one `struct` event with the
`Set` patch, then `mark`. The keystroke run and its commit SHALL coalesce to
exactly one reversible op.

#### Scenario: Fourteen keystrokes, one op
- **WHEN** 14 `key` events type a new label into a button's text field, then Enter commits
- **THEN** exactly one `Op` exists for the edit, and applying its inverse (`Ops.invert(op)`) restores the prior label byte-identically

### Requirement: Enum properties render as fixed option sets
A property whose IR type is a closed enum SHALL render as a set of labeled
options (radio group or dropdown). Only values that exist in the IR schema
SHALL be offered — the set is closed at compile time.

#### Scenario: Enum dropdown offers only valid options
- **GIVEN** a `SpaceRank` property (enum: `Micro | Inline | Within | GroupPad | Between | Sections | Page`)
- **WHEN** the inspector renders the property field
- **THEN** exactly those seven options are presented, and no free-text entry is accepted

### Requirement: Off-scale property value refuses at commit
A property value outside its closed scale SHALL refuse at commit time. The
field SHALL revert to the current value, the status strip SHALL show one
plain-language refusal sentence, and exactly one `reject` event SHALL be
appended.

#### Scenario: Out-of-range integer refuses
- **GIVEN** a `gap` property accepting `SpaceRank` (integer-backed enum)
- **WHEN** a value outside the enum range is committed
- **THEN** the field reverts to the current value, the refusal surface shows the valid range, and no `Op` exists

### Requirement: Live state survives property edits (morph law)
Editing a node's properties SHALL NOT change its runtime cell values. The
runtime state map (`eval/Rt`) is keyed by stable node identity and held
outside the IR snapshot. After any property edit, every node's live state is
exactly what it was before.

#### Scenario: Counter survives property relabel
- **GIVEN** a running `NButton` with `act = AIncr(cnt)` and the counter cell at 7
- **WHEN** the button's `label` property is edited from `"Press"` to `"Push"`
- **THEN** the counter still reads 7, and pressing the button still increments it to 8

