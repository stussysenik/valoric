# Spec: intake

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `grain` (`ui/Grain.hx`,
> `ui/Cuff.hx`), `golem` (`golem/Golem.hx` — the provider seam, built),
> `kernel` (both gates, `Parse`, `Repair`), `ledger`. Self-contained:
> implementable by a model that never saw the originating conversation.

The interview gathers intent through typed rows, accepts images as typed nodes,
and ends in a candidate document that faces the gates before any of it is
written. It is the instrument of `grain` at document scope with no selection
yet — not a second surface, and not a chat.

Module layout: `golem/Intake.hx` (the `Field`/`Answer` types, prompt assembly,
reply parsing — pure), `golem/Golem.hx` (`fields()`), `ui/Intake.hx` (the rows,
the drop target, the ghost, keep/drop), `kernel/ir/Ir.hx` (the asset node kind),
`ui/Shell.hx` (registry entries, the cuff's language line),
`golem/tests/TestIntake.hx`, `ui/tests/TestGhost.hx`, `golem/verify_golem.sh`.

## ADDED Requirements

### Requirement: The interview is a typed form, and its fields are generated per answer
`golem/Intake.hx` SHALL declare the closed field type
`enum FieldKind { FText; FPick(opts: Array<String>); FNum(lo: Int, hi: Int); FDrop; }`
and the record
`typedef Field = { id: String, name: String, kind: FieldKind, val: String }`,
where `name` is a noun of at most 32 characters carrying no second person, no
instruction and no IR vocabulary (Face Law).

`Golem.fields(answered: Array<Field>): Array<Field>` SHALL return the next field
set conditioned on every answer so far and on the project's ledger state, never
from a fixed list. The provider's reply SHALL be parsed by
`Intake.readFields(bytes): Null<Array<Field>>`, which returns `null` on any
reply that is not a legal field set — a malformed field set is refused exactly
as a malformed document is, and costs the user nothing.

Every option in an `FPick` SHALL be a word the closed lexicon already contains,
so the form cannot offer something the grammar cannot express. This is what
closes the capability gap (`DOCS/READINGS.md` § the intent continuum): the
fields that exist are the things that can be said.

The first field set SHALL be obtainable with no network — a fixed opening set of
at most three fields ships in `Intake.first()` — so the surface is operable, and
testable, with no key present.

#### Scenario: A malformed field set is refused, not repaired into existence
- **GIVEN** a provider reply that is valid JSON but is not a legal field set
- **WHEN** `Intake.readFields` runs
- **THEN** it returns `null`, no field renders, the refusal reads in the status strip, and no ledger event is appended

#### Scenario: The form never offers what the grammar cannot say
- **GIVEN** any field set returned by the provider
- **WHEN** every `FPick` option is checked against the lexicon
- **THEN** every option is present in it, and an option that is not present is dropped from the rendered field

#### Scenario: The interview opens with no key
- **GIVEN** no provider key configured
- **WHEN** the interview opens
- **THEN** `Intake.first()`'s fields render and are answerable, and the state strip reads the provider's absence as a value rather than an error

### Requirement: An image is a typed node carrying its intrinsic aspect
`kernel/ir/Ir.hx` SHALL carry an asset node kind holding a content hash, a
declared format from the closed set `{png, jpg, gif}`, and the intrinsic pixel
dimensions as two `Int`s. The bytes live in the store addressed by the hash; the
document holds the reference, never the bytes, so a document stays
human-diffable and byte-stable.

Aspect SHALL be derived from the two dimensions at read time and never stored as
a third field — a stored aspect is a second source for one fact (Update In
Place), and it can disagree with the image.

An asset node SHALL be an ordinary part in every respect: it appears in
`Project.order`, it carries grips and inspector rows (`grain`'s leaf rule), it
is selectable, deletable and duplicable, and it participates in layout by the
same rules as any other node.

`FDrop` fields accept a file drop; the dropped bytes are hashed, stored, and the
field's value becomes the hash. A dropped file whose format is outside the
closed set SHALL be refused with the format named, and nothing is stored.

#### Scenario: An image lands as structure
- **GIVEN** a PNG dropped on an `FDrop` field
- **WHEN** the candidate is kept
- **THEN** the asset node appears in `Project.order`, `Grip.set` returns at least one grip for it, and the inspector renders at least one row

#### Scenario: An unsupported format is refused by name
- **GIVEN** a `.tiff` file dropped on an `FDrop` field
- **WHEN** the drop is handled
- **THEN** the status strip names the format, nothing is written to the store, and no ledger event is appended

#### Scenario: Aspect is derived, never stored
- **GIVEN** any asset node
- **WHEN** the document is serialised
- **THEN** the bytes contain the two dimensions and no aspect field

### Requirement: The lifecycle is one closed enum and it never leaves the artifact dead
Session state SHALL carry `phase: Phase` where
`enum Phase { Ask; Draft; Ghost; Kept; }`, and the surface SHALL render live
content in every one of the four. No phase may render a spinner, a progress
string, or a pending-work sentence in place of the artifact.

In `Draft`, the artifact continues to render and remains editable; the pending
work is reported as a **value in the status strip** (the elapsed milliseconds,
counting) rather than as a modal state. A person may keep working, and any edit
they make during `Draft` is an ordinary ledger op that the candidate is applied
on top of.

`Draft` SHALL run gate 1 (`Parse`), then gate 2 (the graph type-check), then the
face lint, in that order, and SHALL retry within the existing `Repair` bound of
at most two attempts. A candidate failing after the bound SHALL return to `Ask`
with the path-qualified error rendered, and SHALL record a refusal event
carrying the failing path — refusals are the corpus signal (canon 16), and a
refused proposal is unbillable (canon 15).

#### Scenario: The artifact stays live while a proposal is in flight
- **GIVEN** the phase is `Draft`
- **WHEN** a button in the running artifact is pressed
- **THEN** it responds through `Eval.press` exactly as in `Ask`, and the document bytes reflect the press

#### Scenario: A failed proposal is free and named
- **GIVEN** a provider reply failing gate 2 on both attempts
- **WHEN** the bound is exhausted
- **THEN** the phase returns to `Ask`, the failing path renders, a refusal event is appended, and no proposal event is appended

#### Scenario: No spinner exists anywhere
- **GIVEN** the surface in each of the four phases
- **WHEN** the rendered strings are collected
- **THEN** the strings `Thinking`, `Loading`, `Generating`, `Please wait` appear zero times, and no element carries a spinner class

### Requirement: The candidate is a ghost before it is a fact, and it is kept per node
In `Ghost`, the candidate SHALL render over the live artifact in the overlay
layer, marked as pending by the pending role in the palette — one role, no new
colour — and SHALL write nothing to the ledger.

Every part of the ghost SHALL carry two controls, `Keep` and `Drop`, and a
document-level `Keep All`. Keeping a part writes exactly that part's ops;
dropping it writes nothing. A proposal that is partly right is therefore kept
partly, which is the regeneration-roulette failure closed at the interaction
layer rather than mitigated by a better model.

Keeping SHALL go through the one seam every move goes through — the pure rule
names the new document, `morph` runs both gates and carries running state over,
and `into` records the step — so a kept proposal is indistinguishable in the
ledger from a hand edit, except for its provenance label. **Provenance is
free**: every op carries whether it came from a hand or the golem (D46), and the
gate asserts a kept ghost's ops carry the golem label.

Dropping the whole ghost SHALL leave the document byte-identical to before the
proposal.

#### Scenario: A ghost costs nothing until it is kept
- **GIVEN** a candidate rendered in `Ghost`
- **WHEN** the whole ghost is dropped
- **THEN** `Ser.serializeApp` returns the bytes it returned before `Draft`, and the ledger version has not advanced

#### Scenario: Partial keep writes only what was kept
- **GIVEN** a candidate of four parts with two kept
- **WHEN** the keeps commit
- **THEN** the document holds exactly those two parts' ops, and the ledger version has advanced by the number of ops those two parts required

#### Scenario: Provenance is on the op, not in a log
- **GIVEN** a kept ghost
- **WHEN** the ledger is read
- **THEN** every op from the keep carries the golem label, and every op from a hand edit in the same session carries the hand label

### Requirement: An answer stays live, and re-asking forks rather than destroys
Every answered field SHALL remain editable after the candidate is kept, rendered
as ordinary inspector rows on the intake record. Editing an answer SHALL re-run
the proposal **from that point in the ledger**, producing a new branch whose
parent is the version the answer was first given at.

This is the mechanism Kittl's frozen `Prompt Details` string lacks, and it needs
no new engine: the ledger is already a version DAG with branch emergence proven
(`ledger_dag`), so re-asking is a fold from a prior version, not a feature.

The prior branch SHALL remain reachable, and the history surface SHALL show both
as siblings. No re-ask may destroy a version that a person could return to.

#### Scenario: Re-asking branches
- **GIVEN** a kept candidate at version `v`, produced from an answer given at version `u`
- **WHEN** that answer is edited and the proposal re-runs
- **THEN** a new version descends from `u`, `state(v)` still returns the prior bytes, and both versions are reachable

### Requirement: The language line is the same organ at a selection
The cuff SHALL carry one text control that takes a sentence and proposes at the
**current grain**, using the same `Draft → Ghost → Kept` lifecycle and the same
gates. At `GProp` the proposal may write one property; at `GNode` one node; at
`GTree` the subtree; at `GDoc` the document. A proposal that reaches beyond the
current grain SHALL be refused with the reaching path named, before the gates
run.

This is D86's nLPCLI: the natural-language command line and the interview are
one organ at two scopes, and there is exactly one implementation. A second
prompt surface anywhere in the tree is a defect.

The line SHALL be reachable by shortcut from the registry like any other
command, and SHALL be empty on open — an intent is never pre-filled.

#### Scenario: A proposal cannot exceed its grain
- **GIVEN** `grain = GNode` with a button selected, and a proposal touching the button's parent
- **WHEN** the candidate is checked
- **THEN** it is refused with the parent's path named, no ghost renders, and no event is appended

#### Scenario: One organ, one implementation
- **GIVEN** the whole tree
- **WHEN** the prompt-assembly call sites are counted
- **THEN** exactly one exists, used by both the interview and the cuff's line

### Requirement: The demo is one interview and it is measured
`golem/verify_golem.sh` SHALL run a scripted interview over a held-out fixture
set of at least ten intents and print a scorecard: candidates valid, candidates
refused, parts kept versus proposed, and wall-clock milliseconds per candidate.

The gate SHALL additionally assert that no fixture's candidate is a document
with zero controls — D73's finding was that ten valid documents contained dead
apps, so validity alone is not the measure. A candidate whose every action
writes a literal where a derived value was asked for SHALL be counted as dead
and reported separately, not as a pass.

#### Scenario: The scorecard separates valid from useful
- **GIVEN** the ten held-out intents
- **WHEN** the gate runs
- **THEN** it prints valid, refused, dead and kept counts as four distinct numbers, and a dead candidate never counts toward valid
