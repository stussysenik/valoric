# golem-seam Specification

## Purpose
TBD - created by archiving change editor. Update Purpose after archive.
## Requirements
### Requirement: One mutation path for all writers
The editor SHALL expose exactly one write entry point for IR mutation:
`Ops.applyOp`. All writers (`Human`, `Golem`, `Import`) SHALL submit `Op`
values through this same path. The compiler test SHALL prove that the editor
references no other ledger-writing symbol.

#### Scenario: Single write path compile test
- **GIVEN** the editor module's imports and symbols
- **THEN** a compile-time test proves the only ledger-writing function it calls is `applyOp`

### Requirement: Golem proposes property-grain ops
The Golem SHALL submit `Op` values whose patches are property-grain
`Set`/`Insert`/`Remove` on IR JSON paths — the same structure as human
pointer edits. The Golem SHALL NOT emit raw AST or code strings.

#### Scenario: Golem op is indistinguishable from human op
- **GIVEN** the same pointer gesture (drag from (100,100) to (148, 172))
- **WHEN** the gesture is performed by a human AND by the Golem proposing the same mutation
- **THEN** both produce `Op` values with byte-identical patch arrays (ignoring `id` and `writer` fields)

### Requirement: Repair loop catches invalid Golem proposals
Invalid proposals from the Golem SHALL enter the existing `Repair.hx` budgeted
retry loop: 2 proposer invocations, then the trail of refusals is returned.
The invalid state SHALL NEVER be committed.

#### Scenario: Golem off-scale proposal refused
- **GIVEN** the Golem proposes a `SpaceRank` value outside the closed enum
- **WHEN** `Repair.try(app, op)` is called
- **THEN** the proposal is refused with a `G2` graph refusal, the Golem receives the refusal, the IR snapshot is unchanged, and a `reject` event (writer `Golem`) is appended

### Requirement: Golem reads the model and event history
The Golem SHALL have read access to the current `App` (the head of the
version DAG) and the event history (the events file) for context. This read
access SHALL be a snapshot — the Golem's reads SHALL NOT block concurrent
writes.

#### Scenario: Golem reads current state
- **GIVEN** an IR snapshot at version V
- **WHEN** the Golem reads the model
- **THEN** it receives the byte-identical canonical JSON of `state(V)` and the events appended since genesis

