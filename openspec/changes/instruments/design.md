# Design: instruments

## Panel model

Each instrument is a `.pane` that docks to the right edge (default) or bottom edge (user preference). Panels are resizable via a drag handle and dismissable via `Esc` or the close button. Only one instrument panel is visible at a time (they share the dock slot) — opening one closes the others. The canvas reflows to fill the remaining space.

## IR Inspector

- Renders `st.sel` node's IR as canonical JSON in a `<textarea>` (editable).
- On every keystroke, debounce 300ms, then attempt `Parse.node(text)`:
  - Valid → dispatch a `Doc.morph` op that replaces the node's IR; canvas updates live.
  - Invalid → border turns `danger`, a refusal line appears below the textarea ("expected `ir` at key `width`"), content reverts on blur.
- A "Copy" button copies canonical IR to clipboard. A "Reset" button reverts to the canvas-produced IR (breaks the edit).
- The textarea is monospace, `caption` size, `surface2` background — it reads as a code surface, not a text surface.

## Frame Debugger

- Computes the frame tree by running `Lay` on the current IR (the same function the canvas uses).
- Renders the tree as an indented list: each frame shows `kind · w×h · x,y · padding · gap`.
- Selecting a frame in the tree selects the corresponding node on the canvas (bidirectional with `st.sel`).
- An "Overlay" toggle draws the frame visualization on the canvas: margins pink, padding green, content blue (browser-devtools convention). The overlay is drawn on the existing overlay canvas (same layer as hover/selection).

## Ledger Inspector

- Lists every event in `st.doc.ledger` as a row: `#index · op_type · bytes · timestamp`.
- A histogram above the list: a bar chart of byte size per event, x-axis = event index, y-axis = bytes. The tallest bars (expensive ops) are highlighted `accent`.
- Summary row: total events, total bytes, average bytes/op, max single-op bytes.
- A "fold check" indicator: green if `Hist.fold(ledger) == ir` (current), red if not (corruption detected — should never happen in normal use, but this is the instrument that catches it).

## Toggle

Toolbar buttons: `⌘⇧I` IR Inspector, `⌘⇧F` Frame Debugger, `⌘⇧L` Ledger Inspector. Each toggles its panel. The active instrument's button is `accent` colored.
