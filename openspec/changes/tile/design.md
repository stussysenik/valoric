# Design: tile (window management, rulers-with-devices)

## Context

D24 (workspace, 34/43) ships a working page model: bottom rail, three
purpose-built pages, collapsible side panels, token-driven device frames, and
ruler bands that pull guides. What it does **not** have — and what every tool in
the target class (Resolve, Figma, Blender, Xcode) has — is a window/tiling
algebra: panels you can drag to a new edge and snap, and rulers that preload
*real* devices (iPhone 15 Pro, not "phone").

D24's design.md lists "fixed per-page layouts, no custom layouts" as a
non-goal. This change supersedes that non-goal at the v0 level only: panels
dock to fixed edges (left/right/bottom) with drag-to-redock and snap zones.
Free-floating windows and arbitrary splits stay post-1.0 (stated explicitly in
Non-Goals below).

The canvas substrate, projection pipeline, evaluator, and the D24 page model
are **not touched**. This change is chrome-only and fits on top of the existing
device-frame, ruler-band, and panel code.

## Feature 1 — Rulers with device presets

The device dropdown today offers three abstract form-factors (phone/tablet/
desktop) sized from `workbench.frame.<key>`. The frame is drawn, the ruler
bands can be toggled, but nothing ties a *named product* to a real dimension
set, and the rulers don't *measure* — they only host dragged guides.

v0 adds a typed device catalog:

| Preset | CSS px (w×h) | Note |
|--------|--------------|------|
| iPhone SE | 375 × 667 | small phone |
| iPhone 15 Pro | 393 × 852 | current flagship |
| iPad Air | 820 × 1180 | tablet portrait |
| iPad Pro 12.9" | 1024 × 1366 | large tablet |
| MacBook Air 13" | 1280 × 832 | laptop |
| Desktop 1440 | 1440 × 900 | external monitor |

The catalog is **token data** (`workbench.device.<preset>.w/h`), not hardcoded —
the abstract form-factors stay as the backward-compatible base, and the named
catalog is additive. The Device dropdown switches to the named catalog.
`frameSize()` reads the same shape, so `screen()`, `peekSize()`, and the graph
preview need no change — only the data source widens.

The ruler bands gain a **dimension label**: when rulers are on, the artboard
shows the frame's `w × h` once (a noun/value, ≤32 chars, e.g. `393 × 852`),
positioned at the band origin. This is the "preload" — pick a device, the frame
*and its measurement* appear together. The label is chrome text; it never enters
the artboard scene.

## Feature 2 — Edge-dock algebra

Today a panel is born left or right and stays there until toggled. v0 adds a
dock-position field on `St` per panel:

```
dockL: DockPos   // left panel: Left | Right | Bottom | Collapsed
dockR: DockPos   // right panel: Left | Right | Bottom | Collapsed
```

`DockPos` is a closed enum (four constructors — widen it and the exhaustive
match in `buildPage()` refuses). `buildPage()` already branches on `shown()` and
`st.page`; it branches on `dockL`/`dockR` the same way, placing each panel at its
edge. The center region (artboard or graph) fills the remainder — space is
conserved (D68): adding/removing a dock never moves an undocked region.

**Drag-to-redock.** A press on a panel's grip handle enters a `docking` preview
state. As the pointer moves, the nearest edge highlights a snap zone (a hairline
band spanning that edge). Release commits the panel to that edge; release over
the center cancels. The preview is an overlay drawn over the cached frame — no
rebuild mid-drag, so it costs one dirty-flag paint. This is the same
press→move→release FSM as node drag (`Edit.moved`, lattice snap), reused, not
re-derived.

The two renderings of a panel (full / half-height) survive; half-height is a
sub-state of whatever edge the panel is docked to.

## Goals / Non-Goals

**Goals:**
- Named device catalog as token data, additive over the abstract form-factors.
- Dimension label on the ruler bands (the measurement that preloads with the device).
- Per-panel dock position on `St`, rendered by `buildPage()`.
- Drag-to-redock with snap-zone preview; release commits, center cancels.
- Space conserved (D68): docking changes only the panel being dragged.
- Every state reachable compiles (exhaustive `DockPos` match, no default branch).

**Non-Goals (post-1.0):**
- Free-floating windows, arbitrary splits, tabbed document groups, nested docks.
- Saving/loading layouts per project — session-only for v0.
- User-defined page layouts (the D24 region set stays closed per page).
- Cross-panel drag (reordering layers etc.) — that is the `editor` change.

## Decisions

1. **Device catalog as tokens, not Haxe enum.** The frame already reads
   `workbench.frame` via reflection. Adding `workbench.device` keeps one data
   path and lets a non-engineer add a device by editing `ds/tokens.json`. An
   enum would require a recompile per device and a renderer branch. Rejected.
2. **Dock position on `St`, rebuilt by `buildPage()`.** The shell already
   rebuilds the whole workspace on every state change (`workspace.innerHTML =
   ""`). A retained-panel DAG would be a second source of truth (D107) and a
   larger diff than the user's "build fast" directive buys. The rebuild model is
   the existing idiom; this extends it. A retained DAG is the right call once
   panels outgrow four slots — not yet.
3. **Snap-zone overlay over the cached frame.** Mid-drag feedback must come
   back in under a frame (≤100ms, Compiler Law). Rebuilding `buildPage()` per
   pointermove is ~1–2ms at `--interp` but repaints the whole workspace; an
   overlay is one dirty flag and one paint of the preview region. Reuse
   `Project.overlay()`'s draw path. Rejected: rebuild-per-move.

## Code seam

- `ds/tokens.json` — add `workbench.device` catalog (6 entries).
- `ds/verify_ds.sh` — additive; stays green.
- `ui/Shell.hx` — `DockPos` enum, `dockL`/`dockR` fields on `St`, `buildPage()`
  branches on dock position, dimension-label rendering in `bands()`/`screen()`,
  drag-to-redock pointer handlers on the grip, snap-zone overlay.
- `ui/Project.hx` — `overlay()` already exists; extend with a `DockZone` shape.
- `ui/tests/TestShell.hx` — carry/place/dock tests (the instrument is the gate).

Kernel, backend, projection, evaluator, IR: **untouched.**

## Risks

- [Dock rebuild cost] → rebuild is the existing idiom; measure first paint and
  dock-transition paint, assert both < 16ms. Gate: `HarnessEdit`-style paint probe.
- [Token shape change] → `frameSize()` keeps reading `{w,h}`; the device catalog
  is the same shape, so no reader changes. Gate: `ds/verify_ds.sh`.
- [Grip handler collides with resize] → same element, two gestures (resize =
  drag along edge, redock = drag toward center with a dead-zone threshold).
  Reuse `Edit.moved` for the threshold; the axis of motion disambiguates.
