# Spec: grain

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `canvas` (`ui/Backend.hx`,
> `ui/Project.hx`, `ui/Shell.hx` — built, gate-green), `editor` (selection and
> the property seam `Edit.prop`), `place` (`ui/Cam.hx` — the scene↔screen
> mapping). Self-contained: implementable by a model that never saw the
> originating conversation.

One instrument carries every act on the artifact. The **grain** says how much of
the document the next act may touch; the **cuff** is the bar that carries the
acts, anchored to what is selected; the **grips** are the draggable handles on
the selection, and each grip writes one typed property. Nothing here changes the
document format: grain and cuff are session state, and every act dispatches an
existing typed op through the existing morph seam.

Module layout: `ui/Grain.hx` (the enum, the ladder, the pure resolver),
`ui/Cuff.hx` (anchor geometry and the pure row model), `ui/Grip.hx` (the grip
set, hit boxes, and the grip→property rule), `ui/Edit.hx` (`kill`, `twin`),
`ui/Shell.hx` (`St.grain`, registry entries, the cuff DOM, the overlay draw),
`ui/tests/TestGrain.hx`, `ui/tests/TestCuff.hx`, `ui/tests/TestGrip.hx`,
`ui/verify_canvas.sh` (the gate).

## ADDED Requirements

### Requirement: Grain is one session value on a closed four-rung ladder
`St` SHALL carry `grain: Grain` where `Grain` is the closed enum
`enum Grain { GProp; GNode; GTree; GDoc; }`, declared in `ui/Grain.hx`, with the
ladder `Grain.LADDER = [GProp, GNode, GTree, GDoc]` fixed in that order.

The four rungs mean exactly this, and nothing else may be read into them:

- `GProp` — one property of the selected part. The act touches a single named
  field; structure is untouched.
- `GNode` — the selected part itself. The act may replace, remove, or duplicate
  that one node, and may not reach its children.
- `GTree` — the selected part and every descendant. The act may restructure the
  whole subtree.
- `GDoc` — the document. The act may reach any node, including the root.

The ladder is closed and four rungs long because each rung names a distinct
*write extent* that already exists in the IR — a field, a node, a subtree, a
root — and no fifth extent exists to name. A dial with rungs the substrate
cannot distinguish is decoration.

`St.grain` SHALL default to `GNode` at `start()`, because a part is what a
pointer takes and the first act after a selection is nearly always on that part.

#### Scenario: The grain is not the document
- **GIVEN** any document and any grain
- **WHEN** the grain moves to every rung in turn
- **THEN** `Ser.serializeApp` returns bytes identical to before, no ledger event is appended, and the ledger version does not advance

#### Scenario: The grain survives a page switch
- **GIVEN** the Design page with `grain = GTree`
- **WHEN** the page switches to Logic and back to Design
- **THEN** `st.grain` reads `GTree`

#### Scenario: The ladder has ends and they do not wrap
- **GIVEN** `grain = GDoc`
- **WHEN** `Grain.widen` runs
- **THEN** the grain reads `GDoc`, no refusal is rendered, and no event is appended
- **AND WHEN** `grain = GProp` and `Grain.narrow` runs, the grain reads `GProp` under the same conditions

### Requirement: The grain resolves to a set of node ids, purely
`ui/Grain.hx` SHALL expose
`public static function reach(app: App, sel: Null<NodeId>, g: Grain): Array<NodeId>`
returning the ids an act at that grain may write, in document order
(`Project.order`), with no duplicates.

The resolution rules are total — every `(selection, grain)` pair has an answer:

| selection | `GProp` | `GNode` | `GTree` | `GDoc` |
|---|---|---|---|---|
| a node id | `[sel]` | `[sel]` | `sel` + descendants | every id |
| `null` | `[]` | `[]` | `[]` | every id |

`reach` SHALL be pure — no DOM, no `St`, no mutation of `app` — so it compiles
and runs under `haxe --interp` and is tested without a browser.

