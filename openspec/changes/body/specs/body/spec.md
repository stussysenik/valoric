# Spec: body

The factory's memory as one body with five registers, linted like code and
rendered three ways. Inherits the tooling law (sh orchestrates, Haxe computes),
the string law (neutral voice), and D44 (displayed means ready).

## ADDED Requirements

### Requirement: Five registers, one home each

Every fact the factory keeps SHALL belong to exactly one register. The
register fixes the fact's lifetime and who may write it.

| Register | Holds | Written by | Lifetime |
| --- | --- | --- | --- |
| `direction` | what is built and why, one line per capability with a status | teacher, on decision | durable; changes by decision |
| `record` | what was decided or learned, dated | any session, append-only | immutable once written |
| `state` | what is true right now | `tasks/Body.hx` | derived every run |
| `demo` | what can be shown, with a URL and a build date | the gate | valid while the artifact is fresh |
| `sales` | what a buyer needs to know — the problem and the offering | teacher, on decision | durable; changes by decision |

#### Scenario: A fact lives in exactly one register
- **GIVEN** a claim appearing in two registers
- **WHEN** the lint runs
- **THEN** it fails, naming both locations and the register that owns it
- **BECAUSE** two homes is two truths, which is the drift the body removes

#### Scenario: The record register is append-only
- **GIVEN** an edit that changes or deletes an existing dated entry
- **WHEN** the lint compares the body against `HEAD`
- **THEN** it fails, naming the entry
- **AND** a superseding entry with a later date is the legal correction

### Requirement: An open question is a shape, not a feeling

The `record` register SHALL carry an **open question** — a dated uncertainty
naming who holds it and the single act that would close it. This is the
dogfood rule (D71) given a data type: an uncertainty is the one fact the other
shapes cannot hold, because a decision row demands a verdict and a log line is
prose nobody queries.

Each entry carries: the question, its date, its holder, and its closing act.

#### Scenario: A stated uncertainty is captured the session it is stated
- **GIVEN** a session in which sequencing, scope, or a design call is left
  unresolved
- **WHEN** the session ends
- **THEN** an open question exists on disk carrying that date
- **BECAUSE** an uncertainty with no home has no cost to dropping, which is
  how it comes back as a re-derivation next session

#### Scenario: An open question names what would close it
- **GIVEN** an open question with no closing act
- **WHEN** the lint runs
- **THEN** it fails, naming the entry
- **AND** a closing act is one of the closed sittings the queue doctrine
  already defines (`DEVICE`, `REVIEW`, `DECIDE`, `SCHOLAR`)

#### Scenario: Closing is a superseding entry, never an edit
- **GIVEN** an open question that has been resolved
- **THEN** a dated verdict entry supersedes it and the original stays
- **BECAUSE** the record register is append-only, and the pair is the
  evidence that the question was answered once rather than forgotten

#### Scenario: Open questions report, they do not block
- **GIVEN** one or more open questions
- **WHEN** the gate runs
- **THEN** they are printed beside the open gates and the gate still passes
- **BECAUSE** a label must not read as a blocker it is not (D69)

### Requirement: Derived is never authored

No number, count, percentage, or status in the body SHALL be hand-typed.
`tasks/Body.hx` computes them in the `tasks/Readme.hx` idiom and writes them
into typed regions.

#### Scenario: A hand-typed number fails the lint
- **GIVEN** a derived region containing a numeral not produced by `Body.hx`
- **WHEN** `DOCS/lint.sh` runs
- **THEN** it fails, naming the region and the numeral

#### Scenario: A derived region is reproducible
- **GIVEN** an unchanged repository
- **WHEN** `Body.hx` runs twice
- **THEN** both runs write byte-identical regions
- **AND** the check that the body on disk equals the derivation is the gate

#### Scenario: A derivation bug is a defect of the same class as a wrong gate
- **GIVEN** a derived count that disagrees with the underlying record
- **THEN** the gate fails rather than printing the count
- **BECAUSE** a derived number is a claim, and a wrong claim about state is
  worse than no claim

### Requirement: Capability status is closed and enforced

Each capability in the `direction` register SHALL carry exactly one status
from `built | specced | open`, and the status SHALL be derived from evidence
rather than asserted.

