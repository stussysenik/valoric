# proof — Lean 4 as the proof channel

## Why

The kernel's gates and neg tests verify instances; nothing in the stack verifies the laws themselves for all inputs — eval determinism, fold/ledger convergence, scale arithmetic, tiling algebra are tested by sampling, not closed. D66 admits Lean 4 in exactly the shape that buys that missing certainty: prove laws once offline, carry proofs as registry provenance — never a per-generation proof loop, which would re-buy what the grammar already sells at zero marginal cost (Determinism Principle, D43).

## What Changes

- New `proof/` subsystem: Lean 4 sources stating kernel laws as theorems, bounded there by the layout gate (fourth-language admission, same mechanism as D63's `mac/`).
- `verify_proof.sh` joins the script registry as an **opt-in** gate: runs `lake build` when the toolchain exists, exits 0 with a `SKIP` line when it does not — `verify.sh` stays green on a machine without Lean.
- The D55 registry entry format gains an optional **proof provenance** field: a rule or solver loadable may name the theorem (and proof-artifact hash) that backs it. Absent field means unproven, never blocked.
- Explicitly out of scope, by decision: per-generation proof search, LLM proof-repair loops, Lean in any product runtime path, Lean-compiled artifacts shipped in creations (scholar-gated until the READINGS entry is distilled).

## Capabilities

### New Capabilities
- `proof-laws`: kernel laws stated and machine-checked as Lean theorems, with the opt-in gate that builds them.
- `proof-provenance`: the optional proof field on D55 registry entries and its refusal rules.

### Modified Capabilities

(none — no existing spec's requirements change; registry provenance is additive.)

## Impact

- New: `proof/` (Lean sources, `lakefile`), `proof/verify_proof.sh`.
- Touched: `tasks/verify_layout.sh` (admit `.lean` bounded to `proof/`; admit the script name), registry schema where D55 entries are declared.
- Dependencies: Lean 4 toolchain (`elan`/`lake`) — optional, developer-local, never a product dependency.
- Blocked-on: toolchain mechanics are scholar-gated (READINGS "Lean 4 — theorem prover as proof channel", queued 2026-07-28); tasks that cite them wait on distillation. D66 is `proposed` — implementation waits on user promotion.