`GProp` and `GNode` return the same set deliberately: they differ in what an act
is *permitted to write* (a field versus the node), not in which nodes are in
scope. The permission is enforced at the act, and the distinction is what the
dial shows the user.

#### Scenario: Reach at tree grain is the subtree in document order
- **GIVEN** a document whose root column holds a row that holds two buttons, with the row selected
- **WHEN** `Grain.reach(app, row, GTree)` runs
- **THEN** it returns exactly `[row, btn1, btn2]` in that order

#### Scenario: Reach with no selection is empty below document grain
- **GIVEN** `st.sel == null`
- **WHEN** `Grain.reach` runs at `GProp`, `GNode` and `GTree`
- **THEN** each returns `[]`, and at `GDoc` it returns every id in the document

### Requirement: The dial shows the value it holds
The cuff SHALL carry one dial control whose label is the **noun of what the
current grain reaches**, not the name of the rung:

| grain | label |
|---|---|
| `GProp` | the selected part's kind, then the focused property name — `Button · label` |
| `GNode` | the selected part's kind — `Button` |
| `GTree` | the selected part's kind and its descendant count — `Row · 3` |
| `GDoc` | the document's own name — `App` |

Every label is a noun or a value (Face Law), holds at or under 32 characters,
and contains no IR vocabulary (`cell`, `edge`, `node`, `slot`, `stack`). Kind
nouns come from the existing `Say.kind`; no second naming table is introduced.

The dial SHALL be operable three ways from the same registry entries: the two
commands `Widen` and `Narrow`, the shortcuts `⌘↑` and `⌘↓`, and a press on the
dial itself which widens and wraps to `GProp` past `GDoc`. A press wraps while
the command does not, because a press has no second direction to offer.

#### Scenario: The dial reads its value, never its mechanism
- **GIVEN** a Button selected at `GNode`
- **WHEN** the cuff renders
- **THEN** the dial's text is `Button`, and the strings `GNode`, `grain`, `node` and `scope` appear nowhere in the rendered surface

### Requirement: The overlay outlines what the grain reaches, before any act
When the selection is non-null, the overlay SHALL outline **every id returned by
`Grain.reach`** at the current grain: the selected part at full-strength hairline
and every other reached part at the same hairline in the dimmed neutral role.

This is feedforward (`DOCS/READINGS.md` § the intent continuum, Vermeulen CHI
2013): widening the grain shows what the next act will touch *before* it runs,
so no act is committed to find out its extent.

The outline SHALL be drawn in the overlay layer only. Content pixels, document
bytes and node geometry are untouched, and toggling the grain SHALL leave every
region's box byte-identical under the D68 dump (space is conserved).

#### Scenario: Widening the grain is visible before acting
- **GIVEN** a row holding two buttons, the row selected, `grain = GNode`
- **WHEN** `Widen` runs
- **THEN** the overlay outlines the row and both buttons, no property changes, and `Ser.serializeApp` returns identical bytes

### Requirement: The cuff is anchored to the selection and never overlaps chrome
`ui/Cuff.hx` SHALL expose
`public static function at(box: Box, region: Box, size: Box): {x: Int, y: Int}`
placing the cuff by these rules, in order, first match wins:

1. **Above** the selection box, its bottom edge 8px clear of the box's top edge,
   horizontally centred on the box.
2. If that lands above the region's top edge, **below** the selection box with
   the same 8px clearance.
3. If both land outside, **pinned inside** the region's top edge with the same
   clearance.

The result SHALL then be clamped so the whole cuff sits inside `region` with an
8px margin on every side. All arithmetic is integer device pixels on the 8u
lattice; `Cuff.at` is pure and takes no DOM.

At `GDoc`, or when the selection is null, the cuff SHALL anchor to the artboard's
own box by the same rules, so the instrument is present at every grain and never
disappears mid-work.

Cuff geometry SHALL be a function of its slot, never of its contents (D68 rule 1):
the bar is one 24px row with 8px gutters at every grain, and a longer dial label
truncates rather than growing the bar.

