# canvas — implementation notes

## Retarget: Nim → Haxe (D1 agreed 2026-07-26)

The canvas artifacts were authored while D1 was contested, with the header
"Language: Nim — PROVISIONAL ON D1 ... a D1 veto re-targets bindings, every
law survives." D1 landed on **Haxe**. These are the bindings that moved. No
requirement, scenario, or bound changed.

- **R1 — module layout.** `ui/backend.nim` → `ui/Backend.hx`,
  `ui/project.nim` → `ui/Project.hx`, `ui/shell.nim` → `ui/Shell.hx`,
  `ui/main.nim` → `ui/Main.hx`. Haxe types are one-per-file-per-module with
  capitalized module names; the four-module decomposition is unchanged.
- **R2 — `DrawCmd` is an enum with payloads**, not an object variant.
  `enum DrawCmd { DRect(...); DText(...); DLine(...); }` is the same closed
  algebra in Haxe's idiom and matches `Ir.NodeKind` in the kernel, so the
  separate `DrawKind` tag enum the Nim draft needed disappears — the enum
  constructor *is* the tag. Exhaustiveness is enforced identically: a switch
  missing a branch fails to compile.
- **R3 — `Option[T]` → `Null<T>`.** Haxe's null-safety on enums/abstracts
  gives the same "absent is representable, unchecked access is not" law
  without a wrapper allocation. `sel: Null<NodeId>` reads as the spec means.
- **R4 — the Canvas2D implementation is `#if js`-guarded inside
  `ui/Backend.hx`.** The spec's module layout is preserved exactly (one
  backend file), and because the DOM half compiles out on other targets,
  `ui/Project.hx` can run on `--interp`, `--js` *and* `--cpp`. That upgrades
  the golden-frame scenario from two runs to four byte sequences (interp, js,
  cpp, committed golden) — strictly stronger than the drafted requirement,
  and consistent with the kernel's cpp==js==eval parity gate.
- **R5 — three semantic aliases ADDED to `ds/tokens.json`.** The spec
  requires every `ColorRole` to map 1:1 to a semantic alias, but the Face Law
  named none for the raised surface, the hairline, or the focus stroke.
  Added: `surface-raised: paper-0`, `hairline: paper-40`, `focus: blue-40`.
  Additive only — no existing token value changed, the crayon law holds
  (paper = neutral surface, blue = grammar/focus), and `ds/verify_ds.sh`
  stays green. `CDot` is the one role that resolves to a top-level token
  (`grid-dot`) rather than an alias, because `grid-dot` is a standalone hex
  in the Face Law and not a ramp step — aliasing it would invent a value.
- **R6 — gate script named `ui/verify_canvas.sh`**, not `verify_m11.sh`, to
  match the repo's existing convention of naming gates after the capability
  (`verify_ds.sh`, `verify_ircore.sh`).

Ancillary: `ds/lint.sh` now scans `ui` in addition to `src`/`web`, honours a
`LINT_DIRS` override, and skips `tests/fixtures` paths — the spec requires
lint to run over `ui/` while also requiring a deliberately-dirty fixture to
live at `ui/tests/fixtures/`, which would otherwise fail the gate forever.
The gate runs lint twice: clean over `ui/` (expect zero) and pointed at the
fixture dir (expect non-zero, naming both violations).

## Open questions for the user

_(none yet — recorded here if the spec turns out ambiguous mid-build)_

## Gate output

_(pasted at task 9)_

## User live review (task 10) — **VETOED 2026-07-26**

Verdict: **rejected on usability.** The user's words: "zero idea of how to use
this or essentially even operate this… nothing is giving familiarity and it
wouldn't pass the Design of Everyday Things."

What the gate proved and what it missed: every mechanical law passed — token
purity, projection determinism across three targets, closed extension, keyboard
reachability, first render 6.6–27.9ms against the 100ms bound, zero console
errors. None of that is evidence a human can operate the screen. The gate had
no scenario a *person* could fail, so the face shipped with:

- **No signifiers** — `B` / `R` / `H` are single letters in a 48px rail. Nothing
  says "build", "run", "history" without hovering for a tooltip.
