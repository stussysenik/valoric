# Spec: canvas-projection (M11)

> **Language: Haxe — D1 agreed 2026-07-26 (Haxe for everything); the Nim
> bindings this spec was drafted against were retargeted, every law
> unchanged (see NOTES.md R1–R6). Depends on: kernel, face (both built
> and gate-green).**

Module layout: `ui/Backend.hx`, `ui/Project.hx`, `ui/Shell.hx`,
`ui/Main.hx`, `ui/index.html`, `ui/serve.sh`, `ui/verify_canvas.sh`,
`ui/tests/`. Cross-change bindings are by role: **IrDoc** = ir-core's
exported document type, **NodeId** = its stable node identifier, **golden
document** = ir-core's committed golden fixture; token names are the keys the
Face Law defines in `ds/tokens.json` (`workbench` section, semantic color
aliases, type/space/radius/motion/focus-ring sets). If an exact exported name
differs, the implementation binds to the role — it never redefines the value.

**Token law (normative for this whole spec):** UI source SHALL reference
every dimension, color, font, radius, and duration by token name resolved
from `ds/tokens.json` (or the emitted `ds/valoric.css` custom properties for
DOM chrome). No numeric pixel literal and no hex literal appears in UI source
outside the token-loading module; `ds/lint.sh` is the mechanical gate. The
only numeric constants this spec itself asserts are laws, not styling: the
<100ms first-render bound (CMN, canon 12) and integer geometry.
Three semantic aliases the Face Law had not yet named — `surface-raised`,
`hairline`, `focus` — are ADDED to `ds/tokens.json` by this change so that
every `ColorRole` resolves 1:1 to an alias (NOTES.md R5); no existing token
value changes.

## ADDED Requirements

### Requirement: DockShell is built from workbench tokens only
The chrome SHALL be a DOM shell with exactly these regions, each sized by its
Face Law workbench token: activity rail (`workbench` activity-rail width) ·
status bar (status-bar height) · side dock (side-dock default width,
user-resizable between its min and max tokens) · panel title rows
(panel-title height) · stage (fills the remainder, never narrower than the
stage-min token). Every chrome dimension SHALL be a multiple of the `unit`
space token (1px hairlines exempt, per the Face Law). Colors SHALL be
semantic aliases only (`surface-desk`, `text-primary`, and kin) — never ramp
values, never hex. The identity serif appears only as display identity per
the Face Law type tokens.

#### Scenario: Lint gates the chrome
- **WHEN** `ds/lint.sh` runs over `ui/`
- **THEN** it exits zero — and a test fixture containing one raw hex color and one off-lattice pixel literal placed under `ui/tests/fixtures/` makes it exit non-zero naming both

#### Scenario: Dock resize respects the lattice
- **WHEN** the side dock is dragged beyond its min or max token
- **THEN** the width clamps to the token bound, and every intermediate width is a unit-token multiple

### Requirement: PageModality is a closed enum
`enum Page { PBuild; PRun; PHist; }` SHALL be the only page set (Resolve
modality, closed v0). The activity rail switches pages; a page switch
replaces the entire workspace (dock + stage contents), never overlays it. In
`PBuild` shows the app on the workbench with its parts listed; `PRun` shows the
same running app **alone**, without builder chrome — the app as its user will
see it; `PHist` names what will land there and offers the action that exists
today. No page shows a bare "not built yet" sentence.

#### Scenario: Run is the app without the workbench
- **WHEN** the run page is opened
- **THEN** the same app renders with no dock and no builder framing, and is still pressable

#### Scenario: Switch replaces the workspace
- **GIVEN** the build page with a node selected
- **WHEN** the user switches to history and back to build
- **THEN** the workspace is fully replaced each way and the selection state is preserved on return

### Requirement: The stage draws through one closed backend interface
The DOM SHALL be chrome + accessible forms backend only (canon 13); no IR
node is ever a DOM element in the stage. All stage drawing SHALL route
through this closed interface (Haxe, D1 agreed):

