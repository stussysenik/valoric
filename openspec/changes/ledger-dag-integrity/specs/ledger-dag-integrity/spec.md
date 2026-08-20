# Spec: Ledger DAG Integrity

## Requirement: Ledger.state SHALL fail on missing version in chain

### Scenario: Valid chain folds successfully

GIVEN versions `[v1, v2, v3]` where v3.parent = v2, v2.parent = v1, v1.parent = null
AND head = v3
WHEN `Ledger.state(genesis, versions, ops, head)` is called
THEN the result is `Ok(snapshot)` where snapshot.state is the full fold

### Scenario: Head not in versions returns error

GIVEN versions `[v1, v2]` where v2.parent = v1
AND head = "ghost-version" (not in versions)
WHEN `Ledger.state(genesis, versions, ops, head)` is called
THEN the result is `Err(EMissingVersion("ghost-version"))`

### Scenario: Parent not in versions returns error

GIVEN versions `[v1, v3]` where v3.parent = v2 (but v2 is missing)
AND head = v3
WHEN `Ledger.state(genesis, versions, ops, head)` is called
THEN the result is `Err(EMissingVersion("v2"))`

### Scenario: Cycle in chain returns error

GIVEN versions `[v1, v2]` where v1.parent = v2 and v2.parent = v1 (cycle)
AND head = v1
WHEN `Ledger.state(genesis, versions, ops, head)` is called
THEN the result is `Err(ECycleDetected)` (does not infinite-loop)

### Scenario: Empty versions with non-empty head returns error

GIVEN versions = `[]`
AND head = "anything"
WHEN `Ledger.state(genesis, versions, ops, head)` is called
THEN the result is `Err(EEmptyChain)`

### Scenario: Empty versions with empty head returns genesis

GIVEN versions = `[]`
AND head = `""`
WHEN `Ledger.state(genesis, versions, ops, head)` is called
THEN the result is `Ok(snapshot)` where snapshot.state == genesis

## Requirement: All callers SHALL handle the error case

### Scenario: Serve.foldCreation propagates ledger error

GIVEN a stored creation with broken version chain
WHEN `Serve.foldCreation(id)` is called
THEN the result is `SRefusal(refusal)` where refusal.msg names the ledger error

### Scenario: Sites.handle lists corrupt creation with error

GIVEN a stored creation with broken version chain
WHEN `Sites.handle()` lists it
THEN the entry includes `error: "corrupted: version X not found"`

## Requirement: Existing valid ledgers pass unchanged

### Scenario: All current corpus creations fold successfully

GIVEN the current 25+ corpus archetypes
WHEN each is folded through `Ledger.state`
THEN all return `Ok(snapshot)` (no false positives)

## Normative

- **Determinism** (D86): Same broken DAG, same error, same bytes.
- **Compiler Law** (D137): Haxe's exhaustive match ensures `Ok` and `Err` are both handled.
- **Face Law**: The error message is a noun or value, not prose.
- **Primitive Law** (D107): The DAG is a structural invariant of the ledger.
