# Tasks: Self-Verifying Render Pipeline

## Implementation Order

- [x] 1. Write OpenSpec (proposal + design + spec + tasks)
- [ ] 2. Implement `sanity.hx` — white-screen diagnostic (drop into render entry TODAY)
- [ ] 3. Implement `Verify.hx` — three checks (non-empty, count, region)
- [ ] 4. Implement `Overlay.hx` — debug wireframe on failure
- [ ] 5. Instrument render entry: wrap with `Verify.paint(canvas, ir, renderFn)`
- [ ] 6. Test: white screen detected (blank canvas → FAIL)
- [ ] 7. Test: missing element detected (count mismatch → FAIL)
- [ ] 8. Test: wrong position detected (region mismatch → FAIL)
- [ ] 9. Test: production build compiles out checks (zero overhead)
- [ ] 10. Test: kernel IR change auto-updates contract (no separate spec)