```haxe
// closed; each member maps 1:1 to a ds/tokens.json semantic alias —
// resolution to a concrete value is the backend's job, never the caller's
enum ColorRole {
  CDesk; CRaised; CText; CTextDim;
  CGrammar; CGrammarSoft; CAlive; CRefuseSoft;
  CDot; CHair; CRing;
}

// closed; members map to Face Law type-scale steps
enum TypeRole { TrBody; TrLabel; TrMono; }

// closed; members map to Face Law radius tokens
enum RadiusRole { RNone; RS; RM; RL; RFull; }

// data, not closures (canon 5); integer geometry only
enum DrawCmd {
  DRect(x: Int, y: Int, w: Int, h: Int,
        fill: Null<ColorRole>, stroke: Null<ColorRole>, radius: RadiusRole);
  DText(x: Int, y: Int, text: String, role: TypeRole, color: ColorRole);
  DLine(x1: Int, y1: Int, x2: Int, y2: Int, color: ColorRole);
}

@:structInit class Frame {
  public var w: Int;              // viewport, device px, ints only
  public var h: Int;
  public var cmds: Array<DrawCmd>; // painter's order
}

typedef Measure = String->TypeRole->Int;  // text advance, px int

enum BackendKind { BkCanvas2d; }  // closed v0; WebGL/WebGPU = future members

@:structInit class Backend {
  public var kind: BackendKind;
  public var resize: Int->Int->Void;
  public var submit: Frame->Void;  // draws one whole frame; called at most
                                   // once per animation frame (canon 19)
  public var measure: Measure;
}

static function newBackend(kind: BackendKind, mount: Element): Backend
```

`newBackend` SHALL be the single construction point (the backend registry).
Color and type resolution from role to concrete value SHALL happen only
inside the backend, from the ds tokens — the projection layer never sees a
hex value or a pixel font size. The shell SHALL own a dirty-flag render loop:
state change sets dirty; the next animation frame projects and submits
exactly one Frame.

#### Scenario: Closed extension
- **WHEN** a new `BackendKind` member and its `newBackend` branch are added in a test
- **THEN** `ui/Shell.hx` and `ui/Project.hx` compile unchanged — no call site outside the registry is touched

#### Scenario: Exhaustiveness is enforced
- **GIVEN** a `case` over `DrawKind` or `BackendKind` missing a branch
- **THEN** compilation fails (exhaustive matching, canon 3)

### Requirement: The stage shows the app running, not a picture of it
The stage SHALL project the **evaluated** document: an `Rt` runtime snapshot from
ir-core's evaluator, so every text node shows its live slot value and every
button on the stage is pressable. Pressing a button SHALL call the evaluator's
`press`, replace the runtime snapshot, and redraw — the app *works*.

This does not weaken the read-only law: a press changes runtime **state**, never
the IR. The document's canonical serialization is byte-identical before and
after any number of presses. Editing the IR is still M12.

A drawn control that cannot be operated is a false affordance (Norman); v0 draws
buttons, therefore v0 presses them.

#### Scenario: The counter counts
- **GIVEN** the golden document on the build page showing 0
- **WHEN** the `+1` button on the stage is clicked
- **THEN** the stage shows 1, and the document's canonical bytes are unchanged

#### Scenario: A press is not an edit
- **WHEN** any sequence of presses is applied
- **THEN** `Ser.serializeApp` of the document equals the committed fixture throughout

### Requirement: Every screen answers what, do, and happened
No surface may require prior knowledge of the codebase to operate. Each page
SHALL answer three questions on sight, and each is a testable artifact:

1. **What is this** — the app's name and a plain sentence stating what it is,
   in the stage header. Never IR vocabulary.
2. **What can I do** — at least one visible, labelled action on every page.
   Activity-rail entries SHALL carry visible text labels, not bare glyphs.
3. **What happened** — every action produces a visible change within one frame.

The side dock SHALL list the app's parts in **plain language derived from the
IR** (a button that adds 1 is "adds 1 to the number", not `NButton(AIncr)`).
The words `cell`, `edge`, `node`, `slot`, `stack` SHALL NOT appear on any user
surface. A page with nothing to show SHALL name what will live there and offer
the action that exists today — never the bare sentence "not built yet".

#### Scenario: No grammar words on the surface
- **WHEN** the rendered DOM of any page is searched for `cell`, `edge`, `node`, `slot` or `stack` as visible text
- **THEN** none appear

#### Scenario: Every page offers an action
- **WHEN** each of the three pages is rendered
- **THEN** each contains at least one labelled, focusable control, and each rail entry shows its page name as text

### Requirement: Projection is a pure deterministic fold
The projection SHALL be a single pure function with this signature:

```haxe
static function project(rt: Rt, sel: Null<NodeId>, vw: Int, vh: Int, m: Measure)
  : {frame: Frame, hits: Array<Hit>}   // Hit = {id: NodeId, x, y, w, h: Int}
```

