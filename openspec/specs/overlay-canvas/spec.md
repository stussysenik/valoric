# overlay-canvas Specification

## Purpose
TBD - created by archiving change editor. Update Purpose after archive.
## Requirements
### Requirement: Two-frame rendering pipeline
The `Backend` SHALL accept two frames per render cycle: a **content frame**
(the scene graph projection) and an **overlay frame** (selection chrome,
handles, drag ghost). The overlay SHALL be composited on top of the content.
If the overlay frame is empty, only the content SHALL be drawn.

#### Scenario: Content-only render
- **GIVEN** no node is selected and no gesture is active
- **WHEN** the frame loop fires
- **THEN** only the content frame is submitted; the overlay frame is absent

#### Scenario: Selection renders overlay
- **GIVEN** a node is selected
- **WHEN** the frame loop fires
- **THEN** the overlay frame contains the selection rect and 8 resize handles; the content frame is unchanged from the no-selection state

### Requirement: Content frame is cached on dirty flag
The content frame SHALL be re-projected only when the IR document mutates
(after `Ops.applyOp` + `Eval.init`). Pointer moves, hovers, and selection
changes SHALL NOT dirty the content frame.

#### Scenario: Pointer move does not re-project content
- **GIVEN** a selected node and a clean content cache
- **WHEN** the pointer moves 100px across the canvas
- **THEN** the content frame is not re-projected; only the overlay updates

### Requirement: Selection rect and handles
The overlay frame SHALL include:
- A selection rectangle matching the selected node's bounding box, drawn in
  the grammar crayon (1px hairline, 4px radius).
- Eight resize handles at corners and edge midpoints, each a 8×8 filled
  square in the grammar crayon.
- A drag ghost (the selected node's projection at 50% opacity) during active
  drag.

#### Scenario: Resize handles at correct positions
- **GIVEN** a node at bounding box `{x: 100, y: 100, w: 200, h: 100}`
- **WHEN** the overlay renders
- **THEN** eight handles appear at: corners (100,100), (300,100), (100,200), (300,200) and edge midpoints (200,100), (100,150), (300,150), (200,200), each drawn as a filled 8×8 square with its center at the lattice point

### Requirement: Drag ghost tracks pointer in overlay
During a drag gesture, the overlay SHALL render the selected node's
projection at the pointer-relative position. The ghost SHALL snap to the 8u
lattice. The ghost SHALL disappear on pointer release.

#### Scenario: Ghost follows pointer during drag
- **GIVEN** a selected node at position (100, 100) and a pointer-down at (110, 110)
- **WHEN** the pointer moves by (50, 30)
- **THEN** the ghost renders at (160, 140) snapped to lattice, and the content frame is unchanged
- **WHEN** the pointer is released
- **THEN** the ghost disappears, the content frame re-projects with the node at its new position, and the IR has one `Set` patch at `path/to/node.x` and `path/to/node.y`

