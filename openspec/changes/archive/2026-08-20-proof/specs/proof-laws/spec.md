# proof-laws — kernel laws as machine-checked theorems

## ADDED Requirements

### Requirement: Kernel laws are stated as Lean theorems
The `proof/` subsystem SHALL contain Lean 4 sources stating, at minimum, these laws over a Lean model of the kernel's semantics: eval determinism (identical ledger folds yield identical state), fold convergence (state = fold(ledger) is total for every well-typed ledger), and scale arithmetic closure (typed-scale operations never leave the scale). Each theorem SHALL name the kernel law it closes in a comment of one line, neutral voice.

#### Scenario: A stated law is closed
- **WHEN** `lake build` runs over `proof/`
- **THEN** every theorem compiles with no `sorry` and no admitted axiom beyond Lean's core

#### Scenario: A law changes in the kernel
- **WHEN** a kernel change alters a law a theorem states
- **THEN** the theorem is updated in the same change, or the change's NOTES flags the divergence — a silently stale theorem is a defect

### Requirement: The proof gate is opt-in and honest
`proof/verify_proof.sh` SHALL run `lake build` and exit non-zero on any proof failure when the Lean toolchain is present, and SHALL exit 0 printing exactly `SKIP no lean toolchain` when it is absent. `verify.sh` SHALL remain green on a machine without Lean.

#### Scenario: Toolchain present, proof broken
- **WHEN** a theorem contains `sorry` or fails to compile and `lake` is on PATH
- **THEN** `verify_proof.sh` exits non-zero

#### Scenario: Toolchain absent
- **WHEN** `lake` is not on PATH
- **THEN** `verify_proof.sh` exits 0 with the single `SKIP` line and `verify.sh` passes

### Requirement: Lean is bounded to proof/
`.lean` files and the Lean build manifest SHALL exist only under `proof/`; `tasks/verify_layout.sh` SHALL fail the build on a `.lean` file anywhere else, and no product runtime path SHALL depend on Lean or its output.

#### Scenario: A .lean file escapes the boundary
- **WHEN** a `.lean` file exists outside `proof/`
- **THEN** the layout gate exits non-zero naming the file
