# Tasks: App Construction Invariants

- [ ] T1. Create `SchemaVersion` abstract with private constructor and `ZERO` constant
- [ ] T2. Create `Fork` typedef/class with `from: String` and `at: String` fields
- [ ] T3. Change `App.v` type from `Int` to `SchemaVersion`
- [ ] T4. Change `App.fork` type from `Null<JsonValue>` to `Null<Fork>`
- [ ] T5. Add `App.make(...): Result<Refusal, App>` with all invariant checks
- [ ] T6. Add `App.unsafe(...): App` for trusted internal construction
- [ ] T7. Replace parser's direct App construction with `App.unsafe` (gates already validate)
- [ ] T8. Replace all external App construction with `App.make`
- [ ] T9. Add `TestApp.hx` — valid App passes, v!=0 fails, bad clock fails, bad fork fails
- [ ] T10. Add a gate leg to `verify_ircore.sh` that scans for raw `App` construction outside `Ir.hx`
- [ ] T11. Run full `verify_ircore.sh` — all existing tests pass
