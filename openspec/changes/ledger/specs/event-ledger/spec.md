# Spec: event-ledger (M10)

> **Language: Haxe 4.3.x — D1 promoted.** The Nim-provisional clause is retracted.
> Every law in this spec is language-independent.

Module layout: `kernel/canonical.hx`, `kernel/events.hx`, `kernel/ops.hx`,
`kernel/ledger.hx`, `kernel/tests/`. Headless: zero DOM, zero renderer
knowledge, zero wall-clock reads inside any fold path.

## ADDED Requirements

### Requirement: Canonical serialization is byte-stable
All persisted records SHALL serialize as canonical JSON (RFC 8785 discipline):
object keys sorted lexicographically by UTF-8 bytes, no insignificant
whitespace, UTF-8 encoding, and **integers only** — floating-point numbers are
unrepresentable in ledger format v0. `parse(serialize(x)) == x` and
`serialize(parse(bytes)) == bytes` SHALL hold for every valid record.

#### Scenario: Round-trip byte identity
- **GIVEN** any valid event/op/version record
- **WHEN** it is serialized, parsed, and re-serialized
- **THEN** the two byte sequences are identical (property-based test, ≥1000 cases)

#### Scenario: Floats refused at the type level
- **GIVEN** a payload containing a non-integer number
- **THEN** construction does not compile or parse returns a path-qualified refusal (`p.events[3].p.x: float unrepresentable in ledger v0`) — never a silent coercion

### Requirement: Events are typed, keystroke-granular, append-only
An `Event` SHALL be an object variant with closed kind enum
`ek = key | pointer | struct | mark | accept | reject`, fields:
`i` (monotonic int index), `t` (int logical tick — injected, never read from a
clock), `w` (closed writer enum `human | golem | import`), `p` (payload: a
canonical JSON object treated as opaque-but-typed in M10 — the kernel stores
and round-trips it, never interprets it). Storage is `ledger/events.jsonl`,
one canonical record per line, append-only.

#### Scenario: Uniform writer discipline
- **GIVEN** a human edit, a golem proposal, and an import
- **WHEN** each commits
- **THEN** all three pass through the single `append(ledger, event)` path — there is no second write path in the public API

#### Scenario: Torn-file-skip reconstruction
- **GIVEN** an events file whose final line is truncated mid-record
- **WHEN** the ledger loads
- **THEN** all complete records load, the torn tail is skipped, and the load result names the skipped byte range

