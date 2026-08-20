# Tasks: instruments

## 1. Panel chrome

- [ ] 1.1 Create `.pane.dock` component: resizable, dismissable (`Esc`), docks right or bottom
- [ ] 1.2 Implement single-panel rule: opening one closes the others
- [ ] 1.3 Toolbar buttons with shortcuts: `⌘⇧I`, `⌘⇧F`, `⌘⇧L`; active = `accent`

## 2. IR Inspector

- [ ] 2.1 Render `st.sel` node IR as canonical JSON in editable `<textarea>`
- [ ] 2.2 Debounce 300ms → parse → apply morph (valid) or refuse + danger border (invalid)
- [ ] 2.3 Revert-on-blur for invalid edits
- [ ] 2.4 Copy button (clipboard), Reset button (revert to canvas IR)

## 3. Frame Debugger

- [ ] 3.1 Compute frame tree via `Lay(currentIR)`, render as indented list
- [ ] 3.2 Bidirectional selection: tree click ↔ canvas `st.sel`
- [ ] 3.3 Overlay toggle: draw margins (pink), padding (green), content (blue) on overlay canvas

## 4. Ledger Inspector

- [ ] 4.1 Render event list: `#index · op_type · bytes · timestamp`
- [ ] 4.2 Render byte-size histogram; highlight max bar `accent`
- [ ] 4.3 Summary row: total events, total bytes, avg, max
- [ ] 4.4 Fold-check indicator: green if `Hist.fold(ledger) == ir`, red otherwise

## 5. Verification

- [ ] 5.1 IR edit valid → canvas updates; invalid → refusal + revert
- [ ] 5.2 Frame tree matches canvas; click tree → canvas selection moves
- [ ] 5.3 Overlay draws pink/green/blue regions
- [ ] 5.4 Ledger histogram highlights expensive ops
- [ ] 5.5 Only one panel visible at a time
- [ ] 5.6 `Esc` dismisses panel
