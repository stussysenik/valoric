# Spec: logic-graft

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `workspace`
> (`workspace-shell`), `canvas` (the `BkCanvas2d` backend and `Project` hit
> rects), `editor` (selection, `Ops.applyOp`, the refusal strip), `palette`
> (the derived part names).

Placement and attachment are one event. The document is a single initial
algebra, so a placed part either joins the tree at a legal point or does not
exist — there is no orphan state to render, and therefore no orphan state to
design for. Every surface named here is a read of the one selection and the one
document; none of them holds a copy.

Module layout: `ui/Shell.hx` (one extracted pointer handler serving both
canvases, palette row dispatch, name-to-selection), `ui/Project.hx` (graph hit
rects submitted with the graph scene), `ui/Edit.hx` (the insert and connect ops
through the existing `applyOp` path), `ui/Main.hx` (the document source).

## ADDED Requirements

### Requirement: The logic graph is picked, not pictured
The graph canvas SHALL carry the same pointer contract as the artboard canvas,
and both SHALL be served by exactly one handler implementation. `ui/Project.hx`
SHALL submit hit rects for the graph scene in the same shape the artboard
submits, so `Project.at(hits, x, y)` resolves a node id on the graph without a
second lookup structure. The graph canvas SHALL NOT declare `role="img"` once
it accepts pointer input; it takes the role its behaviour earns.

#### Scenario: A press on a graph node selects it
- **GIVEN** the Logic page with a document holding three parts
- **WHEN** a press lands inside the rect of the node named `cnt`
- **THEN** the selection becomes `cnt`, and the inspector's rows are `cnt`'s rows

#### Scenario: A press on empty lattice clears the selection
- **GIVEN** the Logic page with a selection
- **WHEN** a press lands where no hit rect covers the point
- **THEN** the selection is empty and the inspector shows the document's own rows

#### Scenario: One handler serves both canvases
- **GIVEN** `ui/Shell.hx`
- **THEN** exactly one `onpointerdown` assignment exists for the artboard and graph canvases together, asserted by grep in the gate

#### Scenario: Selection is one value with three renderings
- **GIVEN** a node selected by a press on the graph
- **THEN** the graph's selected mark, the inspector's rows, and the layers row highlight all name that node, and no second selection field exists in the shell state

### Requirement: A palette row places the part it names
Each palette row SHALL dispatch `Insert` carrying the `NodeKind` its label was
derived from, through the command registry rather than a direct call, so the
row, the menu item, and the shortcut are three renderings of one entry. A row
whose kind the grammar cannot currently hold SHALL NOT render — the palette
lists what is placeable, and D44 forbids showing a control that cannot act.

#### Scenario: Clicking a palette row places that kind
- **GIVEN** the Logic page and a palette listing `Button`
- **WHEN** the `Button` row is activated
- **THEN** a `btn` node exists in the document, is the new selection, and one op reached the ledger

#### Scenario: The palette and Insert name one vocabulary
- **GIVEN** the palette's rendered rows and the `Insert` command's offered kinds
- **THEN** the two lists are equal and in the same order, derived from one call

#### Scenario: Placement goes through the one write path
- **GIVEN** the shell source
- **THEN** the only ledger-writing symbol the palette path references is `Ops.applyOp`, asserted by grep

### Requirement: A placed part joins the tree at a legal point
Placement SHALL compute its attachment point from the selection: into the
selection when the selected node can hold children, beside it when it cannot,
and at the root when the selection is empty. The resulting document SHALL pass
both gates before it becomes state; a placement with no legal attachment point
SHALL be refused with a path-qualified reason and SHALL NOT advance the version.

#### Scenario: Placing into a container
- **GIVEN** a selected `col` node
- **WHEN** `Label` is placed
- **THEN** the `txt` node is a child of `col`, and the document's part count rises by one

#### Scenario: Placing beside a leaf
- **GIVEN** a selected `btn` node inside a `col`
- **WHEN** `Button` is placed
- **THEN** the new `btn` is a sibling following the selected one, not its child

#### Scenario: Placing with no selection
- **GIVEN** an empty selection and a document with a root
- **WHEN** any part is placed
- **THEN** it attaches at the root as the last child

#### Scenario: An illegal placement leaves no trace
- **GIVEN** a selection whose only legal attachment would break gate 2
- **WHEN** the placement is attempted
- **THEN** the refusal sentence stands in the status strip, the version is unchanged, and no node was added

