# Spec: console-projection (D36 live projection)

> **Language: Haxe (D1 agreed). Depends on: kernel, ledger, face, canvas
> substrate, workspace shell (all built and gate-green). Citations name entries
> in `DOCS/READINGS.md`. Chrome strings obey the Face Law (CLAUDE.md §Face Law);
> token law is normative exactly as `canvas-projection` states it — every
> dimension, color, font, radius and duration by token, `ds/lint.sh` the gate.**

Cross-change bindings by role — if an exported name differs, bind to the role,
never redefine the value: **Rt** = ir-core's runtime snapshot · **NodeId** =
its stable node identifier · **golden document** = ir-core's committed fixture ·
**Say** = the existing plain-language derivation · **Refusal** = the kernel's
refusal value with its `render()` · **Op** / **ledger append** = `kernel.ops.Op`
and the op-appending path (`editor`'s, per this change's proposal Open Question
2) · **registry** = the single command registry named by `workspace-shell`'s
*Command surfaces are renderings of one registry (D38)*.

**What this surface is.** The console is a **read-write projection of the IR**
(canon 12), with the same status as the artboard and the inspector. It is not a
debug hatch, not a shell, and not a second command implementation. Its entire
vocabulary is the command registry; it adds arguments and answers, and nothing
else.

## ADDED Requirements

### Requirement: A submission is a named registry command, never a second implementation
Every console submission SHALL resolve to exactly one entry in the single
command registry — the same entry that yields that action's shortcut, menu item,
palette entry and undo record (D38). The console SHALL contain no dispatch path
of its own: it produces a resolved `{command, args}` value and hands it to the
registry's dispatch, and a mutation performed anywhere inside the console module
is a defect. A name the console accepts that has no registry entry, and a
registry entry the console cannot reach, are both failures
(READINGS: *VS Code — command IDs as the contract, when-clause contexts*: the
id is the contract shared by menus, palette, bindings and programmatic
invocation; *Alfred / Raycast — palette anatomy, typed extension manifests*:
one surface exposes the whole command set including the unbound long tail).

The registry entry SHALL be data of this shape (Haxe, D1; closed enums per
canon 3 / D52):

```haxe
// closed; what a command does to state, so the ledger rule below is decidable
enum CmdKind { KAct; KRead; }

// closed; an argument's type IS its legal set — an illegal argument is
// unrepresentable rather than coerced
enum ArgType {
  ADevice;            // the devices ds/tokens.json carries
  APage;              // PageKind's constructors
  APart;              // NodeKind's sayable parts
  ANode;              // a NodeId the document carries
  ABool;
}

@:structInit class Arg {
  public var name: String;   // one lexicon word, lowercase
  public var ty: ArgType;
}

// one value the console reports; identical row shape to an inspector row
@:structInit class Row {
  public var name: String;   // noun, ≤32 chars
  public var val: String;    // value, ≤32 chars
}

@:structInit class Cmd {
  public var name: String;         // the one name: shortcut, menu, palette, line
  public var kind: CmdKind;
  public var key: String;          // existing chord field, unchanged
  public var args: Array<Arg>;     // ordered; empty for today's entries
  public var act: Array<String>->Void;      // KAct only
  public var read: Array<String>->Array<Row>; // KRead only
}
```

Every command existing before this change SHALL become a `Cmd` with
`kind: KAct` and `args: []` — no behavior change, one implementation
(`workspace-shell` task 10.1 is the same registry).

#### Scenario: One registry, four renderings
- **GIVEN** the workspace with the console open
- **WHEN** the name of every registry entry is submitted on the console line
- **THEN** each dispatches the same entry the palette lists and the keymap
  binds, and the set of names the console accepts is equal — as a set — to the
  set the palette lists

#### Scenario: The console owns no mutation
- **GIVEN** the console module's source
- **THEN** it contains no assignment to shell or runtime state and no call to
  the evaluator or the ledger; the gate fails naming any such statement

#### Scenario: Exhaustiveness is enforced
- **GIVEN** a `case` over `CmdKind` or `ArgType` missing a branch
- **THEN** compilation fails (canon 3)

### Requirement: A line is parsed by a closed grammar and refused otherwise
Parsing SHALL be a total pure function with no DOM, no clock and no state:

