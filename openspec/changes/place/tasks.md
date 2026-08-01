# Tasks: place

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `canvas` (built,
> gate-green), `graft` (the shared pointer handler; if `graft` task 1 has not
> landed, do task 1 here against the existing single `pick()` and leave the
> extraction to `graft`).

MATLAB law: one step → compile → run its test → inspect the state → next. Never
commit or stage in an attended session. If the spec is ambiguous, write the
question to `openspec/changes/place/NOTES.md` and stop that task — never
improvise around it.

**Do not run root `verify.sh` mid-change.** `ui/verify_canvas.sh` is the gate for
every task here; the root gate runs once, at task 11.

- [x] 1. `ui/Cam.hx` — the type and the mapping. `Cam = { x: Int, y: Int, z: Int }`,
      `Z_MIN = 100`, `Z_MAX = 6400`, the closed `LADDER`, `Cam.screen`,
      `Cam.scene`, `Cam.clamp`. Pure, no DOM, compiles on `--interp`.
      Test (`ui/tests/TestCam.hx`): `scene ∘ screen == identity` within 1px for
      every ladder step × a non-zero pan; `clamp` refuses nothing and lands in
      range for inputs above, below and inside it.

- [x] 2. `ui/Cam.hx` — the anchored zoom. `Cam.zoomAt(c, px, py, z1)` with the
      pan correction computed in integer arithmetic, rounded once; `Cam.step(c, up)`
      walking `LADDER` from any `z`, including a `z` between two steps.
      Test: the anchored point is unchanged within 1px across every ordered pair
      of ladder steps; `step` from `z = 1200` gives `1500` up and `1000` down.

- [x] 3. `ui/Shell.hx` — `St.cam: Array<Cam>` replaces `St.zoom`, one entry per
      page, copied in `dup`. Delete `Shell.zoom(s, step)`. `screen()` stops
      writing CSS `width`/`height` from a percent and submits the scene through
      the camera instead.
      Test: `St.zoom` does not appear in `ui/`; page switch and return restores
      the camera; two cameras over one document serialize to identical bytes.

- [x] 4. `ui/Shell.hx` — the one mapping. `pick()`'s local `to()` is replaced by
      `Cam.scene`; the region-origin read is the single `getBoundingClientRect`
      call and it lives in `ui/Cam.hx`.
      Test: press at a part's drawn position under a non-zero pan returns that
      part's id; `getBoundingClientRect` appears exactly once in `ui/`.

- [x] 5. `ui/Project.hx` — `Project.extent(app, hits): { x, y, w, h }`, the union
      of every part's box with the device frame's box, pure and target-portable.
      Test: extent of the golden document is byte-stable across interp/js/cpp;
      extent of an empty document is representably empty, not a zero box at the
      origin.

- [x] 6. `ui/Shell.hx` + `ui/Cam.hx` — the viewport acts in the one registry:
      `Pan`, `Fit`, `100%`, `Zoom Selection`, with `⌘0`, `⇧1`, `⇧2`, and the
      strings added to `Shell.chrome`. `Fit` reads `Project.extent` and the page
      margin; `Pan` is a held gesture leaving no state on `St`.
      Test: every scenario under *The viewport carries the acts every canvas tool
      has*, including `Fit` on an empty document being inert; each act appears
      exactly once in the registry.

- [x] 7. `ui/Snap.hx` — the resolver. Three candidate sources (guide, sibling
      edge/center, lattice cell), precedence on ties, threshold `Tok.snap()` in
      **screen** pixels. Pure; the caller converts.
      Test: a candidate 5 screen px away is taken at `z = 250`, `1000` and `4000`;
      a guide beats a lattice cell on a tie; the threshold is below one lattice
      cell in screen px at `z = 1000`.

- [ ] 8. `ui/Shell.hx` — the three instruments write one value. Drag quantised on
      release through `Snap`; `↑↓←→` nudge one lattice cell and `⇧` eight, each one
      op and one undo step; inspector `X`/`Y` rows reading the held value and
      committing on `change`, quantising rather than refusing.
      Test: drag, nudge and typed number produce byte-identical documents for the
      same target cell; `13` commits as `16` and the row redraws reading `16`;
      three nudges undo in three steps and one align act undoes in one.

- [x] 9. `ui/Shell.hx` — rulers and guides. 24px bands top and left, ticks at the
      lattice, labels in scene units at the stated density; drag from a ruler
      creates a guide, drag back removes it; `Guides` on `St`, one array per page,
      in scene coordinates; `Rulers` is one registry entry.
      Test: the ruler's leftmost label reads the scene coordinate at the region
      edge; a guide's stored value survives pan and zoom; the D68 dump-toggle-dump
      assertion over `Rulers` is byte-identical.

- [ ] 10. `ui/Shell.hx` — align and distribute. Six align acts and two distribute
      acts in the registry, computing over the container's box for a single
      selection and the union for a set, committing through the same quantisation,
      one op and one undo step per act, inert on an empty selection.
      Test: every scenario under *Align and distribute are computed commands*.

- [x] 11. `ui/verify_canvas.sh` — the camera legs, then land it. The D44
      acting-control leg extended to every control this change renders (asserting
      a changed camera or document, not a bound handler); the one-frame-per-camera
      -change assertion; the printed p99 over a 200-step scripted pan with a
      bound-can-fail leg behind an injected delay; `NOT PROVEN:` for multi-touch
      pinch, non-Chromium engines, trackpad momentum and all face judgment.
      Then: paste the full gate output into NOTES.md, check these boxes, update
      `tasks/state.json`, append one `tasks/session.log` line. Run root
      `verify.sh` **once** and hand the served URL to the owner.
      **Evidence (2026-07-31, batch 8 seat A, N4).** The legs landed and
      printed: `pan: 24 moves, 0 rebuilds, one frame, 24px` · `viewport acts:
      5, each moved the camera` · `pan p99 over 200 steps: 0.6 ms (within the
      16 ms frame)` · `PASS: an injected 30ms pan frame is rejected`.
      `bash ui/verify_canvas.sh` exit 0, 28 PASS / 0 FAIL / 14 NOT PROVEN.
      **The landing clause is not this seat's**: `tasks/state.json`,
      `tasks/session.log` and the root `verify.sh` run belong to PM/QA (the
      batch 8 file split), and root `verify.sh` throws `Valoric.app` onto the
      owner's screen. Task 12's live review is still open.

- [ ] 12. **USER GATE — live review.** The owner drives the canvas: wheel-zoom,
      pinch, pan, `Fit`, `100%`, `Zoom Selection`, nudge, the numeric rows, a
      guide dragged off a ruler, an align act. The judgment is whether this reads
      as the target class (Figma / Framer / Resolve / Xcode) at the viewport.
      Record the verdict and any veto in NOTES.md; the change is not
      implementation-complete without it.
