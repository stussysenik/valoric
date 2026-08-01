# Spec: sect-loop — a page built one ask at a time

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `summon` (`golem-face`:
> the `golem` command and its three phases), `sect-weld`, `sect-corpus`,
> `editor` (the sealed mutation path in `ui/Hist.hx`). Touches `ui/Shell.hx`,
> `golem/Golem.hx`, `ui/tests/TestShell.hx`, `ui/verify_canvas.sh`.

The `golem` command's shape does not change: one registry row, three phases
(idle, waiting, holding), Accept and Reject existing as commands only while a
proposal stands. What changes is the grain. The ask is for a part; the shots
are parts; the accept welds. Four asks build a page, four undos take it apart,
and at no point does a proposal replace work the person already has.

## ADDED Requirements

### Requirement: The ask carries the standing document
The prompt sent to the proposer SHALL include the serialized standing document
and SHALL state that the answer is one section to be added to it, never a
replacement. The shots SHALL be drawn from `kernel/corpus/sect/`, read through
`tests.Parity.corpus()`, never from a hand-written list of paths.

#### Scenario: A section ask names the host
- **GIVEN** a document holding a hero
- **WHEN** `golem` is asked for a pricing band
- **THEN** the request carries the host's bytes and the section shots, asserted offline against a recorded request

#### Scenario: The shot list is derived
- **GIVEN** a new file in `kernel/corpus/sect/`
- **THEN** it appears in the shots with no edit to `golem/Golem.hx`

### Requirement: An accepted proposal is welded, not swapped
On Accept the proposal SHALL be parsed, welded onto the standing document
through `Sect.weld` at the end of the root's kids, and committed as exactly one
op through the existing single mutation path. A weld refusal SHALL render in
the status strip as the kernel's own refusal text and the proposal SHALL stand,
so the person may reject it or ask again.

#### Scenario: Accept appends one version with one op
- **GIVEN** a standing document and a held proposal that welds cleanly
- **WHEN** Accept runs
- **THEN** one version is appended, the section is the last kid of the root, and undo restores the pre-accept canonical bytes

#### Scenario: A colliding proposal refuses without losing the work
- **GIVEN** a held proposal whose node id collides with the standing document
- **WHEN** Accept runs
- **THEN** no version is appended, the strip shows the weld refusal, and the phase is still holding

#### Scenario: Four asks build a page
- **GIVEN** an empty document
- **WHEN** four sections are asked for and accepted in turn
- **THEN** the root holds four kids in ask order and the ledger holds four versions

### Requirement: The page is legible at every step
Every intermediate document SHALL render a frame and SHALL serve. A page
holding one section is a valid creation, not a half-built one, so preview,
code view and the served page are all live from the first accept (D105).

#### Scenario: One section is a servable creation
- **GIVEN** a document holding a single accepted section
- **THEN** the served page renders it and the emitted units build for every registered target

#### Scenario: No phase renders a control that cannot act
- **GIVEN** each of the three phases
- **THEN** every control on screen dispatches a command, asserted by the acting-control gate
