# Proposal: ir-core

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are language-independent.**
> Executing provisionally per D12 (agreed, user-originated tonight-directive);
> one user word on D1 ratifies or re-targets every language binding below.

## Why

The IR is the load-bearing decision (empirical law 3: the architecture never
changed across six languages — only its host did). Everything downstream is a
projection of it: the canvas edits it, the ledger records edits to it, the
golem proposes instances of it, the runtime interprets it. This change cuts
the kernel of that kernel: the smallest closed algebra in which an app is
representable, an invalid app is unrepresentable, and evaluation is a pure
deterministic function — so that "you cannot be billed for a failure" is a
type-system fact before a single pixel or LLM call exists. It re-derives the
proven ir-experiment spine (strict parse → path-qualified refusal → bounded
repair → running state) under Valoric's canon, headless and gate-verified.

## What Changes

- **`kernel/ir.nim` — the IR as a closed algebra** (canon 1–6): object
  variants over closed enums; branded ids; minimal v0 node set — an `App`
  root, layout stacks (h/v, gaps as ds space-rank *names*, never numbers),
  primitives `text | button | input`; typed data edges
  `source cell → λ → view slot`, type-checked at construction and acyclic by
  construction (no edge form can target a cell — cycles are unrepresentable).
- **Strict two-gate parser** from canonical JSON: gate 1 schema shape, gate 2
  graph meaning (canon 15); every refusal path-qualified and plain-language.
  A **≤2-attempt repair seam as a typed function signature only** — the golem
  plugs in later; this change exercises it with deterministic stubs.
- **Canonical serialization reused, not re-invented**: all bytes flow through
  `kernel/canonical.nim` (built by m10-event-ledger); integers-only law
  inherited; round-trip byte identity is a gate.
- **`kernel/eval.nim` — minimal reactive evaluator** (canon 8): topological
  order fixed at init, glitch-free (each edge at most once per pulse),
  immutable runtime snapshots, **≤5ms/pulse measured** on a specified
  synthetic app. Interactions (`press`, `edit`) are data-driven — actions are
  data, never closures (canon 5).
- **Headless, dual-target** (canon 9): zero DOM, zero renderer knowledge;
  `nim c` and `nim js` produce byte-identical canonical output on the golden
  fixtures.
- Gates: `kernel/verify_ircore.sh` wired into root `verify.sh`, printing
  explicit `NOT PROVEN:` lines for what it cannot claim.

## Dependencies

- **D1 (kernel language) — CONTESTED**; executed provisionally in Nim under
  D12 (agreed). A D1 veto re-targets bindings; every law here survives it.
- **m10-event-ledger**: `kernel/canonical.nim` must exist before task 2 —
  this change owns no serializer of its own.
- **valoric-ds**: `ds/tokens.json` space-rank names are cross-checked when the
  file exists; when absent the gate prints `NOT PROVEN:` (rank names are also
  normative in this spec, so the change does not block on it).
- No dependency on Mockup 04, D2 styling values, the ledger's op/version
  layers, or any UI.

## Non-goals

- **No UI**: no canvas, no workbench, no rendering — `renderView` emits
  canonical bytes for parity gates, not pixels (M11+).
- **No LLM**: the repair seam is a typed signature exercised by stub
  proposers only; golem integration is a later change.
- **No styling beyond token references**: gaps are `SpaceRank` names from the
  ds space lattice; no colors, no pixel numbers, no CSS anywhere in the IR.
- **No persistence beyond canonical files**: committed golden fixtures only;
  no ledger wiring (IR mutations as ledger events is a later change), no
  sync, no network.
- No derived `cell → λ → cell` edges, no component registry, no
  emitters/export, no floats anywhere (unrepresentable, inherited law).

## Success criteria

- A student session implements the module from the spec alone, zero
  clarifying questions, in ≤2 burst days.
- All gates green from a clean clone on both targets; same App bytes ⇒
  byte-identical serialization, view render, and pulse trace everywhere.
- Every malformed input produces exactly one path-qualified plain-language
  refusal — never a crash, never a silent coercion, never a sentinel.
- p99 pulse latency ≤5ms on the synthetic app, `nim c -d:release`, measured
  and printed by the gate.
