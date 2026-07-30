# Spec: place

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `canvas` (`ui/Backend.hx`,
> `ui/Project.hx`, `ui/Shell.hx`, built and gate-green), `graft` (the shared
> pointer handler). Self-contained: implementable by a model that never saw the
> originating conversation.

The canvas is a view onto a scene, and the view is a value. One camera, one
mapping, and every act that positions something — pointer, key, or number —
writes the same field through the same quantisation. Nothing about the document
changes: the camera is session state, a part's position is the `pos` it already
has, and no ledger event is added.

Module layout: `ui/Cam.hx` (the camera type, the ladder, the two mapping
functions, the acts), `ui/Snap.hx` (the snap resolver and its candidate sources),
`ui/Shell.hx` (`St.cam`, the registry entries, the rulers, the numeric rows, the
overlay draw), `ui/Project.hx` (scene extent), `ui/tests/TestCam.hx`,
`ui/tests/TestSnap.hx`, `ui/verify_canvas.sh` (the gate).

## ADDED Requirements

### Requirement: The view is one camera value, and it is session state
`St` SHALL carry `cam: Array<Cam>` — one entry per page — where
`Cam = { x: Int, y: Int, z: Int }`: `x`/`y` is where the scene origin lands inside
the region, in **device pixels**, and `z` is the zoom in **per-mille**, clamped to
`[100, 6400]` (10% to 640%). `St.zoom` SHALL be deleted and every reading of it
replaced, so no second scale survives beside the camera.

`z` is an integer per-mille rather than a float percent because the document and
the session must both stay byte-stable and a legal value set must be nameable: an
`Int` in a closed range is one, a float is not. Per-mille resolves to 0.1%, which
at the pointer is indistinguishable from continuous.

Pan is measured in device pixels rather than scene pixels because the anchored
zoom below is bounded to one device pixel: a pan quantised to whole scene pixels
cannot meet that bound, since one scene pixel is `z / 1000` device pixels — 6.4 of
them at `Z_MAX` — while a pan quantised to whole device pixels errs by half of
one at every `z`. The consequence at the surface is that a pan gesture moves the
camera by the pointer delta itself, so the point under the cursor stays under the
cursor at every zoom.

The camera SHALL never be written to the ledger, SHALL never appear in a
serialized `App`, and SHALL NOT be an event. Two renderings of a document at two
cameras SHALL produce byte-identical serialization.

`Cam` SHALL be per page for the same reason panel visibility already is: a camera
framing the Logic graph is not the camera framing the Design artboard, and
switching pages and returning SHALL restore the camera the page was left at.

#### Scenario: The camera is not the document
- **GIVEN** any document and any camera
- **WHEN** the camera pans and zooms to any legal value
- **THEN** `Ser.serializeApp` returns bytes identical to before, no event is appended, and the ledger version does not advance

#### Scenario: A page keeps its own camera
- **GIVEN** the Design page panned and zoomed away from the origin
- **WHEN** the page switches to Logic and back to Design
- **THEN** the Design camera reads exactly the `x`, `y` and `z` it was left at

#### Scenario: Zoom stays inside its range
- **GIVEN** the camera at `z = 100`
- **WHEN** `Zoom Out` runs
- **THEN** `z` is `100` and no refusal is rendered

### Requirement: One mapping between screen and scene, and no second one
`ui/Cam.hx` SHALL define exactly two pure functions and they SHALL be the only
conversion between client pixels and scene pixels in `ui/`:

```haxe
// scene point -> device pixels inside the region
static function screen(c: Cam, x: Int, y: Int): { x: Int, y: Int };
// device pixels inside the region -> scene point
static function scene(c: Cam, x: Int, y: Int): { x: Int, y: Int };
```

`scene` SHALL be the inverse of `screen` to within one device pixel across the
whole legal `z` range. Hit-testing, the overlay draw, the rulers, the guides and
the numeric rows SHALL all read the scene through these two functions.

`pick()`'s local `to()` in `ui/Shell.hx` — which today divides out
`getBoundingClientRect().width` with its own arithmetic — SHALL be replaced by a
call to `Cam.scene`. A `getBoundingClientRect` call anywhere in `ui/` other than
the single region-origin read inside `Cam` SHALL fail the gate: a second mapping
is a defect the moment the first one gains a pan term, and it already has one.

