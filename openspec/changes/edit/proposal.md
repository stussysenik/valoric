# Proposal: edit — hand-editing the IR through the canvas

> **SUPERSEDED 2026-07-27 by `openspec/changes/editor` (D25, D27).**
>
> This change was authored in Nim while D1 was contested. D1 is now agreed
> (Haxe everywhere), and `editor` covers the same organ — selection,
> property-grain edits, gesture/undo, the refusal surface, and the <100ms
> wall — in Haxe, against the architecture that actually exists.
>
> One asset lived only here and has been carried across rather than
> discarded: **falsifier #5's 500-step latency harness and its stop
> condition**, now `editor` tasks 10.1–10.2. Nothing else in this file is
> live. It is kept as the record of how the thesis-bearing wall was framed
> before the retarget; D27 in `DOCS/DECISIONS.md` is process-level and
> reverts on a user veto.
>
> Original banner: *Language: Nim — PROVISIONAL ON D1 (contested). Depends
> on: ledger, kernel, canvas.*

## Why

This is **the thesis-bearing wall** (VALORIC.mdx §4): projectional direct
manipulation — hand-editing the IR spatially — is the one mechanism **no
ancestor ever attempted** across seven attempts and nine repos. Every other
organ has an empirical proof behind it; this one has none, which is exactly
why it is scheduled early: if the wall cannot be climbed, the workbench thesis
needs rework *before* more organs are grown on top of it (falsifier #5). The
milestone exists to produce one binary answer: **can a human edit the IR
through the canvas and feel the edit land in under 100ms (p95), with every
keystroke and pointer stroke flowing through the same typed ledger path as
golem and import (canon 7, 12, 14–16)?** A yes makes the workbench real; a
measured no is a successful outcome of this change — it triggers thesis
rework, not workarounds.

## What Changes

- **Selection → drag/resize on the 8u lattice → property edits**, each input
  emitting typed events (`pointer` / `key` / `struct` per the m10 kind enum)
  through the **single `append(ledger, event)` path** — human, golem, and
  import remain indistinguishable at the write boundary; no second path.
- **Events coalesce to named reversible ops** per m10 law; **undo is a ledger
  read** (fold to the parent version in the DAG) — no undo stack exists
  anywhere in the codebase.
- **Invalid manipulations refuse** visibly, quietly, with the reason, on the
  Face Law refusal surface (inline, plain language, refusal-soft, never a
  modal, never the word "error"). Refusal is a first-class outcome and is
  itself recorded as a `reject` event — the grammar-pinch corpus (canon 16).
- **The gate that can kill:** an in-page latency harness runs a scripted
  500-interaction session; input→visible-feedback **p95 < 100ms** or the
  student reports the measured distribution and **stops**.
- **Live state survives edits** (morph law from the ir-experiment spine): a
  running projection's state persists across geometry and property edits.

## Dependencies

- **m10-event-ledger** — event kinds, uniform writer path, coalescing law,
  version DAG, canonical serialization. Normative; M12 adds no ledger format.
- **ir-core** — the IR node schema, geometry/property types, and `validate()`
  (the refusal authority; M12 renders refusals, never invents them).
- **m11-canvas-projection** — the read-only canvas face M12 makes read-write.
- **D1 (kernel language)** — contested; spec proceeds under the same
  provisional banner as m10.

## Non-goals

- **No golem**: no LLM proposals, no accept/reject UI for golem output.
- **No collaborative editing**: single writer, single session, no CRDT work.
- **No gesture vocabulary beyond drag / resize / property-set**: no create,
  no delete, no reparent, no marquee multi-select, no keyboard nudge, no
  multi-touch, no rotation.
- No text-projection round-trip; no sync/deploy; no new tokens or chrome
  beyond the refusal surface face-law already defines.

## Success criteria

- A student session implements from the spec alone, zero clarifying
  questions, in ≤3 burst days.
- Every mutation reaching the ledger arrived through `append` with a typed
  kind — verified by test, not inspection.
- Undo/redo demonstrably implemented as DAG reads (grep-clean: no stack
  structure named or shaped like one).
- The p95 gate output — pass or FALSIFIER #5 TRIGGERED — is pasted verbatim
  into NOTES.md. Either result completes the milestone.
