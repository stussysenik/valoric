# proof-provenance — proofs as registry provenance

## ADDED Requirements

### Requirement: A registry entry may carry proof provenance
A D55 registry entry (rule or solver) SHALL accept an optional `proof` field naming the theorem that backs it and the content hash of its proof artifact. The field is provenance data in the ledger like any other field: readable, diffable, and queryable (D43). An absent field means unproven and SHALL never block loading or execution.

#### Scenario: Proven entry declares its theorem
- **WHEN** a registry entry carries `proof: {thm, hash}`
- **THEN** the ledger records the field verbatim and a registry read returns it

#### Scenario: Unproven entry loads unchanged
- **WHEN** a registry entry has no `proof` field
- **THEN** loading and execution behave exactly as before this change

### Requirement: A proof claim must resolve
A `proof` field whose named theorem does not exist in `proof/`, or whose hash does not match the built artifact, SHALL be refused at registry validation with a reason naming the mismatch — a claim of proof that cannot be checked is the facade D44 forbids. When the toolchain is absent the hash check is skipped and validation records `unchecked`, never `verified`.

#### Scenario: Dangling theorem name
- **WHEN** an entry names a theorem absent from `proof/`
- **THEN** registry validation refuses the entry with a reason naming the missing theorem

#### Scenario: Toolchain absent at validation
- **WHEN** the Lean toolchain is not present
- **THEN** the entry loads and its proof status reads `unchecked`

### Requirement: No generation-time proving
No generation or proposal path SHALL invoke the Lean toolchain. Proposal validity remains the grammar's alone (Determinism Principle); proofs are authored and checked offline.

#### Scenario: Golem proposes against a proven rule
- **WHEN** the proposer emits IR touching a rule that carries proof provenance
- **THEN** validation runs the grammar only — no `lake` invocation occurs
