# Proposal: instruments — the tools that make the machine observable

> Decision dependencies: **D106** (every organ ships with its instrument) · **gui-refine** (built) · **ledger** (built).

## Why

D106 says every organ ships with the instrument that makes it observable. Today that law is unmet: there's a History panel (Rewind's instrument) but no instrument for the IR, no instrument for the frame tree, no instrument for the ledger's timing and shape. A person can't see *why* their document looks the way it does, can't inspect the IR they're pointing at, can't see the cost profile of their ledger.

Notion has the "..." menu. Figma has the dev mode inspector. Every pro tool has a way to look under the hood. Valoric's instruments are that way — three panels, each making one organ legible:

1. **IR Inspector** — the selected node's IR, live, editable as text, changes propagate back to the canvas.
2. **Frame Debugger** — the computed layout tree (what `Lay` produced) with geometry, padding, gap visualized.
3. **Ledger Inspector** — the event log with timing, size, and a cost histogram (which ops are expensive).

These are not debug toys. They're the surfaces a power user reaches for when the canvas isn't doing what they expected. They're also where the B2B buyer evaluates: "can my team debug this, or is it a black box?"

## What Changes

- **IR Inspector panel** — docked right (or toggled), shows the selected node's IR as editable text (canonical JSON). Edit the text → parse → if valid, morph the document; if invalid, show the refusal and revert.
- **Frame Debugger panel** — shows the computed frame tree: each node's rect, padding, gap, axis. Overlays the canvas with the frame visualization (margins as pink, padding as green, content as blue — the browser-devtools convention).
- **Ledger Inspector panel** — lists every event in the ledger with timestamp, op type, byte size. A histogram of op cost (bytes over time). Total ledger size, event count, average op size.
- **Toggle from the toolbar** — each instrument has a toolbar button (or `⌘⇧I` / `⌘⇧F` / `⌘⇧L`).
- **Panel chrome** — each instrument panel is a `.pane` that docks to the right or bottom edge, resizable, dismissable.

## Capabilities

- `instr.ir` — render selected node's IR as live editable text
- `instr.frame` — render computed frame tree + canvas overlay
- `instr.ledger` — render event list + cost histogram
- `instr.toggle` — show/hide an instrument panel

## Non-goals

- Performance profiling of the render loop (wave 2).
- Network inspection (post-ship).
- Collaborative cursors (post-ship).
