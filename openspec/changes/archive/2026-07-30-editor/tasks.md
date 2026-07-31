# Tasks: editor (wave 4)

MATLAB law: one step → compile → run its test → inspect → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/editor/NOTES.md` and stop — never improvise around it.

## 1. Fractional index IR types

- [x] 1.1 Add `ChildEntry` type to `Ir.hx`: `{id: NodeId, pos: String, k: NodeKind}`. Change `NStack.kids` from `Array<NodeKind>` to `Array<ChildEntry>`.
- [x] 1.2 Implement `mid(a, b)` fractional index algebra (base-64, lexicographic). Test: midpoint, append, prepend, rebalance-on-exhaustion.
- [x] 1.3 Update IR serialization: `NStack` writes `kids` as sorted-by-pos array. Test: canonical byte-stable form sorts by pos.
- [x] 1.4 Update IR deserialization (parse): `NStack` reads `kids` with `id`/`pos`/`k`. Test: round-trip with golden fixture.
- [x] 1.5 Update all existing golden fixtures and tests to use new `NStack` format. Test: existing `ir_serialize` and `ir_parse` gates still green.

## 2. Pointer selection

- [x] 2.1 Wire `St.sel: Null<NodeId>` into the shell state: selection is session state, survives page switch, never written to IR.
- [x] 2.2 Canvas click → hit-test via `Project.at(hits, x, y)` → set `St.sel`. Click on empty space → clear. Append `pointer` event (zero ops if no mutation).
- [x] 2.3 Render grammar wash + ring around selected node in canvas. Test: selected-node renders crayon, unselected does not.
- [x] 2.4 Layers panel highlights selected row. Test: click node → layers row highlights; click empty → no highlight.

## 3. Overlay canvas (content + chrome)

- [x] 3.1 Add optional overlay `Frame` to `Backend.submit()`: `submit(content: Frame, ?overlay: Frame)`. Canvas2D backend composites overlay on top.
- [x] 3.2 On selection, emit overlay frame with selection rect (grammar crayon, 1px, 4px radius) and 8 resize handles (8×8 filled squares at corners + edge midpoints).
- [x] 3.3 Content frame caching: only re-project when IR mutates (dirty flag after `Ops.applyOp`). Pointer moves redraw overlay only. Test: move pointer 100px → content not re-projected.
- [x] 3.4 Drag ghost in overlay: selected node projection at 50% opacity, lattice-snapped, tracks pointer. Disappears on release.

## 4. Property edits through inspector

- [x] 4.1 Inspector projects selected node's properties from IR schema by type: enum → dropdown, integer → stepper, string → text field.
- [x] 4.2 Keystroke in field → `key` event (writer `human`). Commit (Enter/blur) → `struct` + `mark`. Coalesce to one op. Test: fourteen keystrokes, one op, inverse restores byte-identically.
- [x] 4.3 Enum fields render as closed option set (only values in the IR type). Off-scale commit → refusal. Test: out-of-range integer refuses, field reverts, `reject` event appended.

## 5. Gesture undo/redo

- [x] 5.1 `Mark` event at pointer-down breaks coalescing group. Gesture (drag/resize/commit) produces one `Op`. Test: drag = one reversible op.
- [x] 5.2 Undo (⌘Z) → `Ops.applyOp(state, Ops.invert(op))`. Redo (⇧⌘Z) → `Ops.applyOp(state, op)`. History = version DAG walk, no stack. Test: undo restores prior state; edit after undo creates sibling.
- [x] 5.3 Add grep test: no stack/array/list holding ops or snapshots for history exists in editor code. Test: grep fails if undo-stack fixture exists.

## 6. Edit loop integration

- [x] 6.1 Wire the full edit loop: pointer gesture → event → coalesce → `Op` → `Ops.applyOp(appJson, op)` → `Eval.init(app')` → dirty flag → rAF → re-project → submit.
- [x] 6.2 Dirty-flag management: overlay-only moves set overlay dirty, content dirty only after IR mutation. Content + overlay dirtiness rendered in one rAF.
- [x] 6.3 Morph law: runtime state (`eval/Rt` cell values) survives structural edits — keyed by stable `NodeId`, outside the IR snapshot. Test: counter at 7 stays at 7 after property edit + undo/redo (see `morphs()`).

## 7. Refusal surface

- [x] 7.1 Render refusal in status strip: one plain-language sentence, `bg-refusal` background, never a modal, never "error". `#note.bad` takes `--semantic-refusal-soft`; the served verdict `hush` reads the paint back against the token file. Gate: no modal API, no sentence carrying "error".
- [x] 7.2 On invalid edit: no `struct` event, no op, gesture ends at last-valid geometry, `reject` event appended. `TestEdit.rests` holds bytes, versions and every hit box across both refusals the document model can express; a refused drop now tells its sentence instead of discarding in silence, gated so no refusal branch can go quiet again. Resize-below-minimum is not representable — no node carries a coordinate (NOTES 7.2).
- [x] 7.3 Reject events (writer `human`) append through the same event path — refusals are corpus data.

## 8. Golem seam (D21)

- [x] 8.1 Golem submits `Op` through `Ops.applyOp` — same path as human edits. Compile test: editor references only `applyOp` as ledger-writing symbol. verify_editor.sh proves Ledger.commit and Ops.applyOp are sealed in Hist.hx.
- [x] 8.2 Golem proposals enter `Repair.hx` retry loop (2 attempts). Invalid proposals → refusal trail, no state mutation. Test: off-scale golem proposal refused, IR unchanged. Repair.tryProposal runs the bounded retry over Serial/Parse.
- [x] 8.3 Golem reads model (canonical JSON of `state(V)`) and event history — snapshot read, does not block concurrent writes. Repair.readModel returns canonical JSON; snapshot-test proves independence.

## 9. Gates

- [x] 9.1 Write `openspec/changes/editor/verify_editor.sh`: selection, fractional-index, property-edit, gesture-undo, refusal, morph-law, single-path, latency harness scenarios.
- [x] 9.2 Wire `verify_editor.sh` into root `verify.sh`. Run full gate from clean shell, paste output to NOTES.md.
- [x] 9.3 Print `NOT PROVEN:` lines for: multi-touch, text-projection round-trip, non-scripted input, non-Chromium engines.

## 10. THE FALSIFIER GATE (carried from the superseded `edit` change, D27)

Falsifier #5 (VALORIC.mdx §11): *hand-editing the IR can't feel direct at
<100ms → the workbench thesis needs rework.* This is the thesis-bearing wall —
the one mechanism no ancestor across seven attempts ever attempted. A measured
failure here is a **successful milestone**, not a defect to optimise away.

- [x] 10.1 `ui/HarnessEdit.hx` (compiled under a `-D editharness` flag):
      deterministic 500-step script — 200 drag / 150 resize / 100 property /
      50 refusal, fixed seed, ≥50-node canvas. Latency per step is
      `L_i = rAF-confirmed-feedback − t0`. Emits canonical JSON:
      `n`, `p50`, `p95`, `max`, and per-kind `p95`.
- [x] 10.2 **THE GATE.** Run the 500-step session on a release JS build in
      Chromium, no throttling. Paste the full harness output — distribution
      JSON, machine note, and either the pass line or
      `FALSIFIER #5 TRIGGERED: input→feedback p95=<N>ms ≥ 100ms — workbench
      thesis rework required` — verbatim into NOTES.md.
      **If the falsifier line printed: STOP.** No optimisation passes, no
      gate relaxation, no second run to get a better number. Report and end
      the change.
