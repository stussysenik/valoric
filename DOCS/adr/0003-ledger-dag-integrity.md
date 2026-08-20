---
status: accepted
---

# Ledger DAG Integrity — Fail Explicitly on Broken Chains

`Ledger.state` returns `Result<Snapshot, LedgerError>` instead of `Snapshot`. A broken version chain (missing version, cycle, empty chain with non-empty head) is a user-visible error, not a silent partial fold.

Previously, if `head` pointed to a version not in the `versions` array, the while-loop `break`s silently. The result is a partial fold — some ops applied, some not. The user sees a missing-edits bug that's nearly impossible to reproduce. Now the fold fails fast with a named error.

## Considered Options

- **Status quo (silent partial fold):** Simple, but corrupts user data silently. The worst kind of failure.
- **Best-effort fold with warning:** Log a warning and return the partial result. Still corrupts — the warning is in logs, not in the user's face.
- **Explicit failure (chosen):** Return `Err(LedgerError)`. The caller decides: show a recovery UI, retry, or surface the error.

## Consequences

- `Ledger.state` callers must handle `Err`. This is enforced by the type system (exhaustive match).
- A broken creation now shows a specific error ("version X not found", "cycle detected") instead of silent data loss.
- Recovery tooling can be built on top of the named errors (e.g., "repair this chain by truncating to last known good").
