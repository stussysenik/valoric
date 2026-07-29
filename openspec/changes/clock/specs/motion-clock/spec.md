# Spec: motion-clock

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`),
> `workspace` (`workspace-shell`).

Time is a value in the document, not a service in the runtime. One cell holds
it, the shell advances it, and every surface that shows motion is a read of the
edges that already point at it. The kernel gains one field and no behaviour:
advancing the clock is the pulse it already performs.

Module layout: `kernel/ir/Ir.hx` (the field and its gate-2 check),
`kernel/ir/Ser.hx` / `Parse.hx` (one optional key), `ui/Shell.hx` (the `Play`
command and the frame delta), `ui/Project.hx` (timeline rows, inspector rows).

## ADDED Requirements

### Requirement: A document names its clock or has none
`App` SHALL carry `clock: Null<CellId>`. Serialization SHALL emit the key
`clock` iff it is present, so a document without a clock produces the bytes it
produced before this change. Gate 2 SHALL refuse a `clock` naming a cell that
does not exist, or a cell whose type is not `TInt`, with a path-qualified
reason at `clock`. No other field, node kind, or action is added.

#### Scenario: Existing documents are byte-identical
- **GIVEN** `counter.json`, `kitchen.json`, and the parity golden, none of which names a clock
- **WHEN** each is parsed and re-serialized after this change
- **THEN** the bytes are identical to the committed fixtures and no `clock` key appears

#### Scenario: A clock naming nothing is refused
- **GIVEN** a document whose `clock` names a cell id absent from `cells`
- **THEN** gate 2 refuses with path `clock` and the document does not parse

#### Scenario: A clock of the wrong type is refused
- **GIVEN** a document whose `clock` names a `TStr` cell
- **THEN** gate 2 refuses with path `clock` naming the type it wanted and the one it found

### Requirement: Time is milliseconds, injected by the caller
The clock cell SHALL hold elapsed milliseconds as `VInt`, advanced only by a
delta the caller supplies. The kernel SHALL NOT read a wall clock, a system
timer, or a frame counter — the same prohibition the ledger's logical tick
carries. Advancing the clock SHALL go through `Eval.pulse` with a single cell
write and no new entry point, so slot re-derivation, write refusals, and
snapshot independence are the behaviour already proven.

#### Scenario: The same deltas give the same state
- **GIVEN** a document with a clock and a recorded sequence of deltas
- **WHEN** the sequence is replayed twice from the same initial runtime
- **THEN** the canonical serialized states are byte-identical, on `--interp`, `--js`, and `--cpp`

#### Scenario: The kernel reads no clock
- **GIVEN** the kernel source
- **THEN** no module under `kernel/` references a date, time, or timer API, checked by grep in the gate

### Requirement: Play advances the clock and nothing else
`Play` SHALL write the clock cell only. No other cell may be written by the
passage of time. A document with no clock SHALL have no `Play`: the command is
absent from the toolbar, the menu, the palette, and the shortcut table, because
a rendered control that cannot act fails D44. Stopping SHALL leave the clock at
its current value; `Play` is start/stop and carries no other transport.

#### Scenario: Only the clock moves
- **GIVEN** a document whose clock is `t` and which also holds an unrelated `TInt` cell `count` with no edge from `t`
- **WHEN** `Play` runs for any number of frames
- **THEN** `t` has advanced and `count` holds exactly the value it held before

#### Scenario: No clock, no control
- **GIVEN** the golden counter document, which names no clock
- **THEN** `Play` appears in no toolbar, no menu, no palette listing and no keymap, and the Motion page's transport region draws its structure with the control absent

#### Scenario: Stopping is not resetting
- **GIVEN** a playing document whose clock reads some value
- **WHEN** `Play` is toggled off and on again
- **THEN** the clock resumes from the value it stopped at

### Requirement: Motion-carrying is derived from the edges
A node SHALL be motion-carrying iff an edge sources one of its slots from the
clock cell. The Timeline's track rows and the inspector's motion rows SHALL
both be that list, computed from `App.edges` at render time. Neither surface
may hold its own list, its own flag, or its own node kind.

#### Scenario: A row exists because an edge exists
- **GIVEN** a document with a clock and one node whose `SText` slot is sourced from it
- **THEN** the Timeline draws exactly one track row, named for that node, and the inspector shows that node's clock binding when it is selected

#### Scenario: Removing the edge removes the row
- **GIVEN** the document above
- **WHEN** the edge from the clock is removed
- **THEN** the Timeline draws zero rows with its ruler and track column header intact, and the node is no longer motion-carrying

#### Scenario: The two surfaces cannot disagree
- **GIVEN** any document with a clock
- **THEN** the set of Timeline track rows equals the set of nodes the inspector reports as motion-carrying, asserted over generated documents

### Requirement: The ruler reads the clock
The Timeline's ruler SHALL display the clock cell's value in its own unit
(milliseconds), so the numbers on screen are the value in the document and not
a scale drawn beside it. A document with no clock draws the ruler's structure
with no values.

#### Scenario: The number on screen is the value in the cell
- **GIVEN** a playing document
- **WHEN** the frame is measured at any point
- **THEN** the ruler's leading value equals the clock cell's value in the runtime snapshot

## Bounds

`NOT PROVEN:` frame-exact replay of a playback run. `Ops.coalesce` collapses a
run of writes to one path into one op by design, so folding the ledger restores
the end of a run rather than each frame within it. Nothing here is weaker than
the existing coalescing law; it is named so it is a known bound.

Out of scope by the proposal, and a gate failure if any appears: keyframes,
easing, springs, playback rate, looping, scrubbing, a second clock, and any
motion property stored on a node.