```haxe
enum Parsed {
  POk(cmd: Cmd, args: Array<String>);
  PBad(r: Refusal);
}

static function parse(line: String, reg: Array<Cmd>, rt: Rt): Parsed
```

The grammar is verb-first: the leading words name a registry entry, the
remaining words are its declared arguments in order (READINGS: *Alfred /
Raycast*: grammar is verb-first with arguments after the verb). An argument
SHALL be checked against its `ArgType`'s legal set, which is derived from the
same source the rest of the workspace reads — devices from `ds/tokens.json`,
pages from `PageKind`, parts from `NodeKind` via `Say`, nodes from the document
— never a list written twice. `parse` SHALL return `PBad` for: an unknown name,
the wrong argument count, and an argument outside its set. `PBad` SHALL NOT
dispatch (READINGS: *Origami Studio — patch editor*: typed ports and one wire
per input make illegal connections unrepresentable rather than validated after
the fact).

A refusal is the grammar deciding, and it is the only thing that happens: state
is byte-identical after any number of refused submissions.

#### Scenario: The grammar disposes
- **GIVEN** the golden document
- **WHEN** `Zoom`, `Device`, `Device Widescreen` and `Device Phone Tablet` are
  each submitted
- **THEN** each returns `PBad` — unknown name, wrong count, argument outside
  its set, wrong count — nothing dispatches, and `Ser.serializeApp` of the
  document equals the committed fixture throughout

#### Scenario: Argument sets are derived, never written
- **GIVEN** a device added to `ds/tokens.json`
- **THEN** it is a legal `ADevice` argument with no list edited, and the gate
  fails any `ArgType` whose legal set is a literal in the console module

### Requirement: Reading is a command kind, and it answers in values
A `KRead` command SHALL mutate nothing and return `Array<Row>`. The console
SHALL carry, at minimum, read commands reporting: the current **Selection**,
the **Device**, the **Page**, the value a named part carries, and the measured
**Frame** time. Each returns rows whose `name` is a noun and whose `val` is what
is true right now — the Face Law's second legal string kind, rendered in the
same row block the inspector uses (D40: one definition, many placements;
READINGS: *Notion — block as the universal data type*: one record shape makes
every operation one generic op).

A `KRead` submission SHALL append no ledger op and SHALL leave the document's
canonical bytes unchanged.

#### Scenario: Reading is not writing
- **GIVEN** the golden document at a known ledger head
- **WHEN** every `KRead` command is submitted in turn
- **THEN** the ledger head is unchanged, zero ops were appended, and
  `Ser.serializeApp` equals the committed fixture

#### Scenario: The answer is the same value the panel shows
- **GIVEN** a node selected on the Design page
- **WHEN** `Selection` is submitted
- **THEN** the returned row's value equals the word the inspector shows for the
  same node — one derivation, two renderings — and clearing the selection makes
  the same submission return the creation's own name

### Requirement: Every write is one ledger op
A `KAct` submission that changes document state SHALL append **exactly one**
`Op` to the ledger, with the registry entry's name as the op's name, so it is
undoable, replayable, and visible in history exactly like a canvas edit (D32,
D36; state = fold(ledger)). A console command that changes document state
without an op is a defect and fails the gate.

Undo of a console-caused op SHALL restore the document to byte-identical bytes.
Replaying the ledger SHALL reproduce the same state whether the op originated
on the console, the canvas, a shortcut or the palette — the op records the
command, never the surface (READINGS: *Hot reload split — data reimports live,
code patches under constraint*: reload is dependency-driven re-derivation over
the graph, which is what one op plus one fold already gives).

A `KAct` submission that changes only **session** state (page, panel visibility,
device preset, selection) SHALL append no op — session state is view state, as
`canvas-projection` already established for selection — and SHALL be recorded
nowhere but the statechart configuration.

#### Scenario: A console write is a ledger op
- **GIVEN** the golden document at ledger head H with N ops
- **WHEN** a document-mutating command is submitted on the console
- **THEN** the ledger holds N+1 ops, the new op's name is the registry entry's
  name, and undo returns the document to bytes identical to the fixture

#### Scenario: Surface leaves no trace in the record
- **GIVEN** the same mutating command invoked once from the console and once
  from the palette, against the same starting state
- **THEN** the two resulting ops are byte-identical

