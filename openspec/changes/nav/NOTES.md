# nav — NOTES

## WRITTEN 2026-07-30 (teacher, agent D). No code. Lane free.

Opened because the recorded route (`DOCS/2026-07-30-audit.md:177`) places `nav` third and
names it the one organ nothing owns, and because the two lanes ahead of it were both held
at the time: `kernel/golem/Golem.hx` was being written seconds before this session's first
`date` (13:02:38 vs 13:03:21), and `kernel/eval/Morph.hx` inside the same minute. `data`
7.4/7.5 stand BLOCKED on an IR-schema decision for a teacher. A spec-only session cannot
collide with either student.

Lane-check instrument, inherited from `golem/NOTES.md`: `find -mmin -<n>`. `find -newermt`
is `bfs` on this machine and exits 0 with empty output on a relative timestamp, which
reads exactly like "nobody is here."

## Design decisions taken, with the alternative recorded

**Screens are nodes, not a top-level array.** The Nim reference uses
`"screens": [{id, root}]`. Rejected: `App`'s key set is closed (`Parse.hx:51`), so a new
top-level key breaks every fixture, golden and stored ledger; and a screen expressed as a
node inherits fractional order, stable identity, the inspector, drag, and `Site.hx`
recursion, none of which an array gets. One new `NodeKind`, zero schema change, `v` stays
`0`.