- **No conceptual model** — the dock reads `cells 1 · edges 1 · nodes 3`. That
  is the IR's vocabulary, not a person's. Nothing on screen says what the
  artifact *is* (a counter app) or that this is an app *builder*.
- **No discoverability** — there is no visible action anywhere. Selection is the
  only interaction and it is invisible until you already know to click.
- **No empty state** — two of the three pages say only "built in a later wave",
  which reads as a broken product rather than a staged one.
- **No feedback loop** — clicking `+1` on the stage does nothing, because the
  stage is a read-only projection. A drawn button that cannot be pressed is a
  false affordance in Norman's exact sense.

Standing consequence (D13): the canvas **substrate** (backend algebra, pure
projection, hit map, accessible list, dirty-flag loop, gates) stands and is not
reverted — it is the correct architecture and every law it proves still holds.
The canvas **face** is unapproved. No further UI code until a visual direction
is proposed and the user approves it.

The spec defect this exposes belongs in the spec, not in a patch: the
`canvas-projection` requirements contain no usability scenario. Adding them is a
teacher-session change to this spec, gated on the user's direction call.

## Rebuild after the veto (direction: "the app, alive")

User picked the direction; the spec was amended before any code (three ADDED
requirements: the stage shows the app running · every screen answers what/do/
happened · run is the app without the workbench). What changed:

- **The stage runs the app.** `project` now folds over ir-core's `Rt`, so text
  nodes show live slot values and clicking a button calls `Eval.press`. The
  read-only law is intact and now *tested on bytes*: the counter reaches 3 and
  `Ser.serializeApp` is unchanged throughout (a press is state, not an edit).
- **Words, not glyphs.** Rail entries read Build / Run / History.
- **Plain language, derived.** `Say` reads the document and speaks: "Shows the
  number", "Button \"+1\" — adds 1 to the number". A test asserts the words
  cell/edge/node/slot/stack never reach a surface, and the DOM audit re-checks
  it on the served page.
- **The parts list moved out of the canvas** into the visible dock (R7): a
  focusable list *inside* `<canvas>` is reachable by a screen reader and
  invisible to a sighted keyboard user — compliance without access. One visible
  list now serves both, and the canvas carries a text alternative.
- **Honest empty state.** History names what will live there and offers the
  action that exists. Run shows the same app without builder chrome.

Gate additions: app is named and described · rail labelled · an action present ·
all parts listed · zero grammar words visible. Canvas gate = 696 assertions,
`verify.sh` green across waves 1–3.

Still unproven and stated as such: a first-time user's ability to operate this
(only the live review answers it), the run/history DOM (audit reads the build
page), pressing through a real click, and text entry on the stage.

## N-face2 — the prose gate was the defect (2026-07-26, second review cycle)

User verdict on the rebuilt face: *"this looks still vibe-coded rather than a
production toolset… the design should do the talking… too much insertion of
unnecessary text."* Target class named and recorded as **D15**: Figma / Framer /
Webflow / Linear / Resolve / Xcode, macOS-first, app distribution present.

The narration was not a slip — it was **required by the gates**:

- `ui/tests/audit.py` failed unless `class="sub"` held ≥20 characters of prose.
- `TestShell.pages()` asserted every page carried a >20-char `pageWhat` string.

Both repealed (**D17**). Replaced by the Face Law (CLAUDE.md §Face Law), checked
mechanically in three places:

- `Shell.chrome` — the closed set of literal strings the chrome can display;
  `TestShell.law()` walks it for the ceiling (32 chars), ≤2 words, label case,
  no prose punctuation, no grammar word, no address/instruction/excuse.
- `Say` — the same law over strings *derived from the document* (`kind`, `val`,
  `rows`, `app`), re-checked in `TestProject.plain()`.
- `audit.py` — the same law over every text node of the served DOM, plus
  structural checks: a named thing, a labelled page switcher, a command, every
  part named by kind, ≥2 property values, the part count in the status strip.

Face changes: activity rail deleted (the page switcher is a labelled segmented
control in the toolbar, so `B/R/H` cannot recur); Layers tree with real depth;
property inspector that falls back to the app when nothing is selected;
mono status strip carrying selection · parts · first-render ms · problems;
History shows the ledger's own columns with zero rows instead of a sentence.

