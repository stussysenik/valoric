# Proposal: graft

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `workspace`, `canvas`,
> `editor`, `palette`.
> Origin: user live review 2026-07-30 (`SCR-20260730-ciop.png`) — "i still
> cannot do anything than just view what's already up there right now".

## Why

The workbench renders and refuses to be used. That is not a polish gap; it is
a **D44 violation**, and D44 is a hard rule: anything rendered is real, wired
and working the moment it is seen, and a control that renders but does not
dispatch fails the gate. Four such controls are on screen in the review shot,
each measured in the source rather than inferred:

1. **The Logic graph is a picture.** `ui/Shell.hx:693` builds `canvas.gv` with
   `role="img"` and `aria-label="Logic"` and binds **no pointer handler**. The
   artboard canvas beside it (`ui/Shell.hx:548`) hit-tests with
   `Project.at(hits, x, y)`, takes a part on first press, and reads the gesture
   on release. So the Design page is a direct-manipulation surface and the
   Logic page is a rendered image of one — and the review shot is the Logic
   page, which is why nothing on it answered a click.
2. **The palette holds no control, by construction.** `ui/Shell.hx:1349`
   records the intent in its own words: the palette "stands on Logic and
   nowhere else, holds no control". It lists six placeable parts — Column, Row,
   Label, Button, Field, Each — and dispatches nothing. The `Insert` command
   those names came from exists (`ui/Shell.hx:291`, `:395`, `:653`) but is
   reachable only from the Design page's `add` control, so the panel that names
   the grammar cannot use it.
3. **Text entry is unreachable from where the work is.** The one text input in
   the shell is the inspector's `string` row (`ui/Shell.hx:1089`), which commits
   on `change` and is correct. It appears only when a node is selected and
   carries a string property. Selection is unreachable on Logic per defect 1,
   so on the page under review there is no place to type at all.
4. **The document is a fixture, not a project.** `ui/Main.hx:22` reads
   `var src = "counter";` and parses a compiled-in resource. The title row
   therefore reads `Counter` — the golden test fixture's name — and no gesture
   creates, names, or opens a document. The user is looking at
   `kernel/tests/golden/counter.json`.

The consequence is that the substrate's best property is invisible. The kernel
refuses invalid documents at two gates and the ledger folds every edit, but a
user who cannot place a part or draw an edge never reaches a refusal, never
sees a repair, and never authors the tree. `editor` proved direct manipulation
on the artboard; nothing carries it to the graph, and `palette`'s remaining
tasks are a grep and a gate, so neither change owns this.

## What graft is

One act, named once: **a part is placed and it joins the tree.** There are no
loose parts on the graph — placement and attachment are the same event, because
the document is a single initial algebra and a node with no parent is not a
document with an orphan, it is unrepresentable. This is the answer to the
review's own framing: the parts are not flowers to be arranged and later
connected, they are grafts onto one tree.

Three surfaces, one derivation:

- **Pick.** The graph canvas gets the artboard's hit-test, unchanged in shape:
  `Project.at` over submitted hit rects. Selection stays one value with three
  renderings (graph, inspector, layers) per the Face Law — not a second
  selection for the logic page.
- **Place.** A palette row dispatches `Insert` carrying the kind it names. The
  palette stops being a glossary of the grammar and becomes the grammar's verb.
- **Wire.** A drag from one node to another proposes an edge, which gate 2
  accepts or refuses. An illegal wire is not an error dialog; it never becomes
  an edge, and the refusal sentence lands in the status strip that
  `editor` task 7.1 already owns.

And one property that makes the surface keyboard-reachable rather than
mouse-only, which is the review's "lexical connection": **a part is reachable
by typing its name.** Ids are the closed, flat lexicon D53 requires, so a name
is a sufficient address. Typing `cnt` selects `cnt`. This is the same registry
D38's palette reads, so it costs one lookup, not a second search system.

## Scope

`graft` closes the read-only defect and nothing else. Named exclusions, each
with its owner, so this change does not grow:

- **Window tiling** — `tile`, whose `proposal.md` already carries the `Pane`
  algebra and the split/snap rules. It has no `tasks.md`; writing them is the
  next change, not part of this one. The review asked for tiling in the same
  breath, and the honest sequencing is that a surface must be usable before it
  is rearrangeable: a tiled arrangement of read-only panels is still read-only.
  Q2 (does `tile` supersede the fixed docks) stays open and unaffected.
- **Motion authoring** — Q7 names the missing motion-token vocabulary; `clock`
  owns time and excludes keyframes.
- **Generation** — `golem` exists and D72 puts it last. The graph must be
  authorable by hand before a proposer writes into it, or a refusal has no
  surface to be understood on.
- **Project management** — creating, listing and switching many documents is
  `studio`. `graft` removes the hardcoded fixture and takes the document from
  the ledger with an empty default; it does not add a project browser.

## Risk

The one real risk is that hit-testing a second canvas duplicates the artboard's
gesture code, which would be a D40 violation (a block that exists twice as code
is a defect). The mitigation is structural rather than careful: the press/move/
release handler is extracted to one function parameterised by the canvas and
its hit list, and the gate greps that exactly one `onpointerdown` literal
exists in `ui/Shell.hx` for the two canvases. If that extraction cannot be made
without a special case per canvas, the graph and the artboard are not the same
kind of surface and this proposal is wrong — that is the falsifier.
