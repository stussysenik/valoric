# Spec: workspace-shell (D24 Resolve page model)

> **Language: Haxe (D1 agreed). Depends on: kernel, face, canvas substrate
> (all built and gate-green). Supersedes the D19 one-slot workspace shell
> entirely. Citations name entries in `DOCS/READINGS.md`. Chrome strings obey
> the Face Law (CLAUDE.md §Face Law); token law is normative exactly as
> canvas-projection states it — every dimension, color, font, radius and
> duration by token, `ds/lint.sh` the gate.**

Cross-change bindings by role: **IrDoc/Rt/NodeId** = ir-core's exported
types, **golden document** = ir-core's committed fixture, **Say** = the
existing plain-language derivation, **project** = the pure projection fold.
If an exported name differs, bind to the role — never redefine the value.

## ADDED Requirements

### Requirement: Bottom rail switches pages
The shell SHALL have a bottom rail (height `workbench.rail`, ADDED) that
is always visible and carries exactly four labelled icon buttons: **Design**
/ **Logic** / **Motion** / **Publish**. The first three switch the page
layout above the rail; Publish opens the popover (unchanged from D19). The
rail SHALL support two display modes: icons+labels (default) and icons-only,
toggled via right-click context menu (READINGS: *DaVinci Resolve — page model
& panel system*: page bar switches pages, icons+labels or icons-only). The
rail is the only persistent region across page switches; everything above it
rebuilds per page (toolbar, panels, work area, status strip).

#### Scenario: Rail switches pages
- **WHEN** the user clicks Logic on the bottom rail
- **THEN** the page switches to the Logic layout — its toolbar, panels, and
  work area replace the Design page's contents — and the bottom rail stays
  visible with Design deselected and Logic selected
- **WHEN** the user right-clicks the rail and selects `Show Icons Only`
- **THEN** each rail icon loses its text label and the rail height reduces
  to `workbench.rail.icon`

#### Scenario: Exhaustiveness is enforced
- **GIVEN** a `case` over `PageKind` missing a branch
- **THEN** compilation fails (canon 3)

### Requirement: Each page is a complete purpose-built layout
`enum PageKind { PDesign; PLogic; PMotion; }` SHALL be the only page set.
Each page SHALL have its own toolbar (height `workbench.page.{page}.toolbar`,
ADDED), its own panel set, and its own dominant work region. The toolbar
SHALL carry page-specific controls — never controls from another page. The
toolbar SHALL carry labeled icon toggles for each of its side panels
(`[]layers`, `[]inspect`, `[]palette`, etc — per page), and activating a
toggle SHALL show or hide the corresponding panel with no animation, no
menu, no modal (READINGS: *DaVinci Resolve — page model*: each page has a
different interface toolbar; *DaVinci Resolve — page model & panel system*:
panels collapse to half-height via a toolbar button before hiding).

#### Scenario: Page-switch swaps the full toolkit
- **GIVEN** the Design page visible with its layers panel open
- **WHEN** the user switches to the Logic page
- **THEN** the toolbar now shows Logic-specific controls (device preset, Run
  ▶, palette/inspect toggles), the layers panel is gone, and the palette
  panel appears if its toggle was last active
- **WHEN** switching back to Design
- **THEN** the Design toolbar, layers panel state and inspector state are
  restored as previously used (session state per page)

### Requirement: Page layouts (explicit)
Each page SHALL carry exactly the regions and controls enumerated below — no
additional chrome, and none omitted.

**Design page:**
- Toolbar SHALL carry: creation name (noun, left-aligned) · device preset
  dropdown (Phone / Tablet / Desktop, READINGS: *Figma & Sketch — frame
  presets as a tool mode*) · Insert button (popover with part list, v0) ·
  layers panel toggle · inspector panel toggle · Publish (also in the rail).
- Left panel SHALL be a `Layers` list — one row per node, plain language
  via `Say` (existing law). Panel width clamps to `workbench.side-dock`
  bounds. Panel collapses via toolbar toggle; its half-height toggle sits
  at the panel's top-right edge (READINGS: *DaVinci Resolve — page model*:
  half-height expand/collapse via toolbar button).
