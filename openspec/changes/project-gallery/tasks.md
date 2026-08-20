# Tasks: project-gallery

## 1. Gallery core

- [ ] 1.1 Add `Gallery` mode to shell mode enum; render grid when `st.mode = Gallery`
- [ ] 1.2 Implement `gallery.list(dir)` — scan workspace dir for `*.valoric`, read `meta` only
- [ ] 1.3 Implement `gallery.thumbnail(ir, w, h)` — reuse canvas renderer at small scale
- [ ] 1.4 Render project cards: thumb + name + relativized time, sorted by recency
- [ ] 1.5 Responsive grid CSS (4/3/2/1 columns at 1440/768/480/below)

## 2. The three doors

- [ ] 2.1 Render `.doors` row: New Project, Open File, New from Template
- [ ] 2.2 `gallery.newProject` — create blank doc, bind to `~/Valoric/<ts>.valoric`, switch to Editor
- [ ] 2.3 Open File — route to `file-format` `File.load` via native picker
- [ ] 2.4 `gallery.fromTemplate` — read template IR, seed new doc, bind, switch to Editor
- [ ] 2.5 Template picker: grid of template cards from `templates/` registry

## 3. Card actions

- [ ] 3.1 Context menu / long-press on card → rename, duplicate, delete
- [ ] 3.2 Rename: inline edit, save `meta.name`, persist
- [ ] 3.3 Duplicate: copy file, append "(copy)", new `meta.created`
- [ ] 3.4 Delete: confirm dialog → OS trash (macOS `NSFileManager`, Windows `SHFileOperation`)

## 4. Search

- [ ] 4.1 Search input above grid, filter cards by `meta.name` substring (case-insensitive)

## 5. Boot routing

- [ ] 5.1 `boot()`: if argv has a path → open it (Editor); else → show Gallery

## 6. Verification

- [ ] 6.1 Cold launch → gallery visible
- [ ] 6.2 New Project → editor with blank canvas → return → card exists
- [ ] 6.3 Open File → validate → editor with loaded doc
- [ ] 6.4 Template → editor with seeded IR
- [ ] 6.5 Rename → name persists in gallery
- [ ] 6.6 Delete → confirm → file in Trash → card gone
- [ ] 6.7 Search "he" → only matching cards visible