#### Scenario: The cuff flips below rather than leaving the region
- **GIVEN** a part selected whose box top edge is 12px from the region's top
- **WHEN** the cuff places
- **THEN** its top edge is 8px below the box's bottom edge and every side sits at least 8px inside the region

#### Scenario: The cuff holds its geometry across content
- **GIVEN** a selection whose dial label is `App` and then one whose label is `Row · 12`
- **WHEN** the cuff renders each
- **THEN** the bar's width and height are byte-identical in both dumps

### Requirement: The cuff carries acts; the inspector carries values
The cuff SHALL carry only controls that run a **named command from the registry**
(`Shell.table()`), and SHALL carry no control that displays or edits a property
value. The inspector SHALL keep every property row and gain none of the cuff's
commands.

The division is mechanical so it can be gated: a control belongs to the cuff if
pressing it dispatches a registry command, and to the inspector if it renders a
`PropRow`. No name may appear in both surfaces.

The cuff's rows are, in this order: the dial, then every command whose scope
matches the current selection's kind, then `Delete`. Each is a labelled control
per Face Law — a 16px glyph beside an 11px noun or ≤2-word command — because an
icon alone is a puzzle the user has to learn.

#### Scenario: No command is rendered twice
- **GIVEN** any selection at any grain
- **WHEN** the cuff and the inspector both render
- **THEN** the intersection of their control labels is empty

#### Scenario: Every cuff control acts
- **GIVEN** the cuff rendered at every grain, over every node kind in `Shell.kinds()`
- **WHEN** each control is pressed in turn
- **THEN** each dispatches a registry command and none is inert

### Requirement: Delete and duplicate are pure document moves
`ui/Edit.hx` SHALL gain two pure functions, each returning a new `App` or `null`
when the move is illegal, mutating nothing:

- `public static function kill(app: App, id: NodeId): Null<App>` — removes the
  node and its subtree. Returns `null` when `id` is the root, because a document
  without a root is unrepresentable rather than handled.
- `public static function twin(app: App, id: NodeId): Null<App>` — inserts a
  copy of the subtree immediately after the original among its siblings, with
  every id in the copy freshly minted through `Edit.mint` so no id occurs twice.
  Returns `null` when `id` is the root.

Both SHALL reach the document through the existing seam used by `Edit.prop` and
`Edit.drop`: the pure rule names the new document, `morph` runs both gates and
carries running state over, and `into` records the step. Neither writes to the
ledger directly.

The duplicate's new ids SHALL be derived by the same `mint` stem rule already in
use, so a document round-trips byte-stably and two runs of the same duplicate on
the same document produce identical bytes.

#### Scenario: Duplicate is byte-deterministic
- **GIVEN** any document and any non-root id
- **WHEN** `twin` runs twice on two copies of the same document
- **THEN** `Ser.serializeApp` returns identical bytes for both results

#### Scenario: The root refuses to be removed
- **GIVEN** the root id
- **WHEN** `kill` runs
- **THEN** it returns `null`, the document is unchanged, and the surface renders the refusal in the status strip

#### Scenario: Delete respects the grain
- **GIVEN** a row holding two buttons with a button selected
- **WHEN** `Delete` runs at `GNode`
- **THEN** only that button is removed
- **AND WHEN** the row is selected at `GTree` and `Delete` runs, the row and both buttons are removed in one step, which one undo restores

### Requirement: Every grip writes one typed property, and a grip with no property is not drawn
`ui/Grip.hx` SHALL expose the closed enum
`enum Grip { GapBefore(i: Int); PadTop; PadRight; PadBottom; PadLeft; Measure; }`
and the pure rule
`public static function moved(app: App, id: NodeId, g: Grip, dx: Int, dy: Int): Null<{name: String, val: String}>`
returning the property edit a drag of that grip by that delta means, or `null`
when the drag has not yet crossed into the next legal value.

The mapping is exact:

