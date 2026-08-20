# Spec: command-palette — Alfred-class keyboard control

> Language: Haxe (D1 agreed). Depends on: module registry (each module registers commands). Chrome strings obey the Face Law; token law is normative. D38 capability.

## ADDED Requirements

### Requirement: Command palette trigger and chrome
The shell SHALL open a command palette overlay on `⌘K` or `/` (when canvas focused). The palette SHALL render a search input at the top with results below. The overlay SHALL close on `Esc`, on clicking outside, or on running a command. The palette SHALL be centered horizontally in the viewport, `dialog` radius, `surface` background, `borderStrong` border.

#### Scenario: Palette opens on shortcut
- **GIVEN** the editor is focused
- **WHEN** the user presses `⌘K`
- **THEN** the palette overlay appears with the search input focused and ready to type

#### Scenario: Palette closes on Esc
- **GIVEN** the palette is open
- **WHEN** the user presses `Esc`
- **THEN** the palette closes and focus returns to the canvas

### Requirement: Command registration
Modules SHALL register commands via `palette.register(category, name, shortcut, desc, run)`. Each command SHALL have a category (File, Edit, View, Instruments, Generation), a name, an optional keyboard shortcut, a short description, and a `run()` callback. The palette SHALL query the registry on open.

#### Scenario: Modules register commands
- **GIVEN** the file module registers "Save" (`⌘S`) and "Open" (`⌘O`)
- **WHEN** the palette opens
- **THEN** both commands appear under the "File" category

### Requirement: Fuzzy search
The palette SHALL filter registered commands by fuzzy subsequence match against name and description as the user types. An empty query SHALL show the 5 most recently used commands at the top, then all commands grouped by category. Results SHALL update within 16ms of each keystroke.

#### Scenario: Fuzzy match
- **GIVEN** commands "Save File", "Save As", "Open File", "Close"
- **WHEN** the user types "sv"
- **THEN** "Save File" and "Save As" appear; "Open File" and "Close" do not

#### Scenario: Recent commands on empty query
- **GIVEN** the user has recently used "Undo", "Select All", "Toggle IR Inspector"
- **WHEN** the palette opens with an empty query
- **THEN** those three appear at the top under "Recent"

### Requirement: Command execution
Pressing `Enter` on a selected command SHALL run its `run()` callback and close the palette. Arrow keys SHALL navigate the result list. Dangerous commands (delete, discard changes) SHALL require a second `Enter` or show a confirm line ("Press Enter again to confirm").

#### Scenario: Run on Enter
- **GIVEN** the palette is open and "Save File" is selected
- **WHEN** the user presses `Enter`
- **THEN** the save runs and the palette closes

#### Scenario: Dangerous command requires confirm
- **GIVEN** the palette is open and "Delete Node" is selected
- **WHEN** the user presses `Enter`
- **THEN** a confirm line reads "Press Enter again to delete this node"
- **WHEN** the user presses `Enter` again
- **THEN** the node is deleted

### Requirement: Initial command set
The following commands SHALL be registered at minimum:
- File: New Project, Open File, Save, Save As
- Edit: Select All, Delete Node, Duplicate Node, Undo, Redo
- View: Zoom In, Zoom Out, Zoom to Fit, Toggle Layers, Toggle Inspector
- Instruments: Toggle IR Inspector, Toggle Frame Debugger, Toggle Ledger Inspector
- Generation: New Description, Accept Proposal, Reject Proposal

#### Scenario: All categories populated
- **GIVEN** the palette opens
- **WHEN** the user browses categories
- **THEN** each of File, Edit, View, Instruments, Generation has at least one command