`Rt` is ir-core's runtime snapshot — a value, so the function stays pure and the
golden-frame determinism scenario below is unchanged.

Pure means: no DOM, no clock, no backend calls — `Measure` is injected.
Same inputs SHALL yield a byte-identical canonically serialized Frame on
every run and on every compile target. The hit list gives front-to-back
pointer regions for selection. All geometry derives from Face Law space
tokens and the document's own values — never ad-hoc constants.

#### Scenario: Golden frame determinism
- **GIVEN** the golden document, a fixed-advance stub `Measure`, and a fixed viewport
- **WHEN** projected on `--interp`, `--js` (node) and `--cpp`, and compared against the committed golden frame serialization
- **THEN** all four canonical byte sequences are identical

### Requirement: Selection is view state, drawn in grammar blue
Clicking a hit region or traversing with the keyboard SHALL set
`Null<NodeId>` selection — the IrDoc is never mutated (read-only law,
editing is M12). The selected node SHALL be highlighted using grammar tokens
only: `grammar` stroke, `grammar-soft` fill wash, and the Face Law focus-ring
tokens when stage focus and selection coincide. Empty space click clears
selection to `none`. No other color role may indicate selection.

#### Scenario: Selection never writes
- **GIVEN** the golden document rendered
- **WHEN** a node is selected, another selected, then selection cleared
- **THEN** the document's canonical serialization is byte-identical to the fixture throughout

#### Scenario: Grammar-only highlight
- **WHEN** the frame containing a selection is inspected
- **THEN** the highlight commands use only `CGrammar`, `CGrammarSoft`, `CRing` roles

### Requirement: Accessibility is a projection of the same document
Chrome SHALL be fully keyboard-reachable: every interactive control (page
buttons, dock resize, panel affordances) is a native focusable element in a
deliberate tab order, showing the Face Law focus-ring tokens on focus. The
app's parts SHALL be projected as a **visible** focusable list in the side
dock — one entry per node, labelled in plain language — and moving focus or
activating an entry SHALL drive the same selection state as pointer hits
(render tree and accessibility tree are both projections, canon 13). The stage
canvas SHALL carry a text alternative describing the running app.

A focusable list hidden inside the canvas element (the drafted approach) is
rejected: it is reachable by a screen reader but invisible to a sighted
keyboard user, which is an accessibility hole disguised as compliance. One
visible list serves both.

#### Scenario: Keyboard-only session
- **GIVEN** a fresh page load and only Tab/Shift-Tab/Arrow/Enter keys
- **THEN** every page can be reached and switched, and every golden-document node can be selected, with the focus ring visible at each step

#### Scenario: Two trees, one truth
- **WHEN** node N is selected via the accessible list
- **THEN** the next submitted Frame highlights N — the same state feeds both projections

### Requirement: One static page, compiled and served trivially
`haxe --js` SHALL compile `ui.Main` to a single JS artifact referenced by
`ui/index.html` (which links `ds/valoric.css` for chrome and loads the golden
document fixture); the page runs from static file serving with zero build
steps beyond the compile. `ui/serve.sh` SHALL be a one-line static dev
server rooted at the repo. The page SHALL measure first render — golden
document load start to first `submit` return — via `performance.now`, print
it in the status bar (mono type token) and write it to a stable DOM id for
the gate to read.

#### Scenario: Clean-clone serve
- **GIVEN** a clean clone with ir-core and valoric-ds gates green
- **WHEN** the compile then `ui/serve.sh` run
- **THEN** the golden document is visible in a browser with no console errors

### Requirement: Gates print what they did not prove
`ui/verify_canvas.sh` (sourced by root `verify.sh`) SHALL run: `ds/lint.sh`
over `ui/` · golden-frame determinism (node) · projection purity (dual-run
byte identity) · closed-extension compile check · first-render <100ms read
from the served page's DOM id via a headless browser if one is on PATH ·
a DOM audit that every declared chrome control is natively focusable. It
SHALL print explicit `NOT PROVEN:` lines for: **visual quality — user live
review is the gate that replaced mockups** · text projection · run
projection · first-render timing when no headless browser was found (with
the manual number to be pasted into NOTES.md) · full keyboard walk beyond
the DOM audit (verified live) · non-Canvas2D backends (interface only).

#### Scenario: The 100ms law is measured, not asserted
- **WHEN** the gate runs with a headless browser available
- **THEN** it reads the measured first-render value from the page and fails if ≥100ms, printing the number either way
