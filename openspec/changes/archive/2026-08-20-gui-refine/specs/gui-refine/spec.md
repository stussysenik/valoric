# Spec: gui-refine (Interaction Feedback & Canvas Direct Manipulation)

> Language: Haxe (D1 agreed). Depends on: kernel, face, canvas substrate, ds tokens. Chrome strings obey the Face Law (CLAUDE.md §Face Law); token law is normative.

## ADDED Requirements

### Requirement: Sanitized layers panel hierarchy
The Layers panel in `.pane.r` SHALL render strictly the document AST hierarchy without template pickers or raw creation dumps. Each layer item SHALL render the node's kind badge (`span.k`), identifier, and value preview (`span.v`), indented according to depth in the tree (`Tok.space(Within) + depth * Tok.space(GroupPad)`). Clicking any layer item SHALL select the corresponding node and update the selection state across the canvas and the inspector.

#### Scenario: Layer hierarchy renders cleanly
- **GIVEN** an active document with 3 nodes
- **WHEN** the Layers panel renders
- **THEN** exactly 3 `.node` rows are present in `#layers`
- **AND** zero `.creation-row` or `.template-row` elements exist inside `#layers`
- **WHEN** the user clicks a `.node` row
- **THEN** `st.sel` updates to that node's id and the row gains `aria-current="true"`

### Requirement: Canvas hover and direct manipulation selection overlay
The artboard canvas overlay SHALL render instantaneous visual feedback for hover and selection. Hovering over a hit-tested node SHALL draw a 1px dashed highlight outline with corner accents. Selecting a node SHALL draw an 8-point bounding frame with 4 corner handles and 4 midpoint edge handles accurately transformed by camera pan and zoom. Dragging or resizing SHALL display dynamic snap guide lines aligned to sibling edges and the 8px lattice grid.

#### Scenario: Hover highlighting on canvas
- **WHEN** pointer moves over a node's bounding rectangle on the artboard
- **THEN** `st.hovered` is set to that node id
- **AND** a 1px dashed accent outline is drawn on the overlay canvas within 16ms without modifying document bytes

#### Scenario: 8-point transform box on selection
- **WHEN** a node is selected
- **THEN** the overlay canvas renders an 8-point bounding box around the node
- **AND** dragging any of the 8 handles resizes the node according to token grid steps

### Requirement: Grouped parametric property inspector
The Inspector panel in `.pane.l` SHALL render grouped parametric controls for the selected node instead of a flat read-only list. The groups SHALL include:
1. **Geometry**: Width, Height, X, Y position, and Corner Radius.
2. **Layout**: Flex/Stack Axis (Row/Col segmented toggle), Gap, and Padding.
3. **Appearance**: Background fill color token picker, Stroke, and Opacity.
4. **Behavior**: Action and event binding selectors.
Modifying any parametric control SHALL dispatch an atomic `Doc.morph` op to update document state with full undo/redo support.

#### Scenario: Modifying geometry in the inspector
- **GIVEN** a node selected with Width 120px
- **WHEN** the user changes Width to 160px in the geometry inspector
- **THEN** an atomic `size` morph op commits to the ledger
- **AND** the canvas updates the node's dimensions on the next frame

### Requirement: Declarative interaction statechart
All user gestures (Hover, Press, Selection, Drag, Resize, Pan) SHALL be governed by a single declarative state machine (`enum InteractionState { IIdle; IHover(id); IArmed(id, x, y); IDragging(id, ox, oy, cx, cy); IResizing(id, handle, ox, oy, ow, oh, cx, cy); IPanning(x, y); }`). All state transitions SHALL be deterministic, preventing split gestures, stuck mouse captures, or out-of-order ledger commits.

#### Scenario: Drag gesture life cycle
- **GIVEN** the interaction engine in `IIdle`
- **WHEN** pointerdown occurs on a node
- **THEN** state transitions to `IArmed`
- **WHEN** pointer moves past the drag threshold (>4px)
- **THEN** state transitions to `IDragging` and ghost preview renders
- **WHEN** pointerup occurs
- **THEN** state transitions to `IIdle` and the drop position commits as a single atomic op
