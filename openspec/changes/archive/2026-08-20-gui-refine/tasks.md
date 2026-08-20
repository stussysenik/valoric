# Tasks: gui-refine (Interaction Feedback & Canvas Direct Manipulation)

## 1. Layers Panel Sanitization
- [x] **Task 1.1: Decouple creationTree from tree()**
  - Acceptance: `tree()` in `ui/Shell.hx` renders strictly the active document's AST nodes; zero template rows or creation dumps in `#layers`.
  - Verify: Unit check in `TestShell.hx` and DOM audit in `Audit.hx` asserting `#layers .node` count matches `Project.order(app).length`.
  - Files: `ui/Shell.hx`, `ui/tests/Audit.hx`, `ui/tests/TestShell.hx`.

- [x] **Task 1.2: Move Template/Creation Picker to Project Popover**
  - Acceptance: A dedicated command button `Projects` in the top toolbar opens a neat modal/popover for template derivations and creation switching.
  - Verify: Popover open/close on click and Escape key; template selection dispatches `deriveFromTemplate`.
  - Files: `ui/Shell.hx`, `ui/index.html`.

## 2. Canvas Interaction & Visual Feedback Overlay
- [x] **Task 2.1: Implement Hover Halo on Canvas Overlay**
  - Acceptance: Hovering over any element on the artboard highlights it with a 1px dashed accent border without triggering layout or document mutations.
  - Verify: Synthetic `pointermove` event triggers `st.hovered` state and renders overlay border.
  - Files: `ui/Shell.hx`, `ui/Project.hx`, `ui/tests/TestInteraction.hx`.

- [x] **Task 2.2: 8-Point Selection Bounding Box & Handles**
  - Acceptance: Selected node renders an 8-point bounding frame with draggable corners/midpoints transformed accurately by camera pan/zoom.
  - Verify: `TestInteraction.hx` verifying handle coordinates across zoom levels (50%, 100%, 200%).
  - Files: `ui/Shell.hx`, `ui/Cam.hx`, `ui/tests/TestInteraction.hx`.

- [x] **Task 2.3: Snapping Lattice & Alignment Guide Rendering**
  - Acceptance: Active drag/resize renders dynamic snap guide lines in real-time on the overlay canvas.
  - Verify: Snap tolerance asserts in `TestSnap.hx`.
  - Files: `ui/Shell.hx`, `ui/Snap.hx`, `ui/tests/TestSnap.hx`.

## 3. Parametric Property Inspector (Penpot Model)
- [x] **Task 3.1: Grouped Property Controls (Geometry, Layout, Appearance)**
  - Acceptance: Replace raw text rows with interactive token-driven controls (Width/Height, Axis Row/Col toggle, Padding slider, Fill color chips).
  - Verify: Modifying an input emits a single atomic `Doc.morph` commit with undo/redo fidelity.
  - Files: `ui/Shell.hx`, `ui/Edit.hx`, `ui/index.html`, `ui/tests/TestEdit.hx`.

## 4. Interaction Test Suite & Gate Validation
- [x] **Task 4.1: Write TestInteraction Suite**
  - Acceptance: Automated tests validating click, drag, resize, hover, and selection state transitions across all 8 NodeKinds.
  - Verify: `haxe --main ui.tests.TestInteraction --interp` exits with code 0.
  - Files: `ui/tests/TestInteraction.hx`, `ui/verify_canvas.sh`.

- [x] **Task 4.2: Full Subsystem Verification**
  - Acceptance: `ui/verify_canvas.sh` and `ui/verify_editor.sh` pass cleanly with zero regressions.
  - Verify: `bash ui/verify_canvas.sh` prints ALL GATES PASSED.
  - Files: `ui/verify_canvas.sh`.
