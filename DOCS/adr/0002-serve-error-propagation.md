---
status: accepted
---

# Serve Error Propagation — Refusal as Data

When `Serve` encounters a parse refusal or ledger error, it propagates the typed `Refusal` (gate, path, msg) to the user instead of discarding it as `null` and returning a generic "Not found".

Previously `foldCreation` returned `Null<Rt>` — the refusal was silently lost. Users saw a 400 with no explanation. Now `foldCreation` returns `Stepped` (which includes `SRefusal`), and the endpoint renders the refusal text. Debugging a corrupted creation takes seconds instead of a dive into server logs.

## Considered Options

- **Status quo (null → "Not found"):** Simple, but masks real failures. Users can't distinguish "doesn't exist" from "is corrupted" from "parse failed".
- **Throw exceptions:** Would require try/catch at every call site. Exceptions are invisible to the type system — easy to forget.
- **Typed error return (chosen):** `Stepped` is exhaustive. The compiler forces every caller to handle `SRefusal`.

## Consequences

- `foldCreation` callers must handle three cases: success, refusal, not-found.
- The API response includes `gate`, `path`, `msg` on error — enabling structured UI.
- `Sites.handle` now distinguishes "corrupt" (listed with error) from "missing" (absent).
