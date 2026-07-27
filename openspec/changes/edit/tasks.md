# Tasks: m12-direct-edit — SUPERSEDED, DO NOT IMPLEMENT

> **STOP. This change is superseded by `editor` (D27, DOCS/DECISIONS.md).**
> Every task below is authored in **Nim** and predates D1's promotion to Haxe
> (2026-07-26), so implementing any of them violates D1. No unit may pick work
> from this file. `editor/tasks.md` (33 Haxe tasks, D25 agreed) covers the same
> organ: selection, property-grain edits, gesture/undo, refusal surface, and
> the <100ms wall.
>
> **The one asset not yet carried over** — do not lose it: the FALSIFIER #5
> p95 harness (tasks 35/41–42 here, `specs/direct-edit/spec.md:151`), which
> prints canonical JSON `n`/`p50`/`p95`/`max`/per-kind-p95 and trips the
> thesis-rework falsifier at p95 ≥ 100ms. It must land in `editor` before this
> change is archived. Tracked in `tasks/state.json.carry`.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/edit/NOTES.md` and stop that task — never
improvise around it. This milestone can lawfully end in FALSIFIER #5 — that
is a completed milestone, not a failure to finish.

- [ ] 1. `workbench/edit.nim` — selection: hit-test, single-select view
      state, grammar-blue render, selecting click appended as `pointer`
      event. Test: selection-appends-but-does-not-commit scenario.
- [ ] 2. `workbench/edit.nim` — gesture state machine for drag: ephemeral
      per-frame feedback, 8u snap (`round(v/8)*8`) before payload build,
      pointer/struct/mark emission on the single `append` path. Test:
      drag-event-tail scenario, lattice property (≥500 cases).
- [ ] 3. `workbench/edit.nim` — the 8 resize handles, same emission law.
      Test: handle-completeness scenario; single-path compile test (edit.nim
      compiles against a ledger stub exporting only `append`).
- [ ] 4. Property panel projection from the ir-core schema (enum/int/text),
      `key` per keystroke, `struct`+`mark` on commit. Test: fourteen-
      keystrokes-one-op scenario, inverse restores byte-identically.
- [ ] 5. Undo/redo as version-DAG reads; editing after undo branches. Test:
      undo/redo/branch scenario; add the no-undo-stack grep to
      `verify_m12.sh` and prove it can fail (fixture with a stack).
- [ ] 6. Refusal wiring: ir-core `validate()` verdicts → face-law refusal
      surface (inline sentence, refusal-soft, no modal, no "error"), one
      `reject` event, no op, last-valid-geometry rest. Test: all three
      refusal scenarios (min-size, out-of-bounds, off-scale).
- [ ] 7. Morph law: runtime state map keyed by stable node id, outside the
      snapshot. Test: counter-survives-being-moved scenario including
      undo/redo.
- [ ] 8. `workbench/harness_m12.nim` (`-d:m12harness`): deterministic
      500-step script (200 drag / 150 resize / 100 property / 50 refusal,
      fixed seed, ≥50-node canvas), `L_i = rAF-confirmed-feedback − t0`,
      canonical JSON output (n/p50/p95/max/per-kind p95). Finish
      `workbench/verify_m12.sh` incl. `NOT PROVEN:` lines; wire into root
      `verify.sh`.
- [ ] 9. **THE GATE.** Run the 500-step session on `nim js -d:release
      -d:m12harness`, Chromium, no throttling. Paste the full harness
      output — distribution JSON, machine note, and pass line or
      `FALSIFIER #5 TRIGGERED: input→feedback p95=<N>ms ≥ 100ms — workbench
      thesis rework required` — verbatim into NOTES.md. If the falsifier
      line printed: STOP. No optimization passes, no gate relaxation —
      report and end the milestone.