#### Scenario: The mapping round-trips at every zoom
- **GIVEN** every `z` on the ladder and a pan offset that is not zero
- **WHEN** a scene point is mapped to screen and back
- **THEN** the returned point equals the original within one device pixel

#### Scenario: The hit map agrees with the drawing under pan
- **GIVEN** a document with a part, the camera panned by a non-zero offset
- **WHEN** the pointer presses at the part's drawn position on screen
- **THEN** `Project.at` returns that part's id

#### Scenario: No second mapping exists
- **GIVEN** the `ui/` sources
- **THEN** `getBoundingClientRect` appears exactly once, inside `ui/Cam.hx`

### Requirement: Zoom holds the point under the pointer
A zoom SHALL be anchored: given a zoom from `z0` to `z1` about a screen point
`p`, the scene point under `p` SHALL be unchanged. The pan correction is
`c.x' = p.x - (p.x - c.x) * z1 / z0`, computed in integer arithmetic and rounded
once.

"The scene point under `p`" is the continuous preimage `(p - c.x) * 1000 / z`, not
the `Int` the mapping returns: above `z = 1000` the scene lattice cannot name a
point finer than one scene pixel, so a bound of one device pixel is only
measurable on the preimage. The bound is on the camera, not on the lattice.

`Zoom In` and `Zoom Out` SHALL anchor at the region's center. Pointer zoom —
wheel with the platform's zoom modifier, or trackpad pinch — SHALL anchor at the
pointer. Zoom that anchors at the origin is the single most common reason a
canvas reads as unusable, so this is stated as an equation and gated as one.

`Zoom In`/`Zoom Out` SHALL walk a closed ladder of per-mille steps
`[100, 125, 167, 250, 333, 500, 667, 1000, 1500, 2000, 3000, 4000, 6400]` — from a
`z` between two steps, `Zoom In` lands on the next step above and `Zoom Out` on
the next below. Any integer `z` in range remains legal so pinch and scrub are not
quantised; the ladder is only where the keyboard lands.

#### Scenario: The anchored point does not move
- **GIVEN** any camera and any screen point `p` inside the region
- **WHEN** the zoom changes to any other legal `z` anchored at `p`
- **THEN** the scene point under `p` is unchanged within one device pixel

#### Scenario: The ladder is walked, not the raw value
- **GIVEN** `z = 1200` (120%, reached by pinch)
- **WHEN** `Zoom In` runs
- **THEN** `z` is `1500`, and a following `Zoom Out` returns `z` to `1000`

### Requirement: The viewport carries the acts every canvas tool has
The command registry SHALL gain `Pan`, `Fit`, `100%` and `Zoom Selection` beside
the existing `Zoom In` and `Zoom Out`. Each SHALL be one registry entry, so each
yields its chord, its menu item and its palette entry with no second
implementation. Chords SHALL follow the macOS conventions already recorded:
`⌘0` = `100%`, `⇧1` = `Fit`, `⇧2` = `Zoom Selection`, `=`/`-` unchanged.

- `Fit` SHALL set the camera so the scene extent — the union of every part's box,
  and the device frame's box — is wholly inside the region with the page's own
  margin, at the largest `z` that achieves it, centered.
- `100%` SHALL set `z = 1000` and place the scene origin at the region's top-left.
- `Zoom Selection` SHALL do what `Fit` does over the selected part's box alone; with
  nothing selected it SHALL do what `Fit` does.
- `Pan` SHALL be a held gesture, not a mode: space held, or middle button, or a
  two-finger scroll, moves the camera by the pointer delta itself — pan is in
  device pixels, so the scene follows the cursor one for one at every `z`. On
  release the camera stays where it was left and no mode indicator remains.

`Fit` on an empty document SHALL change nothing and SHALL refuse nothing — an
empty scene has no extent, and a refusal for an act that had nothing to do is
noise.

#### Scenario: Fit frames the whole scene
- **GIVEN** a scene whose extent exceeds the region at the current camera
- **WHEN** `Fit` runs
- **THEN** every part and the frame are inside the region with the page margin, and no larger legal `z` also achieves that

#### Scenario: 100% returns to a known place
- **GIVEN** any pan offset and any zoom
- **WHEN** `100%` runs
- **THEN** `z` reads `1000` and the scene origin sits at the region's top-left

