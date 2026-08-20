# Proposal: App Construction Invariants

> **Decision:** `App.v == 0`, `App.fork` is typed, `App.clock` references a valid TInt cell — enforced at construction.

## Why

`App` is the root document type. Three of its fields have documented invariants that the type system doesn't enforce:

1. `v` is "exactly 0" but typed as `Int` — any integer compiles
2. `fork` is `Null<JsonValue>` — any JSON structure is valid, fields are undocumented
3. `clock` is `Null<CellId>` — can reference a non-existent cell or wrong type

A corrupted `App` propagates through the entire pipeline: evaluator, serializer, store, served page. Catching these at construction prevents an entire class of downstream bugs.

## What Changes

1. `App.v` becomes `SchemaVersion` abstract that only constructs with `0`
2. `App.fork` becomes `Null<Fork>` where `Fork` is a typed structure `{ from: CreationId, at: VersionHash }`
3. `App.clock` is validated at construction: if set, the cell exists and is `TInt`
4. A smart constructor `App.make(...)` replaces raw struct construction
5. Existing code that builds `App` from trusted sources (parser) uses an internal path

## Non-Goals

- Changing the wire format (canonical JSON still uses `{v: 0, ...}`)
- Validating every cell/edge reference in one change (that's the next change)
- Runtime migration of existing stored documents (they're already valid if they passed gate 1+2)

## Capabilities Delivered

1. A developer cannot construct an `App` with `v != 0` — the compiler refuses
2. `App.fork` has named fields, not an opaque `JsonValue`
3. `App.clock` is guaranteed to reference a valid `TInt` cell
4. The parser's output is validated once at construction, not at every downstream use