- `built` — its gate passes and its tasks are complete
- `specced` — an approved change exists; no passing gate
- `open` — named in direction only

#### Scenario: Status is derived from the gate, not typed
- **GIVEN** a capability marked `built`
- **WHEN** the lint checks it
- **THEN** it requires a named gate script and a passing result on record
- **AND** a capability without one cannot hold `built`

#### Scenario: A capability cannot skip a rung
- **GIVEN** a capability with no change folder
- **THEN** its only legal status is `open`

### Requirement: The body carries no roadmap state in direction

The `direction` register SHALL state what a capability is, never when it
arrives. This is the Face Law string rule applied to the body.

#### Scenario: Forward-looking words are refused
- **GIVEN** a direction line containing `yet`, `soon`, `next wave`,
  `not built`, or `coming`
- **WHEN** the lint runs
- **THEN** it fails, naming the line and the forbidden word
- **AND** the `status` field is the sanctioned way to say the same thing

### Requirement: A demo is listed only when it is real

The `demo` register SHALL list an artifact only when it is built, reachable,
and fresh. This is D44 extended from pixels to the body, and it is what makes
the body safe to hand to a person who was not in the room.

Each entry carries: the noun naming it, the capability it proves, its URL,
and the date its artifact was last built.

#### Scenario: A missing artifact fails the gate
- **GIVEN** a demo entry whose artifact is absent from `bin/`
- **WHEN** the gate runs
- **THEN** it fails, naming the entry
- **AND** the entry is never rendered into `DOCS/SALES.md`

#### Scenario: A stale artifact fails the gate
- **GIVEN** a demo artifact older than the source it is built from
- **THEN** the gate fails, naming both timestamps
- **BECAUSE** a demo that no longer matches the product is worse than none

#### Scenario: An unbuilt capability is unreachable from the sales rendering
- **GIVEN** a capability whose status is `specced` or `open`
- **WHEN** `DOCS/SALES.md` is rendered
- **THEN** it appears nowhere in that file
- **AND** the lint asserts the absence, so the boundary between what is real
  and what is planned holds without anyone remembering it

#### Scenario: A demo is recordable without the repository
- **GIVEN** a demo entry
- **THEN** its URL resolves to a running artifact from a served build
- **BECAUSE** the entry exists so a person can open it, record over it, and
  send the same URL onward

### Requirement: Three renderings, one body

`status.sh`'s board, `README.md`'s live regions, and `DOCS/SALES.md` SHALL be
renderings of the one body. `DOCS/SALES.md` renders the `sales` register's
prose over the direction and demo tables; no list may be authored twice.

#### Scenario: A new change updates every rendering with no second edit
- **GIVEN** a change folder added with its direction line and record entry
- **WHEN** `Body.hx` runs
- **THEN** the board, the README regions, and the sales rendering all reflect
  it
- **AND** no rendering required an edit of its own

#### Scenario: A list written twice fails the lint
- **GIVEN** a capability list appearing in a rendering and in the body
- **THEN** the lint fails, naming the rendering
- **BECAUSE** a list written twice is a list that drifts, which is what
  `status.sh` was before it was collapsed

### Requirement: The body is the first thing consulted

`DOCS/VALORIC.mdx` SHALL remain the single entry point, and every other record
SHALL be reachable from it as a source it folds or a rendering it produces.

#### Scenario: An orphaned record fails the lint
- **GIVEN** a file under `DOCS/` or `tasks/` that the body neither folds nor
  renders
- **WHEN** the lint runs
- **THEN** it fails, naming the file
- **BECAUSE** a record nothing consults is a record that goes stale unseen

#### Scenario: Every link resolves
- **GIVEN** a link in the body
- **WHEN** the lint runs
- **THEN** the target exists
- **AND** an unresolved link fails closed, per the path-verification law

### Requirement: The lint is cheap

`DOCS/lint.sh` SHALL complete in under two seconds on the repository and
SHALL require no build, so it runs on every session rather than at the end.

#### Scenario: The lint runs without a build
- **GIVEN** a repository with no `bin/`
- **WHEN** `DOCS/lint.sh` runs
- **THEN** every check except the demo-freshness checks completes
- **AND** the demo checks report `NOT PROVEN:` rather than failing
