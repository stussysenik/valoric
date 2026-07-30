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