| grip | drawn on | property | value set |
|---|---|---|---|
| `GapBefore(i)` | between child `i-1` and child `i` of a stack | `gap` | `SpaceRank` — the seven ranks `Micro, Inline, Within, GroupPad, Between, Sections, Page` |
| `PadTop/Right/Bottom/Left` | the four edges of a part that carries `pad` | `pad` | the same `SpaceRank` ladder |
| `Measure` | the trailing edge of a part that carries `measure` | `measure` | the closed measure scale already in `kernel/scale` |

Every value set is a closed enum already in the IR, therefore **no illegal value
exists anywhere along a drag**. There is nothing to validate, clamp, or refuse:
the grip steps from rank to rank and the document is legal at every frame. This
is canon 1 under a finger, and it is the change's signature demonstration.

A grip SHALL NOT be drawn for a property the selected node's kind does not
carry. `Grip.set(app, id): Array<Grip>` returns exactly the grips that node
supports; the overlay draws that array and nothing else.

The step threshold SHALL be `24` device pixels of travel along the grip's axis
per rank, measured in scene coordinates through `Cam.scene`, so the felt rate is
the same at every zoom. While dragging, the rank's own noun (`Within`, `Between`)
SHALL read in the status strip and update as the rank changes, so the value is
visible while it moves rather than after release.

One drag is one ledger step: the gesture marks at pointer-down and commits at
pointer-up, so a drag across four ranks is a single undo, matching the existing
mark-bounded gesture rule.

#### Scenario: A drag cannot produce an illegal gap
- **GIVEN** a stack at `gap = Within` with a gap grip under the pointer
- **WHEN** the grip is dragged 500px in either direction in one gesture
- **THEN** every intermediate document parses and type-checks, the final `gap` is one of the seven ranks, and no refusal is rendered

#### Scenario: The gap grip ends at the ends
- **GIVEN** a stack at `gap = Page`
- **WHEN** the grip is dragged further in the widening direction
- **THEN** `gap` reads `Page`, the document is unchanged, and no refusal is rendered

#### Scenario: No grip without a property
- **GIVEN** a text part, which carries no `gap`
- **WHEN** it is selected
- **THEN** no gap grip is drawn, and `Grip.set` returns no `GapBefore`

#### Scenario: One drag is one undo
- **GIVEN** a gap dragged from `Micro` to `Sections` in one gesture
- **WHEN** undo runs once
- **THEN** the gap reads `Micro`

### Requirement: The instrument holds still while the artifact moves
Toggling the grain, opening and closing the cuff, and drawing or clearing grips
SHALL leave every region's box byte-identical under the D68 geometry dump. The
cuff and the grips live in the overlay layer; they never participate in chrome
layout and never reflow a panel.

#### Scenario: The overlay costs no layout
- **GIVEN** the region box dump with no selection
- **WHEN** a part is selected, the grain is widened to `GDoc` and narrowed back, and the selection is cleared
- **THEN** the region box dump is byte-identical to the first

### Requirement: The five discontinuities are gated as failing scenarios
`ui/verify_canvas.sh` SHALL assert each of the following, so the change's own
thesis is measured rather than claimed:

1. **One op stream** — every act reachable from the cuff and every grip drag
   appends through the same `into` seam; the gate counts `into` call sites and
   asserts no second write path exists.
2. **No modal wait** — no code path sets a state in which the artifact stops
   rendering or a pending-work string replaces content. The gate greps the
   rendered surface for a spinner class and for the strings `Thinking`,
   `Loading`, `Generating` and asserts zero hits.
3. **Structure, never a leaf** — every part reachable in the document renders at
   least one grip or one inspector row; the gate walks `Project.order` and
   asserts none has zero affordances.
4. **Addressable history** — after any cuff act, the ledger version advances by
   exactly one and `state(v)` at the prior version returns the prior bytes.
5. **No prose** — every string the cuff renders is a noun, a value, or a ≤2-word
   command, at or under 32 characters, with no second person and no IR
   vocabulary.

#### Scenario: The gate prints what it did not prove
- **GIVEN** the gate runs with `place` not yet landed
- **THEN** it prints the anchored-cuff assertions as `NOT PROVEN` with the reason, and does not report them as passes