### Requirement: An illegal connection is unrepresentable
A drag beginning on a node and released on another node SHALL propose one edge
from the first to the second, submitted through `Ops.applyOp` and validated by
gate 2. An edge the gates refuse SHALL never enter the document: the gesture
ends, the refusal sentence stands in the status strip, and no version is
advanced. A drag released on empty lattice SHALL be a move of the dragged node,
never a dangling edge, because a dangling edge has no representation.

#### Scenario: A legal wire becomes an edge
- **GIVEN** a `TInt` cell node and a label node that can read it
- **WHEN** a drag runs from the cell to the label and releases inside it
- **THEN** one edge exists from the cell to the label and the label's rendered value follows the cell

#### Scenario: A refused wire changes nothing
- **GIVEN** two nodes between which gate 2 permits no edge
- **WHEN** a drag runs from one to the other and releases
- **THEN** the refusal sentence is shown, the edge count is unchanged, and the version is unchanged

#### Scenario: A drag to empty space is a move
- **GIVEN** a node under drag
- **WHEN** the release lands where no hit rect covers the point
- **THEN** no edge is created and the gesture resolves as the node's move

#### Scenario: A press that never moved is not a drag
- **GIVEN** a press on a node followed by a release within the movement threshold
- **THEN** the gesture is a selection and no edge or move op reaches the ledger

### Requirement: A part is reachable by its name
The shell SHALL accept a typed part name and make that part the selection, over
the same command registry D38's palette reads. The match SHALL be exact against
the node id — ids are the closed, flat lexicon, so a name is a complete address
and no fuzzy ranking is required. A name matching nothing SHALL leave the
selection untouched and SHALL NOT report an error, because a partially typed
name is not a failure.

#### Scenario: Typing a name selects the part
- **GIVEN** a document holding a node with id `cnt`
- **WHEN** `cnt` is entered in the palette's input
- **THEN** the selection is `cnt` and the graph, inspector and layers all show it

#### Scenario: An unknown name is inert
- **GIVEN** a selection of `cnt`
- **WHEN** a name matching no node is entered
- **THEN** the selection is still `cnt` and no refusal or error string is rendered

#### Scenario: The name address is the id, not a label
- **GIVEN** a node whose id is `cnt` and whose visible text is `Count`
- **WHEN** `Count` is entered
- **THEN** no selection change occurs, because the address space is ids only

### Requirement: The document is the project's, not the fixture's
`ui/Main.hx` SHALL NOT name a golden test fixture as the document source. The
shell SHALL open the document the ledger holds, and SHALL open an empty
document when the ledger holds none. An empty document SHALL render its real
structure with zero rows — the panels, the title row, the lattice, the device
frame — and SHALL NOT render a sentence about being empty.

#### Scenario: No fixture name in the shell
- **GIVEN** `ui/` source
- **THEN** no module references `counter` or any name under `kernel/tests/golden/` as a document source, asserted by grep in the gate

#### Scenario: An empty ledger opens an empty document
- **GIVEN** a ledger holding no document
- **WHEN** the shell starts
- **THEN** the title row carries the document's own name, the part count reads `0`, and no chrome string explains the emptiness

#### Scenario: A placement into the empty document persists
- **GIVEN** an empty document
- **WHEN** a part is placed and the shell is reloaded from the ledger
- **THEN** the part is present, because the placement was an op and the document is `fold(ledger)`

### Requirement: One order drives the rail, the menu, and the chords
The sequence of pages SHALL be declared exactly once, in the order the work is
done — compose, then wire, then time it — and the bottom rail, the menu, and the
keyboard chords SHALL all be renderings of that one list. A page's chord SHALL be
its position: the nth page is ⌘n, so adding a page adds its shortcut and
renumbering the list renumbers the chords with it. No second list may name pages
in any order.

`workspace` 10.1–10.3 already built the registry, the ⌘K palette, and the
⌘1/⌘2/⌘3 bindings; this requirement removes the remaining hand-maintained
ordering so the bindings stop being three literals that happen to agree with
three rail buttons.

#### Scenario: The rail order is the chord order
- **GIVEN** the shell's page list
- **THEN** the nth rail button, the nth menu item under its group, and ⌘n all name the same page, asserted against one declaration

#### Scenario: Adding a page needs no second edit
- **GIVEN** a fourth page appended to the declaration
- **THEN** the rail shows four buttons, the menu shows four items, and ⌘4 switches to it, with no other source change

#### Scenario: No page list exists twice
- **GIVEN** `ui/` source
- **THEN** exactly one array literal enumerates the pages, asserted by grep in the gate

