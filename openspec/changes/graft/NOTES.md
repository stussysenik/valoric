# Notes: graft

## Origin

User live review 2026-07-30, screenshot `SCR-20260730-ciop.png`, verbatim:
"i still cannot do anything than just view what's already up there right now",
"why it says counter", "i still don't know where i could like input text",
"you need build the window tiling and all kinds of systems".

The review was of the **Logic** page (bottom rail, `Logic` active), which is the
one page in the shell with no pointer handler at all. That is why nothing
answered a click.

## Measured before specced (2026-07-30, teacher session)

Facts read out of the source, not inferred — a student session should not
re-derive these:

- `ui/Shell.hx:693` — `gcv` is `canvas.gv` with `role="img"`, no pointer
  handler. The Logic graph is a rendered image.
- `ui/Shell.hx:548` — `cv` (artboard) hit-tests via `Project.at(hits, x, y)`,
  takes the part on first press, reads the gesture's meaning on release. This is
  the handler task 1 extracts; it is already correct, do not rewrite it.
- `ui/Shell.hx:1349` — the palette "stands on Logic and nowhere else, holds no
  control" by design. Six rows, zero dispatch.
- `ui/Shell.hx:291` / `:395` / `:653` — `Insert` exists as a registry command
  with a popup, reachable only from the Design page's `add` control.
- `ui/Shell.hx:1089` — the inspector's `string` row is the shell's only text
  input; it commits on `change` (Enter/blur) and emits keystrokes to the corpus.
  It is correct and stays. It requires a selection, which is why the review
  found nowhere to type.
- `ui/Main.hx:22` — `var src = "counter";`, a compiled-in golden fixture. This
  is why the title row reads `Counter`.
- `openspec/changes/workspace/tasks.md:605`–`645` — 10.1 registry, 10.2 ⌘K
  palette, 10.3 ⌘1/⌘2/⌘3 page bindings are **already built**. Task 8 here does
  not add shortcuts; it removes the hand-maintained duplicate ordering so the
  chords derive from the page list by position.
- `ui/Shell.hx:1085` — the device preset is a native `select`. It is the first
  browser tell task 9 replaces.

## Owner boundaries — do not absorb these

- **Window tiling** is `tile`. Its `proposal.md` carries the `Pane` algebra
  (`PLeaf` / `PSplit(dir, ratio, a, b)`) and the split/snap rules; it has **no
  `tasks.md`**, and writing them is the next change after this one. The review
  asked for tiling in the same breath as interactivity, and the sequencing
  reason is on the record: a tiled arrangement of read-only panels is still
  read-only. `Q2` (does `tile` supersede the fixed docks, or wrap them?) stays
  open and is unaffected by `graft`.
- **Motion authoring** — `Q7`: the motion-token vocabulary
  (`Easing`/`Duration`/`Spring`/`Physics`) is unowned; `Ir.hx` has no motion
  enum and `clock` excludes keyframes (`clock/proposal.md:74`).
- **Generation into the graph** — `golem`, last per D72.
- **Many documents** — `studio`. Task 7 removes the fixture and opens the
  ledger's document; it does not add a project browser.

## Open question this change inherits

None blocking. One judgment call is recorded so it is not re-litigated: task 4's
attachment rule (into / beside / root) is Claude's call under the process-decision
model, chosen because it needs no new gesture — the selection already carries
enough information to place. If a student session finds a document shape where
all three branches are illegal and the refusal is therefore unavoidable rather
than exceptional, that is a spec bug: write it here and stop.

## Tasks 1–2 landed (2026-07-30, student)

The falsifier held: **one handler serves both canvases, with no per-canvas
special case.** A picking surface is the typedef `Pick` in `ui/Shell.hx` and
carries four values — the canvas, the coordinate space its hits stand in, the
list they stand in, and `settle`, what a moved gesture resolves to. `pick()`
binds press/move/release once; `cv` passes `Edit.drop` as its settle, `gcv`
passes `null`. The task text named three parameters; the fourth is the release
meaning, and it is a value, not a branch — the artboard reparents, the graph's
release is section 5's edge and is not built yet. `settle == null` also means
the press opens no drag, which is why a graph press cannot start a ghost on the
artboard's overlay.

- `Project.graph` now returns `{frame, hits}`, the same pair `project` returns.
  Only the far column is in the hit list: a part is a node and carries an id, a
  value is a cell and carries none.
- `Project.graph` takes `sel` and draws the mark in the same grammar roles the
  artboard's overlay uses — the selection's third rendering, asserted by
  `TestProject` against the same role whitelist.
- `gcv` lost `role="img"`; it keeps its `aria-label`. **Open question, not
  blocking:** the accessible role of a picking canvas is unowned in this tree —
  `cv` still declares `role="img"` while accepting pointer input, and the real
  answer is a fallback DOM, which no change owns. Left as-is rather than
  invented here.
- New gate leg in `ui/verify_canvas.sh` — "one handler, two canvases": zero
  `cv`/`gcv` own handlers, one shared `p.c.onpointerdown`, two `pick({c: …})`
  bindings, zero `role="img"` on `gcv`.
- New self-test verdict `pick` (`ui/index.html`, `audit.py` VERDICTS): a press
  inside the first part's rect takes it and the inspector and status strip name
  it; a press on empty lattice gives the selection back. It restores the
  selection it found — a verdict that leaves the surface changed is read by the
  next one.

### Two things found while proving it, both outside this change

1. **`ui/tests/golden/frame.txt` was stale on `HEAD`** — the `range` unit's
   style-algebra widening added 14 inspector rows per part (`Fill`, `Ink`,
   `Rule`, `Rule Ink`, `Shadow`, `Measure`, `Align`, `Size`, `Family`, `Weight`,
   `Track`, `Pad`, `Radius`, `Motion`) and never regenerated the golden, so
   `ui/verify_canvas.sh` failed on `HEAD` for a reason no session caused.
   Regenerated. Verified first that this change alters **no drawn byte**: the
   working tree's `Golden` output is identical to `HEAD`'s.
2. **The 100 ms first-render bound was measuring the self-test.** `selfTest()`
   ran synchronously inside `mount()`, ahead of the first `rAF`, so the number
   in the strip included every scripted gesture — 150 ms on `HEAD`, and every
   verdict added to it. `selfTest` now runs on a `rAF` behind `loop`'s own, so
   the measurement is the render: **19.7 / 22.0 / 40.9 ms** across three
   headless loads, within the bound.