#### Scenario: Session changes are not history
- **WHEN** `Logic`, `Phone` and `Preview` are submitted
- **THEN** the ledger op count is unchanged and each surface state changed

### Requirement: Output is values under the Face Law, refusals keep their one home
Every string the console renders SHALL be one of the three legal kinds — a noun,
a value, or a command label on a control — and SHALL be ≤32 characters. The
words `cell`, `edge`, `node`, `slot` and `stack` SHALL NOT appear as visible
text. No second person, no explanation of what the console is for, no roadmap
state, no apology.

Kernel refusal prose keeps its single existing home: `Refusal.render()` goes to
the **status strip** (`#note`), unchanged. The console's own row for a refused
submission SHALL show the submitted line echoed and marked in the refusal
crayon, and nothing else — the console never becomes a second home for prose.

Transcript value rows SHALL be **live**: each row's `val` is re-derived from
current state on every frame the console is active, and a row whose value can no
longer be derived is removed rather than shown stale (Face Law: a value is what
is true *now*; D44: what is displayed is real). The empty console SHALL show its
real structure — title row and entry line, zero transcript rows — never a
sentence about what could be typed.

#### Scenario: The string law is measured
- **WHEN** the audit walks every string the console renders
- **THEN** none exceeds 32 characters, none contains a grammar word, none
  contains second person or instruction, and a fixture row of 33 characters
  makes the audit exit non-zero naming it

#### Scenario: Refusal prose lands in the strip
- **WHEN** a submission is refused by the kernel
- **THEN** the refusal sentence appears in the status strip, the console shows
  the echoed line in the refusal crayon, and no string longer than 32
  characters exists inside the console block

#### Scenario: A displayed value is true
- **GIVEN** a transcript row reporting the device
- **WHEN** the device is changed by any surface
- **THEN** the row reads the new device on the next frame

#### Scenario: Empty is structure
- **GIVEN** a freshly opened console
- **THEN** it renders its title row and entry line with zero transcript rows and
  zero sentences

### Requirement: The console is a block in the tiling algebra
The console SHALL be an instance of the same panel block every other chrome
panel uses — title row, rows, resize separator — with no markup defined a second
time (D40; READINGS: *Notion — block as the universal data type*). It SHALL be
draggable and re-dockable, and every drag SHALL resolve to a split or a snap on
the 8u grid (canon 11) — never a free-form overlap, never a floating window. Its
extent SHALL clamp between `workbench.console.min` and `workbench.console.max`
(ADDED tokens), and every intermediate size SHALL be a `unit`-token multiple.

Every control the console renders SHALL dispatch a registry command id; a
rendered control with no command id fails the gate (D44 made checkable by D38).

#### Scenario: One definition, many placements
- **GIVEN** the console's title row and its transcript rows
- **THEN** both render from the same block definitions the inspector and layers
  panels use; a copy-pasted variant fails the gate

#### Scenario: Docking obeys the algebra
- **WHEN** the console block is dragged to another edge and released
- **THEN** it occupies a whole tiled region whose edges are `unit`-token
  multiples, no region overlaps another, and the dominant region of the active
  page is still the page's largest region

#### Scenario: Every control acts
- **WHEN** the audit walks every control inside the console block
- **THEN** each carries a registry command id, and a control without one fails
  by name

### Requirement: The console is a statechart region that costs zero when inactive
Console visibility and focus SHALL be states in the single application
statechart (D45) — a parallel region beside the page and panel regions — never a
shell boolean. When the console's region is inactive it SHALL have no DOM nodes,
no event listeners and no per-frame cost; opening and closing happen by
transition only.

Line history (previously submitted lines, recalled from the entry line) is
**session** state living in the same machine, bounded, and is not ledger data —
a read leaves no record, so it cannot be recovered from the fold.

#### Scenario: Off-branch costs nothing
- **GIVEN** the console closed
- **THEN** no console DOM node and no console listener exists, and the frame
  loop performs no console work; the gate fails a console boolean declared
  outside the machine

#### Scenario: Focus is configuration
- **WHEN** the console is opened and focus moves to its entry line
- **THEN** the active configuration names the focused state, artboard
  single-key tools do not fire, and closing the console returns focus to the
  region that had it

