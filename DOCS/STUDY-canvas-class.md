# Canvas-Tool Class — Engineering/Design Notes

Scholar-session evidence, compiled 2026-07-27. Production canvas tools mapped to the four
workbench modes (D19). Each claim cluster carries one primary URL; NOT VERIFIED marks
claims not confirmed by a fetched source this session.

## 1. DESIGN — canvas, scene graph, direct manipulation

### Figma: scene graph + tiled WebGL renderer
- DOM/SVG rejected outright: "HTML and SVG contain a lot of baggage and are often much slower than the 2D canvas API due to DOM access"; canvas 2D is immediate-mode; text layout, masking, blurring, blend modes vary across browsers. Figma built "a highly-optimized **tile-based engine** with support for masking, blurring, dithered gradients, blend modes, nested layer opacity" — all on GPU, full antialiasing. Self-description: "a browser inside a browser; we have our own DOM, our own compositor, our own text layout engine." Editor core is C++ via Emscripten (WASM), within ~2x native; GC pauses avoided by pre-allocated typed-array memory; 32-bit floats for layout. — https://www.figma.com/blog/building-a-professional-design-tool-on-the-web/
- Document model: a **tree of objects, `Map<ObjectID, Map<Property, Value>>`** — new features are new properties on existing nodes. Sync is last-writer-wins **per property** (CRDT-inspired, server-authoritative, one process per live document over WebSocket); concurrent edits to different properties never conflict. Child order via **fractional indexing**. Multiplayer undo invariant: "if you undo a lot, copy something, and redo back to the present, the document should not change." — https://www.figma.com/blog/how-figmas-multiplayer-technology-works/
- Perf culture: per-PR headless-Chromium GPU-VM benchmarks plus a real-hardware lab (old laptops, Chromebooks); tests simulate "rapid panning with 100 multiplayer editors"; bottlenecks are often GPU/IO/JIT, not CPU; recent work time-slices rendering to prioritize local edits over remote. — https://www.figma.com/blog/keeping-figma-fast/

### Excalidraw: the deliberately simpler model
- Flat **array of element objects**; **dual-canvas architecture** — a static canvas draws content and a separate interactive canvas draws selection UI, handles, overlays, so interaction redraws never repaint the scene. Viewport culling + memoized `getRenderableElements()` keep large scenes cheap. Lesson: the chrome-overlay vs content split is the minimum viable version of Figma's chrome/artboard separation. — https://deepwiki.com/excalidraw/excalidraw/5.1-canvas-rendering-pipeline

### What makes direct manipulation read as production
- Snapping is layered: **snap to objects** (centers + outermost points), **snap to geometry** (vector-edit mode), **snap to pixel grid**; active snap shows a red guide line; `Ctrl` temporarily disables snapping. "Smart selection" detects equal spacing + axis overlap and converts a drag into reorder semantics. — https://help.figma.com/hc/en-us/articles/360039956914-Adjust-alignment-rotation-and-position
- Alt/Option-hover distance measurement between selection and hovered object as the canonical inspector gesture — NOT VERIFIED against the fetched page.

## 2. PROTOTYPE — node/patch logic

### Origami Studio (the reference patch model)
- Core split: **Viewer** (live, interactive preview) + **Patch Editor** (graph) + layer list/inspector. Patches carry typed **ports** — inputs left, outputs right; "values flow in one direction: left-to-right from an output to an input." One output fans out to many cables; an input accepts exactly one. Port types: number, boolean, text, image, color, index, JSON, point. Patch↔layer coupling is direct: click any property in the Layer inspector to spawn its property patch; the Interaction patch emits touch data from the Viewer. ~15–20 core patches with single-key shortcuts cover most prototypes. — https://origami.design/documentation/patch-editor/patches
- Wire-taming: **Variable Broadcaster/Receiver** patches replace long cables — a named value teleports instead of a wire crossing the canvas. — https://origami.design/documentation/concepts/variables

### Legibility findings
- Unreal Blueprints is the cautionary tale: graphs decay into "spaghetti"; "arranging a legible graph is like another separate skill… you almost need to be a good graphic designer to visually code larger projects." Countermeasures converged by the community: split (functions/macros), name, visually organize (comment boxes, alignment, reroute nodes, strict left-to-right flow). Non-copy-pasteable graphs also break the StackOverflow loop. — https://www.blog.radiator.debacle.us/2018/02/postcards-from-unreal-pt-3-on-spaghetti.html ; https://uhiyama-lab.com/en/notes/ue/blueprint-spaghetti-code-prevention-techniques/
- **natto.dev**: each pane is live JavaScript; panes reference other panes via wires and render their output value inline below the code. The legibility move: **the node is its preview**. — https://www.bypaulshen.com/projects/natto
- **Rete.js**: node-editor framework; core + plugins (area, connection, minimap, auto-arrange); dataflow and control-flow engines combinable in one graph. Useful as a taxonomy of what a node canvas must ship: pan/zoom area, connection routing, minimap, auto-layout. — https://retejs.org/docs

