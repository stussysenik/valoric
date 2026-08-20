# Spec: project-gallery — the home screen

> Language: Haxe (D1 agreed). Depends on: `file-format`, canvas renderer (reused for thumbnails), `Parse`. Chrome strings obey the Face Law; token law is normative.

## ADDED Requirements

### Requirement: Gallery home screen
The shell SHALL render a gallery home screen on launch when no file path is provided via argv. The gallery SHALL display a responsive grid of project cards sorted by last-saved recency, a search input, and a `.doors` row with New Project, Open File, and New from Template.

#### Scenario: Gallery shows on cold launch
- **GIVEN** the user launches Valoric without double-clicking a file
- **WHEN** the shell finishes boot
- **THEN** the gallery is visible with the three doors and any existing projects as cards

#### Scenario: Cards sorted by recency
- **GIVEN** three projects saved at 1h, 3h, and 10m ago
- **WHEN** the gallery renders
- **THEN** the 10m project is leftmost, then 1h, then 3h

### Requirement: Project cards
Each project card SHALL render a live thumbnail of the project's IR, the document name, and a human-relativized last-saved time. Thumbnails SHALL reuse the canvas renderer (no second renderer). The grid SHALL be responsive: 4 columns at ≥1440px, 3 at ≥768px, 2 at ≥480px, 1 below.

#### Scenario: Thumbnail is a real render
- **GIVEN** a project whose IR contains a stack with a heading and a button
- **WHEN** its card renders
- **THEN** the thumbnail shows that stack visually (not a placeholder icon)

#### Scenario: Responsive columns
- **GIVEN** 8 projects and a 1440px viewport
- **WHEN** the gallery renders
- **THEN** 4 columns of 2 rows
- **WHEN** the viewport resizes to 768px
- **THEN** 3 columns

### Requirement: New Project
New Project SHALL create a blank document bound to `~/Valoric/<timestamp>.valoric`, switch the shell to Editor mode, and render the empty canvas. The new project SHALL appear in the gallery on next visit.

#### Scenario: Create and return
- **GIVEN** the gallery with no projects
- **WHEN** the user clicks New Project
- **THEN** the editor opens with a blank canvas
- **WHEN** the user returns to the gallery
- **THEN** one card exists with the timestamp name

### Requirement: Open File
Open File SHALL route through `file-format`'s `File.load` flow (native picker → validate → open). On success, the shell switches to Editor mode with the loaded document.

### Requirement: New from Template
New from Template SHALL present a template picker (a second grid of template cards from the `templates/` registry). Selecting a template SHALL create a new document seeded from that template's IR, bound to `~/Valoric/<timestamp>.valoric`, and open in the editor.

#### Scenario: Template seeds document
- **GIVEN** the template picker showing "hero"
- **WHEN** the user clicks it
- **THEN** the editor opens with a document whose IR matches the hero template

### Requirement: Rename / duplicate / delete
Each card SHALL expose rename, duplicate, and delete via context menu or long-press. Rename edits `meta.name` inline and saves. Duplicate copies the file with "(copy)" appended. Delete moves to OS trash with a confirm dialog (never permanent).

#### Scenario: Delete requires confirm
- **GIVEN** a project card
- **WHEN** the user clicks delete
- **THEN** a confirm dialog shows "Move <name> to Trash?"
- **WHEN** the user confirms
- **THEN** the file moves to Trash and the card disappears from the gallery

### Requirement: Search
The search input SHALL filter cards by `meta.name` substring (case-insensitive) as the user types. An empty search shows all projects.

#### Scenario: Search filters
- **GIVEN** projects named "Hero", "Pricing", "Blog"
- **WHEN** the user types "he" in search
- **THEN** only "Hero" card is visible