### Requirement: Names come from the closed lexicon
Every command name, argument name and rendered noun in this surface SHALL come
from the closed lexicon (D53): a single bare-word `rg` query returns exactly the
concept and all its uses. `console` enters the lexicon as one word; Valoric
source SHALL contain no call to the host `console.*` API, so the bare query has
no collision. No synonym for an existing concept may be introduced — a command
that already exists is spoken with its existing name.

#### Scenario: The grep is the test
- **WHEN** `rg -w console` runs over the repo excluding `bin/` and `reference/`
- **THEN** every hit belongs to this surface, and a host `console.` call placed
  in a fixture under `ui/tests/fixtures/` makes the gate exit non-zero naming it

#### Scenario: No synonyms
- **GIVEN** the registry
- **THEN** no two entries name the same action, and the gate fails a new name
  that is not in the lexicon registry

### Requirement: Console tokens are additive
`ds/tokens.json` SHALL ADD `workbench.console.min` and
`workbench.console.max` (dock extent). No existing token value changes;
`ds/verify_ds.sh` stays green and the new tokens resolve to lattice-unit
multiples.

#### Scenario: Tokens gate
- **WHEN** `ds/verify_ds.sh` runs after the change
- **THEN** it exits zero and both new tokens are `unit`-token multiples

### Requirement: The answer arrives within the direct-manipulation wall
Submission to visible answer SHALL complete within one animation frame and the
measured time SHALL be under 100ms (canon 12, Card-Moran-Newell). The measured
number SHALL be written to a stable DOM id and read by the gate, exactly as
first render already is.

#### Scenario: The wall is measured, not asserted
- **WHEN** the gate runs with a headless browser available
- **THEN** it reads the measured submit-to-answer value from the page and fails
  if ≥100ms, printing the number either way

### Requirement: Gates print what they did not prove
The console gate SHALL verify mechanically, each printing pass/fail by name:

1. `ds/lint.sh` over `ui/` exits zero (no raw hex, no off-lattice literal).
2. **Registry parity** — the set of names the console accepts equals the set the
   palette lists, by count and by member.
3. **No second dispatch** — the console module contains no assignment to shell
   or runtime state and no evaluator/ledger call.
4. **Refusal totality** — unknown name, wrong argument count, and out-of-set
   argument each refuse, dispatch nothing, and leave canonical bytes unchanged.
5. **Derived argument sets** — no `ArgType`'s legal set is a literal in the
   console module.
6. **Zero ops per read** — every `KRead` command leaves the ledger head and the
   canonical bytes unchanged.
7. **One op per write** — a document-mutating submission appends exactly one op
   named for its registry entry; undo restores fixture bytes.
8. **Surface-blind ops** — the op from a console invocation is byte-identical to
   the op from the palette invocation of the same command.
9. **String law** — every rendered console string ≤32 chars, no grammar word, no
   second person; a 33-character fixture row fails by name.
10. **Refusal routing** — refusal prose exists only in the status strip.
11. **Live rows** — a transcript value row changes when the state behind it
    changes on another surface.
12. **Block singularity** — console markup originates from the existing block
    definitions; duplicated markup fails.
13. **Every control acts** — each control inside the console carries a registry
    command id.
14. **Inactive cost** — console closed ⇒ zero console DOM nodes, zero listeners,
    zero frame work; a shell boolean outside the machine fails.
15. **Dock algebra** — a dragged-and-released console lands on the 8u grid with
    no overlap, clamped to its tokens.
16. **Lexicon** — `rg -w console` returns only this concept; a host `console.`
    call in a fixture fails by name.
17. **Submit-to-answer <100ms**, read from the page's stable DOM id.

It SHALL print explicit `NOT PROVEN:` lines for: **visual quality — the user's
live review is the gate** · the console's default dock edge and default chord
(both open decisions) · interaction cadence beyond these checks, until the
console/REPL scholar pass lands in `DOCS/READINGS.md`. The gate never runs while
the review port is in use.

#### Scenario: The gate is honest
- **WHEN** the console gate completes
- **THEN** all seventeen mechanical checks print pass/fail with their number,
  and the `NOT PROVEN:` lines name the live review, the two open decisions and
  the missing scholar pass

#### Scenario: Every check is failable
- **GIVEN** a mutated fixture for each mechanical check in turn
- **THEN** the gate exits non-zero naming that check — no check passes
  vacuously
