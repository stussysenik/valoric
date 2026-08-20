# Design: project-gallery

## The home screen

When the shell boots without an argv file path, it shows the gallery instead of a blank canvas. The gallery replaces `.pane.center` content; the toolbar persists (it holds New/Open). The gallery is a scrollable grid of cards inside `#gallery`.

## Project card

Each card is a `.card` element containing:
- `.thumb` — a live render of the project's IR at ~200px wide, using the same canvas renderer the editor uses (reuse, not a second renderer).
- `.name` — the document name (from `meta.name`).
- `.time` — last-saved time, human-relativized ("2h ago", "yesterday").

Cards are sorted by `meta.saved` descending (most recent first). The grid is responsive: 4 columns at 1440px, 3 at 768, 2 at 480, 1 below.

## The three doors

Above the grid, three buttons in a `.doors` row:
1. **New Project** — `gallery.newProject`: creates a blank document, binds it to `~/Valoric/<timestamp>.valoric`, opens the editor.
2. **Open File** — routes to `file-format`'s `File.load` via the native picker.
3. **New from Template** — opens a template picker (a second grid of template cards); selecting one seeds a new document from the template IR and opens the editor.

## Workspace directory

The gallery scans `~/Valoric/` (configurable; stored in a local prefs file) for `*.valoric` files. Each is read for `meta` only (not the full document — fast). The full document is loaded only when the user opens it. The workspace directory is the local-first root; `ship` syncs it later.

## Rename / duplicate / delete

Long-press or right-click a card → context menu:
- **Rename** — inline edit of `meta.name`; saves immediately.
- **Duplicate** — copies the `.valoric` file with "(copy)" appended and a new `meta.created`.
- **Delete** — moves to Trash (macOS) / Recycle Bin (Windows), not permanent. Confirm dialog.

## Search

A search input above the grid filters cards by `meta.name` substring (case-insensitive). Wave 1 only; wave 2 adds full-text across IR content.

## State

The gallery is a mode in the shell's mode enum (`st.mode`), alongside the editor modes. `st.mode = Gallery` renders the gallery; `st.mode = Editor` renders the canvas. The toolbar adapts: in Gallery it shows New/Open; in Editor it shows the drawing tools.
