# Spec: golem-face

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `golem-proposer`,
> `golem-seam`, `gesture-undo`, `workspace-shell` (the registry), `ship`
> (`sync/Http.hx`, `sync/Valoricd.hx`).

The golem becomes a named act in the workbench. A person types what they want;
the golem proposes document bytes; the two gates dispose; an accepted proposal
is one reversible ledger step through the only mutation path the face has. The
surface is the status strip and one field — no new panel, no new page.

Module layout: `ui/Shell.hx` (command, field, strip, phase value),
`ui/Log.hx` (writer parameter), `sync/Http.hx` + `sync/Valoricd.hx` (relay
route), `kernel/golem/Wire.hx` (the page's wire to the relay).

## ADDED Requirements

### Requirement: The golem is one row in the one registry

`Shell.commands()` SHALL carry a `golem` command (name `Golem`) on every page,
bound to `cmd+g` in `binds`, so the menu item, the palette row, and the chord
all derive from the single entry (the derivation at `ui/Shell.hx:301-328,
371-380`). The ask SHALL be one closed value with exactly three states — no
proposal, waiting on the wire, holding a parsed proposal — and the registry
SHALL derive from it: while waiting, the `golem` row is absent; while a
proposal stands, the rows `golem.keep` (name `Accept`) and `golem.drop`
(name `Reject`) are present and `golem` is absent. No command SHALL render
anywhere while its act would do nothing (D44).

#### Scenario: One entry, three renderings
- **GIVEN** the workbench idle on any page
- **THEN** `Golem` appears in the menu bar, in the palette under an empty query, and dispatches from `cmd+g` — all resolved through `run()` against the same registry row

#### Scenario: The registry follows the phase
- **GIVEN** an ask in flight
- **THEN** `commands()` contains neither `golem` nor `golem.keep`/`golem.drop`
- **GIVEN** a proposal standing
- **THEN** `commands()` contains `golem.keep` and `golem.drop` and not `golem`, and dispatching either performs its act

### Requirement: The prompt is content; the chrome around it is not

The `golem` command SHALL open a field on the palette's block shape (a field in
the toolbar's own geometry, `ui/Shell.hx:1046-1084`): focused on open, Escape
closes it, Enter submits and closes it, and every neighbouring region holds the
pixels it had before open (D68). The field SHALL carry `aria-label` `Golem`
and no placeholder, no helper sentence, no example prompt — the three
questions are answered structurally, and an instruction string is illegal
chrome. What the person types SHALL be exempt from the string law: it is
content, the same standing as text inside a creation, and it is sent to the
provider verbatim.

#### Scenario: Open and close conserve space
- **GIVEN** a box dump of every chrome region
- **WHEN** the golem field is opened and then closed without submitting
- **THEN** a second dump is byte-identical to the first

#### Scenario: No chrome string instructs
- **GIVEN** the golem field open
- **THEN** the audit finds no placeholder attribute, no chrome string over 32 characters, and no second-person or instructional string in the field's block

### Requirement: The ask reaches the provider only through the relay

`sync/Http.hx` SHALL grow one route: `POST /v0/golem`. `valoricd` SHALL relay
the request body verbatim to the pinned provider's endpoint
(`kernel/golem/Provider.hx` `Reg.of`), adding `Authorization` from the
`GOLEM_KEY` environment variable of its own process, and SHALL answer with the
provider's response body verbatim — so `Golem.answer` parses one protocol on
both sides of the relay. Started without `GOLEM_KEY`, the relay SHALL answer
the error shape `Golem.answer` already reads, with a message naming the unset
variable; it SHALL NOT fabricate a provider transcript beyond that declared
fault channel. The route SHALL answer `OPTIONS` preflight and SHALL refuse any
request whose `Origin` is present and not a loopback origin. The face's wire
SHALL be a `Wire` that posts to the relay with no `Authorization` header of
its own. The key SHALL appear in no page byte, document, ledger event,
refusal, log line, or served bundle.

#### Scenario: The body crosses untouched
- **GIVEN** the relay with a canary key configured and a taped upstream wire
- **WHEN** a request body is posted to `/v0/golem`
- **THEN** the upstream receives those bytes exactly, with `Authorization: Bearer <key>`, and the caller receives the upstream's response bytes exactly

#### Scenario: No key is a named fault, not a lie
- **GIVEN** the relay started without `GOLEM_KEY`
- **WHEN** a request is posted
- **THEN** the response parses through `Golem.answer` to a fault whose message names `GOLEM_KEY`, and the face renders a refusal rather than an empty success

#### Scenario: A stranger's origin is refused
- **GIVEN** a request carrying `Origin: https://example.com`
- **THEN** the relay answers 403 and no upstream call occurs

#### Scenario: The key leaks nowhere
- **GIVEN** a session run with a canary key through the relay
- **WHEN** the gate greps the store directory, the served bundle, the compiled ui js, a serialized document, the events log, and `tasks/session.log` for the canary
- **THEN** zero occurrences are found, and an injected occurrence fails the gate

### Requirement: Pending and fault are strip values, and geometry holds still

Between submit and answer the strip's gesture region (`#note`) SHALL show the
value `golem` followed by elapsed seconds to one decimal, rewritten in place
each frame; the string SHALL stay a value (no sentence, ≤32 characters) and no
chrome region's box SHALL change for the duration. A provider fault SHALL
render through the existing `say()` (`ui/Shell.hx:1181-1188`) with its
existing path `golem/<provider>/<fault>` — this spec takes no position on
Q-golem-1 and changes no fault encoding. An answer arriving after the phase
has moved on (a second ask, a reject, a document step) SHALL be discarded
unread.

#### Scenario: Waiting is a value
- **GIVEN** a taped wire that answers on a held-back continuation
- **WHEN** an ask is submitted and frames advance
- **THEN** `#note` reads `golem` plus a monotonically increasing elapsed value, and a box dump before submit equals one taken mid-wait

#### Scenario: A fault is the refusal it already is
- **GIVEN** a taped wire answering `WFault(Time, …)`
- **THEN** the strip renders the refusal whose path is `golem/cerebras/timeout` and the phase returns to idle

#### Scenario: A stale answer is discarded
- **GIVEN** an ask in flight whose continuation is held back
- **WHEN** the proposal phase is abandoned before the answer lands
- **THEN** releasing the continuation changes no state, writes no event, and paints no strip

### Requirement: A proposal faces the two gates before it is seen

Submit SHALL send the person's text together with the current document's
canonical bytes (`Repair.readModel`, `kernel/ir/Repair.hx:77-79`), so one path
serves both a creation and a change to what is on screen. The answered bytes
SHALL be driven through `Repair.parseAsync` with `Golem.ask` as the asker, so
the two-invocation bound, the identical-bytes stop, and the trail order are
the kernel's, unduplicated (`kernel/ir/Repair.hx:52-63`). `RTrail` SHALL
render its last refusal through `say()` and return the phase to idle. `RApp`
SHALL move the phase to holding — nothing is committed, nothing is drawn on
the artboard, and the strip presents the standing proposal as the value
`golem` beside the `Accept` and `Reject` controls.

#### Scenario: The bound is the kernel's
- **GIVEN** a taped wire that never yields parseable bytes
- **WHEN** an ask is driven to exhaustion
- **THEN** exactly the tape's bounded calls occur and the strip shows the trail's last refusal

#### Scenario: A parsed proposal stands without touching the document
- **GIVEN** a taped wire answering a valid document
- **WHEN** the ask completes
- **THEN** the ledger head, the artboard, and the selection are unchanged, and `Accept`/`Reject` render in the strip and dispatch

### Requirement: Accept is one reversible step on the sealed path

`Accept` SHALL apply the held proposal through `Doc.morph` (`ui/Hist.hx:84-86`)
and land it through the existing `into()` seam with act name `golem`, so the
step becomes exactly one `Op` carrying forward and inverse patches
(`ui/Hist.hx:97-110, 183-213`) and undo/redo ride the existing `walk()`
(`ui/Shell.hx:525-526`) with zero new undo code. A remount the grammar refuses
SHALL render through `say()` and leave the proposal standing. `Reject` SHALL
discard the proposal and return the phase to idle. No new symbol SHALL write
the ledger: `Ledger.commit` and `Ops.applyOp` remain referenced from
`ui/Hist.hx` alone, as `verify_editor.sh` already proves.

#### Scenario: Undo returns the pre-accept document
- **GIVEN** an accepted proposal that changed the document
- **WHEN** `edit.undo` dispatches
- **THEN** the canonical serialized document equals its pre-accept bytes, and `edit.redo` restores the accepted ones

#### Scenario: One op, one version
- **GIVEN** the ledger head before accept
- **WHEN** `Accept` dispatches
- **THEN** exactly one version with exactly one op was appended, and its inverse restores the prior snapshot

#### Scenario: The mutation path stays sealed
- **WHEN** the editor gate greps `ui/` for `Ledger.commit` and `Ops.applyOp`
- **THEN** both resolve to `ui/Hist.hx` only

### Requirement: Every verdict is a labeled event, and the op is golem-labeled

`Log.emit` SHALL take an optional writer (default `Human` — today it is
hardcoded, `ui/Log.hx:34`); the accepted step's `Struct` event SHALL carry
writer `Golem`, so `Ops.coalesce`'s existing writer-change rule keeps golem
work from merging into human keystrokes
(`kernel/ops/TestCoalesce.hx:89`). `Accept` SHALL emit an `Accept` event and
`Reject` a `Reject` event, both writer `Human` — the verdict is the person's —
with `p` = `golem/<provider>`, distinguishable from grammar refusals by that
prefix. Both kinds and all three writers already exist
(`kernel/events/EventKind.hx`, `kernel/events/Writer.hx`); no field is added
to any event or op.

#### Scenario: Provenance is free
- **GIVEN** an accepted proposal
- **THEN** the corpus holds an `Accept` event with writer `Human` and a `Struct` event with writer `Golem`, and the event round-trips through `Events` serialization unchanged

#### Scenario: A rejection is a preference, recorded
- **GIVEN** a standing proposal
- **WHEN** `Reject` dispatches
- **THEN** the corpus holds a `Reject` event with writer `Human` and `p` beginning `golem/`, and no ledger version was appended
