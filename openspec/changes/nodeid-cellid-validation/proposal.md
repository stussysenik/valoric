# Proposal: NodeId/CellId Smart Constructors

> **Decision:** Enforce `[a-z][a-z0-9-]{0,63}` at construction, not just in comments.

## Why

`NodeId` and `CellId` are documented as `[a-z][a-z0-9-]{0,63}` but the Haxe compiler allows any string to cast. This means:

- `"UPPER CASE!!!"` is a valid `NodeId` at compile time
- A typo like `"my--node"` (double hyphen) silently becomes an ID
- Downstream code (serialization, graph traversal, store paths) assumes the charset — breaking on invalid input
- Gate 1 already validates this at parse time, but the *type itself* lies: it claims to be a valid ID when it isn't

Every entity in the kernel references these types. Fixing this at the type level prevents an entire class of bugs.

## What Changes

1. `NodeId` and `CellId` become opaque abstracts with private `from String`
2. A validated factory `make(s: String): Result<Refusal, NodeId>` replaces raw casts
3. Existing code that constructs IDs from trusted sources (parser, serializer) uses an internal `unsafe` path
4. The parser's existing charset validation becomes the single source of truth

## Non-Goals

- Changing the wire format (canonical JSON still uses plain strings)
- Performance optimization (validation is O(n) on a 64-char string — negligible)
- Fixing every ID in the corpus in one change (the factory is the gate; existing valid IDs pass through)

## Capabilities Delivered

1. A developer cannot construct an invalid `NodeId`/`CellId` without using an explicit `unsafe` escape hatch
2. The compiler refuses `var id: NodeId = "spaces not allowed"`
3. Runtime validation at the boundary (user input, network, file system) returns a typed `Refusal`, not a crash
4. All existing valid IDs (parser-generated, corpus-seeded) pass through unchanged
