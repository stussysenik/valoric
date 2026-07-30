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

## Task 4 done, 2026-07-30 (student, agent A)

The runtime path was already in `ui/Shell.hx` and untestable: the advance sat
inside the rAF closure, so nothing headless could assert on it. Task 4's real
work was the seam.

- `Shell.span(prev, now): {ms, mark}` and `Shell.advance(rt, ms): Null<Stepped>`
  — the two halves the rAF callback now composes, placed **above** the `#if js`
  boundary at Shell.hx:350 because they touch no browser (the first attempt put
  them inside it and the interp test could not see them).
- `span` improves on the code it replaced: the old block reset `pulse0` to `now`
  on any consumed frame, so a sub-millisecond remainder was discarded every
  frame. `mark = prev + ms` keeps it, and a display above 1000Hz advances the
  clock instead of truncating to zero forever. `RESUME = 100.0` is the gap past
  which a frame is a tab coming back, not elapsed time.
- `advance` returns `null` for a document naming no clock, which is the
  strongest form of only-the-clock-moves: there is no path by which time
  reaches a second cell.
- The fixture reaches `ui/` already — `kernel/corpus/clock.json` ships as the
  `clock` resource and `ui/Main.hx` selects it on `?doc=clock`. The question
  NOTES left open is closed; `Fix.clock()` was not needed.
- `ui/tests/TestClock.hx` — **58 passed, 0 failed**. Play absent from table and
  menu without a clock, present exactly once with one; `count` unmoved across
  the recorded delta sequence while `t` reads +114; stop/resume continues from
  the stopped value; the frame-delta properties above.
- Wired: `ui/verify_canvas.sh` `run_test "clock"`, and `RES` gained the `clock`
  resource so the gate's `ui.Main` build matches `ui/serve.sh`'s.

**Found and fixed on the way** (no task owned it): `Shell.samples` was never
extended when `NImg` and `NGrid` entered the IR (`range` task 4, landed
unchecked), so the Insert list, the palette and the command table offered 6 of
the 8 parts the grammar speaks. Every other `ui/` switch already handled both.
`samples` gained `NImg("", "Image")` and `NGrid(C2, Within, [])` — alt is
non-empty because `range` names a gate-2 refusal for an empty one, and a sample
the gate would refuse is a dead control (D44).

Suite after: TestShell 3122/0, TestProject 1239/0, TestEdit 171/0, TestHist
33/0, TestCam 12724/0, TestTok 85/0, TestLog 17/0, TestClock 58/0.

### What still stands between task 6 and a green `ui/verify_canvas.sh`

All five are pre-existing on `HEAD` (verified by stashing) and none belongs to
`clock`. Task 4 cleared four failures and introduced none.

1. `ui/index.html:403` — `400px` is off the token lattice.
2. `ui/tests/golden/frame.txt` — eval drifts from the golden; the artboard's
   command stream changed under the style work, the golden did not.
3. `Rule Ink` — an inspector row not named by a noun (style rows, `range`).
4. Chrome strings over 32 characters: the `tip` HUD in `Shell.hx:1315-1332` is
   second-person instruction throughout (`Insert a part inside this
   container`). Whether the HUD is rewritten as nouns or deleted is a face
   decision, not a rename — it is not improvised here.
5. The served page did not meet the bound / the DOM audit.

## Next session starts here — task 5

- **5** `ui/Project.hx` — motion-carrying is the one-hop edge read: an edge whose
  `src` is `SCell(app.clock)`. Timeline rows and the inspector's motion rows are
  both that list; the ruler reads the clock cell's value. `Shell.tracks()` at
  Shell.hx:290 returns `[]` today and is the seat for it.
- **6** the gate section in `ui/verify_canvas.sh` — `run_test "clock"` is already
  wired, so what remains is byte-identity of the three fixtures, both gate-2
  refusals, the three-target determinism replay, the no-timer grep, and the
  red/green revert of task 4's single-cell write. The five failures above must
  fall first or the gate cannot go green.
- **7** correct `workspace`'s Motion text where it now understates the tree.

Nothing here is blocked and no question was raised against the spec.
