# Proposal: m10-event-ledger (Week 1)

> **Status: proposal only.** Spec authoring is BLOCKED on D1 (kernel language,
> contested — see `DOCS/DECISIONS.md`). Per config rule, a change may not
> proceed to spec while a dependency is contested. The moment the user promotes
> D1, a fresh teacher session writes the spec from this proposal + VALORIC.mdx.

## Week-1 shape (context, not scope of this change)

- **Days 1–2 (parallel, not this change):** Mockup 04 — docked VSCode-grammar ×
  Resolve-pages workbench face, HTML, user visual gate. Repo birth: new git in
  `valoric/`, `ir-experiment` pinned read-only at `reference/` (user runs the
  submodule + commit commands; Claude never stages).
- **Days 3–5 (this change):** M10 — the event ledger, implemented by a student
  session after user approval, MATLAB-style: each task verified interactively
  before the next.

## Why

The ledger is Valoric's day-one revenue contract: the paid tier *is* the ledger
replicated (sync/deploy), so its serialized format is the one artifact that may
never require a breaking rewrite once a paying user's data exists. It is also
the substrate for every later organ: undo/replay/branch/diff are ledger reads,
the golem's accept/reject corpus is ledger entries, the split-screen benchmark
(retries-to-valid, behavior-preserved-under-edit) is ledger queries, and the
game/simulation profile requires its granularity to carry 60Hz input replay.
Building it first, headless, with byte-stable canonical serialization, makes
day-one charging an architecture property instead of a milestone.

## What Changes

- New kernel module: **event ledger** — append-only, keystroke/stroke-granular
  typed events, coalesced into named reversible ops (the lego-builder
  `Op`/`invert`/`applyOp` pattern, generalized), folded to immutable state
  snapshots with structural sharing.
- **Version DAG over the event log** (the ir-experiment `graph`/`history`
  pattern): immutable versions, head pointer, branching emergent (editing from
  a non-leaf head is what a branch is), torn-file-skip reconstruction.
- **Canonical serialization**: deterministic, byte-stable, human-diffable
  (RFC 8785-style canonical JSON); round-trip byte-identity is a gate.
- **Uniform writer discipline**: human edit, golem proposal, and import commit
  through the same op path (replayable-vs-offered asymmetry per the
  ir-experiment store where applicable).
- Gates (`verify.sh` m10): property-based tests (fold determinism, op
  invertibility, coalescing correctness), byte-identity round trips, replay
  determinism from genesis, a 60Hz synthetic input-replay capacity check, and
  behavior parity against `reference/ir-experiment` for the version-DAG
  semantics. Gates print what they did not prove.

## Dependencies

- **D1 (kernel language) — CONTESTED, blocks spec.** Standing recommendation:
  continue in Nim from `reference/ir-experiment`.
- Repo birth + reference pin (user-run git commands).
- No dependency on Mockup 04, D2, or any UI.

## Non-goals

- No UI, no canvas, no workbench chrome (M11+).
- No IR node/component semantics beyond what events structurally need — the IR
  schema itself is a later change; events carry opaque-but-typed payloads here.
- No sync service, no network, no encryption, no multi-user (CRDT-*shaped*,
  not CRDT-implemented).
- No golem/LLM integration (M-later); no export; no persistence beyond the
  local canonical files.

## Success criteria

- A student session implements the module from the spec alone, zero clarifying
  questions, in ≤3 burst days.
- All gates green from a clean clone (build files committed — the hexa-math
  anti-lesson; no absolute paths, no symlinks out of repo).
- Same event log ⇒ byte-identical serialized ledger and identical folded state
  on every run and on both compile targets of the kernel language.
- The format document (one page, in-repo) is sufficient for a third party to
  parse the ledger — the revenue contract made legible.
