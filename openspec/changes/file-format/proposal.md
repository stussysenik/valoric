# Proposal: file-format — the native .valoric document

> Decision dependencies: **D55** (everything is a loadable) · **D1** (Haxe for everything) · **VISION §6** (local-first, document on disk) · **MVP #3** (projects persist one log, reopen byte-identical).

## Why

The GUI today has no file. A person builds a creation, closes the tab, and it's gone — the document lives in memory, not on disk. This is the gap between a demo and a product: **a tool you can come back to.**

The vision is explicit: "local-first, the document is on the user's disk" (VISION §6). MVP #3 demands "reopen is byte-identical." Neither is true today. There is no `.valoric` format, no Save/Open dialog, no drag-and-drop import, no double-click-to-open. The `studio` change (specced 6/6) names project persistence but leaves the file itself unspecified.

A native file type is also the moat. If a creation lives in a `.valoric` file that only Valoric opens well, that's the lock-in that justifies the $40/mo — the user owns the bytes, but the *experience* of editing them is Valoric's. levelsio builds tools you return to; MicroConf builds products that retain. The file is both.

## What Changes

- **A `.valoric` file format** — a single JSON document carrying the IR, the ledger, and metadata. Canonical (RFC 8785-style) so two saves of the same state are byte-identical. Human-diffable.
- **Save / Save As** — ⌘S writes the current document to its file path; ⌘⇧S prompts for a new path. Writes are atomic (write temp, rename) so a crash mid-save cannot corrupt the file.
- **Open dialog** — ⌘O opens the native file picker; a `.valoric` file is validated on parse (schema check, then ledger fold) before the document replaces the current one.
- **Drag-and-drop import** — dropping a `.valoric` file onto the shell opens it. Dropping a URL or HTML file triggers the `intake` import path (wave 2).
- **Auto-recover on launch** — if the previous session did not close cleanly (crash, force-quit), the shell offers to recover the unsaved ledger from a rolling backup file (`.valoric.autosave`, written every 30s).
- **File association** — the Tauri/macOS shell registers `.valoric` as an opener, so double-clicking one in Finder launches Valoric with that file.
- **The on-disk shape is the same as the wire shape** — what sits on disk is what would be synced byte-for-byte if the user later turns on `ship`. No export step, no format conversion. The local file *is* the sync payload.

## Capabilities

- `file.save` — write the current document to its path
- `file.saveAs` — write to a new path
- `file.open` — open a document from a path
- `file.autosave` — rolling backup, every 30s, while dirty
- `file.recover` — restore from `.valoric.autosave`

## Non-goals

- Cloud sync (that's `ship`, wave 5).
- Multiplayer co-editing of the same file (post-ship).
- Import from other tools' formats (that's `intake`, wave 2).
- Binary/asset embedding beyond what the IR already carries as asset nodes.
