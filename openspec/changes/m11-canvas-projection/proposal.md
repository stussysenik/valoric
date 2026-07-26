# Proposal: m11-canvas-projection

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are
> language-independent. Depends on: ir-core, valoric-ds (both in flight
> tonight).**

## Why

M11 is the first time the IR has a face: the read-only canvas projection is
the proof that one artifact can be *viewed* before M12 proves it can be
*touched* — and M12 (the thesis-bearing wall, hand-editing the IR spatially)
cannot be tested against a stage that does not exist. Building the stage
renderer-agnostic now (canon 13) is a day-one seam, not polish: the DOM is
demoted to chrome and accessible forms, all drawing routes through one
swappable backend interface, so the WebGPU/XR decade path is a registry entry
later, never a rewrite. The workbench face is not designed here — it is
*consumed* from the Face Law's workbench constants (valoric-ds), so every
dimension and color in the chrome is a token reference that `ds/lint.sh` can
gate mechanically, and visual quality itself gates on the user's live review
of the running page — the gate that replaced mockups.

## What Changes

- **DockShell** — workbench chrome per canon 11 (VSCode dock grammar ×
  Resolve page modality), built exclusively from the Face Law `workbench`
  constants and semantic color aliases; no numeric or hex literal appears in
  UI source outside token lookups.
- **PageModality** — closed page enum `build | run | history`; a page switch
  replaces the whole workspace; only `build` carries a projection in M11.
- **Backend interface** — one closed type: a data-only `Frame` of draw
  commands (token-colored, integer geometry) submitted to a `Backend` record;
  `BackendKind` is a closed enum with `bkCanvas2d` as its only member in v0.
  Frame-loop assumed in the interface (canon 19 embryo).
- **Projection** — `project(doc, selection, viewport, measure) → Frame`, a
  pure deterministic fold over the ir-core document; selection highlighting
  through grammar-blue tokens; hit map for pointer/keyboard selection
  (selection is view state — the IR is never mutated).
- **Accessibility projection** — render tree and accessibility tree are both
  projections of the same IrDoc: chrome fully keyboard-reachable, stage nodes
  exposed as an accessible DOM list inside the canvas element.
- **Build & serve** — `nim js` compiles the UI to one static page; a trivial
  dev server script serves it; `verify_m11.sh` gates lint, first-render
  <100ms, keyboard reachability, and prints `NOT PROVEN:` lines.

## Dependencies

- **D1 (kernel language) — CONTESTED.** Executing the standing recommendation
  (Nim) per the user's tonight-directive, as m10-event-ledger does; a D1 veto
  re-targets bindings, every law survives.
- **ir-core** (in flight tonight) — this spec binds to its exported public
  document types and its committed golden document by role.
- **valoric-ds** (in flight tonight) — the Face Law: `ds/tokens.json`
  workbench constants and semantic aliases are normative for every visual
  decision here; `ds/lint.sh` gates the implementation.
- No dependency on m10-event-ledger at runtime (the projection reads a
  document, not a ledger) — M12 joins them.

## Non-goals

- **No editing** — no IR mutation, no drag, no property panel writes (M12).
- **No golem** — no LLM surface, no proposals, no amber anywhere (M-later).
- **No persistence** — no ledger writes, no saving; the golden document is a
  committed read-only fixture.
- **No WebGL/WebGPU yet** — the backend *interface* is the deliverable;
  `bkCanvas2d` is the only implementation (canon 13's "Canvas now").
- No text projection, no run projection (pages exist, projections do not).

## Success criteria

- A student session implements from the spec alone, zero clarifying
  questions, in ≤3 burst days.
- `ds/lint.sh` green over all new UI source from a clean clone; the golden
  document first-renders in <100ms measured; all chrome reachable by
  keyboard alone.
- Swapping backends is provably a closed extension: adding a `BackendKind`
  member touches the backend registry only — no call site in shell or
  projection changes.
- The user, live in a browser, approves the face — the visual gate.
