# Design: Canvas Editor (wave 4)

## Context

The workspace (D24 Resolve page model) and canvas (read-only projection) are
live and gate-verified. The user sees their creation running inside a device
frame, presses buttons, inspects properties — but cannot touch the IR itself.
The canvas is a pure `App → Rt → Frame` pipeline with no write path.

The ledger already has all the primitive machinery: `Ops.applyOp` patches JSON
state, `Ops.invert` produces undo ops, `Event`/`Op` coalescing groups
keystrokes into property-grain operations, and the evaluator's `Eval.pulse`
mutates runtime state. What's missing is the **pointer → event → op → IR
mutation → re-evaluate** loop and the selection/overlay/gesture state machine
that makes editing feel direct.

The Golem seam (D21) shares the same pipeline — the LLM proposes ops through
`Writer.Golem`, the same `applyOp` + `Repair.hx` loop that human pointer
gestures use. There is one mutation path.

## Goals / Non-Goals

**Goals:**
- Pointer-driven selection on the canvas (click to select, rendered in the
  grammar crayon).
- Property-grain edits through the inspector panel (typed fields, closed enums
  as option sets, integer steppers).
- Child reorder via fractional indexing (stable identity per node, position
  value between neighbors).
- Undo/redo via mark-gesture events and `Ops.invert` — no undo stack, the
  ledger is history.
- Overlay canvas split: content frame + interactive chrome frame (selection
  rects, handles, drag ghosts) to avoid repainting the scene on every move.
- Golem mutation channel: same `applyOp` pipeline, `Writer.Golem` event
  writer, `Repair.hx` retry loop.
- Refusal surface: invalid edits refuse visibly, quietly, with the reason —
  the invalid state is never committed.
- <100ms p95 pointer-to-feedback latency measured via the M12-style harness.
- Live state survives edits (morph law): runtime cell values persist across
  structural edits.

**Non-Goals:**
- No multi-select (v0 is single-selection).
- No text/input node editing on the canvas — text edits go through the
  inspector field (keystroke events) or the existing `Eval.edit` path.
- No node-graph editing (read-only v0 per workspace design); the graph editor
  is a later wave.
- No wire drawing, no new node creation via pointer gestures — Insert is a
  toolbar verb (wave 4.5 or 5).
- No CRDT or multi-user sync — the ledger's version DAG handles branching;
  multiplayer is a `ship` wave concern.
- No golem prompt UI — the pipeline exists; the prompt panel and Cerebras
  integration are teacher/scholar work after the editor substrate lands.

## Architecture — the edit loop

```
Pointer → St.down → [overlay handles, drag ghost] → pointerup → event → op → applyOp(ir, op) → Eval.init(app') → pulse → Frame → submit
                                    ↑                                                                               │
                                    └───────────────── rAF dirty check ──────────────────────────────────────────────┘
```

All editor mutations follow this path:
1. Pointer gesture produces one `struct` event per commit.
2. The event coalesces into an `Op` with a `Set`/`Insert`/`Remove` patch at a
   JSON path into the IR document.
3. `Ops.applyOp(ir, op)` patches the IR document in-place.
4. `Eval.init(app')` produces a fresh runtime snapshot from the mutated IR.
5. `Eval.pulse(snapshot, writes)` applies any runtime effects.
6. The dirty flag fires the next rAF, which calls `Project.project` and
   `Backend.submit`.

For gestures (drag, resize), visual feedback comes from **ephemeral overlay
state** before the ledger round-trip completes — the ghost/selection rect
tracks the pointer in the overlay canvas, committed only on release.

## Decisions

### 1. IR mutation through ledger ops, not a new API

The ledger's `applyOp` already patches JSON state via string paths. An IR
document is canonical JSON. Every edit produces a `Struct` event with writer
`Human` (or `Golem`), which coalesces into an `Op` with `Set`/`Insert`/`Remove`
patches. The editor exposes **no other write entry point** — the same path
golem and import use.

**Alternatives considered:**
- Direct IR type mutation (Haxe ADT → new ADT) — bypasses the ledger;
  rejected because it loses event history, undo, and the Golem seam.
- A separate "editor state" merged at render time — adds sync complexity;
  rejected in favor of one source of truth.

### 2. Selection is session state, rendered three ways

