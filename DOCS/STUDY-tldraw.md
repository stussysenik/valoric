# tldraw — Engineering Notes for a Canvas Workbench

Scholar-session evidence, compiled 2026-07-27. Mechanism-level findings from tldraw.dev,
the tldraw blog, Steve Ruiz's interviews, and the tldraw GitHub repo. Claims carry source
URLs; unconfirmed claims are flagged NOT VERIFIED.

## 1. Rendering architecture

- **Shapes are DOM, not pixels.** "Shapes on the tldraw canvas are HTML and CSS in the DOM, rendered by React, not drawn to a 2D `<canvas>` element." Canvas elements are used "only for small things like selection indicators and the minimap." — https://tldraw.dev/blog/20-things-i-wish-ai-chatbots-knew-about-tldraw
- Each shape's `ShapeUtil.component()` returns JSX (HTML via `<HTMLContainer>` or SVG); the DOM is the render target all the way down. — https://tldraw.dev/docs/shapes
- **Viewport culling**: the editor maintains a spatial index of shape page-bounds; shapes outside the viewport get `display: none` but remain live in the store (selectable, queryable). — https://tldraw.dev/sdk-features/performance, https://tldraw.dev/sdk-features/culling
- **Reactive signals instead of React state**: when a shape's props change, only that shape's component re-renders — never the whole canvas. Signals come from **signia**, built in-house: "a clock-based lazy reactivity system" (logical clocks instead of dirty flags), always-on caching of computed values "with no risk of causing memory leaks," **incrementally computed signals** that "collect 'diffs' of the changes to dependencies and apply them to the previous value" (used for the derived spatial index), and transactions with rollback. — https://tldraw.dev/sdk-features/performance, https://signia.tldraw.dev/docs/scalability, https://github.com/tldraw/signia
- Other published techniques: batched store updates (one notification per transaction); geometry caching invalidated on prop change; **debounced zoom** (`getEfficientZoomLevel()` returns a stable value during camera movement above 500 shapes); **LOD** — image assets resolved at a `steppedScreenScale` rounded to powers of two, sticky-note shadows/pattern fills/text shadows degrade below zoom thresholds (text shadow LOD default 0.35); a `PerformanceManager` tracks fps, p95 frame time, and Long Animation Frame attribution. — https://tldraw.dev/sdk-features/performance
- **Direction of travel**: shape selection indicators were "recently migrated from SVG to canvas rendering (`CanvasShapeIndicators`)," and an open issue proposes moving all overlays (brushes, scribbles, snap indicators, handles, cursors) from absolutely-positioned SVG/HTML in `.tl-overlays` onto canvas, to "eliminate per-overlay DOM nodes and their individual CSS transforms." DOM overlays are a measured cost they are actively retreating from. — https://github.com/tldraw/tldraw/issues/8314

## 2. Data model

- **Store = reactive record database.** All state is typed JSON records (`TLRecord`) in a store; shapes carry base fields (position, rotation, opacity, `parentId`, index) plus a per-type `props` object. — https://tldraw.dev/docs/persistence, https://tldraw.dev/docs/shapes
- **Document vs session split**: snapshots have a *document* part (shapes, pages, bindings — saved/synced) and a *session* part (camera, **selection**, UI state — per-user, kept local). Selection is session state, not document state. — https://tldraw.dev/docs/persistence
- One `ShapeUtil` class per shape type supplies `getDefaultProps()`, `getGeometry()`, `component()`, and the indicator; there is no `rectangle` shape — rects/ellipses are one `geo` shape discriminated by `props.geo`. — https://tldraw.dev/docs/shapes
- **Undo/history is diff-based with marks**: undo and redo stacks hold diffs (record changes) or marks (stopping points). Changes accumulate until a mark flushes them as one atomic entry; undo reverses back to the previous mark. Marks are created at interaction start so a whole gesture undoes as one step; `Editor.run()` batches transactions with options like `{ history: 'ignore' }`. — https://tldraw.dev/sdk-features/history, https://tldraw.dev/docs/editor
- Schema **migrations** are first-class: snapshots record versions and custom shapes define prop migrations. — https://tldraw.dev/docs/persistence
- **Sync is diff-reconciliation, not CRDT**: "the server keeps the authoritative document and reconciles diffs from clients … general-purpose CRDTs aren't built for canvas data." Presence (cursor pos/type/rotation, selection, viewport, camera, user color) travels as `TLInstancePresence` records via `editor.getCollaborators()`. — https://tldraw.dev/blog/20-things-i-wish-ai-chatbots-knew-about-tldraw, https://tldraw.dev/sdk-features/collaboration

