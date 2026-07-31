# selection Specification

## Purpose
TBD - created by archiving change editor. Update Purpose after archive.
## Requirements
### Requirement: Pointer-driven selection
Clicking a rendered node on the canvas SHALL select it. At most one node
SHALL be selected at any time (v0: single selection). The selected node SHALL
render in the grammar crayon (blue wash + ring) per face-law. Selection is
session state — it SHALL NEVER appear in the IR snapshot.

#### Scenario: Click selects a node
- **WHEN** a node is clicked on the canvas
- **THEN** `St.sel` equals that node's `NodeId`, the grammar wash renders around it, and the version DAG does not advance

#### Scenario: Click on empty space deselects
- **WHEN** the canvas background (not a node hit region) is clicked
- **THEN** `St.sel` is `null`, no wash renders, and no event is appended

#### Scenario: Selection appends a pointer event but creates zero ops
- **WHEN** a node is clicked and nothing else happens
- **THEN** the events file has grown by exactly one `pointer` record, the version DAG still heads at the same version, and no new `Op` exists

### Requirement: Selection survives page switch
Switching pages (Design/Layout/Motion) SHALL preserve the selected node ID.
The inspector and layers panel SHALL reflect the selection on every page.

#### Scenario: Selection cross-page
- **WHEN** a node is selected on the Design page, then the user switches to the Logic page and back
- **THEN** the same node is still selected, the inspector shows its properties, and the canvas renders its grammar wash

### Requirement: Hit-testing by front-to-back order
Canvas hit-testing SHALL return the topmost node at the pointer coordinate,
testing children before parents (painter's order). The hit region SHALL be
the node's bounding box computed by `Project.lay()`.

#### Scenario: Hit order
- **WHEN** two nodes overlap on the canvas and the pointer is at their overlap point
- **THEN** the last node in document order (rendered last) is selected

#### Scenario: Hit region matches layout
- **WHEN** a pointer click occurs within a node's laid-out bounding box
- **THEN** `Project.at(hits, x, y)` returns that node's `NodeId`
- **WHEN** a pointer click occurs outside every node's bounding box
- **THEN** `Project.at(hits, x, y)` returns `null`