Token respec (**D16**, contested until reviewed): achromatic neutrals replace
the warm `paper` cream ramp; chrome type 11/12/14; radii 2/4/6; Inter → system-ui,
SF Mono for numerics; `track` scale added (tight/flat/wide) so uppercase micro
labels stop needing raw `em`. Crayon roles, semantic aliases and the 8u lattice
are unchanged. Panel/desk boundaries now carry surface value and space instead of
hairlines — the rule from `stussysenik.com` the user pointed at (monochrome,
whitespace as divider, `◆` before uppercase micro labels, mono metadata).

`openspec/changes/face/specs/face-law/spec.md` still states the OLD token values.
That drift is deliberate: no spec hardens before the user's live review (D16).

## N-gate1 — an interrupted gate left the instrumented build served (2026-07-27)

The `verify_canvas.sh` bound-can-fail leg compiles `ui.Main` with `-D slowrender`
— a 150ms busy-wait before the first frame — over the same `bin/canvas.js` the
dev server hands to a reviewer, then restores the clean build on the next line.
The run was killed between those two statements. `bin/canvas.js` was left
instrumented (108340 bytes, containing the busy-wait) and `bin/dom_slow.html`
was left at zero bytes; the served page was that build until it was rebuilt
(108287 bytes, injection absent, verified by grep and by the served byte count).

Defect and fix: a sequential restore only covers the path where the script
reaches it. The restore is now a `clean()` function bound to `trap ... EXIT INT
TERM` alongside the server kill, so any exit path restores the reviewable
artifact; the normal path still calls `clean` before clearing the trap.

Standing consequence: the last full `verify_canvas.sh` run did not complete, so
the canvas gate results carried in `tasks/state.json` are from the prior
complete run, not from the current tree. Re-run before the change is recorded
implementation-complete — after the live review, not during it, since the gate
binds the same port the review uses.

## N-gate2 — the bound was measuring the self-test, not the page (2026-07-31)

`verify_canvas.sh` took ONE headless load, `?selftest`, and read both the
first-render field and the verdicts off it. The in-page self-test runs on the
main thread before the first frame, so its cost lands inside the number the
100ms bound is measured against: six loads of one unchanged tree gave
98.0/98.5/95.4 ms with `?selftest` and 15.7/10.3/15.0 ms without it. The gate
had been flapping at its own bound for days while the product sat 6x inside
canon 12, and the number was climbing with the verdict count — a gate measuring
its own instrument.

The bound is not the defect and did not move. There are now two loads with two
purposes: `bin/dom_plain.html` (no query) carries the first-render law, read by
`Audit fr`; `bin/dom.html` (`?selftest`) carries the verdicts, regions, states
and reachability, read by the full audit, which no longer asserts `fr` at all.
The bound-can-fail leg turns `Audit fr` on the `-D slowrender` build, so the
falsification exercises the same path the law does.

Proven: 15.5 ms exit 0 on the real load; red at 150.4 (OVER), at `—` (never
reported), at `fast` (not a number), and at exactly 100.0 — the bound is
exclusive, `>= BOUND_MS` fails.

## Drawing-tool gesture → canvas creation (2026-08-12)

**Objective.** Make the dead `Tools.hx` drawing-tool state machine (keys V/R/O/T/F/P)
the creation gesture on the artboard: a drag on empty space with a non-Select tool
commits a grid-snapped node into the document, reflected in the Layers panel — the
penpot-like creator surface the stop hook demanded, with information architecture
snapped to one lattice.

**Change.** `ui/Shell.hx` — added `dragTool` static; `onpointerdown` begins a tool
gesture on empty space when `st.tool.tool != TSelect`; `onpointermove` advances it;
`onpointerup` commits via `toolKind`/`mint`/`place` → `ui.Hist.Doc.morph` →
`into` → `buildPage` → `Edit.move` (absolute pin on the `Snap.cell` lattice) →
`morph` → select + flash. Added `toolKind()` helper (TText→NText, else NStack).
`ui/Edit.hx` — `mint` made exhaustive over the `NCheckout` IR constructor (stem
`chk`); the in-flight checkout addition had left a total function incomplete and
the whole `ui.Main` build red.