### Requirement: Ops are named, reversible, and lawful
An `Op` SHALL carry `id` (SHA-256 hex of its canonical bytes with the `id`
field **set to `""`**, never omitted — emptying keeps the key set closed, so
the hashed bytes are the record's own shape), `name`, the coalesced event
index range, and a patch pair
`fwd`/`inv`: each patch a list of primitive edits over an abstract state tree
`{path, verb: set | insert | remove, old?, new?}` where `set` carries both
`old` and `new`, `insert` carries `new`, `remove` carries `old` — so
`invert(op)` is total and `apply(apply(s, op), invert(op)) == s`.

#### Scenario: Invertibility law
- **GIVEN** any generated state and applicable op (property-based, ≥1000 cases)
- **THEN** apply-then-invert returns a state whose canonical serialization is byte-identical to the original

### Requirement: Coalescing is deterministic
`coalesce(events): seq[Op]` SHALL merge consecutive events into one op while
writer, kind, and target path are unchanged and tick gap ≤ 12; a `mark` event,
writer change, kind change, path change, or larger gap closes the op. Same
event sequence SHALL always yield the identical op sequence.

#### Scenario: Keystrokes become one op
- **GIVEN** 14 `key` events from `human` on one path within gap ≤ 12 ticks, then a `mark`
- **THEN** exactly one op results, and its inverse restores the pre-typing state

### Requirement: State is a fold; snapshots share structure
`fold(genesis, ops): Snapshot` SHALL be pure and deterministic. Snapshots are
immutable; successive snapshots share unchanged subtrees (no full deep copy
per op). Same op sequence ⇒ byte-identical canonical state on every run and
on both compile targets.

#### Scenario: Fold determinism across targets
- **GIVEN** the committed golden event log
- **WHEN** folded under Haxe C++ (native) and Haxe JS (node)
- **THEN** the canonical serialized states are byte-identical

### Requirement: Version DAG with emergent branching
A `Version` SHALL be `{v: hash, parents: seq[hash], ops: seq[opId]}` in
`ledger/versions.jsonl`; `ledger/HEAD` holds one version hash. Committing
appends a child of HEAD; committing when HEAD already has a child creates a
sibling — **a branch is what editing from a non-leaf head is**, not a feature.
`state(v)` folds the op path genesis→v. History, undo, diff, and replay are
reads of this structure — no dedicated undo stack exists.

#### Scenario: Branch emerges without a branch API
- **GIVEN** versions A→B→C with HEAD at B
- **WHEN** an op batch commits
- **THEN** a new version D with parent B exists, C is untouched, and both `state(C)` and `state(D)` fold correctly

### Requirement: A version is named by its own hash
`v` SHALL be SHA-256 hex of the version's canonical JSON bytes with `v` set to
`""` — the op recipe applied to the record's own hash field, the only reading
consistent with `{v: hash}`. `commit` SHALL name every version it appends by
that recipe; counter names (`"v0"`, `"v1"`) are not identifiers and SHALL NOT
appear in `versions.jsonl`. A reader SHALL recompute `v` before trusting a
record and refuse a mismatch with a path-qualified reason rather than repair
it. The recipe is normative in `kernel/LEDGER-FORMAT.md`; every module that
recomputes a version hash reads it from there and defines none of its own.

#### Scenario: The name is the hash
- **GIVEN** a commit of any op batch from any head
- **THEN** the appended version's `v` equals SHA-256 hex of its canonical bytes with `v` emptied, and no version in `versions.jsonl` matches `^v[0-9]+$`

#### Scenario: A tampered version is refused, not repaired
- **GIVEN** a `versions.jsonl` record whose `ops` list has been edited after the fact
- **WHEN** a reader recomputes its hash
- **THEN** the record is refused with a path-qualified reason naming `v`, and no version derived from it is loaded

#### Scenario: Two ledgers of the same history agree on names
- **GIVEN** the golden event log folded and committed twice from genesis on separate machines
- **THEN** the two `versions.jsonl` files are byte-identical, and both `HEAD` files hold the same hash


### Requirement: 60Hz replay capacity
Replay SHALL complete in <6s wall on `haxe cpp -D release` when appending,
coalescing, and folding 36,000 synthetic events (60Hz × 10min of pointer+key
traffic) — 10× real-time, the game/simulation embryo law (canon 19).

#### Scenario: Ten synthetic minutes replay in six seconds
- **GIVEN** a generated 36,000-event log of mixed pointer+key traffic
- **WHEN** append+coalesce+fold runs under `haxe cpp -D release`
- **THEN** it completes in <6s and the gate prints the measured wall time either way

### Requirement: Gates print what they did not prove
`kernel/verify_m10.sh` (invoked by root `verify.sh`) SHALL run: canonical
round-trip properties, invertibility, coalescing determinism, fold
determinism, dual-target byte parity, torn-file skip, branch emergence, 60Hz
capacity — and SHALL print explicit `NOT PROVEN:` lines for: behavior parity
vs `reference/ir-experiment` (reference not pinned on this machine),
concurrent multi-process writers, CRDT convergence, real captured input.

#### Scenario: Green run still names its blind spots
- **WHEN** `verify.sh` exits zero on a clean clone
- **THEN** every listed check has executed and each unproven area above appears as an explicit `NOT PROVEN:` line in the output

### Requirement: The format is legible to strangers
`kernel/LEDGER-FORMAT.md` (one page) SHALL specify the three files, record
shapes, canonicalization rules, and hash recipe well enough that a third
party can parse a ledger with no access to this codebase — the revenue
contract made legible.

#### Scenario: A stranger's parser reads the golden ledger
- **GIVEN** only `kernel/LEDGER-FORMAT.md` and the golden ledger files
- **WHEN** a minimal reader written from the document alone (a test that imports no kernel module) parses them
- **THEN** it recovers event count, op ids, version DAG shape, and HEAD byte-correctly
