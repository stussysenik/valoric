# Spec: App Construction Invariants

## Requirement: App.v SHALL be exactly 0

### Scenario: Constructing App with v=0 succeeds

GIVEN valid cells, edges, and root
WHEN `App.make({v: 0, cells: ..., edges: ..., root: ...})` is called
THEN the result is `Ok(app)` where `app.v == 0`

### Scenario: Constructing App with v!=0 is refused

GIVEN valid cells, edges, and root
WHEN `App.make({v: 5, cells: ..., edges: ..., root: ...})` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the version violation

### Scenario: Raw App construction with v!=0 is unrepresentable

GIVEN a developer attempts `App { v: 5, cells: [], edges: [], root: ... }`
THEN the Haxe compiler refuses (SchemaVersion has no public constructor for 5)

## Requirement: App.fork SHALL be a typed structure

### Scenario: fork with valid fields constructs

GIVEN `from = "abc123"` and `at = "def456"`
WHEN `App.make({..., fork: {from: from, at: at}})` is called
THEN the result is `Ok(app)` where `app.fork` is the typed structure

### Scenario: fork fields are named, not opaque

GIVEN a constructed App with fork set
WHEN code reads `app.fork.from` and `app.fork.at`
THEN both are typed `String` (or branded CreationId/VersionHash), not `JsonValue`

## Requirement: App.clock SHALL reference a valid TInt cell

### Scenario: clock referencing existing TInt cell succeeds

GIVEN a cell `"time"` of type `TInt` in `cells`
WHEN `App.make({..., clock: "time"})` is called
THEN the result is `Ok(app)` where `app.clock == "time"`

### Scenario: clock referencing non-existent cell is refused

GIVEN no cell `"ghost"` in `cells`
WHEN `App.make({..., clock: "ghost"})` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the missing cell

### Scenario: clock referencing non-TInt cell is refused

GIVEN a cell `"name"` of type `TStr` in `cells`
WHEN `App.make({..., clock: "name"})` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the type mismatch

### Scenario: clock absent succeeds

GIVEN valid cells, edges, root, no clock
WHEN `App.make({..., clock: null})` is called
THEN the result is `Ok(app)` where `app.clock == null`

## Requirement: Trusted internal construction SHALL bypass validation

### Scenario: Parser constructs App without re-validation

GIVEN the parser has already validated v, fork, and clock via gate 1+2
WHEN it calls `App.unsafe({v: 0, cells: ..., edges: ..., root: ...})`
THEN the result is an `App` with no runtime check

## Requirement: All existing corpus Apps pass construction

### Scenario: Every corpus archetype constructs successfully

GIVEN the current 25+ corpus archetypes
WHEN each is parsed and constructed via `App.make`
THEN all pass (no false positives)

## Normative

- **Primitive Law** (D107-D109): The schema version is a structural invariant.
- **Compiler Law** (D137): Haxe's abstract type system enforces this.
- **Determinism** (D86): `make` is pure — same inputs, same result.
- **Face Law**: The refusal message is a noun or value, not prose.
