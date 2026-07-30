# Proposal: place (the canvas gets a camera)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `canvas` (built, gate-green),
> `graft` (owns the shared pointer handler and the acting controls). Blocks
> nothing; supersedes `graft` task 10's viewport half.
> Origin: user direction 2026-07-30 — "the central canvas doesn't seem to be
> adjustable to the kind of perspective and like ideal positioning for the
> developer… the common patterns of like zoom and like align isn't working… you
> need to figure out the precise positioning like figma and such has the
> wireframing".

## Why

**The canvas has no camera.** `ui/Shell.hx:45` carries `zoom: Int` on a closed
25–200 ladder and `screen()` (`:633`) spends it as CSS `width`/`height` on the
device frame. A display scale on a DOM box is not a view transform: there is no
scene-to-screen mapping, therefore no pan, no anchor, no scene coordinate a
guide or an alignment could be expressed in. Every Figma-class act the user
named is downstream of a value that does not exist.

Three measured consequences, each read in the source rather than inferred:

1. **Two coordinate mappings, neither aware of the other.** `pick()`'s local
   `to()` (`ui/Shell.hx:545–550`) converts client pixels to scene pixels by
   dividing out `getBoundingClientRect().width` — its own arithmetic, correct
   only because the CSS scale happens to be uniform and the origin happens to be
   the frame's top-left. Introduce a pan offset and the hit map silently
   disagrees with the drawing. A second mapping is a defect the moment the first
   one gains a term.
2. **The zoom ladder is too coarse to position with.** 25/50/75/…/200 in steps
   of 25 has no step between 100% and 125%, so the working range a person
   actually wireframes in — 100–150% on a laptop panel — is three positions
   wide. `graft`'s spec defends the ladder on the grounds that "an arbitrary
   float scale has no legal value set". The premise is right and the conclusion
   does not follow: an **integer per-mille** scale on a closed range is a legal
   value set, is byte-stable, needs no float in the document, and resolves to
   0.1% — indistinguishable from continuous at the pointer.
3. **Precision has exactly one instrument, and it is the coarse one.** A part's
   position is reachable only by dragging it. There is no numeric row, no
   arrow-key nudge, and no snap target other than the lattice. A drag is the
   *approximate* instrument in every tool of the target class; the number beside
   it is the precise one, and they are two renderings of one value.

The user's second sentence is why this is not polish: *"ideally this should be
adaptable to any like codebase… the real fire and flowers will come when we try
out different stack representations."* A stack representation is a re-rendering
of one geometry. Geometry that lives in a CSS width cannot be re-rendered by
anything — a second backend, a phone target, an ingested codebase's layout. The
camera is the seam that makes canon 19 (retained scene graph, swappable backend)
true at the viewport, not only at the draw call.

## What Changes

**One camera value, one mapping, three instruments.**

| piece | shape | where it lives |
|---|---|---|
| the camera | `Cam = { x: Int, y: Int, z: Int }` — pan in scene px, `z` in per-mille | `St`, per page, session state only (tldraw: camera is never document) |
| the mapping | `Cam.scene(c, px, py)` / `Cam.screen(c, sx, sy)` — the only pair | `ui/Cam.hx` |
| the acts | `Pan` · `Zoom In` · `Zoom Out` · `Fit` · `100%` · `Zoom Selection` | the one command registry |
| precision | drag · nudge (`↑↓←→`, `⇧` = 8×) · numeric `x`/`y` rows | three renderings, one `pos` op |
| the guides | rulers (top/left, ticks in scene units) · draggable guides | session state, snap targets |
| the snapping | one resolver over three sources: lattice · guides · sibling edges/centers | `ui/Snap.hx` |
| align/distribute | six align acts, two distribute acts, over the selection | the one command registry |

**Zoom anchors at a point.** The invariant that makes zoom feel correct, and the
one this codebase cannot currently express: for a zoom from `z0` to `z1` anchored
at screen point `p`, the scene point under `p` is unchanged. That is a testable
equation, not a feel, and it is the first scenario in the spec.

**Snap threshold is measured in screen pixels, not scene pixels.** Snap strength
is then constant at every zoom — the detail that separates a tool from a demo.
At 400% zoom a scene-px threshold would grab from four times as far away.

**Align works with one part selected.** It aligns to the container's box, the way
Figma's does. Multi-part selection widens the same computation and is not a
prerequisite, so this change does not wait on `st.sel` becoming a set.

## Non-goals

- **The Cassowary-class constraint solver is out** — that is the other half of
  D35, carved out as **D77** and still gated on its scholar pass (Cassowary,
  the CSS flex/grid algorithms, Rive/Origami/Blueprints). Nothing here computes
  a layout from rules; this change positions parts and tells the truth about
  where they are.
- **No free-form overlap of chrome.** Blocks still tile (D68); the camera moves
  the *scene*, never a panel.
- **No document format change.** The camera is session state. A part's `pos` is
  the field it already has. Zero ledger events are added, zero bytes change, so
  `kernel` is untouched and the parity gates cannot move.
- **No second pointer contract.** `place` replaces the mapping inside the
  existing single `pick()` handler; it does not add a handler beside it.
- **No text-in-scene editing, no multi-select, no rotation.** Named so a student
  session does not reach for them.

## Decisions this depends on

| decision | status needed | actual |
|---|---|---|
| D1 Haxe everywhere | agreed | **agreed** 2026-07-26 |
| D35 precision layout — camera half | agreed | **agreed** 2026-07-30 (user restatement) |
| D68 space is conserved | hard rule | law in CLAUDE.md |
| D40 everything is a block | agreed | law in CLAUDE.md |
| D77 constraint solver | *not needed* — explicit non-goal | proposed, scholar-gated |

## Open question

**Q1 — does the artboard pan outside its frame?** Figma's canvas is infinite and
frames float on it. Valoric's stage is one device frame at a preset size. The
spec assumes **the camera pans freely and the frame is one object in an unbounded
scene**, because a bounded camera cannot express "zoom to this part" for a part
near an edge. If the owner wants the frame pinned to the region, say so — it is
a one-line clamp in `Cam.pan`, and every other requirement survives.
