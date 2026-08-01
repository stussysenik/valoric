# NOTES: clock

## Task 7 — workspace Motion text corrected, TICKED (batch 14, seat C, 2026-08-01)

Task 7 asked for the workspace-shell spec's stand-in note to be removed and
its Play and Timeline bullets to point at the `clock` capability. Verifying
the spec first (a tick is a claim): the Motion section at HEAD (f87697e)
already reads "normative in the `clock` change's `motion-clock` capability —
not here" (Play bullet) and "normative in `motion-clock`" (Timeline bullet),
and the original stand-in phrasing ("Play ▶ button (starts scrubbing time)",
"no scrubber interaction beyond Play ▶ triggering evaluation time advance")
is absent — confirmed against 3942d66, which still carries it. The spec half
was already done; the remaining understatement was in `workspace/tasks.md`
5.5's NAMED LIMIT, which claimed "no node kind carries motion (`tracks()` is
empty, which is why 5.3's timeline has zero rows)" — false since task 5's
derivation and the consumer half landed.

Corrected against the tree, each fact read not assumed:

- `Project.moves(rt, id)` — the one-hop clock-edge read (ui/Project.hx:259).
- `Project.tracks(rt)` — the Timeline's rows, one per motion-carrying part
  (ui/Project.hx:274).
- `Project.ruler(rt)` — the clock cell's value leading the marks
  (ui/Project.hx:286).
- `Shell.tracks(rt)` / `Shell.ruler(rt)` delegate (ui/Shell.hx:426/433);
  `buildTimeline()` draws one `.tl-tick` per `ruler(rt)` and one `.tl-row`
  per `tracks(rt)` under the `Track` header (ui/Shell.hx:2253-2276).
- The inspector's motion row is the same derivation: `Say.rows` pushes
  `{name: "Clock", val: Project.ruler(rt)[0]}` (ui/Project.hx:713) — named
  `Clock` because `Motion` is already the style algebra's duration axis.

