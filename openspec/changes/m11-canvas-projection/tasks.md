# Tasks: m11-canvas-projection

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are
> language-independent. Depends on: ir-core, valoric-ds (both in flight
> tonight).**

MATLAB law: one step → compile → run its test → inspect the state in browser
or node REPL → next. Never commit or stage. If the spec is ambiguous, write
the question to `openspec/changes/m11-canvas-projection/NOTES.md` and stop
that task — never improvise around it. Precondition: ir-core and valoric-ds
gates green (golden document + `ds/tokens.json` exist).

- [ ] 1. `ui/backend.nim` — `ColorRole`, `TypeRole`, `RadiusRole`, `DrawCmd`,
      `Frame`, `Measure`, `BackendKind`, `Backend`, `newBackend` registry;
      role→token resolution reading ds tokens inside the backend only.
      Test: exhaustiveness (missing branch fails compile), every role
      resolves to a token key that exists in `ds/tokens.json`.
- [ ] 2. `ui/backend.nim` — Canvas2D implementation of `resize`/`submit`/
      `measure`. Inspect: a hand-built smoke Frame drawn in the browser.
- [ ] 3. `ui/project.nim` — `project` pure fold over IrDoc + hit list, stub
      fixed-advance `Measure` for tests. Test: golden-frame determinism
      (dual run, byte-identical canonical serialization); commit-ready
      golden frame fixture written under `ui/tests/`.
- [ ] 4. `ui/shell.nim` — DockShell from workbench tokens: rail, status bar,
      side dock with clamped resize, panel title rows, stage mount;
      `ds/valoric.css` chrome. Run `ds/lint.sh` over `ui/` now — green
      before proceeding.
- [ ] 5. `ui/shell.nim` — `Page` enum, rail switching, workspace replacement,
      the one-sentence run/history pages. Test: switch-and-return preserves
      selection scenario.
- [ ] 6. `ui/main.nim` + `ui/index.html` + `ui/serve.sh` — load golden
      document, dirty-flag render loop, first-render measurement into
      status bar + stable DOM id. Inspect: golden document visible, number
      shown, zero console errors.
- [ ] 7. Selection — pointer hit-testing + accessible fallback list in the
      canvas element + keyboard traversal driving the same state; grammar
      /grammar-soft/focus-ring highlight. Test: selection-never-writes,
      grammar-only-highlight; inspect keyboard-only session by hand.
- [ ] 8. Closed-extension check — test adding a dummy `BackendKind` member
      compiles shell/project unchanged; then remove the dummy (no residue).
- [ ] 9. `ui/verify_m11.sh` + wire into root `verify.sh`. Run the full gate
      from a clean shell; paste complete output including every
      `NOT PROVEN:` line into NOTES.md, with the measured first-render
      number (headless or manual).
- [ ] 10. **USER GATE — live review.** Start `ui/serve.sh`, hand the user the
      URL. The user drives the page (pointer and keyboard-only), judges
      visual quality against the Face Law identity — this review *is* the
      visual gate that replaced mockups. Record verdict and any vetoes in
      NOTES.md; the change is not implementation-complete without it.
