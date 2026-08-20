# Spec: NodeId/CellId Smart Constructors

## Requirement: NodeId SHALL only be constructed from valid identifier strings

### Scenario: Valid ID constructs successfully

GIVEN a string `"my-node-1"` matching `[a-z][a-z0-9-]{0,63}`
WHEN `NodeId.make("my-node-1")` is called
THEN the result is `Ok(r)` where `r` is a `NodeId`

### Scenario: Uppercase is refused

GIVEN a string `"MyNode"` containing uppercase
WHEN `NodeId.make("MyNode")` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the charset violation

### Scenario: Spaces are refused

GIVEN a string `"my node"` containing a space
WHEN `NodeId.make("my node")` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the charset violation

### Scenario: Empty string is refused

GIVEN an empty string `""`
WHEN `NodeId.make("")` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the min-length violation

### Scenario: String exceeding 63 chars is refused

GIVEN a string of 64 lowercase characters
WHEN `NodeId.make(that_string)` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the max-length violation

### Scenario: String starting with a digit is refused

GIVEN a string `"1node"` starting with a digit
WHEN `NodeId.make("1node")` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the charset violation

### Scenario: String starting with a hyphen is refused

GIVEN a string `"-node"` starting with a hyphen
WHEN `NodeId.make("-node")` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the charset violation

## Requirement: CellId SHALL only be constructed from valid identifier strings

### Scenario: Valid CellId constructs successfully

GIVEN a string `"count"` matching `[a-z][a-z0-9-]{0,63}`
WHEN `CellId.make("count")` is called
THEN the result is `Ok(r)` where `r` is a `CellId`

### Scenario: Invalid CellId is refused

GIVEN a string `"COUNT"` containing uppercase
WHEN `CellId.make("COUNT")` is called
THEN the result is `Err(refusal)` where `refusal.msg` names the charset violation

## Requirement: Raw cast SHALL be unavailable to downstream code

### Scenario: External module cannot cast String to NodeId

GIVEN a file outside `kernel.ir.Ir`
WHEN it attempts `var id: NodeId = someString`
THEN the Haxe compiler refuses (no `from String` on the abstract)

### Scenario: External module cannot cast NodeId constructor directly

GIVEN a file outside `kernel.ir.Ir`
WHEN it attempts `new NodeId("foo")`
THEN the Haxe compiler refuses (private constructor)

## Requirement: Trusted internal construction SHALL bypass validation

### Scenario: Parser constructs NodeId without re-validation

GIVEN the parser has already validated the charset via regex
WHEN it calls `NodeId.unsafe(string_from_regex_match)`
THEN the result is a `NodeId` with no runtime check

### Scenario: Ser/de-ser uses unsafe path

GIVEN deserializing a canonical JSON document
WHEN the serializer reads a node id from a previously-validated document
THEN it uses `NodeId.unsafe` to avoid re-validating bytes that passed gate 1

## Requirement: Invalid NodeId in existing corpus SHALL be detected

### Scenario: Corpus contains an invalid ID

GIVEN a corpus archetype with a node id `"MyNode"` (uppercase)
WHEN the corpus is loaded and validated
THEN the load returns a `Refusal` naming the path and charset violation

### Scenario: All current corpus IDs pass validation

GIVEN the current 25+ corpus archetypes
WHEN each is loaded and its IDs validated
THEN all pass (no false positives)

## Normative

- **Primitive Law** (D107-D109): The charset is a structural invariant of the IR, not a suggestion.
- **Compiler Law** (D137): Haxe's abstract type system enforces this at compile time.
- **Determinism** (D86): `make` is pure — same string, same result.
- **Face Law**: The refusal message is a noun or value, not prose.
