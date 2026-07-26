# Spec: canvas-projection (M11)

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are
> language-independent. Depends on: ir-core, valoric-ds (specs authored
> 2026-07-26; implementation in a fresh student session — never the
> authoring session).**

Module layout: `ui/backend.nim`, `ui/project.nim`, `ui/shell.nim`,
`ui/main.nim`, `ui/index.html`, `ui/serve.sh`, `ui/verify_m11.sh`,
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
`Page = enum pgBuild, pgRun, pgHistory` SHALL be the only page set (Resolve
modality, closed v0). The activity rail switches pages; a page switch
replaces the entire workspace (dock + stage contents), never overlays it. In
M11 only `pgBuild` carries a projection; `pgRun` and `pgHistory` SHALL show
the shell with one plain-language sentence in `text-primary`-family tokens
stating that projection is not yet built — inline text, never a modal, never
the word "error".

#### Scenario: Switch replaces the workspace
- **GIVEN** the build page with a node selected
- **WHEN** the user switches to history and back to build
- **THEN** the workspace is fully replaced each way and the selection state is preserved on return

### Requirement: The stage draws through one closed backend interface
The DOM SHALL be chrome + accessible forms backend only (canon 13); no IR
node is ever a DOM element in the stage. All stage drawing SHALL route
through this closed interface (Nim, provisional on D1):

```nim
type
  ColorRole = enum          ## closed; each member maps 1:1 to a ds/tokens.json
    crSurfaceDesk,          ## semantic alias — resolution is the backend's job
    crSurfaceRaised, crTextPrimary, crTextSecondary,
    crGrammar, crGrammarSoft, crAlive, crRefusalSoft,
    crGridDot, crHairline, crFocusRing

  TypeRole = enum           ## closed; members map to Face Law type-scale steps
    trBody, trLabel, trMono

  DrawKind = enum dkRect, dkText, dkLine

  DrawCmd = object          ## data, not closures (canon 5); integer geometry
    case kind: DrawKind
    of dkRect:
      x, y, w, h: int
      fill, stroke: Option[ColorRole]
      radius: RadiusRole    ## closed enum over Face Law radius tokens
    of dkText:
      tx, ty: int
      text: string
      role: TypeRole
      color: ColorRole
    of dkLine:
      x1, y1, x2, y2: int
      lineColor: ColorRole

  Frame = object
    w, h: int               ## viewport, device px, ints only
    cmds: seq[DrawCmd]      ## painter's order

  Measure = proc(s: string; role: TypeRole): int  ## text advance, px int

  BackendKind = enum bkCanvas2d   ## closed v0; WebGL/WebGPU = future members

  Backend = object
    kind: BackendKind
    resize: proc(w, h: int)
    submit: proc(f: Frame)  ## draws one whole frame; called at most once per
                            ## animation frame (frame-loop embryo, canon 19)
    measure: Measure

proc newBackend(kind: BackendKind; mount: Element): Backend
```

`newBackend` SHALL be the single construction point (the backend registry).
Color and type resolution from role to concrete value SHALL happen only
inside the backend, from the ds tokens — the projection layer never sees a
hex value or a pixel font size. The shell SHALL own a dirty-flag render loop:
state change sets dirty; the next animation frame projects and submits
exactly one Frame.

#### Scenario: Closed extension
- **WHEN** a new `BackendKind` member and its `newBackend` branch are added in a test
- **THEN** `ui/shell.nim` and `ui/project.nim` compile unchanged — no call site outside the registry is touched

#### Scenario: Exhaustiveness is enforced
- **GIVEN** a `case` over `DrawKind` or `BackendKind` missing a branch
- **THEN** compilation fails (exhaustive matching, canon 3)

### Requirement: Projection is a pure deterministic fold
The projection SHALL be a single pure function with this signature:

```nim
proc project(doc: IrDoc; sel: Option[NodeId]; vw, vh: int; m: Measure):
  tuple[frame: Frame, hits: seq[tuple[id: NodeId, x, y, w, h: int]]]
```

Pure means: no DOM, no clock, no backend calls — `Measure` is injected.
Same inputs SHALL yield a byte-identical canonically serialized Frame on
every run and on both compile targets. The hit list gives front-to-back
pointer regions for selection. All geometry derives from Face Law space
tokens and the document's own values — never ad-hoc constants.

#### Scenario: Golden frame determinism
- **GIVEN** the golden document, a fixed-advance stub `Measure`, and a fixed viewport
- **WHEN** projected twice under `nim js` (node) and compared against the committed golden frame serialization
- **THEN** all three canonical byte sequences are identical

### Requirement: Selection is view state, drawn in grammar blue
Clicking a hit region or traversing with the keyboard SHALL set
`Option[NodeId]` selection — the IrDoc is never mutated (read-only law,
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
- **THEN** the highlight commands use only `crGrammar`, `crGrammarSoft`, `crFocusRing` roles

### Requirement: Accessibility is a projection of the same document
Chrome SHALL be fully keyboard-reachable: every interactive control (page
buttons, dock resize, panel affordances) is a native focusable element in a
deliberate tab order, showing the Face Law focus-ring tokens on focus. The
stage's canvas element SHALL contain fallback DOM content projecting the same
IrDoc as a focusable list — one entry per node, labeled with the node's
ir-core name/kind — and moving focus in that list SHALL drive the same
selection state as pointer hits (render tree and accessibility tree are both
projections, canon 13).

#### Scenario: Keyboard-only session
- **GIVEN** a fresh page load and only Tab/Shift-Tab/Arrow/Enter keys
- **THEN** every page can be reached and switched, and every golden-document node can be selected, with the focus ring visible at each step

#### Scenario: Two trees, one truth
- **WHEN** node N is selected via the accessible list
- **THEN** the next submitted Frame highlights N — the same state feeds both projections

### Requirement: One static page, compiled and served trivially
`nim js` SHALL compile `ui/main.nim` to a single JS artifact referenced by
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
`ui/verify_m11.sh` (sourced by root `verify.sh`) SHALL run: `ds/lint.sh`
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
