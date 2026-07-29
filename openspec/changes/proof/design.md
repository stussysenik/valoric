# proof — design

## Context

D66 (proposed) admits Lean 4 as a proof channel: laws proven once offline, proofs carried as registry provenance. The kernel today verifies by gates and neg tests (instances); no instrument closes a law for all inputs. Toolchain mechanics are scholar-gated behind the READINGS entry "Lean 4 — theorem prover as proof channel" (queued 2026-07-28).

## Goals / Non-Goals

- Goals: theorems over a Lean model of kernel semantics; an opt-in gate; an optional, checkable `proof` field on registry entries; `.lean` bounded to `proof/` by the layout gate.
- Non-Goals: per-generation proof search or LLM proof repair; Lean in any runtime path; Lean-compiled artifacts inside creations (possible later via typed-FFI, canon 19 — scholar-gated); proving UI/face properties.

## Decisions

- **Model, not extraction.** Theorems are stated over a small Lean re-statement of the kernel's semantics, not over extracted Haxe. Extraction/transpilation Haxe→Lean is a research project; a hand-kept model is honest as long as divergence is a flagged defect (spec: "a silently stale theorem is a defect"). Alternative rejected: verifying the Haxe source directly — no tooling exists.
- **Opt-in gate, exact SKIP string.** `verify_proof.sh` follows the sh-orchestrates law: run `lake build`, propagate exit code; absent toolchain prints one greppable `SKIP` line and passes. Alternative rejected: making Lean a required dependency — it would break the two-day-startup posture (D54) and every machine that only builds the product.
- **Provenance is data, verification is offline.** The `proof` field is ledger data; the hash check runs at registry validation only when the toolchain exists, else records `unchecked`. Truthful three-state reading (`verified | unchecked | refused`) keeps D44: no surface may say "proven" when it means "declared".
- **Fourth-language boundary reuses D63's mechanism.** Layout gate admits `.lean` under `proof/` only — same enforcement shape as `.m` under `mac/`.

## Risks / Trade-offs

- [Model drift: Lean model diverges from Haxe kernel] → same-change update rule in the spec; the gate cannot catch drift mechanically, review must.
- [Proof debt: theorems too hard, `sorry` pressure] → the gate refuses `sorry`; scope the first theorems to what is provable in hours (determinism of a pure fold), not research problems.
- [Language creep: Lean idioms leak into product thinking] → boundary gate + D66's "never in a runtime path".

## Migration Plan

Additive only. `proof/` lands whole with its gate; registry `proof` field is optional so every existing ledger and loadable is unchanged. Rollback: delete `proof/`, revert the layout-gate lines and the registry field — one commit (D66's stated cost-if-wrong).

## Open Questions

- Which law is theorem one? Recommendation: eval determinism of the fold — smallest surface, highest leverage.
- Exact `lake` project shape and proof-artifact hashing — scholar-gated; blocks tasks 4+ only.
- D66 promotion — implementation waits on the user.