- Center region SHALL be a **device frame** on the canvas, not a bare stage.
  The frame SHALL render the running app inside it, clipped to the frame
  boundary. The frame label SHALL render as chrome text above the frame
  (noun ≤32 chars, e.g. "Counter — Desktop"). The frame SHALL be the
  dominant region — largest element on the page at every legal layout.
- Right panel SHALL be the `Inspector` — read-only property values for the
  selected node, or the creation fallback when nothing is selected. Panel
  width and collapse behavior same as layers.

**Logic page:**
- Toolbar SHALL carry: creation name · device preset dropdown · Run ▶
  button (re-evaluates from genesis) · palette panel toggle · inspector
  panel toggle · Publish.
- Left panel SHALL be a `Palette` — named node-category rows (nouns only,
  no grammar words). v0 is read-only; clicking a row does nothing (the
  drag-to-add editor is wave 4).
- Center region SHALL be the **node graph** — the dominant region. v0 SHALL
  render nodes at their stored positions with wires between connected slots.
  A document with zero nodes SHALL show a structured empty grid (grid dots
  or alignment guides, never a sentence). The graph SHALL be read-only at
  v0 (READINGS: *DaVinci Resolve — Fusion page*: Node Editor is the main
  work area).
- Below or beside the graph SHALL be a **device preview** — a small device
  frame showing the running app, updated live. It SHALL be collapsible via
  a toolbar toggle or a half-height button.

**Motion page:**
- Toolbar SHALL carry: creation name · device preset dropdown · Play ▶
  button (starts scrubbing time) · layers panel toggle · inspector panel
  toggle · Publish.
- Left panel SHALL be `Layers` (same component as Design page's layers panel
  — one rendering of selection).
- Center region SHALL be the **device frame** canvas — the dominant region.
  Identical to Design page's canvas in rendering; the frame label appears
  the same way.
- Bottom panel SHALL be the **Timeline** — a time ruler with real time
  values (unit from motion tokens) and one track row per motion-carrying
  node. Zero motion nodes → ruler + track column header + zero rows (Face
  Law: structure, never a sentence). The timeline panel is resizable between
  `workbench.timeline.min` and `workbench.timeline.max` heights. v0 is
  read-only — no keyframe placement, no scrubber interaction beyond Play
  ▶ triggering evaluation time advance.

#### Scenario: Each page has one dominant region
- **GIVEN** any page at 1440×900 viewport with default tokens
- **THEN** the page's declared dominant region (Design: device frame canvas;
  Logic: node graph; Motion: device frame canvas) has the largest area on
  that page, exceeding every panel and toolbar

#### Scenario: Device frame is always present
- **GIVEN** a new creation with zero nodes
- **WHEN** the Design page renders
- **THEN** a desktop device frame (1200×900 px logical, per Framer:
  no zero-frame void) is present on the canvas showing a structured empty
  stage, and the frame label reads "Desktop" (READINGS: *Framer — breakpoints
  & minimally styled sections*; *Figma & Sketch — frame presets*)

### Requirement: The artboard always runs
There SHALL be no non-running state across any page: in every page, text
nodes show live slot values and buttons press through the evaluator
(READINGS: *Panel taxonomy & always-live preview* — the preview is never a
modal step). A press changes runtime state only; the document's canonical
bytes never change (existing canvas law, retained). Page switch preserves
the runtime snapshot.

#### Scenario: Pressable on every page
- **GIVEN** the golden counter document on the Logic page
- **WHEN** the `+1` button on the device preview frame is clicked twice
- **THEN** the preview shows 2 and `Ser.serializeApp` equals the committed fixture throughout

### Requirement: Publish is a toolbar verb with a popover
Unchanged from D19: `Publish` SHALL be a command control in every page's
toolbar (trailing edge) AND in the bottom rail — two homes for the same
command. Activating it opens an anchored popover listing the three URL
grades as rows, v0 offers `Copy link` on the view-grade row only
(READINGS: *Figma / Framer / Rive — publish surfaces*). Dismissal is
click-away or Escape; no modal.

#### Scenario: Publish popover from either home
- **WHEN** `Publish` in the toolbar is activated
- **THEN** the popover appears anchored to the toolbar control
- **WHEN** `Publish` in the bottom rail is activated
- **THEN** the popover appears anchored to the rail control (same popover,
  different anchor)
