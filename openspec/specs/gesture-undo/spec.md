# gesture-undo Specification

## Purpose
TBD - created by archiving change editor. Update Purpose after archive.
## Requirements
### Requirement: Gesture boundaries via Mark events
A `Mark` event SHALL be emitted at pointer-down, starting a gesture group.
All events between `Mark` and the commit `Mark` (pointer-up) SHALL coalesce
into exactly one `Op` per the coalescing law (same writer, same path, gap
<12ms). A drag gesture (pointerdown → N pointermove → pointerup) SHALL
produce one `Op` containing all geometry changes as a single `Set` patch with
the final `x`/`y` values.

#### Scenario: Drag is one reversible op
- **GIVEN** a pointer-down at (100, 100), 30 pointermove samples, and a pointer-up at (148, 172)
- **WHEN** the gesture completes
- **THEN** the ledger tail reads: 1 `pointer` down + 30 `pointer` move + 1 `pointer` up (all `pointer` kind), 1 `struct` carrying the `Set` patch with `old: {x: 100, y: 100}` and `new: {x: 144, y: 168}` (lattice-snapped), 2 `mark` events, exactly one `Op`

### Requirement: Undo applies inverted op
Undo (⌘Z) SHALL call `Ops.applyOp(state, Ops.invert(op))` — the inverted op.
The head SHALL move to the current version's parent, and the canvas SHALL
re-render from the resulting state. Undo after edit SHALL create a sibling
version per the DAG law.

#### Scenario: Undo restores prior state
- **GIVEN** versions A → B (property edit), HEAD at B
- **WHEN** undo runs once
- **THEN** the canvas renders `state(A)`, the version DAG heads at A, and the events file is unchanged

#### Scenario: Edit after undo creates a sibling
- **GIVEN** versions A → B → C, HEAD at C, then undo twice (HEAD at A)
- **WHEN** a new drag commits
- **THEN** a sibling version D exists with parent A, C is untouched, and the canvas renders `state(D)`

### Requirement: Redo applies the original op
Redo (⇧⌘Z) SHALL call `Ops.applyOp(state, op)` where `op` is the most
recently undone op. Redo after a new edit SHALL NOT be possible (the DAG
forked).

#### Scenario: Redo after undo
- **GIVEN** versions A → B, HEAD at B, undone to A
- **WHEN** redo runs once
- **THEN** the canvas renders `state(B)`, HEAD at B

#### Scenario: Redo impossible after new edit
- **GIVEN** versions A → B, undone to A, then a new edit creates sibling C
- **WHEN** redo runs
- **THEN** nothing happens (HEAD at C, B is not a child of C)

### Requirement: No undo stack exists
No stack, list, or array of undo entries SHALL exist in the editor code.
History capacity is unbounded because it is the ledger. Undo/redo correctness
SHALL be tested using DAG reads alone.

#### Scenario: The stack does not exist
- **GIVEN** the editor source tree
- **THEN** no mutable array or list holding ops or snapshots for history exists — undo tests pass using ledger version walk

### Requirement: Mark-gesture is the only coalescing break
A `Mark` event SHALL break the coalescing group. Every gesture (drag, resize,
property commit) SHALL start with `mark`, end with `mark`. Non-gesture events
(programmatic ops, golem proposals) SHALL NOT require `mark` boundaries.

#### Scenario: Programmatic op has no mark
- **GIVEN** a golem proposal that produces one `Op`
- **WHEN** the events are coalesced
- **THEN** the `Op` contains only the `struct` event; no `mark` events are consumed

