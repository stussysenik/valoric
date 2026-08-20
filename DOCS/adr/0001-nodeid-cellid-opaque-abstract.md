---
status: accepted
---

# Opaque NodeId/CellId with Validated Construction

NodeId and CellId are opaque abstracts with a private constructor and a validated factory (`make`). Raw `String` casts are refused by the compiler. Trusted internal paths (parser, serializer) use `unsafe` to avoid re-validation.

The charset `[a-z][a-z0-9-]{0,63}` is enforced at construction, not just documented. This prevents an entire class of bugs where invalid IDs propagate through serialization, graph traversal, and store paths. The trade-off: a few characters of boilerplate at construction sites, and a runtime check at the boundary.

## Considered Options

- **Status quo (documented but not enforced):** Comments say the charset, but the compiler allows any string. Bugs are caught only at runtime (gate 1) or silently corrupt downstream state.
- **Runtime validation only (no type change):** Keep `from String`, validate in every function that uses an ID. This scatters the invariant across dozens of call sites — easy to miss one.
- **Opaque abstract with factory (chosen):** The compiler refuses invalid construction. The invariant lives in one place (`make`). Trusted paths opt out explicitly via `unsafe`.

## Consequences

- Every external construction site must use `make` and handle the `Refusal`.
- The parser and serializer use `unsafe` — their existing validation (gate 1 regex) is the guarantee.
- Corpus load failures now surface as typed refusions, not crashes.