## 3. Interaction fidelity

- **Tools are a hierarchical state chart.** Every tool is a top-level `StateNode` with child states (idle, pointing, translating…); pointer/keyboard events dispatch into the active node; `editor.inputs` tracks raw input; animations ride frame ticks. — https://tldraw.dev/docs/tools
- **Hit testing** runs on cached `Geometry2d` math (Rectangle2d, Polygon2d, CubicBezier2d, Group2d): filled geometry hits inside its area, unfilled geometry hits only its outline ("useful for shapes like frames where you want to click through the middle"); `hitTestPoint(margin)` expands hit areas for distance thresholds. — https://tldraw.dev/sdk-features/geometry
- The team empirically mapped competitor **hover areas** with a 50×50 cursor-position grid (Figma: enlarged edges, corner circle sharing the edge's outer boundary, rotate as an arc wrapping the corner; tldraw: offset corner squares larger than edges; Miro flagged for corners smaller than edges). This is the level of scrutiny production feel demands. — https://tldraw.dev/blog/a-review-of-design-tool-hover-areas
- **Snapping** is three systems under one `SnapManager`: bounds snapping (edges/centers/corners with visible snap lines), handle snapping (arrow tips to shape outlines and key points via `HandleSnapGeometry`), and gap snapping — including gap *duplication* (a 100px gap between two shapes reproduces as 100px when a third is dragged adjacent) and gap centering. — https://tldraw.dev/sdk-features/snapping
- **Camera** is `{x, y, z}` in page space with `screenToPage`/`pageToScreen` transforms; `TLCameraOptions` covers `wheelBehavior` (zoom/pan/none), `panSpeed`, `zoomSpeed`, `zoomSteps`, `isLocked`. — https://tldraw.dev/sdk-features/camera
- **Text edits in place on the canvas** via TipTap (React wrapper over ProseMirror) storing structured JSON in a `richText` prop (since v3); TipTap chosen over raw ProseMirror to avoid rebuilding editor plumbing while also running a canvas. — https://tldraw.dev/sdk-features/rich-text, https://github.com/tldraw/tldraw/pull/4895
- Small-detail engineering posts: deliberate delay on modifier-key handling to defeat a physical race (https://tldraw.dev/blog/adding-delays-to-modifier-keys); laser-tool redesign (https://tldraw.dev/blog/redesigning-lasers); engineered imperfection in draw strokes (https://tldraw.dev/blog/engineering-imperfection-with-draw-shapes).

## 4. Editor chrome

- Chrome (toolbar, style panel, menus, dialogs) is ordinary React DOM layered around the canvas; hideable wholesale or per-component; built from exported UI primitives. — https://tldraw.dev/docs/user-interface
- **Actions registry**: keyboard shortcuts, menu items, and behavior hang off named actions customized through "overrides" — one definition feeds shortcut + menu. — https://tldraw.dev/docs/user-interface
- Overlays (selection outlines, handles, brushes, snap indicators, collaborator cursors) live in a dedicated `.tl-overlays` container between shapes and chrome — currently SVG/HTML, migrating to canvas (see §1). — https://github.com/tldraw/tldraw/issues/8314

## 5. Stated tradeoffs — DOM/React vs pure-canvas (Figma-style)

- Ruiz calls it "a very strange bet … normal React components all the way down," made so working web content participates in canvas space: "you can put working web content directly on the canvas: buttons, videos, iframes, embedded documents, even other tldraws" — "you can't do that in Excalidraw. You can't do that anywhere." — https://www.latent.space/p/tldraw
- The accepted cost is a lower raw performance ceiling than WebGL, mitigated by culling, signals, LOD, and progressive canvas migration of hot overlay paths. Renderer-swap claim ("teams have brought in WebGL renders for tldraw") — NOT VERIFIED against a primary page.
- NOT VERIFIED: exact CSS mechanism of the camera; whether chrome uses Radix primitives; exact pixel sizes of tldraw's hit margins.

## Takeaways for a Figma-class workbench

1. The load-bearing choice is **reactivity granularity, not render target**: a diff-capable signal store (logical clocks + incremental derivations) is what lets a canvas survive thousands of shapes.
2. Model everything as **records in one store**, split document from session (selection/camera are session), and make history a diff+mark stack — undo-as-gesture falls out for free.
3. Production feel is measurable: spatial-index culling, geometry caching, LOD thresholds, p95 frame-time telemetry, empirically-tuned hover areas, and three distinct snapping systems.
4. tldraw's own trajectory (indicators SVG→canvas, overlays next) says: DOM for content you want interactive, canvas for high-churn ephemeral overlays — a hybrid, not a purity choice.
