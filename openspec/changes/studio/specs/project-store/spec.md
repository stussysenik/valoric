# Spec: project-store

> **Language: Haxe (D1 agreed 2026-07-26). Depends on: `ledger`, `kernel`,
> `ship` (built, gate-green).** Implementation in a fresh student session —
> never this one.

This spec is the **sync-owned half of `studio`**: the store learns to hold
*many* projects and to answer which generation is unfinished. It defines no
new persistent format and adds no kernel type. Everything below is either a
pure fold over records the ledger already writes, or a directory listing.

Module layout (package `sync`, one class per file): `sync/Store.hx` gains the
index and the trail readers; `sync/Step.hx` is the one new file and holds the
pure fold; `sync/Valoricd.hx` gains one route; `sync/Client.hx` gains one
subcommand. `Step.hx` is pure and compiles on `--interp`, `--js` and `--cpp`;
the store's directory readers stay under the existing `#if !js`.

## What this spec deliberately does NOT contain, and why

Four items the `studio` proposal maps, argued out of this change rather than
silently dropped:

- **A new ledger event family for generation steps.** The proposal estimated
  "one event family (step proposed / accepted / refused) plus one replay
  rule". Reading `kernel/events/Event.hx` before writing the type: the algebra
  **already** carries `Writer.Golem` and `EventKind.Accept` / `EventKind.Reject`,
  and `kernel/tests/TestGolem.hx:185` already constructs
  `Event(i, t, Golem, Accept, p)`. The family exists. Adding a second one would
  be a kernel type shipping beside the thing that wanted it — forbidden (D108) —
  and would make two representations of one fact. **Only the replay rule is
  missing**, and a replay rule is a fold. The proposal's own estimate was the
  claim most likely to be wrong; it was wrong in the cheap direction.
- **Per-project live preview.** Mechanically a scene graph per project, which
  lives in `ui/`. Specifying it here would put a `ui/` requirement behind a
  `sync/` gate, where nothing can prove it. It is not in this change.
- **Hypertime / fold-to-any-version (D32).** `kernel.ledger.Ledger` already
  folds a ledger to a state; folding to a version other than HEAD is a
  parameter on an existing call, not a subsystem. No new abstraction before a
  second caller: the index below names heads, and the first surface that wants
  a non-head fold is the one that should add the parameter.
- **`span` — proposals at two grains.** An amendment to `golem`'s spec, per the
  proposal. Not this change, not this seat.

## Named absences this change does NOT close

`ship` prints these and `studio` inherits every one of them unchanged:
concurrent connections, public hosting, auth/accounts, encryption at rest,
multi-device concurrent push, payments, the live relay. Nothing in this spec
weakens or silently claims any of them. In particular: the index below is a
**single-user local** index (D28 item 9) — it has no owner field, because an
owner field with no auth behind it is a lie the format would carry forever.

## ADDED Requirements

### Requirement: A store root holds many projects, and can name them
A store root SHALL be readable as an ordered index of the creations it holds.
Each entry SHALL carry the creation id `c`, its stored `head` (the empty
string when no HEAD is written), and `n`, the count of stored versions. The
order SHALL be ascending by `c` (UTF-8 byte order), so two reads of an
unchanged root produce identical bytes on any platform, independent of
directory-enumeration order.

A directory under the root that does not hold a readable
`ledger/versions.jsonl` SHALL be omitted from the index rather than listed,
refused, or reported as an empty project — a store root is allowed to contain
things that are not projects, and a listing that invents projects from stray
directories is worse than one that omits them.

The index SHALL be derived at read time from the stored ledgers. No manifest,
registry, or counter file is written: a second source of truth for which
projects exist would drift from the ledgers that are the projects.

#### Scenario: Index names every stored project once
- **GIVEN** a store root holding three creations, seeded in a non-alphabetical order
- **WHEN** the index is read
- **THEN** it holds exactly three entries, ascending by `c`, each carrying that creation's stored head and version count

#### Scenario: A non-project directory is omitted
- **GIVEN** a store root holding one creation and one empty directory beside it
- **WHEN** the index is read
- **THEN** it holds exactly one entry, and reading does not throw

#### Scenario: The index is a derivation, not a file
- **GIVEN** a store root whose index has been read
- **THEN** the root holds no file the ledgers did not already require — the store still holds ledgers only

### Requirement: The index is served, canonical, and byte-stable
The daemon SHALL answer `GET /v0/projects` with the index as canonical JSON
through `kernel/canonical/Canonical.hx` — keys sorted by UTF-8 bytes, no
insignificant whitespace, **integers only**, optional fields omitted rather
than sentinelled. The route SHALL join the closed route set in `Http.ROUTES`,
so an unknown route names it, and the 404 body's route count SHALL stay
derived from that set rather than written as a literal.

