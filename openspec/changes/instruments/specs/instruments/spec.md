# Spec: instruments — observability for the machine

> Language: Haxe (D1 agreed). Depends on: `Parse`, `Lay`, `Hist.fold`, canvas overlay layer. Chrome strings obey the Face Law; token law is normative. D106 capability.

## ADDED Requirements

### Requirement: IR Inspector
The shell SHALL provide an IR Inspector panel that renders the selected node's IR as live canonical JSON in an editable textarea. Edits SHALL be debounced (300ms), parsed, and either applied as a `Doc.morph` op (valid) or refused with a named error and reverted on blur (invalid). A Copy button SHALL copy canonical IR to clipboard. A Reset button SHALL revert the textarea to the canvas-produced IR.

#### Scenario: Valid edit propagates to canvas
- **GIVEN** a selected node with `width: 120`
- **WHEN** the user changes the IR text to `width: 200` and the debounce fires
- **THEN** a morph op commits, the canvas renders the node at 200px wide, and the textarea border stays neutral

#### Scenario: Invalid edit is refused
- **GIVEN** a selected node
- **WHEN** the user types invalid JSON (e.g., `{width: }`) and the debounce fires
- **THEN** the textarea border turns `danger`, a refusal line reads "unexpected token at position 8", and on blur the text reverts to the last valid IR

### Requirement: Frame Debugger
The shell SHALL provide a Frame Debugger panel that computes the frame tree via `Lay` and renders it as an indented list (kind, size, position, padding, gap). Selecting a frame in the tree SHALL select the corresponding canvas node. An Overlay toggle SHALL draw frame visualization on the canvas: margins pink, padding green, content blue.

#### Scenario: Frame tree matches canvas
- **GIVEN** a document with a stack containing two children
- **WHEN** the Frame Debugger renders
- **THEN** the tree shows the stack and both children with correct rects
- **WHEN** the user clicks a child in the tree
- **THEN** `st.sel` updates to that child and the canvas selection box moves to it

#### Scenario: Overlay draws frame geometry
- **GIVEN** a selected node with 16px padding and 8px margin
- **WHEN** the user enables the Overlay
- **THEN** the canvas shows green (padding) and pink (margin) regions around the node

### Requirement: Ledger Inspector
The shell SHALL provide a Ledger Inspector panel that lists every ledger event (index, op type, bytes, timestamp), a byte-size histogram, and a summary (total events, total bytes, average, max). The fold-check indicator SHALL be green when `Hist.fold(ledger) == ir`.

#### Scenario: Expensive ops highlighted
- **GIVEN** a ledger with 50 events, one of which is 10x larger than the rest
- **WHEN** the Ledger Inspector renders
- **THEN** the histogram shows one tall bar highlighted `accent` and the summary shows the max

#### Scenario: Corruption detected
- **GIVEN** a ledger that does not fold to the current IR (corrupted state)
- **WHEN** the Ledger Inspector renders
- **THEN** the fold-check indicator is red and reads "ledger does not match IR"

### Requirement: Panel chrome and toggle
Each instrument SHALL dock as a resizable, dismissable `.pane` at the right or bottom edge. Only one instrument panel SHALL be visible at a time — opening one closes the others. Toolbar shortcuts: `⌘⇧I` (IR), `⌘⇧F` (Frame), `⌘⇧L` (Ledger). The active instrument's button SHALL be `accent` colored. `Esc` dismisses the open panel.

#### Scenario: Only one panel at a time
- **GIVEN** the IR Inspector is open
- **WHEN** the user presses `⌘⇧F`
- **THEN** the IR Inspector closes and the Frame Debugger opens
