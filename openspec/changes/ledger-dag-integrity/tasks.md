# Tasks: Ledger DAG Integrity

- [ ] T1. Create `LedgerError` enum: `EMissingVersion(v: String)`, `ECycleDetected`, `EEmptyChain`
- [ ] T2. Change `Ledger.state` return type from `Snapshot` to `Result<Snapshot, LedgerError>`
- [ ] T3. Add version-existence check in the while-loop — return `Err(EMissingVersion)` on break
- [ ] T4. Add cycle detection (visited-set) — return `Err(ECycleDetected)` on revisit
- [ ] T5. Handle empty-head-empty-versions as `Ok(genesis)` (valid genesis state)
- [ ] T6. Update `Serve.foldCreation` to map `LedgerError` → `Stepped.SRefusal`
- [ ] T7. Update `Sites.handle` to map `LedgerError` → error field in listing
- [ ] T8. Add `TestLedger.hx` — valid chain passes, missing version fails, cycle fails
- [ ] T9. Add a gate leg to `verify_ircore.sh` that tests broken DAG detection
- [ ] T10. Run full `verify_ircore.sh` — all existing tests pass