`St.sel: Null<NodeId>` already exists in the workspace state. It is never
written to the IR. The canvas renders it (grammar wash + ring), the layers
panel highlights it, and the inspector shows its properties. On page switch,
selection survives.

Clicking a node on the canvas appends a `pointer` event (writer `human`)
through the same `append` path. Events that mutate no state-tree path
coalesce to zero ops — the ledger remembers the input, the version DAG
records only mutations.

### 3. Fractional indexing for child order

`NStack.kids` is an `Array<Node>`. To reorder children without massive array
splices, each child carries a **position** value — a fraction in `[0, 1]`,
serialized as a base-64 string (Figma pattern). The `NStack` kind gains an
optional `pos: String` field per child entry.

On reorder, only the moved child's position changes — one `Set` patch. The
render order sorts children by position. Fractional indices are computed
between neighbors: when inserting between `"a0"` and `"ab"`, the new position
is `"a5"`. The position string is a sufficient fraction between any two
values (average of two base-64 strings with carry).

**Alternatives considered:**
- Array splice with `Insert`/`Remove` patches — every reorder shifts all
  following indices; rejected for O(n) patch size.
- Integer positions with rebalancing — the Figma approach; rejected for
  complexity in v0 — string fractions are simpler and sufficient for the
  count of children in typical creations.

### 4. Overlay canvas: content + chrome frames

The `Backend` currently receives one `Frame` of `DrawCmd`. The overlay split:
- **Content frame** — the scene graph (NStack, NText, NButton, NInput) drawn
  by `Project.project()`. Dirty only when the IR changes.
- **Chrome frame** — selection rect, resize handles (8 handles, 4 edge + 4
  corner), drag ghost, hover highlight. Dirty on every pointer move.

`Backend.submit(frame1, frame2?)` — the overlay is optional; if absent, only
the content is drawn. The Canvas2D backend composites the overlay on top of
the content (higher z-index, same canvas element). This avoids repainting the
scene graph on pointer moves.

**Alternatives considered:**
- Single frame with inline selection rendering — current approach; forces
  full reproject on pointer-move; rejected for performance.
- Two HTML canvases stacked — simpler composition but adds DOM weight;
  accepted as the v0 approach (one canvas, two draw passes).

### 5. Undo/redo through the ledger — no stack

A `Mark` event at pointer-down breaks the coalescing group. All events
between `Mark` and the commit `Mark` coalesce into one `Op`. Undo calls
`Ops.applyOp(state, Ops.invert(op))` — the inverted op. Redo calls
`Ops.applyOp(state, op)` — the original op.

History is the ledger version DAG. No stack, list, or array of undo entries
exists in the editor code. Undo after edit creates a sibling version per the
existing DAG law.

**Keyboard:** ⌘Z = undo, ⇧⌘Z = redo. Registered as commands in the command
registry.

### 6. Golem seam through the same applyOp

The Golem reads the model (current `App` + event history), proposes ops
(same `Op` type), and submits through `Ops.applyOp`. The `Writer.Golem`
event writer exists. The `Repair.hx` budgeted retry loop (2 proposals, then
trail of refusals) is the composability layer — the Golem proposes, the
grammar disposes.

The canvas editor and the Golem share the `Ops.applyOp` + `Eval.init` loop.
There is one mutation path for all writers (Human, Golem, Import).

### 7. Refusal surface — visible, quiet, with reason

An invalid edit (resize below minimum, off-scale property value, position
outside parent) never commits — no `struct` event, no op, no version. The
gesture ends cleanly, the node rests at its last valid state.

The refusal renders in the status strip: one plain-language sentence naming
what was asked and why the grammar declines. Background is `bg-refusal`
(soft refusal crayon). Never a modal, never "error". A `reject` event (writer
`human`) is appended — refusals are corpus data showing where the grammar
pinches.

### 8. Latency — <100ms p95

The existing frame loop already measures and prints first-frame timing. The
editor adds an overlay draw pass (selection rects, handles) that runs per
rAF. The content draw pass only fires when the IR actually changes (dirty
flag per op commit).

The M12-style harness measures p95 pointer-to-feedback: synthetic pointer
events through the full pipeline (hit-test → overlay render → frame submit).
The gate: p95 < 100ms on release build, no CPU throttling.

