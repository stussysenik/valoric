# PRIOR ART — Canvas & Document Engines

Purpose: the four codebases the canvas engine studies before it is built —
the goal gate in `.opencode/GOALS.md` names this file with these four sections.
Each section states the mechanism studied, what Valoric adopts, the seam it
lands on, and what is refused. Law: cite the mechanism, never the vibe.

## penpot (penpot/penpot — ClojureScript SPA + Rust/WASM/Skia render engine)

Document model: a File holds Pages and Components; both are Containers over a
tree of Shapes; a Shape is "one SVG node augmented" with attribute clusters
(selrect, transform matrix, constraints, interactions, fill/stroke/shadow/
blur, font/content, exports). Source:
`help.penpot.app/technical-guide/developer/data-model/`.

- **Adopted — the `.penpot` v3 interchange as the import contract.** A
  `.penpot` file is a ZIP of JSON: `manifest.json` (feature set + migration
  list), then one JSON file per shape at
  `files/{file}/pages/{page}/{shape}.json`. Nine shape types: frame, group,
  rect, circle, path, text, image, bool, svg-raw. The Valoric importer
  unzips, gates on the manifest feature set, and walks shapes to NodeKind —
  the converter test lives beside the corpus (goal criterion 5).
- **Adopted — optional attributes with default-on-absence, never null.**
  Absent attribute means default behavior; export strips nulls rather than
  storing them. Same law as the refusal grammar: a document holds a value or
  its absence, never a meaningless value.
- **Adopted — parity guards.** render-wasm keeps the GPU live path and the
  PDF vector path identical by construction: a `ShapeRenderer` capability
  trait plus exhaustive matches with no `_` arm, so a new effect fails to
  compile until both paths handle it
  (`render-wasm/docs/rendering_architecture.md`). Already mirrored here by
  `Emit`'s exhaustive match over `Target.registry()` (D108) — independent
  confirmation, no new work.
- Refused: Clojure immutability machinery, the RPC backend, PostgreSQL — the
  ledger already owns persistence and determinism (D107, TestFold/TestDag).

## onlook (onlook-dev/onlook — visual editor over React)

Mechanism: Onlook is "technically a browser pointing at your app". Visual
edits mutate the live DOM and stay non-persistent until written to code. The
bridge is build-time attribute injection (`data-oid`) mapping each DOM node
to its source range like a sourcemap; persistence parses the AST, injects
the edit, writes the file back (`docs.onlook.com/developers/architecture`).
Every edit is stored as a serialized action, so agents can generate them and
sessions can be replayed.

- **Adopted — ephemeral preview, durable ledger.** The served page renders
  the fold and holds nothing; every durable edit is an op on the ledger.
  Onlook introduced serialized actions to make AI-generated edits safe and
  replayable — the same shape as D45's one-statechart law. Confirmation from
  a shipping product, not new work.
- **Adopted — sourcemap-style identity on the rendered surface.** Stable node
  identity carried into the DOM (the workbench's `data-id`, asserted by the
  workspace gates) so audits, hit-testing and future ingest resolve a pixel
  to a node without a second index.
- Refused: AST write-back into foreign codebases. Brownfield React editing
  is not this product — Valoric emits from IR (D134: one route holds the
  spend).

## origami (facebook/origami — Origami Studio)

Mechanism: a patch graph — typed input/output ports joined by cables, values
flow left-to-right — evaluated under "a highly optimized evaluation
schedule": a patch evaluates when an input changes, never otherwise;
`Patch.alwaysNeedsToEvaluate` defaults to false and the docs warn that
setting it true "will only affect performance negatively. Avoid."
(`origami.design/documentation/concepts/scriptingapi`). JavaScript patches run
on Hermes; loops ride array-valued ports; layers expose ~100 typed input
ports with explicit coercion.

- **Adopted — change-driven evaluation, declared.** The kernel already proves
  the schedule (ir_eval: the diamond evaluates each edge exactly once;
  derived cells topo-ordered). What Origami contributes is the product rule:
  nothing evaluates per frame unless it declares itself. An edge that wants
  every-frame cost must say so — this is what keeps animating documents
  inside the pulse bound instead of silently spending it.
- **Adopted — typed ports with boundary coercion.** Ports carry types
  (number, color, position, pulse); coercion is explicit at the port. Same
  shape as `slotTy` and the closed value ranks behind `Ir.cmpVal`.
- Refused: the graph as an authoring surface holding its own truth — D45/D107:
  the graph is a rendering of `Project.flow(rt)` and dispatches the same named
  commands as the inspector; a graph that authors through its own path is a
  parallel editor.

## zed (zed-industries/zed — GPUI)

Mechanism: "Zed is rendered like a videogame" (`zed.dev/blog/videogame`).
GPUI is hybrid immediate/retained: every frame the root view re-renders an
element tree, which is laid out (Taffy flexbox/grid; constraints flow down,
sizes up), prepainted (hitboxes, scroll offsets, focus), then painted into a
platform-neutral `Scene` — layered lists over a closed primitive set
(shadows, rectangles, glyphs, icons, images) with one custom shader per
primitive, drawn in painter's-algorithm order plus pushed layers for
stacking contexts. Text amortizes through a shaped-glyph cache keyed by
font+text pair and a GPU atlas bin-packed by etagere. Elements carry stable
`GlobalElementId`s across frames.

- **Adopted — the closed-primitive scene.** The canvas paints from a small
  closed draw set (rect, text, dot, path, image), never a general vector
  engine — fewness-over-richness, the same law as the seven NodeKinds. The
  draw list is a pure function of (folded document, viewport), so the same
  fold paints the same bytes on any machine.
- **Adopted — the phased frame.** Layout → prepare → paint as distinct,
  individually skippable phases; stable per-element identities let hit
  targets and hover state survive across frames without retaining widgets.
- **Adopted — content-keyed caching.** Shaped text caches on the
  (string, font) pair; the workbench caches measure per (text, token style).
- **Refused — full-window repaint while input is live.** Zed knowingly
  overdraws the entire window during interaction (issue #8043, "GPUI
  overdraws too much") — acceptable for a native window with GPU headroom,
  fatal for a 16 ms browser-canvas budget. The adopted variant is
  damage-aware paint: only the dirty span of the draw list re-rasterizes.
- **Refused — shaders on day one.** D139 stands: SDF-class geometry in the
  IR model, Canvas2D as the measured first raster. Shaders arrive when the
  bench demands them, priced against the same budget as everything else.

## Synthesis — one sentence each

- penpot: documents are folders of small typed records; absence is meaning.
- onlook: the live surface is a projection; only ops persist.
- origami: evaluation is earned by change and declared explicitly.
- zed: paint a closed primitive list from state, every frame, cheaply.

The scheduling decision these four force is recorded as D142 (fixed-timestep
update tick, invalidated paint pass).
