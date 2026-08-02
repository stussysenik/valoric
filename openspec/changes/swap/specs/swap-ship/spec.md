# Spec: swap-ship — a host is a registry row, and deployment is emission

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `swap-skin`, `emit`,
> `ship`. Touches `kernel/emit/Ship.hx` (new), `kernel/emit/ships/*.hx` (new),
> `kernel/emit/Registry.hx`, `kernel/emit/Target.hx`.

`Target.tree()` (`kernel/emit/Target.hx:70`) already says a project is a list of
units, and every implementation returns one file. Deployment has therefore never
had anywhere to put a host's config, and the word "deploy" has meant a step
outside the compiler rather than a row inside it.

It is a third registry, and it is the same shape as the other two: a row answers
`Array<Unit>`. Publishing a creation is emitting it with a `ship` row selected;
there is no second pipeline, no build script, and nothing to keep in sync with
the emitter.

## ADDED Requirements

### Requirement: Ship is an interface with a registry, orthogonal to frame and skin
`kernel/emit/Ship.hx` SHALL declare an interface answering the extra units a
host requires, given the frame's own units. `Registry` SHALL list `static` and
`node`. `Emit.app` SHALL take `(t: Target, k: Skin, s: Ship)`; `Emit` SHALL name
no ship, and no target or skin SHALL name one. Frame × skin × ship SHALL
compose with no branch in any of the three.

#### Scenario: The walk holds no ship name
- **GIVEN** `kernel/emit/Emit.hx` after this change
- **WHEN** `grep -c "static\"\|vercel\|node\"" kernel/emit/Emit.hx` is run
- **THEN** the count is 0

### Requirement: A shipped project is complete on disk
Emitting with a ship row SHALL answer a unit list that a host can serve with no
step this compiler did not write: an entry point, the frame's units, the skin's
stylesheet where it has one, and the host's manifest. Paths SHALL be relative to
the project root and spelled with `/` on every host.

- `static` SHALL answer an `index.html` that loads the emitted units, and
  nothing else. It is the identity row: a directory a file server can serve.
- `node` SHALL answer the manifest and lockfile-free dependency declaration the
  frame requires, and nothing that names a vendor.

#### Scenario: A static project serves without a build step
- **GIVEN** `kernel/corpus/brand.json` emitted at frame `html`, skin `sheet`, ship `static`
- **WHEN** the unit list is written to a directory and served
- **THEN** the page renders the document, and the request log contains no 404

#### Scenario: No vendor name reaches the kernel
- **GIVEN** `kernel/emit/` after this change
- **WHEN** the tree is searched for the names of hosting vendors
- **THEN** the only occurrences are inside `kernel/emit/ships/`, and none is in an interface, in `Registry`, or in `Emit.hx`

### Requirement: The three registries are one control surface
The Shell SHALL show frame, skin and ship as three rows under a creation in the
one list, each expanding to its registry's rows. Selecting a row SHALL re-emit
and repaint the code pane; it SHALL NOT re-run the proposer and SHALL NOT alter
the document.

#### Scenario: Publishing is a selection, not a script
- **GIVEN** a creation standing at frame `react`, skin `sheet`, ship `static`
- **WHEN** ship `node` is selected
- **THEN** the unit list gains the manifest, the document's bytes are unchanged, and the ledger records one parameter write
