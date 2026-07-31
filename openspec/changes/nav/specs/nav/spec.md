## ADDED Requirements

### Requirement: The router is one node kind whose children are screens

`NodeKind` SHALL gain exactly one variant:

```haxe
NScreen(at: CellId, kids: Array<ChildEntry>);
```

`kids` SHALL be the screens, in fractional order. A screen's route name SHALL be its
`ChildEntry.id`; no separate route field SHALL exist. `at` SHALL name a cell declared in
`App.cells` whose type is `TStr`, holding the id of the screen currently shown. No
top-level `App` key SHALL be added, removed, or renamed; the key set stays
`{cells, edges, root, v}` and `v` stays `0`.

#### Scenario: A two-screen app is one document
- **GIVEN** a document whose root stack holds an `NScreen` with kids `list` and `card`, and a cell `at: TStr` initialized to `"list"`
- **WHEN** it is parsed
- **THEN** it is accepted, and the parsed document round-trips through `Ser` byte-identically

#### Scenario: A screen may be any node kind
- **GIVEN** a router whose kid `card` is an `NStack` and whose kid `pic` is an `NImg`
- **WHEN** it is parsed
- **THEN** both are accepted as screens

### Requirement: Gate 1 refuses a malformed router

Gate 1 (shape) SHALL refuse a router that: has zero kids; has two kids with the same id;
or whose `at` does not name a cell declared in `App.cells`. Gate 1 SHALL refuse a router
whose `at` cell is not of type `TStr`. Every refusal SHALL carry the path of the router
and a message naming the violated condition.

#### Scenario: A router with no screens is refused
- **GIVEN** a router with an empty `kids` array
- **WHEN** it is parsed
- **THEN** a `G1Shape` refusal is returned whose path names the router

#### Scenario: A router whose cell is not declared is refused
- **GIVEN** a router with `at: "where"` and no cell `where` in `App.cells`
- **WHEN** it is parsed
- **THEN** a `G1Shape` refusal is returned naming the undeclared cell

#### Scenario: A router over a non-string cell is refused
- **GIVEN** a router whose `at` cell is declared `TInt`
- **WHEN** it is parsed
- **THEN** a `G1Shape` refusal is returned naming the type

### Requirement: The opening screen is well defined

Gate 2 (graph) SHALL refuse a document whose router's `at` cell `init` is not `VStr(s)`
for some `s` equal to the id of one of that router's kids. There SHALL be no fallback to
the first kid: an app with an ambiguous opening screen is refused, not guessed.

#### Scenario: An init naming no screen is refused
- **GIVEN** a router with kids `list` and `card`, and an `at` cell whose `init` is `VStr("home")`
- **WHEN** it is parsed
- **THEN** a `G2Graph` refusal is returned naming `home`

#### Scenario: A valid init selects the opening screen
- **GIVEN** the same router with `init` `VStr("card")`
- **WHEN** the app is evaluated
- **THEN** `card` is the screen shown on the first frame

### Requirement: Navigation is the existing set action

Navigation SHALL be `ASet(at, VStr(id))` where `at` is a router's cell and `id` is one of
its kids. No new `ActionData` variant SHALL be added. Pressing such a button SHALL append
exactly one op through `Ops.applyOp`, indistinguishable in kind from any other set.

#### Scenario: A link changes the screen shown
- **GIVEN** a running two-screen app showing `list`, with a button whose act is `ASet(at, VStr("card"))`
- **WHEN** the button is pressed
- **THEN** `card` is the screen shown and the ledger has exactly one new op

#### Scenario: Undo is back
- **GIVEN** the app after that press
- **WHEN** undo is invoked
- **THEN** `list` is the screen shown again, with no navigation-specific code on the undo path

### Requirement: A link that leads nowhere is refused statically

