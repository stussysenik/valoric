# golem Specification

## Purpose

Supply the provider side of the proposer seam. The kernel already holds the judge:
`Repair.parseWithRepair(bytes, propose)` bounds the loop at two proposer invocations,
stops early when a proposal is byte-identical to its input, and returns the refusal
trail in encounter order (`ir_repair` 17/0). The hole is one typedef —
`typedef Proposer = String->Refusal->String`. This change fills it without widening the
algebra.

A provider returns **bytes**, never an `App`. Those bytes face the same two gates as
bytes typed by a human: gate 1 shape, gate 2 graph, path-qualified refusal on failure.
A provider therefore cannot widen the algebra, cannot suppress a refusal, and cannot
make an invalid document valid. It can only propose. This is the Determinism Principle
expressed as a type.

## ADDED Requirements

### Requirement: Two call shapes, one byte interface

The golem SHALL expose exactly two entry points. `create` takes a prompt and returns
candidate document bytes. `repair` is the existing `Proposer` — bytes plus a refusal,
returning bytes — and its signature SHALL NOT change. Neither entry point SHALL return
a parsed `App`, a `Node`, or any kernel type. The judge stays the parser.

#### Scenario: Create returns bytes, not a document
- **GIVEN** a prompt string
- **WHEN** `create` is invoked against a recorded provider fixture
- **THEN** the return type is `String` and the caller must submit it to the parser to obtain an `App` or a `Refusal`

#### Scenario: Repair signature is unchanged
- **GIVEN** the existing `Proposer` typedef
- **WHEN** a golem provider is passed to `parseWithRepair`
- **THEN** it compiles against the unmodified signature and `ir_repair` stays 17/0

### Requirement: Provider is a closed registry entry

A provider SHALL be named by a closed `ProviderKind` enum plus a record carrying
endpoint, pinned model id, and request limits. Adding a provider SHALL be adding one
enum branch, and the compiler SHALL enumerate every call site that must handle it. No
provider SHALL be special-cased in control flow.

#### Scenario: A new provider is one branch
- **GIVEN** a dummy `ProviderKind` branch added to the enum
- **WHEN** the kernel is compiled
- **THEN** compilation fails only at the switch sites that must handle it, and no call site outside the registry names a provider by string

### Requirement: Loop policy is a pure step function driven twice

The attempt count, the identical-bytes stop, and the trail accumulation SHALL be
extracted into a pure step function holding no I/O. A synchronous driver and an
asynchronous driver SHALL both run that same step function. The bound SHALL exist in
exactly one place. This resolves the proposal's open question: `Proposer` is
synchronous and `haxe.Http.request()` blocks on sys targets while the JS target has no
blocking HTTP, so a network provider cannot be passed to the synchronous entry point on
the target the face runs on. Extracting the policy — rather than reimplementing the
bound in a shell — is the decided resolution.

#### Scenario: Refactor is behaviour-preserving
- **GIVEN** the extracted step function and the synchronous driver
- **WHEN** `ir_repair` runs
- **THEN** it passes 17/0 unchanged, with byte-identical refusal trails, proving the extraction changed no behaviour

#### Scenario: Async driver honours the same bound
- **GIVEN** the asynchronous driver against a fixture that always returns invalid bytes
- **WHEN** a parse is driven to exhaustion
- **THEN** exactly two proposer invocations occur and the refusal trail matches the synchronous driver's byte-for-byte

### Requirement: Failure is a refusal, never an exception

Network error, timeout, malformed response, and quota exhaustion SHALL each become a
`Refusal` carrying the gate and path at which it occurred. No provider condition SHALL
propagate as a thrown exception. At most two provider calls SHALL occur per parse, and
an identical proposal SHALL spend nothing further — "unreachable stays unbillable."

#### Scenario: Timeout becomes a refusal
- **GIVEN** a fixture that simulates a timeout
- **WHEN** a parse is driven
- **THEN** the caller receives a `Refusal` whose rendered text names gate and path, no exception escapes, and the IR snapshot is unchanged

#### Scenario: Identical proposal stops the loop
- **GIVEN** a fixture returning bytes byte-identical to its input
- **WHEN** the loop runs
- **THEN** it stops after that proposal and makes no further provider call

### Requirement: The provider key never leaves session state

The provider key SHALL be session state, never document state. It SHALL NOT appear in a
serialized document, a ledger event, a refusal message, a log line, or
`tasks/session.log`. The gate SHALL mechanically grep those artifacts for the key's
value and fail if it appears.

#### Scenario: Key leak fails the gate
- **GIVEN** a session configured with a provider key
- **WHEN** the gate greps a serialized document, the ledger file, and `tasks/session.log` for the key's value
- **THEN** zero occurrences are found, and an injected occurrence fails the gate

### Requirement: Gates never touch the network

Every gate leg SHALL run against a recorded-transcript provider fixture, so parity,
determinism, and byte-golden discipline survive offline. A single opt-in script MAY
exercise the live provider; it SHALL require the key in the environment and SHALL NOT
be part of `verify.sh`.

#### Scenario: Gate passes with no network
- **GIVEN** no network interface and no provider key in the environment
- **WHEN** `verify_golem.sh` runs
- **THEN** every leg passes against recorded fixtures

### Requirement: A golem proposal is indistinguishable from a human one

Bytes accepted from a provider SHALL reach the ledger only as `Op` values through
`Ops.applyOp`, matching the `golem-seam` living spec. The golem SHALL NOT emit raw AST
or code strings, and SHALL NOT hold a second write path.

#### Scenario: Same write path
- **GIVEN** an accepted golem proposal
- **WHEN** it is committed
- **THEN** it travels through `Ops.applyOp` and carries writer `Golem`, and a compile-time test proves no other ledger-writing symbol is referenced