### 9. Live state survives edits (morph law)

Runtime cell values (`eval/Rt`) are keyed by stable node identity and held
outside the folded IR snapshot. Committing an op replaces the IR snapshot
without touching the runtime state map. After any edit, every node's live
state is exactly what it was — the counter at 7 stays at 7 after being
dragged.

## Region contract — editor additions

| Page | Region | Role | Admits now | Arrives later |
|------|--------|------|------------|---------------|
| all | canvas overlay | selection + gesture chrome | selection rect, 8 handles, drag ghost | multi-select lasso, guidelines, distance labels |
| all | inspector panel | property fields | read of selected node | typed fields, enum dropdowns, integer steppers |
| all | status strip | refusal surface | refusal sentence (zero-width = no active refusal) | refusal history |
| all | command registry | ⌘Z / ⇧⌘Z | undo, redo | cut/copy/paste, duplicate, delete |
| Design | layers panel | layer rows + selection | selection render (existing) | drag reorder (this wave) |
| Design | canvas | pointer hit-test | tap → press (existing), click → select (new) | drag-reorder children, resize |

## IR changes

### NStack — fractional position per child

```haxe
typedef ChildEntry = {
    var id: NodeId;
    var pos: String;  // base-64 fraction between neighbors
    var k: NodeKind;
}
```

`NStack(dir, gap, kids: Array<ChildEntry>)` — kids carry stable `id` and
`pos`. Serialization rule: `NStack` writes `dir`, `gap`, and `kids` array
where each entry is `{id, pos, k}`. The `k` node kind is unchanged.

### Fractional index algebra

```
function mid(a: String, b: String): String
    // Returns a string s such that a < s < b lexicographically.
    // If a is empty, s = floor(b/2)
    // If b is empty, s = a + "5"
    // Otherwise, average two base-64 strings with carry
```

The comparison is lexicographic over the base-64 digit set
`[0-9A-Za-z$_]` (64 chars, URL-safe). A position of `"a0"` at index 0,
`"z9"` at the last child — insert between them as `mid("a0", "z9")`.

## Risks / Trade-offs

- [Fractional-index string length grows with deep inserts] → a carry
  resolution rebalances when a child's position is identical to its neighbor.
  Simple boundary check: if `mid(a,b) == a or mid(a,b) == b`, rebalance the
  entire parent's children to evenly-spaced positions.
- [Overlay canvas adds a second draw pass per frame] → the overlay draws only
  selection rects and handles (≤ 4 rects per selected node, typically 1 node
  selected). The content pass is cached (dirty flag). Measured overhead should
  be < 0.5ms per frame; if it exceeds 2ms, fall back to inline selection.
- [Two draw passes on one canvas element may flicker] → double-buffer in an
  offscreen canvas, composite once per rAF. The Canvas2D backend already
  clears and redraws each frame — the overlay pass occurs after clear, before
  `ctx.drawImage(contentCanvas)`.
- [Property-grain ops on deeply nested IR paths may be slow to patch] → the
  maximum nesting depth is bounded by NStack height (typically < 10). Path
  resolution is `O(depth)` and depth is bounded.
- [Golem seam shares the applyOp pipeline — a malformed op from the LLM could
  corrupt state] → `Ops.applyOp` is already fuzzed and returns `Refusal` on
  invalid paths. The parse → repair → refuse loop happens before any state
  mutation. The LLM cannot bypass the type checker.
- [Morph law breaks if a structural edit removes a node whose cell is
  referenced] → structural edits that remove nodes are not in v0 (no delete).
  When delete arrives, it must be a two-step: select → confirm with explicit
  cascade or orphan-warning.

## Open Questions

- Fractional index digit set: base-64 (URL-safe) vs base-32 (shorter, less
  precision). Base-64 chosen for Figma compatibility but measured: if position
  strings exceed 32 chars in practice, rebalance threshold is adjusted.
- Insert toolbar verb: where does "Add Button" / "Add Text" / "Add Stack"
  live? In the Design toolbar as a dropdown, deferred to a follow-up task;
  v0 editor inserts no new nodes (edits existing ones).
- Golem prompt panel: no UI in this wave. The seam is the applyOp path; the
  prompt field, model selector, and accept/reject buttons are a separate
  change after the editor substrate.
