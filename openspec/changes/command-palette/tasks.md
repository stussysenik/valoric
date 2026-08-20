# Tasks: command-palette

## 1. Palette chrome

- [ ] 1.1 Create palette overlay component: centered, `dialog` radius, `surface` bg, `borderStrong` border
- [ ] 1.2 Trigger on `⌘K` and `/` (canvas focused); close on `Esc`, outside click, command run
- [ ] 1.3 Search input autofocused on open

## 2. Command registry

- [ ] 2.1 Implement `palette.register(category, name, shortcut, desc, run)`
- [ ] 2.2 Implement `palette.query(text)` — fuzzy subsequence match on name + description
- [ ] 2.3 Implement recent-commands tracking (last 5 used, persisted to local prefs)

## 3. Results rendering

- [ ] 3.1 Render results grouped by category; each row shows name + shortcut + desc
- [ ] 3.2 Empty query → recent (top) + all grouped
- [ ] 3.3 Arrow-key navigation; Enter to run

## 4. Execution

- [ ] 4.1 Run selected command on Enter, close palette
- [ ] 4.2 Dangerous commands (delete, discard) → confirm line, second Enter to execute

## 5. Initial command set

- [ ] 5.1 Register File: New Project, Open, Save, Save As
- [ ] 5.2 Register Edit: Select All, Delete Node, Duplicate Node, Undo, Redo
- [ ] 5.3 Register View: Zoom In, Zoom Out, Zoom to Fit, Toggle Layers, Toggle Inspector
- [ ] 5.4 Register Instruments: Toggle IR Inspector, Toggle Frame Debugger, Toggle Ledger Inspector
- [ ] 5.5 Register Generation: New Description, Accept Proposal, Reject Proposal

## 6. Verification

- [ ] 6.1 `⌘K` opens palette; `Esc` closes
- [ ] 6.2 "sv" matches "Save File" and "Save As" only
- [ ] 6.3 Empty query shows recent commands
- [ ] 6.4 Enter runs command and closes
- [ ] 6.5 Dangerous command requires second Enter
