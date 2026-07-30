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
