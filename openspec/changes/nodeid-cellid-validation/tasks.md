# Tasks: NodeId/CellId Smart Constructors

- [ ] T1. Make `NodeId` abstract private — remove `from String`, add `private inline function new(s: String)`
- [ ] T2. Add `NodeId.make(s: String): Result<Refusal, NodeId>` with charset validation
- [ ] T3. Add `NodeId.unsafe(s: String): NodeId` for trusted internal construction
- [ ] T4. Same for `CellId` — `make`, `unsafe`, private constructor
- [ ] T5. Add `NodeId.CHARSET` constant exposing the regex for reuse
- [ ] T6. Replace all external casts (`: NodeId` from String) with `NodeId.make` or `NodeId.unsafe`
- [ ] T7. Replace parser's direct construction with `NodeId.unsafe` (it already validates)
- [ ] T8. Replace serializer's direct construction with `NodeId.unsafe`
- [ ] T9. Add `TestNodeId.hx` — valid IDs pass, invalid IDs fail, boundary cases
- [ ] T10. Add a gate leg to `verify_ircore.sh` that scans for raw `NodeId` construction outside `Ir.hx`
- [ ] T11. Run full `verify_ircore.sh` — all existing tests pass (no false positives)
