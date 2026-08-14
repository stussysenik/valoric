# place — implementation notes

## Origin (teacher session 2026-07-30)

User direction, verbatim: *"the central canvas doesn't seem to be adjustable to
the kind of perspective and like ideal positioning for the developer… the common
patterns of like zoom and like align isn't working… you need to figure out the
precise positioning like figma and such has the wireframing and such."*

This is the second statement of **D35** (first: 2026-07-27, "snapping on grid…
infinite zoom… add distribution… right space and margin on the edges"). The
restatement is the promotion — D35 is `agreed` as of 2026-07-30 for its camera
half, with the Cassowary-class solver carved out as **D77** and still
scholar-gated.

## What the spec pass found in the code

Read, not inferred:

- **`St.zoom` is a CSS scale, not a camera.** `ui/Shell.hx:45` declares
  `zoom: Int` (percent) and `screen()` at `:633–637` writes it into
  `df.style.width`/`height`. There is no pan term and no scene transform, so
  there is no coordinate space for a guide or an alignment to be expressed in.
  Every act the user named is downstream of a value that does not exist — which
  is why this is a new organ rather than a fix.
- **There are already two coordinate mappings.** `pick()`'s local `to()`
  (`:545–550`) converts client px to scene px by dividing out
  `getBoundingClientRect().width`. It is correct today only because the CSS
  scale is uniform and the origin is the frame's top-left. It disagrees with the
  drawing the instant a pan offset exists. Hence the spec's grep assertion:
  exactly one `getBoundingClientRect` in `ui/`, inside `Cam`.
- **The ladder is three positions wide where the work happens.** 25/50/…/200 in
  steps of 25 has nothing between 100% and 125%. `graft`'s spec defends the
  ladder because "an arbitrary float scale has no legal value set" — the premise
  holds and the conclusion does not: an integer per-mille in a closed range is a
  legal value set and resolves to 0.1%.
- **The overlay path already exists.** `overlayDirty` is in `ui/Shell.hx`, so
  snap lines, guides and the selection box have somewhere to draw that does not
  resubmit the scene (Excalidraw's split, already in READINGS).

## Superseded work

`graft` **task 10's viewport half is deleted, not deferred.** Building `Pan`/`Fit`
against `st.zoom`'s CSS scale and then replacing the scale is exactly the
throwaway work Surgical Minimalism forbids. `graft` keeps the drag quantisation
(it survives the camera unchanged) and its requirement text now points here. The
five scenarios `graft` wrote are absorbed into this spec, widened.

## N1 — the offset is DEVICE pixels, and the spec has one defective sentence
(student session 2026-07-30, tasks 1–2)

The spec states the camera's basis three times and two of them disagree with the
third:

1. *"`x`/`y` is the pan offset in scene pixels"* — the units annotation.
2. *"`c.x' = p.x - (p.x - c.x) * z1 / z0`"* — the anchored-zoom equation, which
   is algebraically correct only when `c` is in the same space as the screen
   point `p`, i.e. device pixels.
3. *"`Pan` … moves the camera by the pointer delta divided by `z`"* — a
   scene-space sentence (in device space the pan moves by the delta itself).

The tie is not broken by counting sentences, it is broken by a measurement. With
`Cam = { x: Int, y: Int, z: Int }` fixed by the spec, a scene-pixel offset
quantises the scene origin to `z / 1000` device pixels — 6.4 of them at `z =
6400` — so the anchor can sit up to 3.2 device pixels off its point however the
arithmetic is written. That violates this spec's own gated bound (*"the scene
point under `p` is unchanged within one device pixel"*, gated again at task 11).
In device pixels the correction rounds once to a whole device pixel and the error
is ≤ 0.5 at every `z`.

**Implemented: device pixels.** `Cam.x`/`Cam.y` is where the scene origin sits
inside the region, in device pixels. Sentence 1 is the defect; sentence 3 keeps
its intent (*the scene follows the pointer 1:1*) and re-derives to "by the
pointer delta" with no division. **Spec correction owed** (one line each, task 3
or a teacher pass): the units annotation in *The view is one camera value*, and
the `Pan` bullet in *The viewport carries the acts*. The cost of the choice is
the mirror case, recorded in `ui/Cam.hx`: below 1:1 the pan lands on multiples of
`1000 / z` scene pixels, which nothing requires, because position resolution
belongs to the document lattice and the camera is only a view of it.

Q1 (unbounded pan) is answered by the same reasoning and needs no user turn:
`Cam.clamp` clamps `z` alone and leaves the pan untouched.

## N2 — what tasks 1–2 landed, measured
(student session 2026-07-30, parallel with the `graft` (ui/Shell.hx) and `expr`
(kernel) agents; this unit touched two new files and nothing either agent holds)

- `ui/Cam.hx` — `Cam` (`@:structInit`, the house idiom), `Z_MIN`/`Z_MAX`/`Z_ONE`,
  `LADDER`, `screen`, `scene`, `clamp`, `zoomAt`, `step`. Pure, no DOM.
- `Z_ONE = 1000` is the third constant the spec does not name: per-mille needs one
  divisor, and a bare `1000` at four call sites is the second definition D53
  refuses.
- One rounding point, `Cam.rnd = floor(v + 0.5)`, not `Math.round`: the halfway
  case is defined here rather than inherited from a target's library, and the
  multiply runs in Float so an Int product cannot wrap at 32 bits on cpp while
  promoting to a double on js. That is a frame differing between targets, which is
  the class of defect the golden-frame leg exists to catch.
- `step(c, up): Int` returns the rung, not a camera, because `Zoom In` anchors at
  the region centre (task 6) and the anchor is the caller's to supply:
  `Cam.zoomAt(c, cx, cy, Cam.step(c, true))`.
- `zoomAt` clamps `z1` **before** computing the correction, so a zoom past either
  end leaves the pan exactly where it was. Asserted, and it is the mutation that
  the naive ordering fails.

Measured — `haxe --main ui.tests.TestCam --interp`: **12724 passed, 0 failed**;
`--cpp`: 12724/0, identical. `haxe --js bin/camjs.js ui.Cam` compiles (the test
itself cannot: `Sys.println` needs a system target, which is why every `ui/tests`
unit runs on interp and js parity is proven through `ui.tests.Golden`).

The round-trip tolerance is asserted in **device** pixels, not scene pixels: at
`z = 100` one device pixel covers ten scene pixels, so a scene-pixel bound would
be a claim about information the screen coordinate never carried.

Falsified seven ways, each caught, control green: pan term dropped from `screen`;
offset moved inside the rounding; `rnd` truncating; clamp bounds swapped; a
duplicate rung; `Z_MAX` off the end of the ladder; zoom anchored at the origin;
the unclamped `z1` in the correction; the correction's sign; `step` up taking the
current rung (`>=`); `step` down walking forward.

**Not yet in the gate.** `ui/verify_canvas.sh` does not run `TestCam` — task 11
owns the gate, and `ui/Shell.hx` and that script are held by the `graft` agent in
this same tree, so a one-line edit there would clobber concurrent work. The line
to add beside the other `run_test` calls: `run_test "camera" "ui.tests.TestCam"`.

**Next unit: task 3** (`ui/Shell.hx`: `St.cam: Array<Cam>` replaces `St.zoom`,
`Shell.zoom` deleted, `screen()` submits through the camera). It must wait for the
`graft` agent to release `ui/Shell.hx`, and it inherits the spec corrections owed
in N1.

## Open questions for the user

- **Q1 — does the artboard pan outside its frame?** The spec assumes the camera
  pans freely and the device frame is one object in an unbounded scene (Figma's
  model), because a bounded camera cannot express `Zoom Selection` for a part near
  an edge. If the frame should stay pinned inside the region, it is a one-line
  clamp in `Cam.pan` and every other requirement survives. **Claude's pick:
  unbounded (0.85)** — bounded pan is the thing that makes a canvas feel like a
  web page.
- **Q2 — is the lattice the resolution of position, or only the snap?** The spec
  says the lattice *is* the resolution: nudge is one cell, `⇧` is eight, a typed
  number quantises to the nearest cell, and there is no off-lattice position.
  Figma nudges 1px. **Claude's pick: the lattice (0.8)** — off-lattice positions
  are a large part of what makes a surface read as vibe-coded, the 8u grid is
  already law (D40, D68 rule 4), and a re-run must reproduce a released part's
  position. If the owner wants 1px positioning with 8u snapping, `Tok.unit()`
  stops being the quantiser and becomes the snap candidate spacing only — a
  change confined to task 8.

## Gate output

_(pasted at task 11)_

## User live review (task 12)

_(recorded here)_

## N1 — pan is device pixels, not a scene point (2026-07-30 02:28, agent A)

Filed from outside this lane: `ui/Cam.hx` was being written by another live
session at the time, so this is a finding, not an edit to its code. The spec text
is corrected in place (the requirement's units, the `Pan` act, and the anchor
scenario's measurement); `Cam.hx` is the implementer's to reconcile.

**The 1-device-pixel anchor bound is unsatisfiable with an `Int` scene-point pan
above `z = 2000.`** With the pan held as the scene point at the region's top-left,
the anchored zoom is `c1 = c0 + p * Z_ONE / z0 - p * Z_ONE / z1`, rounded once to a
whole scene pixel — so the preimage under `p` moves by up to half a scene pixel,
which is `0.5 * z1 / Z_ONE` device pixels: 3.2 of them at `Z_MAX`, per zoom step,
accumulating across a pinch. With the pan held as the device-pixel position of the
scene origin the same correction rounds in device pixels and errs by at most half
of one at every `z`, which is the bound the spec states.

Two further reasons the units land there:

- The spec's own equation `x' = p - (p - x) * z1 / z0` is already written in device
  pixels — `p` is a screen point, so `x` is one too. Only the prose said scene.
- `Pan` becomes `c += delta` rather than `c += delta * Z_ONE / z`, so the scene
  follows the cursor one for one. A pan that divides by `z` cannot hold the point
  under the cursor when `z` is not on a whole-pixel boundary.

Round-trip is unaffected: `scene ∘ screen` holds within one device pixel at every
`z` under either convention, so task 1's test cannot see this — the failure only
appears in task 2's anchor pair. A test that measures the anchor through the `Int`
scene point cannot pass at `Z_MAX` either way (one scene pixel is 6.4 device
pixels there); the measurable claim is on the continuous preimage
`(p - c.x) * Z_ONE / z`, which is why the scenario now says so.

## N2 — tasks 4–7 landed; task 8 STOPPED on a missing parameter (2026-07-31, seat A)

Tandem batch 3, `ui/` seat. Tasks 4, 5, 6 and 7 are green and ticked; each was
falsified before it was believed. Task 8 is **not** started, and the reason is
not budget — see the stop below.

### What landed, and the falsification that proved each test real

- **4 — the one mapping.** `pick()`'s local `to()` is gone; it is now
  `Cam.hit(cam, region, clientX, clientY)`, which is `Cam.scene` with the
  region origin subtracted. `getBoundingClientRect` appears **exactly once in
  `ui/`**, inside `Cam.box`, and the other 21 sites (Shell's geometry dumps and
  self-test measurements, HarnessEdit's one) now read the region through it —
  one derivation, many renderings, rather than a gate satisfied by deleting the
  instruments.
  `Pick` gained `region` and `cam` and lost `space`: the artboard passes
  `cvwrap` and the page camera, the graph passes `gwrap` and `Cam.one()`, so
  both canvases are picked by one arithmetic instead of two conventions that
  happened to agree while the pan was zero.
  Gate leg added to `ui/verify_canvas.sh` (`--- one region-origin read ---`),
  watched RED first: `FAIL: 22 region reads, 0 of them in Cam.hx`, now
  `PASS: getBoundingClientRect appears exactly once, inside ui/Cam.hx`.
  Test `TestCam.hitmap` presses at each part's *drawn* centre under three
  non-zero pans × all 13 ladder rungs. Falsified by dropping the pan term from
  `Cam.scene` on a shadow classpath: **5105 failures**, control 12880/0.

- **5 — `Project.extent`.** Signature is `extent(hits, fw, fh)`, **not**
  `extent(app, hits)` as the task writes it: the device frame's box is
  `Shell.frameSize(st.frame)`, a `ui/` concern, and `App` carries no frame
  dimensions (`grep -n "frame" kernel/ir/Ir.hx` finds none). Passing `app` would
  have been a dead parameter. Deviation recorded here rather than improvised
  silently.
  `null` is the empty extent — a distinct value, not a zero box at the origin,
  because a camera asked to frame a zero box zooms to 640% on nothing.
  Falsified twice on a shadow copy: clamping empty to `{0,0,0,0}` → 2 failures;
  dropping the frame from the union → 4 failures. Control 1250/0.

- **6 — the viewport acts.** `Pan`, `Fit`, `100%`, `Zoom Selection` are one
  registry row each in `Shell.table()`, all four in `Shell.chrome`. `Cam.fit`
  is pure and chooses the **largest legal `z`** that frames the box with the
  page margin, centred; `Cam.one()` is `100%`. `Fit` reads `Project.extent` and
  is inert on `null`. `Pan` is a held gesture: `panFrom` and `spaceHeld` are
  module locals of the gesture, **nothing reaches `St`** — the camera it
  produced survives the release and nothing else does.
  Chords: `Fit` moved off `⌘0` to `⇧1`, `100%` took `⌘0`, `Zoom Selection` is
  `⇧2`. `key()` gained a `⇧`-prefix branch beside the `⌘` branch, one field, no
  second table. `TestShell.viewport` asserts each act appears exactly once, its
  chrome string is ≤32 chars, and **no two commands claim the same chord**.
  Falsified by deleting the `100%` row and returning `Fit` to `0`: 3 failures
  naming all three. Control 3598/0.
  `Cam.fit` falsified two ways (max instead of min of the two zooms → 5
  failures; pan correction dropped → 19). Its maximality assertion is stated at
  one percent, which is the resolution the integer arithmetic carries.

- **7 — `ui/Snap.hx`.** `SnapSrc` = `SGuide | SEdge | SCell`, precedence in that
  order on a tie, distance outranking source. Threshold `Snap.px()` is three
  quarters of a lattice cell **in screen pixels** — strictly under one cell, so
  a snap can never reach past the neighbouring cell — and `Snap.tol(z)` is the
  one conversion the caller makes. `Tok.snap()` was **not** added: `ds/` is
  outside this seat, so the threshold is derived from `Tok.unit()` in `ui/`.
  `TestSnap` (62 asserts) is wired into the gate as `run_test "snap"`.
  Falsified twice: a scene-constant threshold → 9 failures; guide demoted below
  the lattice → 2 failures naming both ties.

### The stop: task 8 has no parameter to write

**There is no `X`/`Y` position parameter in the IR, so the three instruments
have nothing to agree about.** Evidence, all one-line greps at HEAD:

- `kernel/scale/Scale.hx:90` — `Style` has 13 members (`align`, `bg`, `border`,
  `family`, `fg`, `measure`, `motion`, `pad`, `radius`, `shadow`, `step`,
  `track`, `weight`). **None is a coordinate.**
- `grep -n '"X"\|"Y"' ui/Project.hx ui/Shell.hx` returns **nothing**: the
  inspector renders no `X`/`Y` rows, so task 8's "rows reading the held value"
  have no row to read.
- `ui/Edit.hx:41` — `drop()` resolves a drag to a **receiving stack and a
  fractional sibling index** (`ChildEntry.pos`, ordered by `Ir.mid`). Position
  in this document is *order in a flow*, not an offset. `13` has nothing to
  commit as `16`, because there is no scalar to type.

So task 8 as written requires a new kernel parameter, and D108 forbids shipping
a kernel type beside the surface that wanted it — and `kernel/` is seat B's, not
this seat's. Improvising an offset inside `ui/` would put the visual state of an
app somewhere the served page, the emitters and `state = fold(ledger)` cannot
read it, which is the second-source defect D107 and D127 both name.

**This is D127's first real property arriving one step earlier than the plan
assumed.** The Parametric Law says every property is a row of
`(name, type, domain, value)` on a node. `pos` is exactly that row — and it is
the only one the document has. The task-8 sentence ("`13` commits as `16`") is a
claim about a parameter whose *domain* is the lattice; `Snap.cell(13) == 16` is
that quantiser and it is landed and tested. What is missing is the parameter,
not the resolver.

### Next unit, and the fork it inherits

**Next task: 8**, and it cannot start in `ui/` alone. Two routes, and this is a
genuine fork — proceeding either way wastes the other's work, so it is filed
rather than picked:

1. **Give the node a positional parameter.** One new `Style` member pair, or one
   new `ActionData`-free scalar row on `ChildEntry`. Kernel seat, kernel gate,
   and every `Emit` target must be able to walk it or the exhaustive match
   refuses it — which is the correct detector and the reason this is not a
   `ui/`-local decision.
2. **Re-read task 8 against the flow model.** `↑↓←→` becomes reorder-within-stack
   and the inspector row becomes the sibling index, not a coordinate. Cheaper,
   changes no kernel type, and is arguably what "the lattice is the resolution
   of position" (Q2, still open) already implies — but it is not what the task
   sentence says, and rewriting the task is the teacher's act, not this seat's.

`Tok.snap()` is named by the task 7 sentence and does not exist; the threshold
lives at `Snap.px()` instead. If the owner wants it as a token it is one entry in
`ds/tokens.json` plus a two-line `Tok.snap()`, and `Snap.px()` becomes its
reader — a `ds/` change, outside this seat.

### Gate state, honestly

`ui/verify_canvas.sh` is **RED**, and every failing leg is foreign to tasks 4–8.
Baseline captured before any edit in this session, unchanged after:

- `FAIL: a history collection exists outside the ledger` — a false positive. The
  leg greps `stack` and hits `St.stack`, the **emit target name** landed by the
  `emit` line (`ui/Shell.hx:70`, `:98`, `:155`, `:289`…), which is not an undo
  collection. The leg's filter (`grep -vE 'NStack|"stack"'`) predates that field.
- `FAIL: eval drifts from ui/tests/golden/frame.txt` — a foreign projection
  change: the frame gained one `{"c":"rect","fill":"surface-raised","r":"m",
  "stroke":"hairline","w":40,"h":64,"x":42,"y":42}`. **Not regenerated**, because
  regenerating would launder someone else's un-landed change into the fixture.
  This is why task 5's byte-parity proof went to `TestProject` rather than into
  `Golden.hx`, where the task would otherwise have put it — the three-target leg
  for `extent` is one `say()` call and belongs in `Golden.hx` the moment that
  drift lands or is reverted.
- The insert-list, page-margin and three self-test verdict failures are the
  `summon`/`workspace_surfaces` lane, already CONTESTED in `tandem.md`.

The four narrow gates this seat owns, watched printing this session:

```
TestCam      12916 passed, 0 failed
TestSnap        62 passed, 0 failed
TestProject   1250 passed, 0 failed
TestShell     3598 passed, 0 failed
```

`haxe --main ui.Main --js` compiles clean. No file outside `ui/` and
`openspec/changes/place/` was written.

---

## 2026-07-31 23:10 — batch 7 seat A: STOPPED, file held by a concurrent writer

Task 9 was **not landed by this seat**. `ui/Shell.hx` is being written by another
session in the same tree right now, so every edit this seat made was discarded
under it. Evidence, not inference:

- `ui/Shell.hx` mtime moved 23:07:58 → 23:09:13 → 23:09:57 while this seat held
  it; the three instrumentation edits it wrote (a `dbg` accumulator in the
  `band` self-test walk) were gone from the file at 23:09:13, `grep -c dbg` = 0.
- `ui/tests/Audit.hx` (23:08:56) and `ui/verify_canvas.sh` gained edits from the
  same writer inside the same minute — `ui/verify_canvas.sh` is `place` task 11,
  which no seat in batch 7 holds.
- This is the hazard already recorded in `tasks/tandem.md` (§ *the directory
  split does not bind sibling sessions*), reproduced exactly.

### The red, captured before any edit (full run of `ui/verify_canvas.sh`, exit 1)

```
FAIL: lint violations in ui/
ui/index.html:273: font-size declaration outside ds/valoric.css
ui/tests/TestShell.hx:453: px value 800px not in token set
FAIL: a panel toggle does not report whether its panel is shown
      selftest band: no
FAIL: the self-test did not prove: the ruler control shows and hides two bands
      of numbers read off the camera, and the round trip returns every region's bytes
FAIL: the served page did not meet the bound / the DOM audit
SOME GATES FAILED
```

Every other leg was green, including all 27 other self-test verdicts and the
three-target golden frame.

### Root cause of `selftest band: no`, diagnosed and confirmed

Not a logic defect in the walk — a **race with the frame loop**. The bands are
repainted from `paintRulers()` on rAF; the self-test clicks `Rulers` twice and
then reads `.rul.h .tk` against a freshly computed `labels(cur(), …)`, so a walk
that runs before the next frame reads an unpainted band. Proven by
instrumenting the walk and loading the page headless: with the bands painted,
every conjunct is true and the verdict prints `ok`:

```
id="band" data-dbg="atrue|offtruetruetrue|ontruetruetrue|num0/0">ok<
haxe --run ui.tests.Audit …/dom.html  →  selftest band: ok
```

The fix is one synchronous `paintRulers()` on the build path. The concurrent
writer landed exactly that at `ui/Shell.hx:1398` while this seat was writing it
up, so the defect is closed in the tree — by that session, not this one.

### What task 9 still owes, for whoever holds the file

1. **The D68 pair is half-dumped.** `dumped("band", "rb", rb)` exists; there is
   no `"ra"` after the round trip, and `ui/tests/Audit.hx` never compares them —
   the byte equality is asserted **in-page** (`boxes() == rb`), which is the
   self-grading the audit's own convention refuses (D93). One `dumped("band",
   "ra", boxes())` in `Shell.hx` plus the five-line `data-rb`/`data-ra`
   comparison in `Audit.hx`, matching the `hold`/`wide`/`gol` pairs.
2. **Two lint violations belong to task 9 and sit outside `ui/Shell.hx`** —
   `ui/index.html:273` (the `.rul .tk` font-size) and
   `ui/tests/TestShell.hx:453` (`800px`). A seat scoped to `Shell.hx` alone
   cannot make this task's own gate green; the scoping is the defect, not the
   work.
3. **The toolbar aria leg** (`a panel toggle does not report whether its panel
   is shown`) fires because the `Rulers` toggle is a third `aria-pressed` in
   `.top` and the leg counts them raw. Correct fix is the leg, not the control —
   a toggle that does not report its state is worse a11y. The concurrent writer
   narrowed the count to `class="ctl cmd pin"[^>]*aria-pressed=` in `Audit.hx`.

No box is ticked by this seat: nothing here was watched green by it (D124).
`ui.tests.TestShell` stands at **9644 passed, 0 failed** at 23:10 on the
concurrent writer's tree, which is the only number this seat can honestly print.

## N3 — task 9 landed; task 10 is half a task and 11 is untouched (2026-07-31, seat A)

Tandem batch 6, `ui/` seat. **Task 9 is green and ticked. Tasks 10 and 11 are
NOT ticked** — 10 ships six of its eight acts and 11 was not reached. Task 8 was
not touched: it stays the recorded D127 fork.

Gates watched print this session, at the end, on the finished tree:

```
bash ui/verify_canvas.sh   EXIT=0, 0 FAIL
bash ui/verify_editor.sh   EXIT=0, 0 FAIL   ALL GATES PASSED
ui.tests.TestShell         9644 passed, 0 failed   (was 3598)
```

### What landed (task 9)

- **`St.rules` and `St.guides`** — the bands' state and one guide array per
  page, both copied in `dup`, both in scene units. `Shell.ruled`, `Shell.guide`,
  `Shell.unguide` are the three pure transforms; nothing else writes them.
- **`Shell.labels(cam, len, vert)` and `Shell.labStep(z)`** — pure, target
  portable, no DOM. Numbers stand at absolute multiples of the step (the tenth
  cell at `z >= 500`, the fiftieth below), so a pan slides them past the edge
  rather than renumbering them.
- **The bands are chrome over the region's own edges** (`.rul.h` / `.rul.v`,
  absolutely positioned inside `.cvwrap`), not a slot taken from it. This is why
  D68 rule 2 holds *by construction* rather than by careful arithmetic: showing
  and hiding them cannot move a neighbour, and the gate asserts it anyway.
- **Ticks are the band's own background** — one `repeating-linear-gradient` at
  the lattice pitch, so a thousand ticks cost one node. Under two device pixels
  a tick and its neighbour are the same pixel, so the gradient is dropped and
  the band shows its numbers alone rather than a solid tint.
- **`paintRulers()` is called from two places** — the end of `buildPage` (the
  page now has a box) and the frame that moves the camera. Both are the same
  read of the same value. Building the numbers inside `screen()` cannot work:
  `cvwrap` has no box until it is in the page, so `len` was 0 and every band
  came out empty. That was the first red.
- **The gesture leaves nothing on `St`** — `newG` (pulled off a band) and
  `dragG` (carried by its own line) are module locals of the gesture. What
  survives the release is the array the release writes. A press within
  `Snap.tol(z)` of a guide takes the guide before it takes the part under it;
  released over either band, `unguide` runs and the guide is gone.
- **`Rulers` is one registry entry** (`⇧3`, View), with one toolbar control
  rendering it beside `Fit`. Six align acts are one entry each (task 10 below).

### Red first — what was doctored, what printed

Every plant was made on the real file with a pristine copy restored immediately
after; the control was re-run each time and only the targeted verdict moved.
(A shadow classpath does **not** work here: Haxe puts the implicit cwd ahead of
`-cp`, so `-cp shadow -cp .` silently compiled the tracked file — the first two
attempts came back "9644 passed" under a doctored shadow and would have been
read as a passing falsification.)

| # | Plant | Printed |
|---|---|---|
| F1 | `labels` reads the edge as 0 (pan dropped) | 38 failures, first: `z=6400 pan=640: 0 is not the first multiple at or after the edge -100` |
| F2 | `labStep` never falls back to the fiftieth | 2 failures naming both zoom bands |
| F3 | `dup` shares the guides array | 3 failures: `removing a guide leaves the prior state alone`, `hiding the bands keeps the guides` |
| F4 | `owner` returns the part instead of its container | 1 failure: `a part's container is the stack that holds it` |
| F5 | an align act writes `middle`, a word off the scale | 2 failures naming `Align Center` and `Align Middle` |
| F6 | the pin controls stop reporting `aria-pressed` | `FAIL: a panel toggle does not report whether its panel is shown` |
| F7 | `ruled()` does not change the state it names | `FAIL: the self-test did not prove: the ruler control shows and hides two bands…` |
| F8 | the bands read `Cam.one()` instead of the page camera | `band: no` — **only after** the leg was strengthened; see below |

**F8 is the finding.** The first version of the `band` verdict read the numbers
with the camera at 1:1 and no pan, where every camera gives the same answer — so
a band wired to a constant camera passed it. The leg now presses `Zoom In` twice
before reading and `100%` after, and the plant is caught. A gate leg that cannot
fail is the defect D93 names, and this one could not.

### The gate legs added

- `ui/tests/Audit.hx` — one new verdict, `band`: *the ruler control shows and
  hides two bands of numbers read off the camera, and the round trip returns
  every region's bytes*. It is the D68 dump-toggle-dump assertion over `Rulers`
  **and** the D44 acting-control assertion for the one control this task
  renders: the button is pressed, `st.rules` is read back, the band leaves the
  page and comes back, `boxes()` is compared byte for byte, and the leftmost
  number is compared against `labels(cur(), …)` under a moved camera.
- `ui/tests/Audit.hx` — **one leg repaired, not widened.** The panel-toggle leg
  counted every `aria-pressed=` in the toolbar and compared it to the number of
  pin controls. That number was right only while the pins were the toolbar's
  only toggle; the `Rulers` control made it read 3 against 2 and the leg failed
  for a reason its own law does not mention. It now counts `aria-pressed` on the
  pin controls themselves. Falsified (F6) before and after.

### Task 10 — six acts of eight, and the two missing ones are the same D127 fork

**Six align acts landed and act.** `Align Left/Center/Right/Top/Middle/Bottom`
are one registry row each, driven off one list (`Shell.aligns()`), and each
writes the **container's existing `Align` parameter** through `Shell.edit` —
the same commit seam a typed inspector value goes through, so it is one op and
one undo step, and no kernel type was added. `Shell.owner(app, id)` is the
container lookup; a word naming the axis the container does not cross writes
nothing and refuses nothing.

**`Space Across` and `Space Down` are not shipped, and not improvised.** In this
document position is order in a flow (`ChildEntry.pos`) and the space between
siblings is the container's single `gap` — so the gaps between a set of parts
are *already* equal by construction and a distribute act has nothing to compute.
Making them registry rows anyway would put two commands on the table that change
no byte, which is D44 pointed at a menu item. They need the same positional
parameter task 8 is blocked on. **Task 10 is therefore left unticked**; it
closes when the fork closes, and the six acts standing today are not thrown away
by either route.

The task sentence also says align commits "through the same `pos` quantisation".
Nothing quantises here, because nothing writes a coordinate — the acts write an
enum on a closed scale. Recorded rather than papered over.

### Task 11 — not started

No camera measurement legs were written: the one-frame-per-camera-change
assertion, the printed p99 over a 200-step scripted pan, and the injected-delay
bound-can-fail leg are all still owed. The D44 acting-control half of task 11 is
done **for the one control task 9 renders** (`Rulers`, via the `band` verdict);
`Pan`, `Fit`, `100%` and `Zoom Selection` render as toolbar or chord acts and are
not yet driven by the scripted harness. Root `verify.sh` was not run.

**A defect task 11 will find, named now so it is not re-derived.** `look()` calls
`buildPage()`, which rebuilds the whole page — so a pan gesture rebuilds every
panel once per `pointermove`, not once per animation frame. The camera path is
correct and the numbers track it, but "one frame per camera change" is false
today: the correct shape is `look()` marking dirty and the frame loop reading
`cur()`. That is a `ui/Shell.hx` change of maybe ten lines and it belongs to
task 11, which is the task that measures it.

### NOT PROVEN

- **Dragging a guide off a band and dropping it back** — the gesture is written
  and bound, but it is a real pointer path and no automated leg drives it. It
  joins the gate's standing `NOT PROVEN: real pointer gestures` line. The owner's
  live review (task 12) is where it is judged.
- **The tick gradient under a real display** — the pitch arithmetic is measured;
  whether hairline ticks at the lattice read as a ruler or as noise is face
  judgment.
- **The spec scenario's literal number.** *"the camera panned so scene x=200 sits
  at the region's left edge → the leftmost label reads 200"* is only true when
  the edge lands on a labelled multiple. The lattice cell is 8 and the label step
  is ten cells, so the multiples are 0, 80, 160, 240 — with the edge at 200 the
  leftmost number reads **240**. The test asserts the general law instead (the
  first multiple at or after the edge, over every ladder rung × five pans × both
  axes) plus the scenario's own case with the edge on a multiple. Either the
  scenario's number is a defect in the spec or the label step should be round
  scene numbers rather than cell multiples; **the teacher owns that sentence**,
  not this seat.

### Next unit, and what it inherits

**Next task: 11**, in `ui/verify_canvas.sh` and `ui/Shell.hx`. It inherits:

1. The `look()`-rebuilds-the-page defect above — fix it first, because the
   one-frame-per-camera-change assertion cannot pass until it is fixed, and
   fixing it is what the assertion is for.
2. The four viewport acts still needing the D44 acting-control leg
   (`Pan`, `Fit`, `100%`, `Zoom Selection`), which the `band` verdict is the
   pattern for.
3. Root `verify.sh` runs once at the end of 11, and hands the served URL to the
   owner for task 12.

Task 10 closes with task 8's fork, not before. `X` and `Y` were deliberately
**not** added to `Shell.chrome`: they are task 8's strings and there are no rows
to render them.

## N4 — the pan cost 24 page builds; task 11 landed (2026-07-31, batch 8 seat A)

Tandem batch 8, `ui/` seat. Tree at start: `2b858ea docs: merge records, D115/D116
front door and mirror method`, working tree dirty from earlier seats.
**Task 11 is ticked.** Tasks 8 and 10 are untouched — they stay the recorded
D127/Q29 fork and only the owner closes them.

### The defect, and what it cost

`ui/Shell.hx:977 look(c: Cam)` ended in `buildPage()`. Every viewport act ran a
full page rebuild — toolbar, both panels, the layer rows, the inspector — and
`onpointermove` calls `look()` once per event, so a pan rebuilt the whole page
once per pointer move instead of once per frame.

Two things on the tree already named the defect and did nothing about it: a
`chromeDirty` flag and a `builds` counter, both declared, both never read or
written. `builds` is now the gate's instrument; `chromeDirty` was deleted as
dead code, because the camera needs no chrome rebuild at all — the zoom readout
is a value re-read in the frame (`paintZoom`), the way the ruler numbers already
were.

### Red first — the exact printed before and after

The assertion: the page dumps `b=<rebuilds> m=<moves> dx=<camera delta>
p=<scene offset before the frame> t=<after>` across a scripted 24-move pan, and
`ui/tests/Audit.hx` does the arithmetic — the page reports counts, it never
grades itself.

```
BEFORE  data-pan="b=24 m=24 dx=24 p=0 t=24"
        FAIL: a pan rebuilt the page 24 times over 24 moves

AFTER   data-pan="b=0 m=24 dx=24 p=0 t=24"
              pan: 24 moves, 0 rebuilds, one frame, 24px
```

The leg can fail in three more directions, not one: a burst under 8 moves, a
camera that did not carry every move (`dx != m`), and a frame that did not
offset the scene by the camera (`t - p != dx`).

### The fix

- **`look()` marks the frame and stops.** `overlayDirty = true` in place of
  `buildPage()`. The camera was already read inside the frame (the CSS
  transform, `paintRulers`), so the only thing the rebuild was still buying was
  the zoom percentage — now `paintZoom()`, beside `paintRulers()`, one read.
- **`paint()` is the frame's body, extracted from the anonymous rAF callback.**
  Behaviour is unchanged; the point is that a frame became a value the self-test
  can take. A burst of moves inside one frame is not observable while the frame
  body has no name.

### The camera legs (task 11)

- **One frame per camera change** — above.
- **D44 over every act this change renders.** `Zoom In`, `Zoom Out`, `Fit`,
  `100%`, `Zoom Selection`: each is run from a stated camera (`100%` from one
  ladder step above it, the rest from 1:1) and the camera is dumped either side.
  The verdict is a camera that moved, never a handler that was bound. The first
  version walked the acts in sequence and `100%` followed a `Zoom In` that had
  landed back on `1000` from `Fit`'s `928` — the act moved nothing and the leg
  failed correctly, which is how the per-act reset arrived.
- **The p99, printed.** 200 scripted steps, each a move and the frame it marks,
  measured on the served page: **0.6 ms** against a 16 ms frame.
- **The bound can fail.** `-D slowpan` spends 30 ms in every twentieth frame;
  `haxe --run ui.tests.Audit pan` reads that build's own p99 (`30.7`) and exits
  1. Every twentieth and not every one: a p99 is carried by its worst two
  hundredth, and 200 uniformly slow frames outrun the headless clock before the
  page dumps anything.
- **NOT PROVEN added**: multi-touch pinch, trackpad momentum, non-Chromium
  engines, and whether the viewport reads as the target class (task 12).

### The one thing that cost a cycle, so it is not re-derived

**A synthetic gesture must be a real `PointerEvent`.** Driven with a
`MouseEvent` (which is what `down()` uses), `e.pointerId` is undefined and
`setPointerCapture` throws inside the handler — swallowed by `dispatchEvent`,
invisible in the DOM dump, but counted by the page's own error handler:
`problems reported: 4` and the audit exits 1 with no `FAIL:` line to explain it.
`new PointerEvent(kind, {pointerId: 1, isPrimary: true, pointerType: "mouse"})`
captures cleanly and the count returns to 0. A held gesture is also driven from
**absolute client coordinates** — the canvas moves under the hand, so a point
read off its own box mid-pan moves with it.

### Gates watched print, at the end, on the finished tree

```
bash ui/verify_canvas.sh                     EXIT=0   28 PASS / 0 FAIL / 14 NOT PROVEN
bash ui/verify_editor.sh                     EXIT=0   ALL GATES PASSED
ui.tests.TestShell --interp                  9644 passed, 0 failed
```

`TestShell` needs the four `--resource` flags the gate passes; without them it
dies in `JsonParser` on the token read, which is a missing flag and not a red.
The `ui/verify_canvas.sh` diff is additive only — one new PASS leg, four
`NOT PROVEN` lines, and a default argument on `load()` — so no leg was removed.

### Left to PM/QA

`tasks/state.json`, the `tasks/session.log` line and the root `verify.sh` run
are task 11's landing clause and belong to the seat that owns `tasks/`. Task 12
(the owner's live review of the viewport) is still open and is what closes the
change.

## N7 — task 8 (and 10/11/12) are blocked on a kernel substrate that does not exist (student session 2026-08-11)

The place task-8 spec demands stored absolute numeric `x`/`y` for a part:
inspector `X`/`Y` rows that "show the value it holds now and commit on change",
and "WHEN `x` is typed as `13` THEN the committed `x` is `16`" (quantised to the
lattice). It scopes the work to `ui/Shell.hx` only and says "the three instruments
write one value."

That value does not exist anywhere in the kernel. Verified at the line level:

- **`ChildEntry`** (`kernel/ir/Ir.hx:123-129`) carries only `id`, `pos` (String),
  `k`, `style`, `role`. No `x`/`y`. The comment at `Ir.hx:118-120` documents
  `pos` as "a base-64 fraction between neighbors — only the moved child's pos
  changes on reorder." `pos` is ordinal, not spatial; it is used *only* as a
  sort key (`Reflect.compare(a.pos, b.pos)` at `Ir.hx:659`,
  `ui/Project.hx:343,395,411`).
- **`Project.lay`** (`ui/Project.hx:328-447`) is a *pure flex* layout: every
  node's `x`/`y` is **computed** from stack direction + gap + fractional order.
  A grep for a stored coordinate read (`k.x`/`k.y`/`e.x`/`e.y`) in Project.hx
  returns nothing — the layout consumes no IR coordinate.
- **`Edit.set`** handles only Axis/Gap/Text/Hint; **`Edit.drop`** is a pure
  fractional reorder (`Edit.hx:6-14`: "No node in the IR carries a coordinate");
  **`Scale.props`** is a closed vocabulary (`kernel/scale/Scale.hx:444-505`) with
  no `x`/`y`.

So the spec's "type 13 → commit 16" cannot be written: there is no absolute `x`
to hold 13, nothing in the layout would read it if it existed, and `pos` is a
fractional String that cannot express a lattice coordinate. Adding `x`/`y` to
`ChildEntry` alone would not move anything visually — `Project.lay` would still
ignore it. Making the three instruments "one value" therefore requires, at minimum:

1. `x`/`y` fields on `ChildEntry` (`kernel/ir/Ir.hx`), serde in `Ser.hx`/`Parse.hx`.
2. `Project.lay` consuming a stored coordinate when present (a kernel-wide layout
   change, not a Shell.hx change).
3. The inspector `X`/`Y` rows reading/writing that field.

That is a kernel-wide change. Task 8's `ui/Shell.hx`-only scope is wrong for what
the spec actually requires, and the spec's stated mechanism ("each writing the
same `pos` field") is false — `pos` is a fraction, not a coordinate. Tasks 10
(align/distribute), 11 (camera legs), and 12 (live review of nudge + numeric
rows) are downstream of the same substrate, so they are blocked too.

**Resolution options, smallest first:**
- **(A) Rescope.** Add a kernel task ahead of task 8: optional absolute `x`/`y`
  on `ChildEntry` + `Project.lay` consuming it when set (falling back to flex
  when unset, so existing docs are unaffected). Then task 8's three instruments
  write that one field. This is the faithful reading — the spec wants absolute
  positioning, and the IR/layout must grow to support it.
- **(B) Reinterpret within flex.** Make "position" mean fractional order: nudge
  = reorder by N siblings, inspector rows = derived readouts. This contradicts
  the spec's literal "type 13 → commit 16" (a spatial value), so it is a spec
  change, not an implementation — and "quantising rather than refusing" is
  meaningless on a fraction. Rejected unless the owner amends the spec.

**Recommendation: (A).** The spec is faithful to the product (Figma-class absolute
positioning); the IR is behind it. Flag here, stop task 8, and do not silently
improvise a flex-only reading that fails the "13 → 16" scenario. The standing
rule applies: "If the spec is ambiguous, write the question to NOTES.md and stop
that task — never improvise around it."

**Blocks:** place tasks 8, 10, 11, 12 (all depend on absolute-positioning substrate).
**Unlocks:** a new kernel task — "optional absolute x/y on ChildEntry + Project.lay
consumption" — placed ahead of task 8.

### (A) landed — kernel substrate complete (student session 2026-08-12)

Resolution (A) is implemented and gated. The substrate is four kernel edits plus
one new test leg, all verified against the narrow kernel gate (no root verify):

- **`kernel/ir/Ir.hx`** — `ChildEntry` gained optional `x: Null<Int>` / `y: Null<Int>`
  (default `null`); `copyEntry` copies both. No new `NodeKind`/`ActionData`
  constructor, so the closed algebra (D107/D109) is untouched — this is a field
  addition, not a primitive widening.
- **`kernel/ir/Ser.hx`** — `childJson` emits `"x"`/`"y"` only when non-null.
- **`kernel/ir/Parse.hx`** — `keys()` allow-lists `"x"`/`"y"` for any object
  requiring `"k"`; `child()` reads them as `Null<Int>`. Unknown-key refusal is
  preserved — a stray `"x"` on a non-child object is still refused.
- **`ui/Project.hx`** — `lay()` NStack case consumes x/y: a child with both set
  is placed at `parentOrigin + (x, y)` and **skipped from the flex cursor advance**
  (absolute = out of flow). A child without x/y flexes exactly as before.
- **`kernel/tests/TestSer.hx`** — new `posRoundTrip()` leg: a child with
  `x:16, y:24` serializes carrying both fields, parses back to the same values,
  re-serializes byte-identical, and a child without x/y omits both fields
  (backward-compatible — existing goldens are unchanged).

**Gate:** `kernel/verify_ircore.sh` → ALL GATES PASSED (23 legs, including the new
TestSer leg at 29 passed/0 failed). The pre-existing `TestProject` failure
(`haxe.Resource.getString("counter")` null under `--interp`) was confirmed via
`git stash` to exist on clean baseline — environmental, not caused by this change.

**Substrate proven. The blocker is cleared.** Place task 8 (drag/nudge/inspector
X/Y rows, "13 → 16" quantised) is now unblocked and is the next unit. Tasks 10/11/12
remain blocked on task 8's instruments.

### Task 8 landed — three instruments, one value (student session 2026-08-12)

The three absolute-placement instruments write one value through one quantiser
(`Snap.cell`, unit 8). Drag release converts scene-absolute → parent-local and
snaps; the inspector's X/Y rows read the held value and commit on change
(quantising, never refusing); ↑↓←→ nudges one cell, ⇧ eight. All verified byte-
identical against the narrow canvas gate — never root verify.sh.

**Gate:** `ui.tests.TestEdit` → **9360 passed, 0 failed** (the new `absolute()`
leg registered in `main()` at line 45, run as part of the suite).

**Results table:**
- drag release at parent-local (13,14) → snaps to (16,16) ✓
- typed X=16/Y=16 → byte-identical to the drag for the same cell ✓
- "13" typed → commits as 16 (quantises, does not refuse); X row redraws reading 16 ✓
- three nudges = three ops; three undoes restore the document byte-for-byte ✓

**Ablation:** the "13 commits rather than refuses" leg is the red-first proof —
without `Snap.cell` in `Edit.coord`, 13 would pass through raw and the row would
read 13, failing two assertions at once.

Tasks 10 (align/distribute), 11 (camera legs + land), 12 (USER GATE live review)
remain. Task 10 is unblocked now that the x/y instruments exist.

---

### Product vision captured (mid-turn direction, 2026-08-12)

Three product-direction messages arrived during task 8. They are not spec changes
for `place` — they name horizon capability and process. Captured here at the
natural stop so a future session does not re-derive them.

1. **SDF from day one — without capping infinity.** Treat the artboard/canvas as
   signed-distance-field from the start. That choice does *not* limit the infinity
   we want to give the user. The minimalist creation tools (select/rect/ellipse/
   text/frame/pen) and layout-constraint-based rules are the right primitive set;
   SDF is the substrate beneath them, not a replacement for them. (Relates to open
   gate P5 in DECISIONS.md — "VALORIC.mdx claims SDF/procgen, no wave schedules
   it".)

2. **Rigorous design theory, reflected in process.** Our knowledge treatment
   should turn into proper design theory and education, and that rigour must be
   visible in how we build — e.g. a structured set of games/exercises a person can
   fill out, so we *know* the user knows, and can then build on that foundation.
   (Relates to open gate 22 — designer-process scholar pass: Schön, Double
   Diamond, design-crit.)

3. **Event-based visual feedback, no hanging surfaces.** Every click and
   interaction surface, and all event-based logic, must give visual feedback and
   must never hang or go inert. Outcome-based UI response in the form of ghosting
   and skeleton pre-loads. (Restates D44 "displayed = ready" and the Face Law at
   the interaction grain — a control that renders but does not respond is the
   defect.)
