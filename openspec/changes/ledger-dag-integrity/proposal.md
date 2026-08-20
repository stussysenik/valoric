# Proposal: Ledger DAG Integrity

> **Decision:** `Ledger.state` fails explicitly on broken DAGs instead of silently partial-folding.

## Why

`Ledger.state` walks the version chain from `head` to genesis. If `head` points to a version not in the `versions` array, the while-loop `break`s silently. The result is a **partial fold** — some ops applied, some not. No error. The user sees a corrupted page.

This is the worst kind of failure: silent data corruption. The page looks mostly right but is missing edits, has broken state, or behaves inconsistently.

## What Changes

1. `Ledger.state` returns `Result<Snapshot, LedgerError>` instead of `Snapshot`
2. `LedgerError` is a closed enum: `EMissingVersion`, `ECycleDetected`, `EEmptyChain`
3. All callers handle the error case explicitly
4. A broken DAG is a user-visible error, not a silent corruption

## Non-Goals

- Auto-repairing broken DAGs (that's a separate recovery feature)
- Changing the wire format or hash recipe
- Performance optimization (the validation is O(V) — negligible)

## Capabilities Delivered

1. A broken version chain is detected at fold time, not silently ignored
2. The user sees "creation is corrupted: version X not found" instead of a broken page
3. The API returns a structured error, enabling the UI to show a recovery option
4. Data integrity is structural, not assumed
