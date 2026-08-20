# Spec: swap-one — one surface, one list, every creation live

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `swap-role`, `swap-skin`,
> `swap-ship`, `canvas`, `workspace`. Touches `ui/Shell.hx`, `ui/Main.hx`,
> `ui/serve.sh`, `tasks/Creations.hx` (new), `run/main.js`, `run/index.html`.

There are two GUIs. `run/` picks a creation from a strip of thirty-seven
buttons, mounts its emitted unit, and shows its source — and can edit nothing.
`ui/Shell.hx` is the live builder and can open two documents, both hardcoded
resources (`:2621`, `:3008`). A person looking at a creation is in the surface
that cannot change it.

One product. The builder is the surface, its left pane is one nested list, and
selecting a creation puts that creation on the artboard, live and editable.
`Shell.mount(d: App, appName, started)` (`:903`) already takes any document; the
hardcoded resource beside it is the whole reason this was not already true.

**One row shape at every depth.** Creations, the frame/skin/ship rows of the
selected creation, the units of its project, the nodes of its document, the
parameters of the selected node. Same 24px row, same selection value, same act.
Peel-the-onion is depth in this list — not a second view, not a mode.

## ADDED Requirements

### Requirement: Every creation is reachable and opens in the builder
The Shell SHALL list every document under `kernel/corpus/` and
`kernel/golem/tape/` as a row, and selecting one SHALL mount it through the
same parse-and-mount path the opening document takes — through both kernel
gates, never as a trusted value. A mounted creation SHALL be editable by every
instrument the builder already has: the drag, the inspector field, the arrow-key
nudge, the palette command.

The index SHALL be derived, never authored: `tasks/Creations.hx` reads the two
directories and writes one resource. A creation added to either directory SHALL
appear in the list with no line changed.

#### Scenario: A generated page opens live
- **GIVEN** the Shell at first paint
- **WHEN** the row `a comic book shop` is selected
- **THEN** the artboard shows that document running, the layer list shows its nodes by role, and the title row reads the creation's name

#### Scenario: An edit to a creation is an edit
- **GIVEN** the creation `a comic book shop` mounted, with node `head` selected
- **WHEN** its `role` parameter is set to `sub` in the inspector
- **THEN** the artboard repaints inside one frame, the ledger records one step, and undo restores `head`

#### Scenario: The list is derived from disk
- **GIVEN** a new document written to `kernel/corpus/`
- **WHEN** `tasks/Creations.hx` is run and the Shell is rebuilt
- **THEN** the new row appears, and no file under `ui/` was edited

### Requirement: One list, nested, one selection
The left pane SHALL be one list block whose rows are the same shape at every
depth. There SHALL be exactly one selection value across all depths; layers, the
artboard, the inspector and the code pane SHALL be renderings of it, never
copies. Row height SHALL be 24px, chrome type 11/12/14px, panel gutter 8px —
the Face Law's density, unchanged by depth.

A row SHALL carry a noun (what it is) and, where it has one, a value (what is
true now). No row SHALL carry an instruction, an explanation, or a string over
32 characters.

#### Scenario: One selection, four renderings
- **GIVEN** a creation mounted with node `t1` selected in the list
- **WHEN** the selection is read from the artboard, the inspector and the code pane
- **THEN** all three name `t1`, and the state holds one selection value

#### Scenario: Depth does not change the row
- **GIVEN** the list expanded to creation → units → nodes → parameters
- **WHEN** every row's box is dumped
- **THEN** every row is 24px tall and the pane's width is unchanged at every depth

### Requirement: The code pane renders the selected row
The code pane SHALL show the source of whatever is selected: a creation shows
its project's entry unit, a unit row shows that unit, a node row shows that
node's emitted fragment, a parameter row highlights the declaration it writes.
It SHALL be a rendering, never a second editor — the pane SHALL NOT author.

#### Scenario: Selecting a node scopes the code
- **GIVEN** a creation mounted at frame `svelte`, skin `sheet`
- **WHEN** node `t1` is selected in the list
- **THEN** the code pane shows the fragment emitted for `t1` and its class, not the whole file

### Requirement: run/ stops being an application
`run/` SHALL keep exactly its stated job — Q-emit-1, that emitted units mount
and run — and SHALL be reached by the gate, not by a person. Its document
picker, framework picker and source pane SHALL be deleted; the Shell is the only
surface a person opens. `run/index.html` SHALL hold the stage and nothing else.

#### Scenario: The second front door is gone
- **GIVEN** `run/index.html` after this change
- **WHEN** it is read
- **THEN** it contains no `id="docs"`, no `id="picker"`, no `id="files"` and no `id="code"`

#### Scenario: The mount gate still proves what it proved
- **GIVEN** the emit gate after this change
- **WHEN** it is run
- **THEN** every document mounts on every frame and the run exits 0
