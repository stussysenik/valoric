# Spec: direct-edit (M12)

> **Language: Nim — PROVISIONAL ON D1 (contested).** A D1 veto re-targets the
> bindings below; every law in this spec is language-independent.
> **Depends on: m10-event-ledger, ir-core, m11-canvas-projection.**

Module layout: `workbench/edit.nim` (selection + gesture state machine +
event emission), `workbench/harness_m12.nim` (latency harness, compiled only
under `-d:m12harness`), `workbench/verify_m12.sh`. M12 adds **no** ledger
record shapes and **no** design tokens: the m10 format and the face-law
tokens are consumed, never extended. All ticks (`t` on events) are injected
from the projection's monotonic frame counter — no wall-clock reads.

## ADDED Requirements

### Requirement: Selection is grammar-visible and replay-recorded
Clicking a node on the canvas SHALL select it (single selection, v0: at most
one node selected). Selection SHALL render in the grammar crayon (blue) per
face-law; selection is view state, **not** IR state — it never appears in a
snapshot. The selecting click SHALL still append a `pointer` event (writer
`human`) through `append(ledger, event)`, so a session replay reproduces the
full input stream (canon 7, 19). Events that mutate no state-tree path SHALL
coalesce to **zero ops** — the ledger remembers the input; the version DAG
records only mutations.

#### Scenario: Selection appends but does not commit
- **GIVEN** an idle canvas at version V
- **WHEN** a node is clicked and nothing else happens
- **THEN** the events file has grown by ≥1 `pointer` record, the version DAG still heads at V, and no new op exists

### Requirement: Drag and resize are lattice-lawful
Dragging a selected node's body SHALL move it; dragging one of its 8 resize
handles SHALL resize it. All committed geometry SHALL lie on the 8u lattice:
pointer coordinates map to IR units via `round(v / 8) * 8`, applied before
any event payload is built — **off-lattice geometry is unrepresentable in
the ledger, so snapping is prevention, never a refusal**. During the
gesture, per-frame visual feedback (the node tracking the pointer) SHALL
render from ephemeral gesture state without waiting for a ledger round-trip;
the ledger write is concurrent with, not prerequisite to, the visible frame.

#### Scenario: Committed geometry is on-lattice
- **GIVEN** any scripted drag or resize ending at arbitrary pixel coordinates (property-based, ≥500 cases)
- **THEN** every geometry value in the committed op's patch is an integer multiple of 8

#### Scenario: Resize handles are complete
- **GIVEN** a selected node
- **WHEN** each of the 8 handles (4 corners, 4 edges) is dragged
- **THEN** each produces the geometrically correct resize, snapped, as one committed op

### Requirement: Every input is a typed event on the one writer path
Each interaction SHALL emit m10-typed events, writer `human`, exclusively
via `append(ledger, event)` — the same call golem and import use; the module
SHALL expose **no other write entry point** (uniform writer discipline). The
mapping is closed:

- pointerdown / pointermove / pointerup → `ek.pointer` (stroke granularity: one event per input sample)
- a keystroke in a property field → `ek.key`
- a committed mutation (gesture release, property commit) → `ek.struct`, payload = the resolved patch (`{path, verb: set, old, new}` per m10)
- gesture/edit completion → `ek.mark`, closing the coalescing run

#### Scenario: A drag is pointer events, one struct, one mark
- **GIVEN** a scripted drag of 30 pointermove samples
- **WHEN** the pointer is released
- **THEN** the ledger tail reads: 1 pointerdown + 30 pointermove + 1 pointerup (`pointer`), 1 `struct` carrying the geometry `set` with correct `old` and `new`, 1 `mark` — all writer `human`, all appended through the single path (asserted by test seam, not inspection)

#### Scenario: No second path exists
- **GIVEN** the public API of `workbench/edit.nim`
- **THEN** a compile-time test proves the only ledger-writing symbol it references is `append` (e.g. the test compiles `edit.nim` against a ledger stub exporting nothing but `append`)

### Requirement: Property edits are typed input, committed as one op
The property panel SHALL project the selected node's properties from the
ir-core schema by type: closed enum → fixed option set, integer → stepper +
numeric field, text → field. Typing SHALL emit one `key` event per
keystroke; commit (Enter or blur) SHALL emit one `struct` event with the
`set` patch, then `mark`. The keystroke run and its commit SHALL coalesce to
exactly one reversible op per the m10 coalescing law (writer/kind/path/gap
rules unchanged — M12 adds only the payload interpretation).

#### Scenario: Fourteen keystrokes, one op
- **GIVEN** 14 `key` events typing a new integer into a property field, then commit
- **THEN** exactly one op exists for the edit, and applying its inverse restores the prior value byte-identically

### Requirement: Undo is a ledger read — no undo stack
Undo SHALL move HEAD to the current version's parent and re-derive state by
fold (or lawful inverse application — m10 guarantees both agree); redo SHALL
move HEAD to the child it came from. Editing after undo creates a sibling
version — branching is emergent, exactly the m10 law; M12 adds no branch UI.
**No stack, list, or array of undoable entries SHALL exist anywhere in M12
code**; history capacity is unbounded because it is the ledger.