### Requirement: The shell shows no browser tells
No control SHALL render host-default chrome that betrays the surface as a web
page. Specifically: the shell SHALL NOT use a native `select` element, SHALL NOT
render a default scrollbar on any region, and SHALL NOT rely on the default
focus ring. Each is replaced by a drawn control that obeys the density law — 24px
rows, 11/12/14px type, 1px hairlines, 2/4/6 radii — and overflow scrolls inside
its own region per D68 rule 3 without the host's scrollbar being visible.

This is the point of D1 that the review named: a compiled surface owes no
allegiance to the browser's widget set, and the tells are what separate a tool
from a page. The device preset control in the 2026-07-30 review shot is a native
`select` (`ui/Shell.hx:1085`), which is the first instance to replace.

#### Scenario: No native select survives
- **GIVEN** `ui/` source
- **THEN** no module creates a `select` element, asserted by grep in the gate

#### Scenario: A closed scale still commits on choice
- **GIVEN** the device preset control replaced by a drawn control
- **WHEN** a preset is chosen
- **THEN** the choice commits in one gesture with no half-chosen state, and the control's label carries the value it holds

#### Scenario: Overflow scrolls without a host scrollbar
- **GIVEN** a panel whose rows exceed its height
- **THEN** the rows scroll within the panel, the panel's box is unchanged, and no host scrollbar is rendered

#### Scenario: Focus is visible without the default ring
- **GIVEN** any control reached by keyboard
- **THEN** its focused state is drawn by the shell and is distinguishable at 1px hairline fidelity

### Requirement: A dragged part lands on the lattice
Dragging a part SHALL snap to the 8u unit `Tok.unit()` returns — the same
quantisation `ui/Shell.hx:134` already applies to the panel grip — so a released
part sits where a re-run would put it (D68 rule 4).

The **viewport itself is not this change's** — the camera, `Pan`, `Fit`, `100%`,
`Zoom Selection`, rulers, guides, snapping, alignment and distribution are the
`place` change (**D35**, agreed 2026-07-30). They require a scene transform and
`st.zoom` is a CSS scale on a DOM box (`ui/Shell.hx:633`); building them against
that scale is work `place` deletes. `Zoom In`/`Zoom Out` stay exactly as built.

#### Scenario: A dragged part lands on the unit
- **GIVEN** a part dragged to a position between two unit multiples
- **WHEN** the pointer releases
- **THEN** the committed position is the nearest multiple of `Tok.unit()`, and re-running the document reproduces it exactly

### Requirement: A device frame is the whole device or the screen alone
The stage SHALL hold one closed choice of frame rendering: **device** — the
screen inside its bezel, at the preset's proportion — or **screen** — the screen
alone with a hairline edge and no bezel. The choice SHALL be one value on the
shell state, switchable from the surface in one gesture, and it SHALL NOT change
the document, the preset, or the geometry of any neighbouring region (D68 rule
1: a box is sized by its slot). The bezel band and radius SHALL keep coming from
`Tok.bezelBand()` and `Tok.bezelRadius()` — this requirement adds a choice, not
a second frame implementation.

#### Scenario: Switching the rendering leaves the layout still
- **GIVEN** the stage rendered as a device
- **WHEN** the rendering switches to screen
- **THEN** the bezel is gone, the screen's own box is unchanged, and every other region's box is byte-identical

#### Scenario: The preset survives the switch
- **GIVEN** the `Tablet` preset under the device rendering
- **WHEN** the rendering switches to screen and back
- **THEN** the preset is still `Tablet` and the proportion is unchanged

#### Scenario: The control carries the value it holds
- **GIVEN** the frame-rendering control
- **THEN** its label names the rendering in force, not merely the act available

### Requirement: The gate proves the surface acts
`ui/verify_canvas.sh` SHALL fail when any control named in this spec renders
without dispatching. The gate SHALL drive the shell through the scripted
harness the workspace tests already use — never an interactive browser session —
and SHALL assert the document changed, not merely that a handler is attached.

#### Scenario: A rendered control that does not act fails the gate
- **GIVEN** a palette row rendered with no command bound
- **WHEN** the gate runs
- **THEN** it exits non-zero naming the row

#### Scenario: The gate reports what it does not cover
- **GIVEN** a gate run
- **THEN** it prints `NOT PROVEN:` lines for multi-touch, non-Chromium engines, and any face judgment, which stays the owner's review
