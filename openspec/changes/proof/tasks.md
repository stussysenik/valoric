# proof — tasks

Gate: no task starts before D66 is `agreed`. Tasks 4+ additionally wait on the
scholar distillation of the Lean 4 READINGS entry (queued 2026-07-28).

## 1. Boundary and gate

- [ ] 1.1 `tasks/verify_layout.sh`: admit `.lean` and the Lean manifest under `proof/` only; fail elsewhere, naming the file
- [ ] 1.2 `proof/verify_proof.sh`: run `lake build`, propagate exit; absent toolchain → exit 0, single line `SKIP no lean toolchain`; wire into `verify.sh`; add both names to the script registry

## 2. First theorem (proof-laws)

- [ ] 2.1 Lean model of the eval fold: state as fold(ledger) over a minimal op type mirroring the kernel's
- [ ] 2.2 Theorem: eval determinism — identical ledgers fold to identical state; no `sorry`, gate green with toolchain present
- [ ] 2.3 Divergence rule recorded in `proof/` README-line and kernel NOTES: a kernel-law change updates its theorem in the same change

## 3. Provenance field (proof-provenance)

- [ ] 3.1 Registry entry schema: optional `proof: {thm, hash}`; absent field changes nothing (parity test on existing loadables)
- [ ] 3.2 Validation: dangling theorem name refuses with reason; toolchain absent → status `unchecked`, never `verified`
- [ ] 3.3 Negative test: no generation path invokes `lake` (grep-provable — `lake` appears only in `proof/`)

## 4. Scholar-gated (blocked on distillation)

- [ ] 4.1 Proof-artifact hashing recipe (what bytes are hashed, where the hash lives) — cite the distilled READINGS entry
- [ ] 4.2 Remaining law theorems: fold convergence, scale arithmetic closure, tiling algebra — one task each on distilled ground
