# Tasks: Serve Error Propagation

- [ ] T1. Change `Serve.foldCreation` return type from `Null<Rt>` to `Stepped`
- [ ] T2. Add `SNotFound` to `Stepped` enum (or use `SRefusal` with a "not found" refusal)
- [ ] T3. Update `Serve.renderPage` to handle `SRefusal` — render refusal HTML
- [ ] T4. Update `Serve.handle` to return structured error JSON on refusal
- [ ] T5. Update `Serve.renderEditor` to handle `SRefusal` the same way
- [ ] T6. Update `Sites.handle` to catch parse failures and include `error` field
- [ ] T7. Add `TestServe.hx` — valid doc returns HTML, corrupt doc returns refusal JSON
- [ ] T8. Update `verify_cohesion.sh` to test the refusal path
- [ ] T9. Run full `verify.sh` — all endpoints handle refusal correctly