- **THEN** activating `Copy link` places the creation's live URL on the clipboard

### Requirement: Selection is one value rendered per page
Selection SHALL remain a single `Null<NodeId>` session value; each page
renders it per its own panel layout — structure row highlight, artboard
grammar-token highlight, inspector scope — all off the same value. Selecting
on any page updates the rendering on every page (even invisible pages, so
the value is correct on switch-back). Clearing selection returns the
inspector to the creation.

#### Scenario: Selection is cross-page
- **WHEN** a node is selected on the Design page via its layers panel
- **THEN** switching to the Logic page shows the same node selected in the
  inspector and highlighted in the node graph (if rendered)
- **WHEN** selection is cleared
- **THEN** every page's inspector falls back to the creation

### Requirement: Interaction states are legible affordance
Every interactive control across all pages SHALL render four visually
distinct states — rest, hover, pressed, focused — resolved from tokens
only. This covers rail buttons, toolbar controls, panel toggles, panel
resize handles, device preset dropdown, Publish. Unchanged from D19.

#### Scenario: Four states or the gate fails
- **WHEN** the audit walks every control class in the emitted CSS
- **THEN** each declares distinct rest, hover, pressed and focused rules from
  token values, and a fixture control missing `hover` makes the audit exit
  non-zero naming it

### Requirement: Workspace tokens are additive
`ds/tokens.json` SHALL keep `workbench.modes` (unchanged), keep
`workbench.pages` removed (from D19), and ADD: `workbench.rail` (height
with icons+labels, and `workbench.rail.icon` for icons-only) ·
`workbench.page.{design,logic,motion}.toolbar` · `workbench.page.{design,
logic,motion}.{panel1,panel2}` (widths) · `workbench.frame.{phone,tablet,
desktop}` (logical point sizes) · `workbench.timeline.{min,max}`.
No existing token values change; `ds/verify_ds.sh` stays green.

#### Scenario: Tokens gate
- **WHEN** `ds/verify_ds.sh` runs after the change
- **THEN** it exits zero, and the new tokens resolve to lattice-unit multiples

### Requirement: Scan-test acceptance
The workspace SHALL pass a mechanical **scan test** before the live review
gate: every page rendered at 1440×900, assessed for (1) alignment —
horizontal/vertical edges of panels and regions align within 1px resolution;
(2) spacing — gutters between regions are consistent per-page (the token
`unit`); (3) one dominant region per page is visually largest; (4) the most
important action per page is identifiable — Design: device frame dropdown or
Insert; Logic: node graph or Run; Motion: Play or timeline. The scan test
SHALL produce a pass/fail for each criterion per page; any fail prints
`SCAN FAIL` with the offending page and criterion. The gate prints `NOT
PROVEN` for visual quality — the live review is the judge — but the scan
test is a mechanical floor the code must clear before the review.

#### Scenario: Scan test gates before review
- **GIVEN** the rendered DOM of each page at default tokens
- **WHEN** the scan test runs
- **THEN** it passes all four criteria per page, and the output shows
  `SCAN OK` for each page
- **THEN** the gate prints `NOT PROVEN: visual quality — the user's live
  review is the gate` and the four kid-bar scenarios

### Requirement: Gates print what they did not prove
The workspace gate SHALL verify mechanically: lint over `ui/` · bottom rail
present, four icons, page-switch swaps layout · per-page toolbar with
correct controls · panel toggle show/hide · device frame present on Design
page · device frame label is noun ≤32 chars · node graph empty structure ·
timeline ruler with real values · publish popover from toolbar and rail ·
four-state CSS audit · Face Law string law · first render <100ms · scan
test. It SHALL print explicit `NOT PROVEN:` lines for: **visual quality —
the user's live review is the gate** · kid-operability (D22), listed as
scenarios. The gate never runs while the review port is in use.

#### Scenario: The gate is honest
- **WHEN** the workspace gate completes
- **THEN** every mechanical check above prints pass/fail with its number, and
  the NOT PROVEN lines name the live review and the four kid-bar scenarios