#### Scenario: Undo, redo, and the emergent branch
- **GIVEN** edits producing versions A→B→C with HEAD at C
- **WHEN** undo runs twice, redo once, then a new drag commits
- **THEN** HEAD walked C→B→A→B, the drag created sibling D with parent B, C is untouched, and the canvas renders `state(D)`

#### Scenario: The stack does not exist
- **GIVEN** the M12 source tree
- **THEN** `verify_m12.sh` greps it for undo-stack shapes (any mutable seq/array holding ops or snapshots for history) and fails if one exists — undo correctness tests pass using DAG reads alone

### Requirement: Invalid manipulation refuses on the Face Law surface
A manipulation that violates ir-core `validate()` SHALL refuse — at
minimum: (a) resize below the node's schema minimum size, (b) drag placing
a node outside its parent's bounds, (c) property value outside its closed
scale. The refusal is **visible, quiet, with the reason**: the face-law
refusal surface (inline, one plain-language sentence naming what was asked
and why the grammar declines, refusal-soft background, never a modal, never
the word "error"), appearing within the same latency bound as any feedback.
The invalid state SHALL never be committed: no `struct` event, no op, no
version. The refusal itself SHALL append one `reject` event (writer `human`)
through the same path — refusals are corpus, showing where the grammar
pinches (canon 16). Refusal is a first-class outcome: the gesture ends
cleanly, the node rests at its last valid geometry, selection is kept.

#### Scenario: Resize below minimum refuses, ledger stays clean
- **GIVEN** a node with schema minimum 32×32
- **WHEN** a scripted resize drags it toward 16×16 and releases
- **THEN** the node rests at its last valid on-lattice size, the refusal surface shows one sentence containing the minimum, exactly one `reject` event was appended, and the version DAG did not advance

#### Scenario: Off-scale property value refuses at commit
- **GIVEN** a property whose closed scale excludes the typed value
- **WHEN** the edit commits
- **THEN** the field reverts to the current value, the refusal sentence names the scale, and no op exists

### Requirement: Live state survives edits — the morph law
Runtime state of the running projection SHALL survive every M12 edit: state
(e.g. a counter's count, a field's entered text) is keyed by stable node
identity and held outside the folded IR snapshot. Committing an op SHALL
replace the
snapshot without touching the runtime state map; after any M12 edit, every
node's live state is exactly what it was. (M12's gesture set contains no
delete, so no state is ever lawfully discarded in this milestone.)

#### Scenario: The counter survives being moved
- **GIVEN** a running counter node incremented to 7
- **WHEN** the node is dragged to a new lattice position and one of its properties is edited
- **THEN** the counter still reads 7, before and after undo/redo of both edits

### Requirement: Direct manipulation is <100ms — THE GATE THAT CAN KILL
For every scripted interaction step *i*, latency SHALL be measured as
`L_i = t1_i − t0_i`, where `t0_i` = `performance.now()` captured immediately
before the harness dispatches the step's synthetic input event, and `t1_i` =
the timestamp argument of the first `requestAnimationFrame` callback in
which read-back of the rendered projection confirms the step's visible
feedback (node/ghost at expected geometry, rendered property value, or
refusal surface visible — checked by assertion, never assumed).

The harness (`workbench/harness_m12.nim`, `-d:m12harness` builds only) SHALL
run a deterministic scripted session — fixed seed, committed script, canvas
of ≥50 nodes — of exactly **500 interaction steps**: 200 drag-move steps,
150 resize steps, 100 property-edit keystroke/commit steps, 50 refusal
attempts. It SHALL print canonical JSON: `n`, `p50`, `p95`, `max`, and
per-kind p95, in ms.

**The gate: p95 over all 500 steps < 100ms**, release build (`nim js
-d:release -d:m12harness`), Chromium, no CPU throttling, machine noted in
the output. If p95 ≥ 100ms the student SHALL paste the full measured
distribution into NOTES.md, print
`FALSIFIER #5 TRIGGERED: input→feedback p95=<N>ms ≥ 100ms — workbench thesis rework required`,
and **STOP the milestone**: no optimization passes beyond the tasks in this
change, no caching layers not in this spec, no gate relaxation — falsifier
#5 is a teacher/user decision about the thesis, never a student workaround.

#### Scenario: The gate runs and rules
- **GIVEN** a clean release build with the harness flag
- **WHEN** `verify_m12.sh` runs the 500-step session
- **THEN** it prints the distribution JSON and exits 0 iff `p95 < 100`, with the falsifier line on failure

### Requirement: Gates print what they did not prove
`workbench/verify_m12.sh` (invoked by root `verify.sh`) SHALL run: lattice
property, event-mapping scenario, single-path compile test, coalescing
scenarios, undo/branch scenario, no-stack grep, all refusal scenarios,
morph-law scenario, and the 500-step latency gate — and SHALL print explicit
`NOT PROVEN:` lines for: **multi-touch input**, **text-projection
round-trip** (canvas edits reflected in a text projection and back),
**golem proposals through this edit path**, real human (non-scripted) input,
and non-Chromium engines.

#### Scenario: The unproven is printed, not implied
- **GIVEN** a full green run of `verify_m12.sh`
- **WHEN** its output is captured
- **THEN** it contains one `NOT PROVEN:` line for each of: multi-touch, text-projection round-trip, golem proposals, non-scripted input, non-Chromium engines