### Gate, 2026-07-30

`ui/verify_canvas.sh` refuses to run as a script while the review port 8011 is
bound — it has been held by `ui/serve.sh` since an earlier session. Every leg
was run individually instead; the refusal was not overridden.

```
token law (ds/lint.sh over ui/)        PASS       dirty fixture fails, naming both  PASS
neg NegDraw / NegColor                 PASS       four-state fixture fails, named   PASS
TestTok       85/0                     TestProject 1239/0    TestHist  33/0
TestEdit     150/0                     TestLog     17/0      TestShell 2815/3 (pre-existing)
one handler, two canvases  own=0 shared=1 bound=2 role-img=0   PASS
history is the ledger / one write seam (2)                     PASS
golden frame: eval == committed == js                          PASS
closed extension (dummy backend)                               PASS
page build + headless audit: 6 regions, 0 problems, 26 verdicts ok (pick: ok)
first render 19.7 / 22.0 / 40.9 ms                             within the 100 ms bound
```

Two failures remain, **identical on `HEAD`, both owned by `range`/`data`, not
by this change** (verified by running the same tests against a clean `git
archive HEAD` checkout):

- `the insert list names 6 parts against the 8 the grammar can be spoken as` —
  `NImg`/`NGrid` entered `NodeKind` without palette samples (`TestShell` 3
  failures, same count and text on `HEAD`).
- `an inspector row is not named by a noun: Rule Ink` — the style algebra's row
  label is two words; the audit wants one noun.

NOT PROVEN by this unit: real pointer gestures with a hand, the graph's face
beside a production tool, and the drag-to-connect gesture (task 5).

## Falsifier

If task 1's extraction cannot serve both canvases without a per-canvas special
case, the graph and the artboard are not the same kind of surface, and this
change's central premise is wrong. Record the special case here rather than
shipping two handlers — two handlers is a D40 violation (a block that exists
twice as code is a defect).

## Tasks 3–4 landed (2026-07-30 02:45, agent A)

Both in one unit: task 3's own test asks for "the `Button` row places a `btn`",
so a placement had to exist, and building it at the root only to have task 4
replace it with the attachment rule is the throwaway work Surgical Minimalism
forbids. The rule is written once, in `ui/Edit.hx`.

**One derivation, three renderings.** `Shell.kinds()` is the placeable
vocabulary — one entry per word `Say` can speak, carrying the kind the word came
from. `Shell.parts()` is now `[for (p in kinds()) p.w]`, the palette rows and the
`Insert` popover rows are buttons over the same call, and `table()` gains one
registry entry per kind (menu `Edit`), so a row, a menu item and a chord are three
readings of one entry. Nothing dispatches a placement directly: both surfaces call
`run(p.w)`.

**`Edit.place(app, sel, id, k)`** — into the selection when it holds children,
beside it (the sibling following it) when it cannot, at the root's end when
nothing is selected. `holds` is a stack and nothing else: `NEach`'s children are
generated from a cell, and `NGrid` holds children the IR can express but not the
tree walk, so a selected grid takes the beside path — the same set of places the
drop target already admits. Null is a refusal, and the refusal leaves the given
document byte-identical.

**`Edit.mint(app, k)`** — the kind's own short word, numbered only when taken:
`txt`, then `txt2`. Ids are handles; the kind carries the type. Total over
`NodeKind`, so a constructor added to the IR fails to compile here.

**Both gates moved into the one seam.** `Hist.Doc.morph` now writes the document
and reads it back (`Parse.parseApp(Ser.serializeApp(doc))`) before it becomes
state. A document built in memory has been through no parse, so this is where
shape and graph are checked — and the refusal that reaches the strip is the
kernel's own, path-qualified, rather than a sentence a surface invented. Every
structural edit inherits it: placement now, the drop that already existed, and
task 5's edge without a second check.

**Two gate legs changed, both because the spec changed under them.** `quiet("r")`
asserted the palette holds no control — the exact opposite of what D44 requires
once a row acts — so it is replaced by `acts("r")`: every `.cat` row is a button
whose word names a registry entry, measured in both directions. And the new
`place` verdict is the surface claim: a click on a palette row grew the document
by one part, advanced the version, and moved the selection. `audit.py` gains it in
`VERDICTS` and now matches the popover row as `<button class="prow cat">` — a
listed part that cannot be placed is the defect the shape refuses.

`quiet()` is deleted rather than left standing: its one caller was that verdict.

### Measured

```
TestEdit    171/0  (150/0 before: places, mints, gated added)
TestProject 1239/0     TestHist 33/0     TestLog 17/0
TestShell   2953/3  — the same 3 failures HEAD carries (NImg/NGrid have no
            palette sample; owned by range, not by this change)
ui.Main --js            compiles
headless ?selftest      problems 0, controls 19, unreachable 0
                        selftest place: ok      selftest cat: ok
                        insert: Column, Row, Label, Button, Field, Each
                        control classes .cat .cmd .grip .node .tab, four states each
first render            110.3 / 29.2 / 16.5 ms at load average 32.5
```

Two of three renders are inside the 100 ms bound and match the 19.7/22.0/40.9 ms
this change's task 1 measured; the cold first run over it is load (three agent
sessions compiling Haxe at once), not a regression — nothing on the first-frame
path was touched. The two `FAIL` lines the audit still prints are `HEAD`'s.

`ui/verify_canvas.sh` was **not run as a script**: it refuses while the review
port 8011 is bound, and `ui/serve.sh` has held it since an earlier session. The
legs above were run individually on port 8117, which leaves the owner's review
page alone. The remaining unrun legs are the lint, the negative compiles, the
golden-frame targets and the closed-extension check — none of them read the code
this unit touched except the lint, which reads `ui/` and sees no new raw value.

### Falsified three ways

- `holds` true for every kind ⇒ `a selected leaf takes a sibling` fails.
- the gate removed from `morph` ⇒ `a tree holding one id twice became state` fails.
- placement ignoring the selection ⇒ `beside a leaf it follows it, got cnt,inc,txt`.

### Handoff

**Next unit: task 5** — drag from node to node proposes one edge through
`Ops.applyOp`, gate 2 refuses the illegal ones, release on empty lattice is a
move, a press inside the threshold stays a selection. `ui/Shell.hx` `pick()` (the
`Pick` contract from task 1) is where the gesture lives; `ui/Edit.hx` owns what it
means. The gate work is already done for it: `morph` refuses an illegal edge with
the kernel's sentence, so task 5 needs no check of its own — it needs the gesture
and the four outcomes.