Gate 2 SHALL refuse a document containing an `ASet` whose target cell is some router's
`at` and whose value is not `VStr(id)` for an id among that router's kids. Because `ASet`
carries a literal value, this SHALL be decided at parse time; no runtime branch for an
unknown screen SHALL exist.

#### Scenario: A dead link is refused before render
- **GIVEN** a router with kids `list` and `card`, and a button whose act is `ASet(at, VStr("detail"))`
- **WHEN** the document is parsed
- **THEN** a `G2Graph` refusal is returned naming `detail`, and no app is produced

#### Scenario: A non-string set into a router cell is refused
- **GIVEN** a button whose act is `ASet(at, VInt(2))` for a router's `at`
- **WHEN** the document is parsed
- **THEN** a `G2Graph` refusal is returned

### Requirement: Routers do not nest and do not repeat

Gate 2 SHALL refuse a router that is a descendant of another router, and a router that is
a descendant of an `NEach`. Both SHALL be reported with the path of the inner router.

#### Scenario: A nested router is refused
- **GIVEN** a document whose screen `card` contains a second `NScreen`
- **WHEN** it is parsed
- **THEN** a `G2Graph` refusal is returned naming the inner router's path

#### Scenario: A router inside a repeater is refused
- **GIVEN** a document whose `NEach` kids contain an `NScreen`
- **WHEN** it is parsed
- **THEN** a `G2Graph` refusal is returned naming the inner router's path

### Requirement: Every screen is indexed, one screen is rendered

`Eval.init` SHALL index every kid of a router — ids, kinds, paths, and slots — so an edge
whose `dst` is a node inside an offscreen screen is legal and lands when that screen is
shown. Layout and paint SHALL visit only the kid whose id equals the current value of the
router's `at` cell. An offscreen screen SHALL contribute no layout box and no painted
pixel.

#### Scenario: An edge into an offscreen screen is legal and lands
- **GIVEN** an app showing `list`, with an edge writing text into a node inside `card`
- **WHEN** the document is parsed and evaluated
- **THEN** no refusal is raised, and the text is present once `card` is shown

#### Scenario: An offscreen screen has no box
- **GIVEN** a running app showing `list`
- **WHEN** the layout is measured
- **THEN** no node inside `card` has a hit box

### Requirement: Chrome geometry does not move when the screen changes

Navigation SHALL change only the artboard. Every chrome region — panel edges, toolbar,
inspector, timeline dock — SHALL be byte-identical before and after a navigation, per
D68. The workbench SHALL show the screen currently shown, and the layers tree SHALL list
every screen with the current one marked.

#### Scenario: A navigation moves nothing but the artboard
- **GIVEN** a served workbench with a two-screen document open
- **WHEN** the screen is changed
- **THEN** the dumped box of every chrome region is byte-identical to the dump taken before

### Requirement: A served site emits one page per screen

`Site.hx` SHALL emit one HTML page per screen of a router, each with the router's `at`
cell initialized to that screen's id, so the served page opens showing that screen. A
button whose act is a navigation SHALL be emitted as a link to the corresponding page, so
a served multi-screen app navigates with no JavaScript. A document with no router SHALL
emit exactly the pages it emits today.

#### Scenario: Two screens are two pages
- **GIVEN** a corpus document with a router over `list` and `card`
- **WHEN** the site is emitted
- **THEN** two pages are written, each opening on its own screen, and the link on `list` resolves to the `card` page

#### Scenario: A single-screen document is unchanged
- **GIVEN** every corpus document without a router
- **WHEN** the site is emitted
- **THEN** the output is byte-identical to the output before this change

### Requirement: The current screen survives a round trip

Because the current screen is a cell, a ledger folded after a navigation SHALL restore
the screen that was shown. Push and clone SHALL carry it with no new wire field.

#### Scenario: A cloned app opens where it was left
- **GIVEN** an app navigated to `card` and pushed
- **WHEN** the stored ledger is folded
- **THEN** the folded state holds `at = "card"` and the app opens on `card`