#### Scenario: Fit on an empty document is inert
- **GIVEN** an empty document
- **WHEN** `Fit` runs
- **THEN** the camera is unchanged and no refusal is rendered

#### Scenario: Pan is a gesture, not a mode
- **GIVEN** the pan gesture held and released
- **THEN** the camera has moved by the pointer delta itself, and no state on `St` records that panning happened

#### Scenario: Every viewport act is one registry entry
- **GIVEN** the command registry
- **THEN** `Pan`, `Zoom In`, `Zoom Out`, `Fit`, `100%` and `Zoom Selection` each appear exactly once, and every rendering of them reads that entry

### Requirement: Position has three instruments and one resolution
A part's position SHALL be reachable by three instruments, each writing the same
`pos` field through the same quantisation:

1. **Drag** — the pointer, quantised on release.
2. **Nudge** — `↑↓←→` moves the selection by one lattice cell (`Tok.unit()`);
   with `⇧` held, by eight cells. Each nudge SHALL be one op and one undo step.
3. **Number** — the inspector SHALL carry `x` and `y` rows for the selected part,
   showing the value it holds now and committing on `change`, the way the string
   row at `ui/Shell.hx:1089` already does.

The lattice is the resolution of position: there is no off-lattice position, so a
number typed between two cells SHALL commit to the nearest cell rather than being
refused. Quantising rather than refusing is what makes the three instruments one
value — a refusal here would mean the number row and the drag disagreed about
what a legal position is.

A drag SHALL show its live value while it is dragged, so the number moves as the
part moves (D40: a control shows the value it holds).

#### Scenario: Three instruments, one committed value
- **GIVEN** a part at a known position
- **WHEN** it is moved one cell right by drag, by nudge, and by typing the number
- **THEN** all three produce byte-identical documents

#### Scenario: A typed number lands on the lattice
- **GIVEN** the lattice unit is 8 and a part selected
- **WHEN** `x` is typed as `13`
- **THEN** the committed `x` is `16` and the row redraws reading `16`

#### Scenario: A nudge is one undo step
- **GIVEN** a part nudged three times
- **WHEN** undo runs once
- **THEN** the part is one cell from where it was left, not three

### Requirement: Snapping resolves three sources at a constant screen distance
`ui/Snap.hx` SHALL define one resolver over three candidate sources, in this
precedence when two candidates are equally near: **guide**, then **sibling edge or
center**, then **lattice cell**.

The snap threshold SHALL be measured in **screen** pixels (`Tok.snap()`, 6), never
scene pixels, so snap strength is constant at every zoom. A scene-pixel threshold
would grab from four times as far at 400%, which is the difference between a tool
and a demo. The threshold SHALL be below the lattice cell in screen pixels at
`z = 1000`, so two adjacent cells can never both claim a point.

A resolved snap SHALL draw its line on the overlay canvas — the existing
`overlayDirty` path, never a repaint of the scene — and the line SHALL disappear
on release.

#### Scenario: Snap strength does not change with zoom
- **GIVEN** a candidate 5 screen pixels from the pointer
- **WHEN** the same gesture is performed at `z = 250`, `1000` and `4000`
- **THEN** the candidate is taken in all three cases

#### Scenario: A guide outranks a lattice cell
- **GIVEN** a guide and a lattice cell equally near the dragged edge
- **THEN** the committed position is the guide's

#### Scenario: The snap line lives on the overlay
- **GIVEN** a drag that resolves a snap
- **THEN** the scene canvas is not resubmitted, the overlay carries the line, and the line is gone after release

### Requirement: Rulers and guides are the wireframing instrument
The stage SHALL carry rulers along its top and left edges: a 24px chrome band
each, ticks at the lattice cell, labels in scene units at every tenth cell when
`z >= 500` and every fiftieth below it. A ruler SHALL be a value display — the
numbers are what is true about the scene now — and SHALL carry no instruction.

Dragging from a ruler into the region SHALL create a guide at that scene
coordinate; dragging a guide back onto its ruler SHALL remove it. Guides SHALL be
session state on `St`, one array per page, in scene coordinates — so they hold
still under pan and zoom, and so they never enter the document.