Two starts of the daemon against an unchanged store SHALL serve
byte-identical bytes for this route.

#### Scenario: An empty store serves an empty index
- **GIVEN** a store root holding no creation
- **WHEN** `GET /v0/projects` is requested
- **THEN** the response is 200 and the body is the canonical empty list

#### Scenario: The index is byte-stable across two starts
- **GIVEN** a store root holding two creations
- **WHEN** the daemon is started, the route fetched, stopped, restarted, and the route fetched again
- **THEN** the two bodies are byte-identical

#### Scenario: An unknown route names the projects route
- **GIVEN** a request to a route the daemon does not serve
- **THEN** the 404 body lists `GET /v0/projects` among the routes it does serve

### Requirement: A generation trail is derived from the ledger, never stored beside it
A **step** is one generation attempt against a creation. Its trail SHALL be
derived by folding the creation's events in ascending `i`:

- an event written by `Writer.Golem` whose kind is neither `Accept` nor
  `Reject` **opens** a step, named by that event's own index `i`;
- the next event written by `Writer.Golem` whose kind is `Accept` or `Reject`
  **closes** the open step, as `Done` or `Refused` respectively;
- a closing event with no step open SHALL be refused with a path-qualified
  reason naming the event index — it describes an outcome for an attempt the
  ledger does not contain;
- a second opening event while a step is open SHALL be refused with a
  path-qualified reason naming both indices. One writer, one project, one
  attempt in flight; concurrency is a named absence, and a trail that silently
  accepted two open steps would be claiming it.

The step id is therefore the opening event's index — **derived, never carried
in a payload**. Golem payloads on disk are already of more than one shape
(`kernel/tests/TestGolem.hx:205` stores a bare string), so a required payload
key would refuse ledgers that are valid today.

No file is written by any of this. The trail is `fold(events)`, the same law
the state is under.

#### Scenario: A settled trail has no open step
- **GIVEN** a ledger with two golem proposals, the first accepted and the second rejected
- **WHEN** the trail is folded
- **THEN** it holds two steps, `Done` then `Refused`, and names no open step

#### Scenario: An interrupted generation is the open tail
- **GIVEN** a ledger whose last golem-written event opens a step with no outcome after it
- **WHEN** the trail is folded
- **THEN** the open step is named by that event's index

#### Scenario: An orphan outcome is refused
- **GIVEN** a ledger holding a golem-written `Accept` with no golem-written opening event before it
- **WHEN** the trail is folded
- **THEN** it is refused with a reason naming that event's index

#### Scenario: Two open steps are refused
- **GIVEN** a ledger holding two golem-written opening events with no outcome between them
- **WHEN** the trail is folded
- **THEN** it is refused with a reason naming both indices

#### Scenario: Human events do not open steps
- **GIVEN** a ledger of human-written events only
- **WHEN** the trail is folded
- **THEN** the trail is empty and no step is open

### Requirement: A stored project answers what is unfinished
The store SHALL expose the trail and the open step of a stored creation, read
from that creation's `events.jsonl` through the same fold. This is the resume
query: a generation that died mid-flight is identified by reading the
project's own trail, and only the unfinished tail is re-run. A settled trail
answers "nothing to resume".

Re-running the tail is the caller's act, not the store's — this change
supplies the query, not a scheduler. A scheduler before a second caller
exists would be a subsystem ahead of the thing it serves.

#### Scenario: Resume reads the trail from disk
- **GIVEN** a stored creation whose ledger ends with an unclosed golem proposal
- **WHEN** the store is asked for its open step
- **THEN** it names that event's index, having read only the stored ledger

#### Scenario: A settled project has nothing to resume
- **GIVEN** a stored creation whose golem proposals are all accepted or rejected
- **WHEN** the store is asked for its open step
- **THEN** it answers that none is open

### Requirement: The client can list the projects on a server
`valoric list --to <server>` SHALL fetch the index over the same transport
seam the existing subcommands use — the transport is an argument
(`Client.Call`), so the subcommand is provable with no port — and print one
line per project: the creation id, its head, and its version count. An empty
index SHALL print nothing and exit zero; a store with no projects is a valid
store, not an error.

The printed line SHALL name only values the server actually returned. A
printed line is a claim about a machine.

#### Scenario: List prints one line per project
- **GIVEN** a server holding two creations
- **WHEN** `valoric list` runs against it
- **THEN** two lines are printed, ascending by creation id, each naming that creation's head and version count

#### Scenario: An empty server lists nothing and succeeds
- **GIVEN** a server holding no creation
- **WHEN** `valoric list` runs against it
- **THEN** nothing is printed and the exit status is zero