## 3. MOTION — timeline vs state machine

### Rive (state-machine paradigm)
- "States are simply **timeline animations**"; transitions form "a map the State Machine uses to get from one animation to the next." The state **Graph appears in place of the Timeline** when a state machine is selected — one editor slot, two modes. — https://rive.app/docs/editor/state-machine/state-machine
- Transitions gate on **inputs**: boolean, number, trigger ("a boolean that can only become true for a short time"). Inputs exposed to parent artboards, driven by listeners, events, or timeline keying; legacy inputs being superseded by **Data Binding**. — https://rive.app/docs/editor/state-machine/inputs
- **Layers**: one state per layer at a time; multiple layers run simultaneously to mix animations; layer order resolves property conflicts. Blend states/listeners exist per docs index — NOT VERIFIED this session. — https://rive.app/docs/editor/state-machine/layers
- Runtime/renderer: vector paths reduced to "unique triangle patches" fed to the GPU triangle pipeline; claims 120 fps with full antialiasing; renderer open-sourced, pluggable. The same .riv binary drives editor preview and shipped runtime — **the motion artifact is the product, not an export**. — https://rive.app/blog/rive-renderer-now-open-source-and-available-on-all-platforms

### Webflow (trigger→timeline paradigm)
- Interactions split into **Element triggers** (hover, click, scroll into view…) and **Page triggers** (page load, page scrolled…). Two animation kinds: **timed animations** (play once, delays/easing) and **progress-mapped animations** — "While scrolling in view" scrubs the animation against exact scroll position; likewise mouse-position mapping. Event → named reusable animation, where the timeline's clock can be time *or* an input axis. — https://help.webflow.com/hc/en-us/articles/33961292762771-Animate-an-element-while-scrolling
- Paradigm takeaway: Webflow = stateless trigger→timeline; Rive = timelines wrapped in explicit states with inputs and transition logic — the state machine is what makes motion respond to arbitrary app state rather than a fixed trigger vocabulary.

## 4. DISTRIBUTE — publish/share surfaces

- **Figma**: everything is already a URL. Share = link with permission tiers; **prototype-only links** present flows without exposing the file; **embeds** (iframe of live file/prototype, deep-linkable); **Community publish** takes a snapshot, and "duplicate" gives a full editable copy — the snapshot+duplicate loop is Figma's remix mechanic. — https://help.figma.com/hc/en-us/articles/360040531773-Share-files-and-prototypes
- **Framer**: Publish is a first-class toolbar verb; each publish mints a **version** (browse/rollback); free `*.framer.app` subdomain, custom domains, **staging vs production** split where a pinned version serves the custom domain while staging tracks latest; "Deploy Latest" promotes. — https://www.framer.com/help/articles/staging-and-versions/
- **Rive**: Share Link dialog offers review link, iframe embed, raw embed code, or a Framer-optimized component; **Community publish exposes the source file** — viewers inspect the hierarchy and fork/remix, then republish or ship via runtimes. Marketplace publish deliberately exposes rigging. — https://rive.app/blog/remixing-files-in-the-rive-community
- Pattern: all three separate **view-grade URL** (share/review/embed) from **copy-grade URL** (duplicate/fork/remix) from **runtime-grade artifact** (published site / .riv binary), and **versioning attaches to the publish act, not to saving**.

## 5. Cross-cutting patterns

- **Always-visible live preview**: Origami's Viewer, Rive's artboard playing its state machine, Webflow's designer canvas, natto's inline pane outputs — the preview is never a modal "run" step; edit and result share one screen; in Rive the Graph swaps into the Timeline's slot rather than opening a window. — https://origami.design/documentation/patch-editor/patches
- **Panel taxonomy is invariant across the class**: left = structure (layers/objects/pages), center = canvas, right = inspector of the current selection, bottom or swapped-in = time/logic (timeline, state graph, patch editor). Selection is the single value all panels render — Figma's property-map document model is the data-shape that makes this cheap. — https://www.figma.com/blog/how-figmas-multiplayer-technology-works/
- **Dialogs are rare; popovers are the norm**: in-context popovers over modal windows; the only true modals are publish/share confirmations. NOT VERIFIED as a stated principle — observed convention across the fetched docs.
- **Chrome vs content rendering split** at every scale: Excalidraw's two canvases; Figma's DOM-chrome + WebGL artboard; Rive's editor chrome + GPU renderer. Content renderer owns its own frame loop and dirty tracking; chrome stays in the host UI toolkit.
- **Named, typed connective tissue beats geometry**: fractional indexes for order, property-level LWW for sync, broadcaster/receiver names for long wires, named animations for Webflow triggers, named inputs for Rive transitions — in each tool the scalable mechanism replaces a spatial one with a name.
