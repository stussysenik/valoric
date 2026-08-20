# Spec: file-format — the native .valoric document

> Language: Haxe (D1 agreed). Depends on: `Parse`, `Hist`, the canvas substrate. Chrome strings obey the Face Law (CLAUDE.md §Face Law); token law is normative. D55 capability.

## ADDED Requirements

### Requirement: The .valoric file format
The shell SHALL read and write a native `.valoric` file format that bundles the IR, the full ledger, and identity metadata into one canonical JSON document. The on-disk shape SHALL be byte-identical to what `ship` would sync — no export step, no format conversion. A `.valoric` file SHALL contain exactly three top-level keys: `v` (format version, SemVer), `meta` (name, created, saved timestamps), and `doc` (`ir` current folded state, `ledance` the full event history). Two saves of the same document state SHALL produce byte-identical bytes (RFC 8785 canonical JSON: sorted keys, no trailing whitespace, LF line endings).

#### Scenario: Save produces canonical bytes
- **GIVEN** an active document named "Hero Test"
- **WHEN** the user saves, then makes no changes and saves again
- **THEN** the two on-disk files are byte-identical (SHA-256 matches)

#### Scenario: File version is validated on open
- **GIVEN** a `.valoric` file whose `v` is `"2.0.0"` and the shell supports `"1.0.0"`
- **WHEN** the user opens it
- **THEN** the shell refuses with "requires Valoric 2.0.0" and the current document is untouched

### Requirement: Save and Save As
The shell SHALL implement Save (`⌘S`) and Save As (`⌘⇧S`). Save SHALL write the current document to its bound file path. Save As SHALL prompt for a new path and bind the document to it. Writes SHALL be atomic: write to `<path>.tmp`, then rename to `<path>`. A crash mid-write SHALL leave the original file intact. On success, the dirty flag clears and `meta.saved` updates.

#### Scenario: Atomic save survives crash
- **GIVEN** a document bound to `/tmp/foo.valoric`
- **WHEN** a crash occurs between the `.tmp` write and the rename
- **THEN** `/tmp/foo.valoric` contains the previous good state and `/tmp/foo.valoric.tmp` is discarded on next open

#### Scenario: Save As rebinds the document
- **GIVEN** an untitled document with no bound path
- **WHEN** the user invokes Save As and chooses `/tmp/bar.valoric`
- **THEN** the document is bound to `/tmp/bar.valoric`, the title bar reads "bar", and subsequent ⌘S writes to that path

### Requirement: Open with full validation
The shell SHALL implement Open (`⌘O`) that reads a `.valoric` file, validates it, and replaces the current document. Validation SHALL run in order: (1) valid JSON, (2) supported `v`, (3) `doc.ir` parses through `Parse`, (4) `doc.ledger` folds through `Hist.fold` to `doc.ir`. Failure at any step SHALL refuse with a named reason and the current document SHALL remain on screen. Only a file that passes all four steps replaces the working document.

#### Scenario: Corrupt ledger is rejected
- **GIVEN** a `.valoric` file whose `doc.ledger` does not fold to `doc.ir`
- **WHEN** the user opens it
- **THEN** the shell refuses with "ledger does not match IR — file is corrupt" and the current document stays

#### Scenario: Valid file replaces document
- **GIVEN** a valid `.valoric` file on disk and an active document with unsaved changes
- **WHEN** the user opens the file and confirms discarding unsaved changes
- **THEN** the new document replaces the current one, the ledger replays, history renders, and the file path binds

### Requirement: Drag-and-drop import
The shell SHALL accept `.valoric` files dropped onto the canvas area. Dropping a `.valoric` file SHALL trigger the same Open + validate flow. Dropping a non-`.valoric` file or URL SHALL trigger the `intake` import path (wave 2; stubbed until then).

#### Scenario: Drop opens file
- **GIVEN** a valid `.valoric` file dragged from Finder onto the shell window
- **THEN** the file opens through the same validation flow as ⌘O

### Requirement: Autosave and crash recovery
The shell SHALL write a rolling backup to `<path>.autosave` every 30 seconds while the dirty flag is set. On launch, if a `.autosave` file exists and is newer than its sibling `.valoric`, the shell SHALL offer to recover. Recovery SHALL open the `.autosave` as the working document (not yet bound to the original path until the user saves). The `.autosave` file SHALL be deleted on a clean close.

#### Scenario: Recovery offered after crash
- **GIVEN** the previous session crashed with unsaved changes, leaving `foo.valoric.autosave` newer than `foo.valoric`
- **WHEN** the user launches Valoric
- **THEN** a dialog offers "Recover unsaved changes from foo?" and on confirm loads the autosave

### Requirement: File association (desktop targets)
The Tauri and native macOS targets SHALL register `.valoric` as an openable document type. Double-clicking a `.valoric` file in Finder SHALL launch the app with that path as the first argument. The shell's `boot()` SHALL detect an argv path and open it instead of a blank document.

#### Scenario: Double-click opens file
- **GIVEN** Valoric is the default handler for `.valoric` files
- **WHEN** the user double-clicks `site.valoric` in Finder
- **THEN** Valoric launches with that document loaded and the title bar reads "site"
