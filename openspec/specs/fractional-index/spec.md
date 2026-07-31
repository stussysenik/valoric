# fractional-index Specification

## Purpose
TBD - created by archiving change editor. Update Purpose after archive.
## Requirements
### Requirement: Stable child identity via fractional index
Each child in an `NStack` SHALL carry a stable `NodeId` and a `pos` string
(lexicographically comparable base-64 fraction). The render order of children
SHALL be sorted by `pos` ascending. On reorder, only the moved child's `pos`
SHALL change — a single `Set` patch on the IR JSON.

#### Scenario: Reorder changes one position
- **GIVEN** an NStack with children at positions `"a0"` (child A), `"aG"` (child B), `"az"` (child C)
- **WHEN** child C is moved between A and B
- **THEN** only child C's `pos` changes (to `mid("a0","aG")`), the IR snapshot has one `Set` patch, and the render order is A, C, B

### Requirement: Fractional index algebra
The `mid(a, b)` function SHALL return a string `s` such that
`a < s < b` lexicographically over the base-64 digit set
`[0-9A-Za-z$_]`. Edge cases:
- Empty `a` (first child): `s` = floor of `b/2` (first digit halved).
- Empty `b` (last child): `s` = `a + "5"`.
- If `mid(a,b) == a` or `mid(a,b) == b` (digit precision exhausted):
  rebalance all children of the parent to evenly-spaced positions.

#### Scenario: Midpoint between two fractions
- **WHEN** `mid("a0", "az")` is computed
- **THEN** the result is a string lexicographically between `"a0"` and `"az"` (e.g., `"aG"` or `"a5"` depending on digit mapping)

#### Scenario: Append at end
- **WHEN** `mid("az", "")` is computed
- **THEN** the result is `"az5"`

#### Scenario: Insert at beginning
- **WHEN** `mid("", "a0")` is computed
- **THEN** the result is lexicographically less than `"a0"` (e.g., `"50"`)

#### Scenario: Rebalance on precision exhaustion
- **GIVEN** two children with adjacent positions `"a"` and `"b"` (no room between)
- **WHEN** a third child is inserted between them
- **THEN** all children of the parent receive new evenly-spaced positions, and the IR snapshot has `N` `Set` patches (one per child)

### Requirement: NStack serialization with positions
The IR serialization of `NStack` SHALL include a `kids` array where each
entry is `{id: NodeId, pos: String, k: NodeKind}`. The canonical byte-stable
form SHALL sort the `kids` array by `pos` ascending before serializing.

#### Scenario: Serialization is deterministic
- **GIVEN** any NStack with N children at various positions
- **WHEN** the IR is serialized to canonical JSON
- **THEN** the `kids` array appears sorted by `pos`, and two serializations of the same IR are byte-identical

### Requirement: Empty NStack renders zero rows
An `NStack` with zero children SHALL render nothing (no height, no padding).
Face Law: an empty container shows its structure — zero children is a valid
state.

#### Scenario: Zero children render nothing
- **GIVEN** an NStack with an empty `kids` array
- **WHEN** the canvas projects the IR
- **THEN** the NStack contributes zero draw commands and zero layout height