The corrected 5.5 text keeps the one surviving limit (rows come from `Say`,
never from a Motion-only panel) and points at `motion-clock`. No new
requirement was added anywhere; the law lives in `motion-clock/spec.md`.
No file outside `workspace/tasks.md` (this change's target text) and this
change's records was written.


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

## Task 5 — the derivation landed, the Timeline is not yet wired to it (2026-08-01, tandem batch 9 seat A)

Write set was `ui/Project.hx` + `ui/tests/TestProject.hx` only. Five other seats
held this tree, so `ui/Shell.hx` was read but never written.

**What landed in `ui/Project.hx`:**

- `Project.moves(rt, id): Bool` — the one-hop edge read. A part moves iff an
  edge whose `src` is `SCell(app.clock)` targets it. No flag, no node kind, no
  stored list; `app.clock == null` short-circuits to `false`, so a clockless
  document has no path to motion at all.
- `Project.tracks(rt): Array<Track>` — the Timeline's rows, document order, one
  per **part** rather than per binding (two clock edges onto one part is one
  row). `Track` is `{id, name}`, `name` = `Say.kind(n)`.
- `Project.ruler(rt): Array<String>` — five marks; the leading one is the clock
  cell's value now, the rest follow by the motion step. No clock ⇒ five marks
  carrying `""` (structure with no values, per the spec).
- `Say.rows` gains the inspector's motion row from the *same* call:
  `{name: "Clock", val: Project.ruler(rt)[0]}`, pushed iff `Project.moves`.

**Spec correction, and the one word the spec could not have known was taken:**
the row could not be called `Motion` — `kernel/scale/Scale.hx:501` already
spends that word on the style algebra's duration axis, so a `Motion` inspector
row would have made a bare-word `sg` query return two concepts (D53). It was
caught by the two-surfaces property, which reported *every* node as
motion-carrying including a clockless one. The row is `Clock`, which is the
noun the spec's own sentence uses ("the inspector shows that node's clock
binding"). No other clause changed.

**Red first.** The new `motion()` block against the pre-change tree:

    ui/tests/TestProject.hx:415: Class<ui.Project> has no field ruler
    ui/tests/TestProject.hx:422: Class<ui.Project> has no field tracks
    ui/tests/TestProject.hx:423: Class<ui.Project> has no field moves

Then, with the derivation written, both halves were neutered in place (backed
up, restored, `grep -c NEUTERED ui/Project.hx` = 0 after) to prove the
assertions are not vacuous:

    // tracks() body removed
    FAIL: one edge from the clock draws one row, got 0

    // ruler() reading 0 instead of the cell — "a scale drawn beside it"
    FAIL: the ruler leads with the clock value, got 0 ms
    FAIL: the ruler follows the cell, got 0 ms
    FAIL: the marks after the lead carry the value, got 240 ms
    FAIL: the ruler stands with the rows gone, got [0 ms,240 ms,480 ms,720 ms,960 ms]
    1289 passed, 4 failed

**Green.** `haxe <RES> --class-path ui --main ui.tests.TestProject --interp`

    baseline before the unit:  1250 passed, 0 failed
    after:                     1293 passed, 0 failed   (exit 0)

No fallout in the neighbours the new inspector row reaches: TestClock 94/0,
TestShell 9644/0, TestEdit 200/0.

**Task 5 is left unticked, deliberately.** Everything the task's *Test* line
names is proven, but `ui/Shell.hx:388` still reads `tracks(rt) { return []; }`
and `Shell.ruler()` still draws a scale from the token file with no document in
it — so the Timeline on screen draws zero rows for a clock-bearing document.
That is two delegating lines in `ui/Shell.hx`, which seat A may not write:

    Shell.tracks(rt)  ->  [for (t in Project.tracks(rt)) t.name]   (or Track directly)
    Shell.ruler(rt)   ->  Project.ruler(rt)                        (signature gains `rt`)

Whoever holds `ui/Shell.hx` next lands those two lines and ticks the box. Until
then the box is honest: the derivation is real and tested, the surface is not
reading it yet (D44).

**Seam noted, not taken:** `Project.stepMs()` parses the tokens resource
directly for `motion.slow`, exactly as `Shell.ruler()` does today, because
`Tok` (in `ui/Backend.hx`) has no motion accessor and `Backend.hx` was outside
this seat's write set. One `Tok.motion(key)` would collapse both reads into the
lattice's own lookup — a one-line addition for whoever owns `ui/Backend.hx`.

## Task 6 — a `clock` section landed, box NOT ticked (batch 9, seat C, 2026-08-01)

One leg added to `ui/verify_canvas.sh`, beside the closed-extension leg because
it uses the same throwaway-tree pattern. **Task 6 stays open** — three of its
requirements were not met and are named below.

**The leg: `clock: only the clock moves (falsified)`.** This is task 6's own
named red/green, made permanent inside the gate rather than performed once in a
session that will be forgotten. It copies `ui` to a temp tree, reverts
`Shell.advance` from the single-cell write to the every-`TInt` behaviour it
replaced, and asserts `ui.tests.TestClock` then fails naming the cell that
moved. No residue in the repo.

```
sed 's|return Eval.pulse(r, [{cell: id, val: VInt(cur + ms)}]);|var ds = [...]; for (c in r.app.cells) if (c.id != id) ... return Eval.pulse(r, ds);|'
```

Green on the live tree:

```
--- clock: only the clock moves (falsified) ---
PASS: the every-TInt revert is rejected, naming the cell that moved
```

The revert's own output, watched print — `TestClock` is `94 passed, 0 failed`
clean and `93 passed, 1 failed` reverted, and the one failure is exactly the
only-the-clock-moves assertion:

```
FAIL: a run moved "count" from 0 to 114
93 passed, 1 failed
```

**The leg itself was falsified too** (a leg that cannot fail proves nothing).
Scratch copy at `.../scratchpad/t3/` with the `a run moved "count"` assertion
deleted from `TestClock.hx` — the revert then compiles and passes, and the leg
correctly reports the missing assertion and drops `PASS` to 0:

```
--- clock: only the clock moves (falsified) ---
FAIL: an advance that writes every TInt cell passed the clock test
PASS-flag=0
```

**Deliberately not restated in this gate**, because a list written twice is a
list that drifts: the two gate-2 refusals (`tests.TestIr`), the three-fixture
byte-identity (`tests.TestSer`), and the no-timer grep — all already gated in
`kernel/verify_ircore.sh:177-184`, which is where they live. The comment above
the section says so, so a later session does not read the absence as an
omission. `Play`-absent-without-a-clock and only-the-clock-moves are asserted by
`ui.tests.TestClock`, which the gate has run at line 84 since task 4.

**A `NOT PROVEN` line was added** for frame-exact replay: the advance is proven
over a recorded delta sequence, not against a browser's real rAF cadence.

### Why task 6 is not ticked — three open items, none of them code

1. **Root `verify.sh` was not re-run.** Task 6 requires it. This seat is
   forbidden from running it (it launches `Valoric.app` onto the user's screen).
2. **The full canvas gate never ran either.** It refuses for the whole session:
   `REFUSED: the review port 8011 is bound — the gate waits for the review to
   end` (user's review server, PID 70590, live on 8011). Baseline and final are
   both `exit 1, 0 PASS, 0 FAIL` — unchanged, no leg-count regression. Both new
   legs were proven by extracting their sections verbatim and sourcing them with
   the gate's own `RES`/`PASS`. Overriding `REVIEW_PORT` would rebuild
   `bin/canvas.js` under the user's eyes, which is what that refusal is for.
3. **The three-target determinism replay is not reachable through this gate.**
   `ui.tests.TestClock` cannot build to `--js`: it uses `Sys.println`, and haxe
   refuses — `ui/tests/TestClock.hx:17: Accessing this field requires a system
   platform`. Making the clock replay cross-target means giving that test a
   target-neutral print, and `ui/tests/*` was outside this seat's write set.
   That is a one-line change for whoever owns `ui/tests/`, and it is the only
   code item task 6 still needs.

**Task 5's dependency, checked not assumed:** `ui/Project.hx` carries
`Project.tracks` and `Project.ruler`, so the derivation half of the
two-surfaces-agree property exists. Per this file's own earlier entry, `Shell`
is not reading it yet — so the surface-level agreement leg was not written, and
would have opened red against a surface that does not consult the derivation.
Owner: whoever holds `ui/Shell.hx` (batch 9 seat D).

## Task 6 — three-target replay closed (batch 10, seat B, 2026-08-01)

Objective: close the one code item task 6 still named — `ui.tests.TestClock`
could not build to `--js`, so the clock had no cross-target replay. Target: the
leg lands green with both red directions watched, same session.

**The change, two files.**

- `ui/tests/TestClock.hx` — `Sys.println` replaced by a `say` that writes
  through `js.Syntax.code("process.stdout.write({0})", …)` under `#if js` and
  `Sys.print` otherwise. This is not invented: `ui/tests/Golden.hx` and
  `kernel/tests/Parity.hx` already carry the identical seam for the identical
  reason, so it is re-derived, not a new helper file.
- Same file gains `replay()`: twelve recorded deltas walked over
  `kernel/corpus/clock.json`, printing the clock cell after each step and then
  the canonical state bytes (`Ir.copyApp` + write back only cells with
  `from == null`, the `Fix.stateBytes` shape). It also asserts that two runs of
  the same delta sequence from the same start agree, which is the
  no-hidden-wall-clock claim stated as an assertion rather than a comment.
- `ui/verify_canvas.sh` — one new leg, `clock: three-target replay`, inside the
  `clock` section. Re-derives `kernel/verify_ircore.sh`'s dual-target parity
  shape: build cpp, run it, diff against `--interp`, then build js and diff
  against cpp, with `NOT PROVEN: js clock replay — node not available` when node
  is absent. Nothing outside the `clock` section was touched.

**Measured deltas.**

| | before | after |
|---|---|---|
| `echo "--- ` legs in `ui/verify_canvas.sh` | 11 | 12 |
| `ui.tests.TestClock` targets that build | interp | interp, js, cpp |
| `TestClock` assertions | 94 | 95 |
| `bash -n ui/verify_canvas.sh` | exit 0 | exit 0 |

Identical on all three, byte for byte:

```
--- clock replay ---
130 146 163 179 212 228 244 294 310 326 334 350
{"cells":[{"id":"count","init":0,"ty":"int"},{"id":"t","init":350,"ty":"int"}],"clock":"t",…}
95 passed, 0 failed
```

**Green (leg extracted verbatim with the gate's own `RES`/`PASS`, since the full
gate refuses while port 8011 is bound):**

```
--- clock: three-target replay ---
PASS: cpp is byte-identical to interp over the recorded delta sequence
PASS: js is byte-identical to cpp (12-delta replay, canonical state)
LEGRESULT PASS=1
```

**Red, both directions, each planted on a throwaway `cp -R ui` with `kernel`
and `ds` symlinked — no residue in the tree.**

1. js-only drift (`#if js say("drift"); #end` after the replay header):

```
PASS: cpp is byte-identical to interp over the recorded delta sequence
FAIL: the clock replay drifts between js and cpp
1a2
> drift
LEGRESULT PASS=0
```

2. cpp-only extra advance (`#if cpp for (dt in [1,2,3]) rt = tick(rt, dt); #end`):

```
FAIL: the clock replay drifts between cpp and interp
< 130 146 163 179 212 228 244 294 310 326 334 350
> 136 152 169 185 218 234 250 300 316 332 340 356
FAIL: the clock replay drifts between js and cpp
LEGRESULT PASS=0
```

The second red also tripped the in-test guard — `FAIL: two runs of one delta
sequence disagree`, `94 passed, 1 failed` — so the assertion and the diff catch
the same class of defect independently.

**Negative result worth recording.** Mid-session the tree stopped compiling on
an error in neither of this seat's files (`kernel/emit/Emit.hx:216: Unknown
identifier : keep`) — another seat mid-edit. The leg reported it honestly as
`FAIL: ui.tests.TestClock does not build on cpp` rather than passing, which is
the correct behaviour, but it means a green from this leg is only meaningful on
a tree that compiles; it is not a clock-specific signal in isolation.

**What task 6 still needs, and who can close it.** Two clauses, both USER
sittings, neither closable by any agent:

- root `verify.sh` — launches `Valoric.app`, so it throws a window on the
  owner's screen. `DEVICE`.
- `ui/verify_canvas.sh` as one full run, and its pasted output — refuses at
  line 11 while the review server on 8011 is live. `REVIEW`, closed by the same
  sitting that ends the review.

Every other clause task 6 names is now proven: byte-identity of the fixtures and
both gate-2 refusals in `kernel/verify_ircore.sh`, the no-timer grep there, the
three-target determinism replay here, `Play`-absent-without-a-clock and
only-the-clock-moves in `ui.tests.TestClock` plus its falsified leg, and the
`NOT PROVEN:` frame-exact line. The two-surfaces-agree property waits on task 5.

## 2026-08-01 — seat A, batch 9 session 2: task 5 closed (the consumer half)

| Objective | Delta | Ablation |
|---|---|---|
| Timeline reads a clock document | `TestShell` 9644/0 → 12568/0 | leg red-first at `9647 passed, 5 failed` |
| `Shell.tracks(rt)` | `return []` → `[for (t in Project.tracks(rt)) t.name]` | `0 rows` for a 1-edge clock doc |
| `Shell.ruler(rt)` | token scale, no `rt` → `Project.ruler(rt)` | led with `0 ms`, not the cell's `114 ms` |
| timeline dock bounds | `St.tl` restored, clamped | `12517 passed, 2 failed` unclamped |

`TestProject` 1293/0 and `TestClock` 95/0 both still green after the change.
`haxe ... --main ui.Main --js /dev/null` exits 0, so the DOM path compiles.

**Two corrections the red forced, both kept as the contract.** The moving part
in the clock corpus reads **`Label`**, not `Text` — `Say.kind(NText)` is
`Label`. And a document naming **no** clock now leaves the ruler's five marks
**empty strings** rather than printing `0 ms`, `160 ms`, …: `Project.ruler`
already decided this ("keeps the marks and carries no value") and the old
`slots()` assert in `TestShell` encoded the pre-clock token scale. A time
reading with no clock behind it is a number that is true of nothing, so the
assert was rewritten rather than the derivation.

**The count jumped 9644 → 12568 for two reasons, only one of them mine.**
Seat B or C added `surfaces()` to `ui/tests/TestShell.hx` mid-session (the file
changed under this seat between two runs). This seat's own additions are
`time()` and `verbs()`; the rest of the delta is that other leg.

**Next unit: task 6**, unchanged and still two USER sittings — root `verify.sh`
(`DEVICE`) and one full `ui/verify_canvas.sh` run with its output pasted
(`REVIEW`, blocked while port 8011 is bound). The two-surfaces-agree property
task 6 said "waits on task 5" is now proven at the value level in
`TestShell.time()`; what task 6 still adds is the served reading of it.
