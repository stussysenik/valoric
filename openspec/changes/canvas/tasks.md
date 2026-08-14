# Tasks: m11-canvas-projection

> **Language: Haxe — D1 agreed 2026-07-26. Depends on: kernel, face (both
> built and gate-green).**

MATLAB law: one step → compile → run its test → inspect the state in browser
or node REPL → next. Never commit or stage. If the spec is ambiguous, write
the question to `openspec/changes/canvas/NOTES.md` and stop
that task — never improvise around it. Precondition: ir-core and valoric-ds
gates green (golden document + `ds/tokens.json` exist).

- [x] 1. `ui/Backend.hx` — `ColorRole`, `TypeRole`, `RadiusRole`, `DrawCmd`,
      `Frame`, `Measure`, `BackendKind`, `Backend`, `newBackend` registry;
      role→token resolution reading ds tokens inside the backend only.
      Test: exhaustiveness (missing branch fails compile), every role
      resolves to a token key that exists in `ds/tokens.json`.
- [x] 2. `ui/Backend.hx` — Canvas2D implementation of `resize`/`submit`/
      `measure`. Inspect: a hand-built smoke Frame drawn in the browser.
- [x] 3. `ui/Project.hx` — `project` pure fold over App + hit list, stub
      fixed-advance `Measure` for tests. Test: golden-frame determinism
      (interp/js/cpp, byte-identical canonical serialization); commit-ready
      golden frame fixture written under `ui/tests/`.
- [x] 4. `ui/Shell.hx` — DockShell from workbench tokens: rail, status bar,
      side dock with clamped resize, panel title rows, stage mount;
      `ds/valoric.css` chrome. Run `ds/lint.sh` over `ui/` now — green
      before proceeding.
- [x] 5. `ui/Shell.hx` — `Page` enum, rail switching, workspace replacement,
      the one-sentence run/history pages. Test: switch-and-return preserves
      selection scenario.
- [x] 6. `ui/Main.hx` + `ui/index.html` + `ui/serve.sh` — load golden
      document, dirty-flag render loop, first-render measurement into
      status bar + stable DOM id. Inspect: golden document visible, number
      shown, zero console errors.
- [x] 7. Selection — pointer hit-testing + accessible fallback list in the
      canvas element + keyboard traversal driving the same state; grammar
      /grammar-soft/focus-ring highlight. Test: selection-never-writes,
      grammar-only-highlight; inspect keyboard-only session by hand.
- [x] 8. Closed-extension check — test adding a dummy `BackendKind` member
      compiles shell/project unchanged; then remove the dummy (no residue).
- [x] 9. `ui/verify_canvas.sh` + wire into root `verify.sh`. Run the full
      gate from a clean shell; paste complete output including every
      `NOT PROVEN:` line into NOTES.md, with the measured first-render
      number (headless or manual).
- [ ] 10. **USER GATE — live review.** Start `ui/serve.sh`, hand the user the
      URL. The user drives the page (pointer and keyboard-only), judges
      visual quality against the Face Law identity — this review *is* the
      visual gate that replaced mockups. Record verdict and any vetoes in
      NOTES.md; the change is not implementation-complete without it.
- [x] 11. Drawing-tool gesture wired to canvas creation. `Tools.hx` state
      machine (keys V/R/O/T/F/P → `st.tool`) now consumed by the artboard
      pointer handlers: a drag on empty space with a non-Select tool begins
      a tool gesture (`dragTool`), advances on move, and on up commits a
      grid-snapped node — `toolKind`/`mint`/`place` → `morph` → `buildPage`
      → `Edit.move` absolute pin → select + flash. `Edit.mint` made
      exhaustive over `NCheckout` (stem `chk`). Gate: `ui.Main` JS build
      green (`HAXE_EXIT=0`, `bin/canvas.js` produced, zero `Unmatched
      patterns`); registry gate 1323/0. Visual confirmation is task 10.
