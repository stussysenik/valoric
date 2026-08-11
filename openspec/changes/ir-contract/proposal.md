# Proposal: ir-contract — the IR as a Lean4 spec

> **For:** VISION-LOCK.md §2, §5; companion to `consolidation`. **Language:**
> the spec is Lean4; the implementation it formalizes is Haxe
> `kernel/ir/Ir.hx`.

## Why

The IR is the single versioned contract, but today it is stated only as a Haxe
implementation. A contributor who rewrites the fold in TypeScript, or adds a
node kind in Rust, can silently make the three verbs three documents — and
nothing in CI proves the contract still holds. This change states the IR's
core as a Lean4 module whose **convergence theorem** (`fold` independent of
the order projections observe events) is proved and checked by the `lean`
compiler. The proof is the gate. The Haxe IR is the proven implementation; the
Lean4 spec is the contract it must continue to satisfy.

## What Changes

- `openspec/changes/ir-contract/specs/ir-core/` holds the Lean4 package:
  - `IrCore/Basic.lean` — the IR types (node kinds, edit events, types,
    values, the `App` state).
  - `IrCore/Fold.lean` — the validity predicate and the `fold` function.
  - `IrCore/Convergence.lean` — the theorem: for any two event sequences
    whose multiset of events is equal, `fold` yields an equal `App`. The
    `lean` compiler checks the proof.
- A `lakefile.lean` so `lake build` compiles the package. `lake build`
  exiting 0 is the gate; a failing proof is a failing build.
- The spec is the contract. The Haxe IR is the proven implementation. A
  future change to either is a change to the contract and requires the proof
  to be re-checked.

## Dependencies

- **VISION-LOCK.md (2026-08-11)** — names the IR the single versioned contract.
- **consolidation change** — the barrier gate references the IR package as the
  contract owner; the two changes land together.
- Lean4 toolchain (lean 4.33+, lake 5.0+, available via elan).

## Non-goals

- **Not a port.** The spec formalizes the Haxe IR; it does not replace it. The
  Haxe IR remains the implementation that ships.
- **Not the whole IR.** This change formalizes the core that the convergence
  theorem needs: the 9 node kinds, the 7 edit events, the value/type lattice,
  validity, and `fold`. The repair loop, serialization, and the emitter seam
  are formalized later as companion changes.
- **Not GUI verification.** Lean4 proves the IR contract and the convergence
  theorem — math, not pixels. The visual surface is verified by eyes, never
  self-certified (project law §9).

## Success criteria

- `lake build` in `specs/ir-core` exits 0 on a clean tree — the proof compiles.
- The convergence theorem is stated and proved: `fold s es1 = fold s es2`
  whenever `es1` and `es2` are equal as multisets.
- The Haxe `kernel/ir/Ir.hx` and the Lean4 `IrCore` agree on the 9 node kinds,
  the 7 edit events, and the value lattice — a diff between the enum lists is
  a failing test.