**The current screen is a cell, not a runtime field.** Nim carried `screen` beside `state`
in the snapshot and had to write a rule to remember it (SPEC.md:191/353 — a navigate-only
intent is otherwise "a capability that compiles, installs, is offered by the OS, and does
nothing"). Making it a cell deletes the rule: `state = fold(ledger)` carries it, sync and
clone need no field, and ⌘Z is Back with no code on the undo path.

**Navigation is `ASet`, not a new action.** `ASet` carries a literal `Val`, so gate 2
decides dead links statically — the reason no runtime branch for an unknown screen exists.
A new `ANav` variant would have bought a second name for one act (D40) and a runtime
failure mode.

**Index all screens, render one.** D45's zero-cost inactive subtree is about the frame.
Refusing edges into offscreen screens would make a screen unfillable before it is shown.

## Open question filed

Overlays (modal, sheet) — same filter with the previous screen still drawn, so nearly free
here, but a D68 face decision before a grammar one. Holder: user. Left out of scope rather
than silently picked.

## Not proven by anything in this change

Whether a two-screen generated app *reads* as an application rather than two pages is a
face judgment. The chrome-geometry leg (task 8) proves the panel holds still; it cannot
prove the transition feels like navigation.

## Named limits (held here — the delta file must hold deltas only)

- **No history stack.** An in-app Back button is an explicit set to a named screen.
  "Back to wherever I came from" is not representable; ⌘Z covers it in the workbench
  only. Closing this needs a history cell in the grammar — a decision, not an
  improvisation.
- **No nested routers, no router in a repeater.** Both refused above.
- **No overlays.** A modal or sheet — the previous screen still drawn beneath — is not in
  this change; it is the open question on the proposal.
- **Editing an offscreen screen.** The editor's drag and drop operate on the screen
  currently shown. Dropping a node into an offscreen screen is out of scope; a screen is
  edited by navigating to it.

## IMPLEMENTED 2026-07-31 (student). Tasks 1-7, 9, 10 done; 8 half.

**The break list, measured (task 1).** Adding `NScreen(at, kids)` with no
`default` anywhere broke **34 product sites in 6 files** — `kernel/ir/Ir.hx` 3
(`ownsSlot`, `kindName`, `copyKind`), `kernel/ir/Parse.hx` 9, `kernel/ir/Ser.hx` 2,
`kernel/eval/Eval.hx` 7, `kernel/eval/Site.hx` 3, `ui/Project.hx` 9 — plus **10 test
sites** (`Gen` 2, `TestIr` 3, `TestParse` 3, `TestEval` 1, `TestSer` 1) and two more
that only the native targets reach (`tests/Parity.hx`, `tests/Perf.hx`). `ui/Edit.hx`,
`ui/Shell.hx` and `ui/HarnessEdit.hx` did **not** break: every switch there already
carries a catch-all, so the compiler could not name them. `Shell.samples` was caught
by `TestShell` instead ("the insert list holds no sample for a node kind") — the
constructor-set test, not the type checker. `Shell.depth`/`depthEntry` were silent
too, which is why the layers tree needed an explicit `NScreen` arm to list screens.
Measured precedent held: the break list is the task list only where the switches are
exhaustive.

**Gate 1 reads the cell table.** The spec puts "`at` names no declared cell" and
"`at` is not `TStr`" in gate 1, but gate 1 is `app()`, which had no cells in scope.
Rather than tag a graph-pass refusal `G1Shape` (a label that would lie), `node()` and
`child()` now take the `Map<String, Ty>` that `app()` already has in hand — cells are
parsed before `root`, so the seat holding the current screen is genuinely a shape
fact. Zero kids and duplicate kid ids are pure shape and sit beside it.

**The href scheme was not in the spec — decided here.** "A link to the corresponding
page" names no URL convention, and none of the three homes agree: `Pub` writes
`doc.tag.lang.html`, `Valoricd` serves `/c/<c>`. Chosen: **a routed document is
emitted as a directory of sibling pages named by screen, and a link is the relative
`<screen>.html`**. Site needs no page-stem parameter, the anchor works on a static
host with scripting off, and a router-free document keeps the single flat file it
emits today. `bin/site/menu.base.en/{file,edit,view}.html` is the artifact.

**Falsified, six mutations, each red before it was trusted** (`TestNav`, 43 assertions):
gate-1 zero/dup kids (41/2), gate-1 `at` cell (crash), gate-2 opening screen (34/5),
gate-2 dead link (40/2), one-screen paint (39/4), link-is-a-link (42/1).

**Goldens that moved, and why they are not drift.** `kernel/tests/golden/parity.txt`
and `golden/morph.txt` both pin corpus bytes, and task 10 rewrote `menu.json` and
`feed.json`. Regenerated only after cpp and js were proven byte-identical to each
other on the new corpus.

## Task 8 CLOSED 2026-07-31 (QA session) — the D68 leg is the page's own dump

`ui/Project` lays only the shown screen (an offscreen screen has no box, proven in
`TestNav.offscreen` and `TestEdit.navigates`), `Shell.depth` lists every screen, and
the current one is marked with `data-shown` — colour only, no pixel of geometry
(`ui/index.html`). The D68 instrument: a static DOM dump carries no geometry, so the
box dump is taken where geometry exists — the running page. The `nav` self-test block
(`Shell.selfTest`) opens a two-screen document through `into()`, serializes ten chrome
region boxes (`Shell.boxes()`), presses the artboard link through the pointer path,
serializes again, and leaves both dumps as `data-was`/`data-now` on the verdict
element; `ui/tests/Audit.hx` compares the bytes itself — never trusting the page's
boolean — and names the first region that moved. Falsified red twice in
`ui/verify_canvas.sh`: a one-byte drift in `data-now` is rejected naming `.top`, and
a stripped `data-was` is rejected as a missing dump. The same block proves undo is
back on the served page: ⌘Z after the press returns the prior screen, and the block
leaves the counter document and the marked selection standing for the audit's dump.

## D40 RESOLVED 2026-07-31 (QA session) — one body for the shown-screen rule

The rule "the screen a router's cell names" existed in **three** bodies, not the two
filed at 01:30: `Eval.screenView` (inline), `Site.shown`, and `Project.shownKid`.
The survivor is `Eval.shownKid` (public, `kernel/eval/Eval.hx`): the rule is document
semantics the kernel already owns — `screenView` needed it before any projection
existed — and both projections (`Site` pages, `ui/Project` lay/paint/layers) now read
it there. Kernel stays headless: the function knows cells and kids, no pixel.
Proven load-bearing by mutation (`return null`): the kernel path fails by name in
`TestNav` (opening, press, pages) and the ui path fails by name in
`TestEdit.navigates` — a test added by this session because **no ui test exercised
`NScreen` at all**: the first mutation run left every ui suite green, which is the
gap, not the proof. `navigates` also holds the spec's "undo is back" scenario
headlessly: one press = one version, `Doc.undo` + `Doc.restore` return the prior
screen with no navigation code on the walk. The dead-link gate-2 arm
(`Parse.routes`) was re-falsified the same way: disabling the named-screen refusal
fails `TestNav.dead` by name.

## Named limits added by the implementation

- **The inspector's `Shown` row is readonly.** The value lives in a cell, not the
  node, so an editable row would need an edit path that presses rather than patches.
  Navigation is the link on the artboard; a dead control would fail D44.
- **Sibling routers over one cell** are neither refused nor designed for. Every
  router on a cell checks the init and every `ASet` into it against its own kids, so a
  document with two routers sharing a cell and disjoint screens is refused by
  arithmetic rather than by a rule. Not a decision — an unwritten one.
- **`menu.json` lost its `url` field.** Three dead strings became three screens and
  three link buttons; the record is now `{key, label}`. A repeater cannot carry
  per-row navigation, because `ASet` holds a literal — that is the same constraint
  that makes dead links statically decidable.