**Delta.**
- `ui.Main` JS build: red (Unmatched patterns: SCheckout × N, NCheckout × 1) → green
  `HAXE_EXIT=0`, `bin/canvas.js` 777 KB, zero error lines. The Shell.hx SCheckout
  cases were already on disk (other seats); only the `Edit.mint` NCheckout case was
  load-bearing from this unit.
- Registry gate: 1323 passed / 0 failed (no regression; delta from prior 1294 is
  other seats' in-flight Shell.hx work, not this unit).

**Ablation.** Without the `case NCheckout(_, _): "chk"` line in `Edit.mint`, the
build stays red (`Unmatched patterns: NCheckout`) — confirmed the case is what
unblocked `ui.Main`, not the Shell.hx wiring.

**NOT PROVEN.** Live visual behavior of the drag gesture (node appears at the
snapped cursor origin, shows in Layers, select + flash) — requires the served
page and a pointer; owned by task 10 (USER GATE). Shape kinds (rect/ellipse/
frame/trail silhouette, not all NStack) are a separate IR change, not this unit.

## Visual upgrade — paint renders real primitives (2026-08-12)

**Objective.** The served canvas read as an amateur debug surface: every IR kind
drew the same labeled box, containers showed translucent nested rectangles, and
nothing looked like the thing it was. The user demanded production-grade — "imagine
I'm paying you five million per year for the frontend jobs" — i.e. the Face Law
target class (Figma/Penpot/Webflow): a button looks like a button, a field like a
field, containers are invisible and their children are the surface, and the only
time a frame's bounds show is the selection ring.

**Change.** `ui/Project.hx` — `Project.paint` rewritten kind by kind: empty NStack
→ a visible drawn frame (`DRect` raised/hairline/radius-m), so a drag on the canvas
yields a box you can see (the IR has no shape kinds yet — an empty container IS the
shape); non-empty NStack/NEach/NGrid/NScreen → invisible, recurse to kids; NText →
`DText`; NButton → grammar-fill rounded rect + white label; NInput → white bordered
field + dim placeholder; NCheckout → bordered square + label; NImg → framed
placeholder + dim alt; selection ring last (CRing, offset by inline). Removed the
`depth` param (translucent nesting was the amateur tell). Also load-bearing for
compilation: added `pos()` (absolute placement source for the inspector X/Y rows),
NCheckout cases in `textOf`/`lay`/`itemFor`, and absolute-placement layout for
children carrying x/y. The committed tree was RED at 10 NCheckout sites — this
change is what makes `ui.Main` build.

**Delta.**
- `ui.Main`: red (Unmatched patterns: NCheckout × 10) → green. `bin/canvas.js`
  rebuilt 7 min after the edit; `serve.sh` compiles with `|| exit 1` so a failure
  would have killed the chain — server came up HTTP 200, zero error lines.
- Re-based `ui/tests/golden/frame.txt` (3 paint-dependent lines; vocabulary +
  graph lines untouched); interp/js/cpp byte-identical.
- `Audit fr` first-render: 41.6 ms (within the 100 ms exclusive bound), exit 0.
- DOM audit clean: regions 6/6, 75/75 controls reachable, grammar vocabulary on
  screen: none, longest string 32 chars, pan p99 1.4 ms.

**Ablation.** Reverting `paint` restores the uniform debug box + translucent nesting
the user called amateur; reverting the NCheckout cases returns the tree to red at
10 sites (confirmed via stash — pristine `Project.hx` does not compile). Both are
load-bearing.

**Gate status (honest).** Subsystem gate `ui/verify_canvas.sh` → 2 failures, both
`selftest bid`: the golem holding-phase bid verdict (`ui/Shell.hx` `bid: Bid`,
governed by `kernel/ir/Sect.hx` + `kernel/eval/*`). Caused by dirty kernel files
outside this unit's blast radius — NOT `Project.paint`. Must be reconciled before
the canvas change is recorded fully clean, but they do not block the visual gate.

**NOT PROVEN.** Live visual quality — control/response/latency against Face Law.
Owned by task 10 (USER GATE): the served page is the instrument. Shape kinds
(rect/ellipse/frame/trail as distinct IR kinds, not all NStack) deferred to a
separate IR change.