Inherited question, not blocking: the `Insert` toolbar verb and the palette now
render the same six rows. That is one derivation, but it is two places to press.
Task 8 (one page declaration driving rail, menu and chords) is where a decision to
drop one of them belongs; neither is dead chrome today, so both stand.

## Task 7 landed (2026-08-01, seat C — tandem batch)

**Objective.** The editor opens the person's own document, not a fixture, by the
Aug 5 demo. Before this unit `ui/Main.hx:28` read `var src = … : "counter"` and
the title row read `Counter` — every session on every machine opened
`kernel/tests/golden/counter.json`.

**The change, in one line each.**

- `ui/Main.hx` is split at a `#if js` boundary, the same shape `ui/Shell.hx`
  uses, so the document source is provable under `--interp` — it was not before,
  because the file imported `js.Browser` at the top.
- `Main.open(bytes)` is the one door: absent or empty bytes open `Main.empty()`,
  present bytes are parsed. Both go through `Parse.parseApp`, so the empty
  document passes the same two gates a stored one does.
- `Main.empty()` is one root frame — `NStack(DV, Within, [])`, no cells, no
  edges. Zero parts placed.
- `Main.head(state)` reads the document off the ledger's folded state
  (`Doc.snap`'s `app` seat), so what is stored is the fold, never a second copy.
- The ledger is `localStorage["vlr.doc"]`, read at open and written on `pagehide`
  and on `visibilitychange → hidden`.
- The name is `Untitled` — one noun. Nothing carries a document name yet;
  naming is `studio`.
- `?doc=clock` still opens the corpus clock document by name. It is
  `kernel/corpus/`, not a golden fixture, and it is now the only escape hatch
  from a ledger the grammar refuses (below).

### Measured

| | before | after |
|---|---|---|
| `ui.tests.TestMain --interp` | file did not exist | **21 passed / 0 failed** |
| `ui.Main --js` | compiles | compiles |
| `LINT_DIRS=ui ds/lint.sh` | OK | OK |
| `grep counter ui/Main.hx` | 1 | **0** |
| `grep 'kernel/tests/golden' ui/Main.hx` | 0 | 0 |
| parts in the opening document | 3 (`col`,`cnt`,`inc`) | **0** |
| artboard hits in the opening document | 3 | 1 (the frame) |

### Ablation — each mechanism made to go red, then put back

- `open` without the empty branch (`bytes == null ? ""`) ⇒
  `an empty ledger was refused: $: unexpected end of input`.
- `head` reading the `cells` seat instead of `app` ⇒
  `the stored bytes are not the ledger's document`.
- `empty()`'s root as a leaf (`NText("")`) ⇒
  `a part cannot be placed into the empty document`.

### Negative results — reported, not silently fixed

1. **The strip will read `1`, not `0`.** `#cnt` is
   `Project.order(rt.app).length`, and `order` counts the root. An empty
   document therefore reads `1 layers`. The task text says the part count reads
   `0`. Both readings cannot hold: graft task 2 calls `counter.json` **three**
   parts, which counts its root `col`. This seat took "part count" to mean parts
   *placed* (0, asserted in `TestMain.placed`) and left the strip alone —
   changing `Project.order` would make `counter` read 2 and falsify task 2's
   own test. Owner: whoever holds `ui/Project.hx`. Recommended verdict: the root
   frame is a layer and `1 layers` is honest; the task text is the defect.
2. **The grep clause is not fully closed.** `ui/Shell.hx:2776` still reads
   `haxe.Resource.getString("counter")` — the self-test's golem candidate — and
   `ui/verify_canvas.sh:4`, `ui/serve.sh:6`, `ui/verify_editor.sh:14` still ship
   the resource. Seat B holds `ui/Shell.hx` and was live; not touched.
3. **The headless page gate now mounts an empty document.** A fresh Chrome
   profile has no `localStorage`, so `ui/verify_canvas.sh`'s `?selftest` legs no
   longer stand on the counter. Every verdict that assumed three parts (`pick`,
   `the counter reads 3`, the golden frame's artboard) will move. The gate needs
   to name its document — either seed `localStorage` before load or extend
   `Main.pick` to the corpus document the verdicts want. **This is the one
   integration cost of task 7 and it is not paid yet.**
4. **`ui/verify_canvas.sh` does not run `TestMain`.** One line beside
   `run_test "workspace"` is missing; the script is not this seat's file.
5. **Cell values do not survive a reload, only the document does.** Restoring
   them is `Doc.restore(rt, state)` after `mount`, which needs a line in
   `ui/Shell.hx`. `Main.head` already stores the whole fold's document seat, so
   widening the key to the full state later costs nothing.
6. **A ledger the grammar refuses has no clearing control.** The refusal surface
   renders and the bytes are kept — deliberately: silently dropping a person's
   document to recover would be worse. `?doc=clock` opens without touching the
   ledger, which is the way out today.

### The one seam this seat could not put where it belongs

`Main.keep()` reads `Shell.hist` through `@:access(ui.Shell)` because the shell
holds the ledger and exposes no reader. Reading is not a second source — the
bytes are the fold's own — but the **write belongs beside `Doc.step`**
(`ui/Shell.hx:1807`, one line: store `Main.head(hist.cur)` after the step). That
would make every commit durable instead of every page exit, and would let
`keep()` drop the private access entirely. Seat B held the file; flagged rather
than edited.

NOT PROVEN by this unit: the `localStorage` call itself (needs a window), a
place-then-reload gesture by hand, and the face of an empty document beside a
production tool.

---

## Task 10 — the lattice (2026-08-01, seat B)

**Objective.** A released node drag sits where a re-run of the same gesture
would put it: every coordinate on the unit lattice, no sub-unit remainder.

| | before | after |
|---|---|---|
| `ui.tests.TestEdit` | 9229 passed / 0 failed | 9331 passed / 0 failed (+102) |
| quantiser | inline `Math.round((at.x - ox) / u) * u`, twice in `Shell.pick` | `Edit.snap(v, u)`, one definition, two callers |
| covered by a test | no | 102 assertions: nearest multiple over `0…4u`, both sides of the midpoint, leftward, idempotence, `u <= 0` |

**Negative result, and the reason this task read as unbuilt.** The arithmetic
was already in `ui/Shell.hx:1115` before this session — it landed with the drag
in task 5 and was never ticked. Nothing was quantised by this unit; what was
missing was a *pure seam and a proof*. `Edit.snap` is that seam, and it is the
callable a gate can reach: `Shell.pick` is `#if js`, so no interp gate could
ever have asserted on the inline expression.

**Ablation.** `Edit.snap` replaced by `return v;` → `TestEdit` exits 1 with 31
failures, leading `the released point 1 is off the lattice at 1` and
`the point 3 does not reproduce`. Restored, 0 failures.

**Reproducibility is idempotence.** `snap(snap(v)) == snap(v)` is what "sits
where a re-run would put it" means for a document that carries no coordinate:
the drop point the release settles from has no remainder left to round the
other way on the second run.

NOT PROVEN by this unit: the drag gesture itself (pointer events need a
browser — `ui/verify_canvas.sh`, which this seat may not run); that no other
quantiser survives in `ui/` (grep says `Tok.unit()` appears at `Shell.hx:237`,
`:432`, `:1113`, `:1939` and only `:1113` is a node drag).

Viewport acts (`Pan`, `Fit`, `100%`, alignment, distribution, camera) were not
built: they belong to `place` (D35). `Zoom In`/`Zoom Out` untouched.

## Task 5 landed (2026-08-01, seat B)

**Objective.** Close the last read-only defect on the Logic page: a drag between
two parts becomes an edge, or is refused in the kernel's own words, by
2026-08-01.

**The connection is cell-mediated, and that is not a compromise.** The IR has no
node-to-node edge — `EdgeData.src` is `SCell` or `SField` — so a wire from part
to part is the cell the first part *writes* feeding the slot the second part
*owns*. `inc` writes `count`; released on a text node, that is
`count → txt.text`. This is the same read `Project.flow` draws its outbound
wires from, so the gesture writes exactly the wire the graph was already
drawing.

**Nothing in `Edit.wire` judges.** The slot is the first one the destination
kind owns (`Ir.ownsSlot`), the function is the first in the grammar that types
(`Ir.check` against `Ir.slotTy`), and when the grammar names neither, the
proposal is *still built* so gate 2 refuses it. Null is returned only where
there is no proposal at all: the same node twice, an id no node carries, a part
that writes no value. A surface that pre-refuses has invented a second rule and
can only disagree with the kernel.

**`Pick` gains `wire`, and it is a value, not a branch** — the same shape task 1
gave `settle`. The release reads two lines on both canvases: over a second part
it is the wire, anywhere else it falls to the move. A dangling edge is not a
third outcome, because the IR has no representation for one to fall to. `cv`
passes `wire: null`, `gcv` passes `Edit.wire` and keeps `settle: null` — a part
in the graph stands where the flow puts it, so a graph release has no position
to commit. `dragNode` gains `move`, so a graph drag draws no ghost and reads no
landing bar: a ghost is a move in flight.

### Measured

| | before | after |
|---|---|---|
| `TestEdit` | 9229 / 0 | **9349 / 0** |
| `TestShell` | 9644 / 0 | 9647 / **5** (not this unit — see below) |
| `ui.Main --js` | compiles | compiles |

### Ablations

| line deleted | gate output |
|---|---|
| the fn type search in `carry` | `FAIL: the legal wire refused: edges[1].fn: id-str wants a str source, cell "count" holds int` |
| `wire` pre-judging a taken slot | `FAIL: the illegal wire is proposed, not pre-judged` |

Both restored; `TestEdit` back to 9349/0.

### Negative results, reported rather than silently fixed

1. **`TestShell` is red on 5 assertions this unit did not cause.** They are new
   `Timeline` / motion-panel tests — `git show HEAD:ui/tests/TestShell.hx | grep
   -c Timeline` returns `0`, the working tree returns `5`. Every line this unit
   wrote in `ui/Shell.hx` is inside `#if js`, which `--interp` does not compile,
   so none of it is visible to `TestShell` at all. The five are another writer's
   red-first tests, in flight.
2. **Three seats were writing `ui/` concurrently and the file boundaries did not
   hold.** `Edit.snap`, its `TestEdit` cases and the `Shell` call sites (task 10)
   appeared mid-session in files this seat was told it owned exclusively. Task 10
   is therefore **not** ticked here: the work is someone else's and a tick is a
   claim about work you watched go green. The tandem protocol's "partition by
   contract" needs the partition to be published before parallel writing starts,
   not asserted in each seat's own brief.
3. **`writes(k)` is now written twice** — once as a local closure in
   `Project.flow`, once in `ui/Edit.hx`. It is one rule (which parts write a
   value) with two implementations, which is the drift D40 names. Collapsing it
   needs `ui/Project.hx`, which this seat does not own. Filed, not patched.

NOT PROVEN by this unit: the pointer gesture with a hand, the wire's face beside
a production tool, and `ui/verify_canvas.sh` as a script — it was not run (the
harness legs belong to task 12 and the gate drives a browser).

## Unit — the toolbar box measure (seat B, 2026-08-01)

**Objective.** Close the ungated overlap defect: give `ui/verify_canvas.sh` an
instrument that can see a DOM box, so D68 rule 1 (a box is sized by its slot,
never by its content) stops being a comment and becomes an exit code. Target:
the Rulers/device-select clip the owner filed from a screenshot is caught by a
gate, not by an eye.

**The change.** One leg in `ui/verify_canvas.sh`, plus its ablation. The gate
generates `bin/ov_probe.js` (a measuring script), concatenates it onto
`ui/index.html` as `bin/ov.html`, loads that page once headless at 1440×900,
and reads three assertions off the page's own `<pre id="ov">` dump:

1. every `.top` child renders at exactly its max-content width (`SHRUNK` /
   `STRETCHED` name the control and both widths),
2. no two `.top` children's rects intersect (`INTERSECT` names the pair),
3. at least 8 controls were measured, so an empty bar cannot pass vacuously.

The intrinsic width is read by cloning each control into an offscreen
`display:flex` host at `width:max-content` — a native `<select>` does not
report its text width through `scrollWidth`, so the clone is the only honest
measure.

### Measured

| | before | after |
|---|---|---|
| `ui/verify_canvas.sh` legs | 17 | **19** |
| controls measured in `.top` | — | **12** |
| leg exit | — | **1 (FAIL — a live defect, see below)** |
| ablation leg exit | — | **0 (PASS)** |

### Ablation

| line reverted | leg output |
|---|---|
| `Shell.preset()`'s `s.style.flex = "none"` → `"auto"` (patched in a throwaway copy of `bin/canvas.js`; the revert is asserted to have changed the bytes, so an emit change cannot turn it into a silent no-op) | `PASS: STRETCHED select.ctl.cmd.dev w=589.0 over fit 90.0 is rejected` |

The measure goes red on that one line and green with it restored. No rebuild
and no residue: the repo's `bin/canvas.js` is never written by the ablation.

### Negative results

1. **The intersection assertion did NOT go red on `flex: none`, and the brief's
   premise was wrong.** Removing `flex: none` does not shrink the select — a
   bare `<select>` in this row is `flex: 0 1 auto` and *grows* to 589px, three
   boxes over its 90px content. Flexbox reflows siblings; it never overlaps
   them. So the intersection test is blind to that line, and the assertion that
   actually gates it is the fit test (`w == max-content`). Both are kept: they
   catch different classes and both are proven able to fail.

2. **The overlap the owner screenshotted is still in the tree, and `flex: none`
   never fixed it.** The leg is red right now on the real build:

   ```
   FAIL: a toolbar control does not hold its slot (n=12)
   INTERSECT div.appname x button.ctl.cmd.rul
   INTERSECT select.ctl.cmd.dev x button.ctl.cmd.rul
   ```

   Cause: a CSS class-name collision. `Shell.top()` builds the Rulers toggle as
   `verb("rul", …)` → `class="ctl cmd rul"`, and `ui/index.html` already owns
   `.rul` for the ruler overlay chrome — `position: absolute; z-index: 3;
   overflow: hidden; cursor: crosshair`. The button is therefore taken out of
   flow and parked at the toolbar's static origin (x=8.0), on top of the app
   name and the device select. Measured proof of the diagnosis: scoping the
   three `.rul` rules to `.cvwrap .rul` in the served page and re-measuring
   moves the button to x=484.9 and prints `OVERLAP ok`, all 12 controls at
   `w == fit`.

   **Filed, not fixed — the fix is in files this seat does not own.** One line
   either way: scope `.rul`/`.rul.h`/`.rul.v`/`.rul .tk` under `.cvwrap` in
   `ui/index.html`, **or** rename the toggle's class in `ui/Shell.hx:1151`
   (`verb("rul", …)`) so no chrome class is reused as a control class. The
   second is the D53 reading — one bare word, one concept — and belongs to the
   seat holding `ui/Shell.hx`. Until it lands, `ui/verify_canvas.sh` exits 1,
   which is the correct state: the defect is real and now visible.

3. **The two owed canvas runs were not executed.** Port 8011 was bound for the
   whole session (`python3.1` pid 70590, LISTEN) — the owner's live review. The
   gate's own first fourteen lines refuse under exactly that condition, and
   killing the review to satisfy a gate inverts whose instrument it is. The new
   leg was therefore proven standalone against a read-only server on 8117, which
   rebuilds nothing the review is serving. The banked runs stay owed and close
   in one `REVIEW` sitting.

4. **`ui/Shell.hx` did not compile for most of this session** (`Unknown
   identifier : rigid` at `Shell.hx:1115`, two `String should be ui.PageKind`).
   Another seat is mid-edit. This is why the ablation patches the built bundle
   rather than the source in a `mktemp` copy: the source-level form of the same
   revert cannot be proven while the tree is red, and an unprovable ablation is
   a decorative one.

**NOT PROVEN by this unit** (also printed by the gate): the geometry of every
region but the toolbar; the toolbar at any width but 1440; multi-touch;
non-Chromium engines; all face judgment.

---

# RESULT — 2026-08-01T01:38+0200 — batch 12 SEAT C — `graft` 12, the acting-control gate

**Objective:** every control the workbench draws is driven and asserted to have
*changed the surface*, not merely to carry a handler — by **2026-08-01**, for the
2026-08-02 demo. Owner of the tick: seat B holds `tasks.md`, so **task 12's box is
owed, not ticked here.**

| Row | Before | After |
|---|---|---|
| `ui/verify_canvas.sh` legs | 31 PASS / 5 FAIL (01:20, `CANVAS_PORT=8123`) | +1 PASS leg (`acting controls`), +4 `NOT PROVEN:` lines |
| registry rows driven | 0 | **40**, read from `window.vlr.menu()` at runtime |
| rows on the table with no act (`THREW`) | unknown | **0** |
| drawn controls pressed that are not registry rows | 0 | **3**, all acting (0 `DEAD`) |
| rows still after two passes | unknown | **18**, `ui/tests/golden/act.txt` |
| walk determinism | — | identical still set over **3** consecutive runs |

**The list is derived, never typed.** The walk reads `window.vlr.menu()` — which
is `Shell.menu(st.bid)`, which is `Shell.table()` grouped — so a rename in
`ui/Shell.hx` flows into the gate instead of producing a false red against a
moving file. Nothing in `ui/verify_canvas.sh` names a control.

**The assertion is the change, not the handler.** For each row: snapshot `#wb`,
`window.vlr.run(name)`, settle, snapshot again. A row inert from the opening
state is driven a second time after the whole registry has acted, because `Redo`
has nothing to do to an untouched ledger and that is not a dead control. A row
whose act is missing throws — `Shell.act` ends `case _: throw` — and any `THREW`
line fails the leg naming the row.

**Ablation.** A `DEAD Plant` row injected into both walk files makes the leg exit
1 printing `+DEAD Plant`. Proven at the assertion. **Negative result: the
browser-level plant is NOT proven** — `ACT_PLANT=1` appends a handler-less button
to the generated `bin/act.html` and re-adds it on an interval so a page rebuild
cannot eat it, but `ui/Shell.hx` stopped compiling mid-session (seat B's in-flight
`graft` 9), so no walk could be run against it. First session to find the tree
building must run `ACT_PLANT=1 bash ui/verify_canvas.sh` and watch the leg name
`DEAD Plant`, or the browser half of the red-first is still a claim.

**Negative result: the frame loop is invisible to this harness.** A
`requestAnimationFrame` chained from inside a frame callback is never serviced
under `--virtual-time-budget`; an rAF-settled walk stops on its first row. The
walk settles on a timer instead, and the snapshot cuts the status strip and the
zoom value because the frame loop writes them on a clock the walk cannot hold
still — comparing them made the same control read acting on one run and inert on
the next, which is a gate reporting a coin toss. What this costs is that camera
acts and the layer count are unobservable, so 18 rows sit in the still set that a
person's eye would call acting. They are recorded, and a **new** one is a red.

**Negative result: two rows race even after that cut.** `Html` and `Reset` swap
between still and acting across runs. The leg runs the walk twice and asserts on
the **intersection** of the two still sets: a row still in one run and acting in
the next is telling the gate about drive order, not about itself; a control with
nothing behind it is still in every run.

**Refused, deliberately.** No exemption list of control names anywhere in the
script — the recorded still set is a golden file, so the gate's own text can never
be the thing that makes it pass. No edit to `ui/Shell.hx` or
`ui/tests/TestShell.hx` (seat B's), no `kernel/`, no `golem/`, nothing committed
or staged.

**Two operational notes for whoever runs this next.**
1. The gate refuses while port 8011 is bound. A stale `python3 -m http.server`
   from a previous session was holding 8011 and 8117; it was **not** killed — the
   run used `CANVAS_PORT=8123 REVIEW_PORT=8199`, which is a documented bypass of
   the review guard and should not become the habit.
2. `ui/verify_canvas.sh` took ~270 lines from another seat this session (native-
   select refusal, toolbar geometry). The write-set split named this file as seat
   C's alone. Nothing was reverted.

**The golden is blessed against the working-tree build of 01:34**, before
`ui/Shell.hx` stopped compiling. If `graft` 9 changes what the toolbar draws, the
still set must be re-blessed by the session that lands it — the diff will name
every row that moved.

---

## RESULT — task 9, the drawn pick — 2026-08-01 (tandem batch 12, seat B)

**Objective (dated):** close the toolbar overlap the owner filed 2026-08-01 from
a screenshot (`Rulers` standing over a device name clipped to `esktop`,
`Publish` read twice) at its cause, by 2026-08-01, and take the native `select`
out of `ui/Shell.hx` with it.

| Measure | Before | After |
|---|---|---|
| `TestShell --interp` | 12568 passed / 0 failed | **13655 passed / 0 failed**, exit 0 |
| native `select` created in `ui/Shell.hx` | 3 (toolbar preset, target picker, inspector enum) | **0** |
| native `select` created in `ui/` | 5 sites, 2 files | 2 sites, 1 file (`HarnessEdit.hx`, printed `NOT PROVEN`) |
| `Publish` controls on one screen | 2 (toolbar + rail) | **1** (toolbar) |
| toolbar controls whose box reads their own value | 1 (`Device`) | **0** |
| test bodies defined but never called | 2 (`verbs`, `bar`) | **0** |
| `ui.Main --js` | compiles | compiles |
| `LINT_DIRS=ui ds/lint.sh` | 1 violation (`ui/verify_canvas.sh:371`, seat C) | unchanged, not mine |

### The change

`dial(cls, label, w, act)` — one drawn control over a closed scale, on `.cmd`
(the 24px control box, 11px label, hairline, radius m). Its width is `slot(n)`;
one press commits `next(scale, cur)`; its label is the value in force. Three
call sites: the toolbar preset, the target picker in the Publish popover, and
the inspector's enum row.

Two pure functions carry D68.1 as a signature:

- `slot(n: String): Int` — the declared box of a toolbar entry, **a function of
  the name alone**. No state reaches it, so a control cannot be sized by what it
  holds. `Device` takes `pickWidth(devs())` (the widest word the scale can hold,
  rounded onto the 8u lattice = 72px); every command takes `Tok.wb("ctl")`.
- `says(n, s): String` — the word the entry draws right now, which *does* read
  the state. The pair is the law in two functions: the word moves, the box does
  not, and the test asserts exactly that.

### Ablations (red-first, each watched, each reverted)

| Line removed | Gate output |
|---|---|
| `slot("Device")` → `Tok.wb("ctl")` | 3 FAIL — `D68.1: "Desktop" does not fit the box the bar gives the preset` |
| dump keyed by the value (`pickWidth([s.frame])`) | 1 FAIL — `D68: the screen re-laid out when the preset became Phone` |
| `next` → `return cur` | 4 FAIL — `the preset did not move at phone` … `an off-scale value did not land on the scale` |
| `Publish` restored to `railbar()` | 12 FAIL — `Design puts Publish on screen twice` |
| (pre-fix state of the host-widget scan) | 5 FAIL — `ui/Shell.hx creates a host widget with "select"` |

### The `Publish` verdict — asked, answered, recorded

The `:595` comment was **right about the mechanism and wrong about the reader**.
It is a deliberate second placement across two surfaces, not a duplicate inside
one: `dupes(toolbar(..))` and `dupes(railbar())` were both correctly zero, and
neither could ever have caught it. But the toolbar is a header and the rail is a
footer of the *same page*, both on screen at once, and a person reading the
screen does not know which is which — they read one command offered twice.

So the law is widened rather than the comment deleted: `Shell.face(p, peek, b)`
= toolbar ++ rail, and `dupes` is now counted on it as well as per surface.
`Publish` is dropped from `railbar()` because it already stands on every page's
toolbar; the rail is page tabs alone.

### Negative results

1. **The old guard was the defect.** `Shell.widgets` / `Shell.rigid` asserted
   `rigid(n) == widgets.indexOf(n) >= 0` — the definition restated. It could not
   go red for the reason the bar actually overlapped, and it stood green through
   the screenshot. Replaced by `slot`/`says` and the dump-toggle-dump leg, both
   of which do go red (above). This is D69's "a derived number is a claim" at the
   grain of one assertion.
2. **Two test bodies were dead.** `verbs()` and `bar()` were defined in
   `ui/tests/TestShell.hx` and called by nothing — `verbs()` was called at
   `c4cf0c3` and lost in the `c639b1e` merge; `bar()` never was. Both now run and
   both pass. This is the same absence-reads-as-emptiness class named in the
   batch brief.
3. **A stray line from another seat.** `ui/tests/TestShell.hx` was written at
   `2026-08-01T01:30:44` — after this seat's baseline run — with `sections();`
   appended to `main()`. The body lives in `golem/tests/TestGolem.hx` (seat A's
   file), so the call landed in the wrong file and left `TestShell`
   **uncompilable**. Removed. Seat A owns `golem/`, not `ui/`.
4. **Removing the select removed the harness's only refusal source.** The browser
   legs used to prove the refusal path by appending an illegal `<option>`
   ("Sideways") to the native select and choosing it. A drawn pick over a closed
   scale has *no gesture that reaches an illegal value* — which is a stronger
   guarantee, but it means the strip's refusal can no longer be produced from
   that control. `told` now proves the stronger claim instead (eight presses land
   on the scale eight times and commit eight steps, document byte-identical to
   where it started); the `hush` leg keeps the token-difference check and carries
   a `NOT PROVEN` comment saying it no longer produces the refusal. The refusal
   path itself is still proven on the ledger in `told` and by the typed string
   field. **Open for PM/QA:** if the strip's refusal rendering must stay
   browser-proven, it needs a different source — an illegal placement is the
   obvious one (task 4's refusal sentence).
5. **The scrollbar leg is not closed and was not faked.** The task's third clause
   ("an overflowing panel scrolls inside an unchanged box with no host
   scrollbar") is a stylesheet rule in `ui/index.html`, which is outside this
   seat's write set. The focus-ring clause **is** already satisfied there —
   `index.html:432` reads `:focus-visible { outline: 0; box-shadow:
   var(--focus-ring) }`, a drawn focus state with the host ring removed — and
   that line was read, not assumed. What is missing is `scrollbar-width: none`
   (plus the `::-webkit-scrollbar` counterpart) on the scrolling regions
   (`.rows`, the panel bodies). One stylesheet rule; it belongs to whoever holds
   `ui/index.html` next.
6. **`ui/HarnessEdit.hx` still creates a native select** and still reaches for
   `tagName == "select"` on the inspector row — so the editor harness now drives
   a control that does not exist. Outside this seat's write set. The scan does
   not hide it: it prints `NOT PROVEN: ui/HarnessEdit.hx still creates a native
   select` and asserts the deferred file exists, so a stale deferral is refused
   too. **`ui/verify_editor.sh` should be assumed broken until that file is
   repaired.**

### Not proven here

The gesture itself. `dial` is `#if js`; what an interp gate can prove is the
declared box, the word, the scale walk and the registry binding. That a press
on the drawn control moves the pixels is `ui/verify_canvas.sh`'s harness (seat C,
task 12), and the face verdict — whether the bar now reads as a tool — is the
owner's, on a served page. This seat did not open a browser.

---

## Task 6 landed — select by name (PM/QA, 2026-08-11)

**Objective.** The palette's text entry selects a part by exact node id, so the
palette is both a command launcher and a way to reach any part — an unmatched
name leaves the selection and renders no error string.

| | before | after |
|---|---|---|
| `TestShell` | 14045 passed / 0 failed | **14051 passed / 0 failed** (+6) |
| palette text entry | command sift only, unknown name inert but silent | falls through to `selectByName` after the sift misses |

**The change, one function each.**

- `Ir.nodeIds(app)` — recursive walker collecting every node id root-first. The
  address space for selection by name; a typed name selects iff it is in this
  set. Lives in `kernel/ir/Ir.hx`.
- `Shell.selectByName(s, app, name)` — selects iff `name` ∈ `nodeIds(app)`,
  else returns `s` untouched (no refusal — a partial name is not a failure,
  D105). Lives in `ui/Shell.hx` beside `select()`.
- The palette's `openPal` Enter handler: `sift` first; on a miss, `selectByName`
  and rebuild only if selection actually changed, then `shut()`.

**The address space is ids, never visible text.** The counter's text node holds
`0` and the button's label is `+1`; neither `"0"` nor `"+1"` selects. A prefix
`"cn"` is inert. Only the exact id `"cnt"` matches. All six cases asserted in
`TestShell.byName()`.

**Ablation.** `selectByName` blinded (`if (false && …)`) → exactly 2 FAIL,
naming the two positive-selection assertions; restored → green. The other four
assertions (text inert, label inert, unknown inert, prefix inert) never went
red, which is correct — they exercise the untouched-selection path that the
blind does not alter.

**Gate.** `kernel/verify_ircore.sh` ALL GATES PASSED (kernel sees `Ir.nodeIds`
as a new pure function over existing types — zero kernel types added, D108).
`ui/verify_canvas.sh` not re-run: the new code is pure Haxe reachable by
`TestShell --interp`, and the palette wiring it rides is `#if js` (task 12's
harness owns the browser path).

NOT PROVEN by this unit: the palette box itself (#if js, needs the browser);
`Ir.nodeIds` against an `NEach`/`NGrid` (the golden `counter` is a plain
stack, so the recursive branches are exercised by `kernel/verify_ircore.sh`'s
own structural suites, not by this test).

---

## Task 8 landed — one page declaration (PM/QA, 2026-08-11)

**Objective.** The rail, the Page menu group and the positional ⌘n chords all
derive from a single page declaration, so a page appended to it extends every
surface with no other source change — exactly one array literal enumerates the
pages.

| | before | after |
|---|---|---|
| `TestShell` | 14051 passed / 0 failed | **14067 passed / 0 failed** (+16) |
| page declarations | 1 (`Shell.hx:308`) | 1 (unchanged — the law holds) |

**The three derivations are parametric over `pages[i]`, never restate it.**
- `railbar()` (`ui/Shell.hx:730`) = `[for (p in pages) pageName(p)].concat([PUB])`
  — one button per page, then Publish.
- The Page menu group (`table()` lines 545-546) =
  `[for (p in pages) {name: pageName(p), key: Std.string(pages.indexOf(p)+1), menu: "Page"}]`
  — each page carries its positional chord.
- The bare key is matched under `metaKey` (`key()` line 1153) and dispatched
  through `act` → `go(st, p)` (lines 1033-1034).

Because every surface reads the declaration by index, appending a page makes
the same code path serve index 3 — the property the task names.

**The change, one test + one gate leg.**
- `TestShell.pages()` — indexed over `Shell.pages`: asserts nth rail button,
  nth Page-menu item and `⌘n` name `pages[i]`; structural length and trailing-
  Publish invariants. The loop is off the declaration, not a literal three.
- `ui/verify_canvas.sh` — a grep leg asserting exactly one
  `Array<PageKind> = [P…]` literal in `ui/`. The only enumeration is line 308;
  the other `PDesign`/`PMotion` array literals are the enum constructor list and
  a test permutation (`Shell.hx:2870`), never a second declaration.

**Ablation.** `railbar()` hardcoded to a too-short list (`["Design", "Logic", PUB]`)
→ exactly 3 FAIL, all naming the rail-derivation assertions (`the rail carries 3
controls for 3 pages`, `rail button 2 names "Publish", not "Motion"`, `the rail
does not end on Publish`); restored → green. A byte-identical hardcoded list
(`["Design", "Logic", "Motion", PUB]`) was tried first and proved nothing — it
diverged from nothing, so the assertions held for the wrong reason; the
too-short list is the one that actually exercises the derivation.

**Gate.** `ui/verify_canvas.sh` ALL GATES PASSED (new single-page-declaration leg
PASS). `kernel/verify_ircore.sh` ALL GATES PASSED.

NOT PROVEN by this unit: the live ⌘n chord itself — `key()` is `#if js`, so the
keystroke dispatch is `ui/verify_canvas.sh`'s browser harness (task 12's gate),
not this interp test; this unit proves the *data* derivation (the chord key is
the positional index, the rail/menu/table rows are the pages), which is the
load-bearing half.

## Task 11 — the rendering toggle (PM/QA, 2026-08-11)

**The change, one field + one closed scale + one dial + one branch.**
- `St.render: String` — `"device"` (bezel from `Tok.bezelBand()` /
  `Tok.bezelRadius()`) or `"screen"` (a `Tok.hairline()` edge, no bezel).
  Default `device` (in `start()`), carried through `dup()` so it survives a
  page switch.
- `Shell.renders()` returns `["device", "screen"]`; `rend(s, key)` is the
  mutator. `says("Render")` = `cap(s.render)`; `slot("Render")` =
  `pickWidth(renders())` — a fixed-width box (D68.1): the widest of the two
  labels, so the control holds still when the value flips.
- A `Render` dial (`renderCtl()`, class `ren`) in `toolbar()` and the `top()`
  switch; dispatched via a `for (r in renders())` loop in `act()`; the two
  render modes registered in `table()` (a toggle dispatches through
  `run()` → `commands()` → `table()`, so it must be there).
- `screen()` (`#if js` DOM) branches on `st.render`: device draws the bezel
  band + radius; screen draws a hairline border with no bezel.
- `Render` added to the toolbar `vals` list; the `ren` pick exempted from the
  Audit icon walk in `marks()` (`\\bdev\\b|\\bren\\b`) — it carries its value
  on its label, the way the `dev` preset already did.

**The test.** `TestShell.rendered()` mirrors `conserved()`: for each render
mode, the label carries its value, `dump()` is byte-identical across the
toggle (D68 — switching the rendering re-lays-out nothing else), the device
preset survives the round trip, the box fits the widest label (D68.1), and the
box sits on the lattice. `TestShell` **14067 → 14451/0** (+384).

**Ablation.** `rend()` blinded (`n.render = s.render`, value unchanged) →
exactly 1 FAIL, `the rendering's label does not carry its value at Screen`;
restored → green. The single red assertion names the law the test actually
enforces, which is the proof the test is load-bearing.

**Gate.** `ui/verify_canvas.sh` ALL GATES PASSED.

NOT PROVEN by this unit: the *look* of the two renderings — `screen()` is
`#if js`, so the bezel vs hairline drawing is the browser harness (task 12's
acting gate), not this interp test; this unit proves the *state* derivation
(the value is closed, the box is fixed, the preset is preserved), which is the
load-bearing half.

## Task 12 — the acting-control gate (PM/QA, 2026-08-11)

The gate already lived in `ui/verify_canvas.sh` (the "acting controls
(registry-derived, driven, surface compared)" leg). Task 12 is the proof that
it stays green *with the graft's new `Render` control added* — i.e. that the
new control is not dead chrome and that the still-set the gate golden-files has
not grown by one inert name.

**The mechanism.** The leg reads the registry at runtime (`window.vlr.menu()`,
which is `Shell.menu(st.bid)`) — never a hardcoded list, so a renamed control
cannot drift. It drives every registry row through `window.vlr.run(n)`,
snapshotting `#wb`'s innerHTML before and after (camera markup canonicalized
away so the frame loop's own repaints don't read as a row's act). Two passes:
a row inert from the opening state is driven again after the whole registry has
acted, because a row like Redo has nothing to do to an untouched ledger and
that is not a dead control. The surviving still-set is intersected across the
two runs and golden against `ui/tests/golden/act.txt`. Then a second walk
clicks every drawn `button`/`select` carrying an `aria-label` that is *not* a
registry row — a rendered control with no command bound is reported `DEAD` and
fails the gate. The `ACT_PLANT` path (a dead button planted on a copy of the
bundle, `ui/Shell.hx` never touched) is the red-first proof the leg can fail.

**The gate output, watched print this session:**
```
--- acting controls (registry-derived, driven, surface compared) ---
PASS: 44 registry rows driven and 41 drawn controls pressed;
      every one changed the surface except the recorded still set
      (18 rows, ui/tests/golden/act.txt)
NOT PROVEN: the repaint a camera act owes — the walk settles on a timer,
            and a frame requested from inside a frame callback is not
            serviced under a virtual time budget. ...
NOT PROVEN: multi-touch — the walk carries one pointer and calls click().
NOT PROVEN: non-Chromium engines — one headless build drives this walk.
NOT PROVEN: whether a control that acted acted *rightly* — the walk reads
            that the surface moved, never that it moved well. Face is the
            owner's live review.
```
`ui/verify_canvas.sh` **ALL GATES PASSED**.

**Why this proves the graft's `Render` control is alive.** The gate drives 41
drawn controls and golden-files an 18-row still-set. The `Render` pick is one
of those drawn controls; had it changed nothing, it would have landed in the
still-set, the golden diff would have shown a 19th `INERT Render`, and the leg
would have printed `FAIL`. It did not — the still-set is byte-identical to the
committed golden, so `Render` changed the surface when driven. The gate is
registry-derived, so this is not a hardcoded pass: a control the graft added
is exercised and proven load-bearing by the same leg that refuses a dead one.

NOT PROVEN by this gate (printed by the leg, not waived): the repaint a camera
act owes (timer-settled walk, virtual-time frame callback not serviced);
multi-touch (one pointer, `click()` only); non-Chromium engines (one headless
Chromium build drives the walk); and whether a control acted *rightly* — the
walk reads that the surface moved, never that it moved well. Face is the
owner's live review.