Rulers SHALL be toggleable by one registry entry (`Rulers`), and toggling them
SHALL obey D68 rule 2: what the band takes on show it releases on hide, and every
other region's box is byte-identical across the round trip.

#### Scenario: A ruler reads the scene, not the screen
- **GIVEN** the camera panned so scene x=200 sits at the region's left edge
- **THEN** the horizontal ruler's leftmost label reads `200`

#### Scenario: A guide holds still under the camera
- **GIVEN** a guide at scene x=64
- **WHEN** the camera pans and zooms
- **THEN** the guide is drawn at `Cam.screen` of 64 and its stored value is still 64

#### Scenario: Rulers conserve space
- **GIVEN** the box of every region dumped with rulers shown
- **WHEN** `Rulers` toggles off and on
- **THEN** the dump is byte-identical to the first

### Requirement: Align and distribute are computed commands, not guides
The registry SHALL gain six align acts and two distribute acts, each one entry:
`Align Left`, `Align Center`, `Align Right`, `Align Top`, `Align Middle`,
`Align Bottom`, `Space Across`, `Space Down`.

Each SHALL compute over the selection's reference box and commit through the same
`pos` quantisation as every other instrument. With one part selected the reference
box SHALL be its **container's** box, so align is useful before multi-part
selection exists; when the selection is a set, the reference box is the union of
its members' boxes and `Space Across`/`Space Down` SHALL equalise the gaps between
them along that axis.

An align act with nothing selected SHALL do nothing and refuse nothing. An align
act SHALL be one op and one undo step regardless of how many parts it moved.

#### Scenario: Align uses the container when one part is selected
- **GIVEN** one part inside a column, selected
- **WHEN** `Align Center` runs
- **THEN** the part's horizontal center equals the column's, quantised to the lattice

#### Scenario: An align act is one undo step
- **GIVEN** three parts aligned in one act
- **WHEN** undo runs once
- **THEN** all three are where they were before the act

#### Scenario: Align with an empty selection is inert
- **GIVEN** nothing selected
- **WHEN** any align act runs
- **THEN** the document is unchanged and no refusal is rendered

### Requirement: Every new string obeys the Face Law and every new control acts
Every string this change adds SHALL be added to `Shell.chrome` and SHALL pass
`TestShell.law()`: a noun, a value, or an imperative command of at most two words,
at most 32 characters, no second person, no instruction, no IR vocabulary. The
strings added are exactly: `Pan`, `Fit`, `100%`, `Zoom Selection`, `Rulers`,
`Guides`, `Align Left`, `Align Center`, `Align Right`, `Align Top`,
`Align Middle`, `Align Bottom`, `Space Across`, `Space Down`, `X`, `Y`.

Every control this change renders SHALL be driven through the scripted harness in
`ui/verify_canvas.sh` and asserted to have **changed the camera or the document**
— not merely to carry a handler (D44). A rendered control with no command bound
SHALL exit the gate non-zero naming it.

Each control SHALL carry a text label beside its glyph (labeled density), and each
SHALL show the value it holds where it holds one: the zoom control reads the
current percent, the `x`/`y` rows read the current position.

#### Scenario: Every added string is legal
- **GIVEN** the sixteen strings named in this requirement
- **THEN** each is in `Shell.chrome` and each passes `TestShell.law()`

#### Scenario: Every added control acts
- **GIVEN** the served page driven by the scripted harness
- **WHEN** each added control is invoked
- **THEN** each changes the camera or the document, and the gate names any that does not

### Requirement: The camera is measured, not assumed
`ui/verify_canvas.sh` SHALL print measured numbers for the camera path and SHALL
fail on the bound, not on a comment: a pan or zoom pulse SHALL redraw within one
animation frame at the 100% device frame, and the measured p99 over a 200-step
scripted pan SHALL be printed. A camera change SHALL mark dirty and submit exactly
one frame — never one per pointer event.

The gate SHALL print `NOT PROVEN:` for multi-touch pinch, non-Chromium engines,
trackpad momentum, and all face judgment.

#### Scenario: One frame per camera change
- **GIVEN** a 200-step scripted pan
- **THEN** the number of frames submitted is at most the number of animation frames elapsed, and the p99 pulse is printed

#### Scenario: The bound can fail
- **GIVEN** the gate compiled with an injected delay in the camera path
- **THEN** the gate exits non-zero naming the bound it missed
