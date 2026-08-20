# Proposal: gui-refine (Interaction Feedback & Canvas Direct Manipulation)

> Decision dependencies: **D24** (Resolve workspace model) · **D15** (target class: Figma/Penpot/Resolve) · **D1** (Haxe canvas & strict DOM separation) · **Face Law** (neutral voice, density, 60/30/10 layout, zero narration).

## Why

The GUI workbench failed live review on visual clarity and event feedback (`SCR-20260817-cpiz.png`):
1. **Missing Canvas Event Feedback**: Pointer interactions on the canvas lack immediate visual feedback (no hover halo, no 8-point bounding box with resize handles on selection, no lattice snapping guides).
2. **Polluted Layers Panel**: `tree()` in `Shell.hx` currently appends `creationTree()` directly into `#layers`, dumping raw template pickers, JSON dumps, and unparsed HTML strings into the layer hierarchy.
3. **Missing Parametric Controls**: The Inspector panel renders static text rows instead of direct-manipulation parametric controls (Geometry, Stack/Flex Layout, Appearance, Event Binds).
4. **Ad-hoc Interaction Pipeline**: Interactions require a declarative pattern-matching statechart (`Idle -> Hover -> Armed -> Drag/Resize -> Commit`) rather than scattered mutable handlers.

## What Changes

- **Sanitize the Layers Panel**: Decouple `creationTree()` completely from `#layers`. Move template/creation selection into a dedicated Project/Templates popover or Document view. `#layers` renders strictly the document AST hierarchy with depth indentation, kind badges, visibility, and click-to-select.
- **Dedicated Canvas Selection & Transform Overlay**:
  - Hover halo around any hovered node on the artboard.
  - 8-point bounding box with corner and edge resize handles on the active selection (`st.sel`).
  - Snapping alignment guides and dimension callouts rendered on the overlay canvas in real time (<16ms, zero latency).
- **Grouped Parametric Property Inspector (Penpot Model)**:
  - **Geometry**: Width, Height, X, Y, Radius with lattice token step increments.
  - **Layout & Spacing**: Axis (Row/Col segmented control), Padding, Gap.
  - **Appearance**: Background Fill token, Stroke, Opacity.
  - **State & Events**: Discrete action/binding selectors.
- **Interaction Pattern-Matching Statechart**:
  - Declarative state transitions: `Idle` $\xrightarrow{\text{hover}}$ `Hover(id)` $\xrightarrow{\text{down}}$ `Armed(id)` $\xrightarrow{\text{move > 4px}}$ `Dragging/Resizing` $\xrightarrow{\text{up}}$ `Commit(MorphOp)`.
  - Zero out-of-order mutations; all changes flow through `Doc.morph` into the ledger seam.
- **Interaction Test Suite**:
  - Comprehensive interaction audit script testing hit boundaries, hover transitions, bounding box geometry calculations, layers tree DOM isolation, and property morph roundtrips.
