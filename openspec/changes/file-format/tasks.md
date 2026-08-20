# Tasks: file-format

## 1. File format core

- [ ] 1.1 Define `File.doc` shape: `{ v, meta, doc }` with canonical JSON rules
- [ ] 1.2 Implement `File.save(path)` — canonicalize, atomic write (`.tmp` → rename), clear dirty
- [ ] 1.3 Implement `File.saveAs()` — prompt path, rebind, then save
- [ ] 1.4 Implement `File.load(path)` — read, parse, validate v, validate IR via Parse, fold ledger, replace doc
- [ ] 1.5 Implement refusal messages for each validation failure (named, Face Law)

## 2. Save/Open chrome

- [ ] 2.1 Wire `⌘S` to `File.save`, `⌘⇧S` to `File.saveAs`, `⌘O` to `File.load` via Open dialog
- [ ] 2.2 Render dirty-indicator in title bar (dot next to name when unsaved)
- [ ] 2.3 Confirm-discard dialog when opening a file over an unsaved document

## 3. Drag-and-drop

- [ ] 3.1 Accept `.valoric` drops on the shell, route through `File.load`
- [ ] 3.2 Stub non-`.valoric` drops to the future `intake` path

## 4. Autosave + recovery

- [ ] 4.1 Implement 30s rolling autosave to `<path>.autosave` while dirty
- [ ] 4.2 On launch: detect `.autosave` newer than `.valoric`, offer recover
- [ ] 4.3 Delete `.autosave` on clean close

## 5. File association

- [ ] 5.1 Register `.valoric` in Tauri `tauri.conf.json`
- [ ] 5.2 Register `.valoric` in macOS `Info.plist` as document type
- [ ] 5.3 Shell `boot()` reads argv for path, opens if present

## 6. Verification

- [ ] 6.1 Save twice, diff bytes → identical
- [ ] 6.2 Open corrupt ledger file → refusal, current doc intact
- [ ] 6.3 Open unsupported version → refusal
- [ ] 6.4 Crash mid-save → original file intact
- [ ] 6.5 Autosave recovery on relaunch
- [ ] 6.6 Double-click `.valoric` in Finder → app opens with file
