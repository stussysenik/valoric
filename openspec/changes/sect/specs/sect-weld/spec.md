# Spec: sect-weld — one document joined into another

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`:
> `Ir.App`, `Ir.Parsed`, `Ir.Refusal`, `Parse.check`). Touches
> `kernel/ir/Sect.hx` (new), `kernel/tests/TestSect.hx` (new),
> `kernel/verify_ircore.sh`.

Welding is a pure function over two documents and an index. It returns a
document or a named refusal — never a throw, never a partially merged value —
so every intermediate state of a page under construction is a value the face
can render (D105).

It introduces no type. The result is the existing `Parsed` (`PApp` | `PRefusal`)
and the refusal is the existing `Ir.Refusal` at gate `G2Graph`, because a weld
that collides is a graph-level fault of exactly the kind that enum already
names.

## ADDED Requirements

### Requirement: Weld is total and returns a document or a named refusal
`Sect.weld(host: App, guest: App, at: Int): Parsed` SHALL return `PApp` with a
new document, or `PRefusal` carrying a `Refusal` whose `path` names the
colliding id and whose `msg` states the collision. It SHALL NOT mutate `host`
or `guest`, SHALL NOT throw for any input including an out-of-range `at`, and
SHALL be deterministic: the same two documents and index produce byte-identical
output on C++, JS and eval.

#### Scenario: A clean weld produces a valid document
- **GIVEN** a host with a stack root holding two kids, and a section
- **WHEN** `weld(host, sect, 1)` runs
- **THEN** the result is `PApp`, the guest root is the host root's second kid, and `Parse.check` on the serialized result returns `PApp`

#### Scenario: Neither input is mutated
- **GIVEN** the serialized bytes of both inputs, captured before the call
- **WHEN** `weld` returns
- **THEN** re-serializing both inputs yields the same bytes

#### Scenario: An index outside the range clamps rather than throws
- **GIVEN** a host root with three kids
- **WHEN** `at` is `-1` or `99`
- **THEN** the guest lands first or last respectively, and the result is `PApp`

#### Scenario: Determinism across targets
- **GIVEN** the same weld run under C++, JS and eval
- **THEN** the serialized results are byte-identical, asserted in `parity.txt`

### Requirement: A colliding id is a refusal, never a rename
A cell id, node id or edge destination present in both documents SHALL produce
`PRefusal`. `Sect.weld` SHALL NOT rename, suffix, or namespace anything: a
silent rename breaks the person's own names, and the parametric law holds that
a name is a parameter the person wrote.

#### Scenario: A cell id in both documents is refused by name
- **GIVEN** a host and a section both declaring a cell `proj`
- **THEN** the result is `PRefusal` whose render reads `weld: cell "proj" exists in both`

#### Scenario: A node id in both documents is refused by name
- **GIVEN** a host and a section both declaring a node `say`
- **THEN** the result is `PRefusal` naming the node id, and no document is produced

#### Scenario: Cells and edges union when there is no collision
- **GIVEN** a host with one cell and one edge and a section with two cells and two edges
- **THEN** the result holds three cells and three edges, host entries first, guest entries in their authored order

### Requirement: The welded document passes both gates or the weld is refused
`Sect.weld` SHALL run the result through the same two gates a proposed document
faces, and SHALL return the gate's own refusal unchanged when it fails. There
is no weld-only validity: a document produced by welding is legal exactly when
the same bytes typed by hand would be.

#### Scenario: A section whose edge names a missing cell is refused
- **GIVEN** a section with an edge reading `.txt` and a host lacking any list it can bind to
- **THEN** the result is the gate's refusal, with its original path and message

#### Scenario: The refusal path is the gate's, not invented
- **GIVEN** any weld failing gate 2
- **THEN** the returned `Refusal.gate` is `G2Graph` and its `path` is the one the gate produced

### Requirement: Unwelding is the ledger's job, not a second function
There SHALL be no `unweld`. Removing a section is undoing the op that welded
it, through the existing single mutation path, so one accepted section is one
reversible ledger step and four accepts undo in reverse order.

#### Scenario: One weld is one op
- **GIVEN** a document and an accepted section
- **WHEN** the weld reaches the ledger
- **THEN** exactly one version is appended carrying one op

#### Scenario: Undo removes exactly one section
- **GIVEN** four sections welded in order
- **WHEN** undo runs once
- **THEN** the document's canonical bytes equal those captured after the third weld
