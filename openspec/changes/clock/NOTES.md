# NOTES: clock

## Kernel half closed — tasks 1, 2, 3 (2026-07-29, attended student session)

Time is now a value the document names. `App.clock: Null<CellId>` defaults to
`null`, so every clockless fixture carries the bytes it carried before the
field existed — proven, not assumed: the parity golden diff was additive only
(3 lines added by task 2, 2 more by task 3, 0 removed).

What landed, file by file:

- `kernel/ir/Ir.hx` — the field, defaulted null; `copyApp` carries it.
- `kernel/ir/Parse.hx` — `keys()` gained an `opt` array and the node/`style`
  exception now runs through the same allow-set, so there is **one** optional-key
  mechanism instead of two. `clock` is admitted at the document root only.
  Gate 2 checks it directly after the cell table is complete (document order
  between `cells` and `edges`), reporting at path `clock`.
- `kernel/ir/Ser.hx` — emitted iff present; `Canonical.serialize` sorts, so the
  key lands between `cells` and `edges` with no ordering code.
- `kernel/tests/Fix.hx` — `clock()` fixture (`t` the clock, `ms` reads it, `count`
  an unrelated int), `deltas` (the recorded sequence, sum 114), `tick()` (one
  `Eval.pulse` write, no new entry point), `stateBytes()`, `replay()`.
- `kernel/tests/TestParse.hx` `clocks()` · `TestEval.hx` `clocks()` ·
  `Parity.hx` (a `--- clock ---` section + both refusals).
- `kernel/verify_ircore.sh` — the no-timer grep, scoped to non-test modules:
  a latency harness times by definition, a kernel module does not.

Refusal renderings, exact:

    clock: no cell named "tick"
    clock: cell "name" is str, the clock wants int

Red/green, run: with `if (a.clock != null)` forced false, TestParse reads
`84 passed, 2 failed` naming both refusals; restored it reads `88/0`. The
no-timer grep was proven non-vacuous by its first run, which failed on
`kernel/ledger/TestPerf.hx` before the rule was narrowed.

Gates: `kernel/verify_ircore.sh` **ALL GATES PASSED**, exit 0 — parse 88/0,
eval 43/0, types 128/0, serialize 21/0, interactions 44/0, site 37/0, cpp ==
golden, js == cpp. Root `verify.sh` NOT run (it launches `Valoric.app`; it runs
once when the change is finished).

## Defect found from outside, 2026-07-30 (teacher session on `expr`)

`ui/Edit.hx` rebuilds the document as `{v: app.v, cells: app.cells, edges:
app.edges, root: root}` at five sites (92, 138, 161, 225, 261), so **every node
edit in the workbench discards `App.clock`.** A defaulted field raises no
compile error in a structInit literal, so task 1-3's field is deleted silently by
a caller written before it existed. The clock survives a parse and a
re-serialize; it does not survive an edit.

Task 4 opens on this, and the structural fix lives in `expr` task 9 (`Ir.withRoot`
plus a grep for `App` literals outside `kernel/ir/`) because that change adds a
defaulted field to `Cell` and would otherwise reproduce the class.

## Next session starts here — task 4

Tasks 4-7 are the `ui/` half and none of them is started:

- **4** `ui/Shell.hx` — `Play` writes the clock cell only, by the frame's elapsed
  delta, through `Eval.pulse` and the existing `into()` seam. The registry entry
  is **absent** when the document names no clock, so toolbar, menu, palette and
  keymap lose it together (D44). The golden counter names no clock, so a
  clock-bearing document has to reach the shell for `Play` to appear at all —
  `Fix.clock()` is the fixture, and how it gets to `ui/` is the first thing to
  settle (the shell ships its document as a compile-time resource).
- **5** `ui/Project.hx` — motion-carrying is the one-hop edge read: an edge whose
  `src` is `SCell(app.clock)`. Timeline rows and the inspector's motion rows are
  both that list; the ruler reads the clock cell's value.
- **6** the gate section in `ui/verify_canvas.sh`, with the red/green being a
  revert of task 4's single-cell write to the old advance-every-`TInt`
  behaviour.
- **7** correct `workspace`'s Motion text where it now understates the tree.

Nothing here is blocked and no question was raised against the spec.
