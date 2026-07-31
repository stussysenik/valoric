# morph — tasks

Student session. Implement `specs/morph/spec.md` exactly. Port shape from
`reference/ir-experiment` M5 (`__mountIR` / `__remountIR`) — read it before writing.
Gate with `kernel/verify_morph.sh`; do not run root `verify.sh` until finished.

- [x] 1. Read `reference/ir-experiment/src/ir/state.nim` and its M5 remount path. Record
      any mechanism the spec does not cover as a spec bug, not an improvisation.
- [x] 2. Implement `survive(oldApp, newApp)` as a pure function returning the survival
      record: survived / added / dropped / reset ids. Union equals the union of both
      documents' cell ids.
- [x] 3. Survival predicate is exactly `id in both && Ir.eqTy(oldTy, newTy)`. No
      heuristics. Prove field-order-independent record types survive.
- [x] 4. Implement `mount(app)` — every cell at `init`.
- [x] 5. Implement `remount(oldState, oldApp, newApp)` using the survival record. Retyped
      cells reset; no coercion path exists in the code.
- [x] 6. Gate the candidate through gate 1 and gate 2 before carrying any state. Prove a
      refused morph leaves state, render, and ledger head byte-identical.
- [x] 7. Commit the morph through `Ops.applyOp`. Prove one undo restores document and
      values together.
- [x] 8. Test against `kernel/corpus/*.json`: morph each corpus app into each other and
      assert the survival record matches a golden.
- [x] 9. Write `kernel/verify_morph.sh` beside the code it proves.
