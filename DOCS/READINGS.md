# Readings — the scholar's ledger

Every entry: **status** (`queued | read | distilled`), one mechanism-level **takeaway**
(no marketing, no vibes), and a **spec-impact** line naming the change it feeds.
Specs cite entries by their heading. An entry with no possible spec-impact does not
belong here. Full evidence: `STUDY-tldraw.md`, `STUDY-canvas-class.md`.

## Canvas engines & editors (feeds: canvas respec, D19 DESIGN)

- **tldraw — engineering writing** (tldraw.dev, Steve Ruiz) — `distilled 2026-07-27`
  Takeaway: shapes are DOM/React (their "strange bet" — buys live web content on canvas, costs a
  perf ceiling); the load-bearing choice is reactivity granularity — a diff-capable signal store
  (signia: logical clocks, incremental computed values) plus spatial-index culling and LOD.
  Document/session split: selection and camera are session state, never document. Undo is a
  diff+mark stack — a mark at gesture start makes a whole gesture one undo. Overlays (handles,
  snap lines, cursors) are a third layer between content and chrome, migrating SVG→canvas.
  Snapping is three systems (bounds, handle, gap — gap duplication included). Hover areas are
  empirically tuned (they grid-mapped Figma's).
  Spec-impact: canvas respec — overlay layer, hover-area/hit-margin acceptance scenarios;
  edit spec — mark-bounded undo aligns with ledger coalesce boundaries; ledger — selection
  stays out of the document (already law: selection is one value, session-side).
- **Figma — scene graph / tiled renderer / multiplayer** (figma.com/blog) — `distilled 2026-07-27`
  Takeaway: DOM/SVG rejected for the artboard ("baggage… slower than canvas"); tiled WebGL
  engine, C++/WASM core, pre-allocated memory. Document = `Map<ObjectID, Map<Property, Value>>`;
  per-property last-writer-wins sync; child order by fractional indexing; undo invariant:
  undo→copy→redo must not change the document. Perf is cultural: per-PR benchmarks + a lab of
  old laptops.
  Spec-impact: validates canon 19 (chrome never draws content); edit spec — fractional
  indexing for child order, property-grain ops; ship spec — per-property LWW as the sync shape;
  verify — perf gates on weak hardware, not just the dev machine.
- **Excalidraw — dual-canvas pipeline** — `distilled 2026-07-27`
  Takeaway: static content canvas + separate interactive canvas for selection UI, so
  interaction redraws never repaint the scene — the minimum viable chrome/content split.
  Spec-impact: canvas respec — the overlay layer can be a second canvas, cheap.

## Node & logic canvases (feeds: D19 PROTOTYPE)

- **Origami Studio — patch editor** (origami.design) — `distilled 2026-07-27`
  Takeaway: Viewer (always-live preview) + Patch Editor + inspector; typed ports, strict
  left-to-right flow, one wire per input; clicking an inspector property spawns its patch —
  inspector and graph are two renderings of one thing; named Broadcaster/Receiver replaces
  long wires; ~15–20 patches with single-key shortcuts cover most prototypes.
  Spec-impact: PROTOTYPE mode spec — typed ports map to the IR's slot types; names replace
  wires (matches naming law); small closed patch vocabulary matches the closed algebra.
- **Blueprints / natto / Rete.js — node-canvas legibility** — `distilled 2026-07-27`
  Takeaway: Blueprints is the cautionary tale — spaghetti graphs demand a separate
  graphic-design skill; countermeasures: split, name, strict left-to-right, comment boxes.
  natto's move: the node renders its own output inline — the node IS its preview.
  Spec-impact: PROTOTYPE gates — legibility as failable scenarios (crossing-wire count,
  copy-paste round-trip of a subgraph); node-preview-inline as a candidate law.

## Motion (feeds: D19 MOTION, motion IR type)

- **Rive — state machines & renderer** (rive.app) — `distilled 2026-07-27`
  Takeaway: states ARE timeline animations; transitions gate on typed inputs (bool, number,
  trigger); the state Graph swaps into the Timeline's slot — one editor slot, two modes; layers
  mix simultaneously, order resolves conflicts; the same .riv binary runs editor preview and
  production — the artifact is the product, not an export.
  Spec-impact: motion IR — state-machine-over-timelines with typed inputs, not raw keyframes;
  matches runtime-first (D4): no export step; MOTION mode occupies a swapped slot, not a page.
- **Webflow — interactions model** — `distilled 2026-07-27`
  Takeaway: element/page triggers → named reusable timed animations; the timeline's clock can
  be time or an input axis (scroll/mouse progress-mapping).
  Spec-impact: motion IR — the clock as a bindable input axis; trigger vocabulary for MOTION.

## Production-app workspaces: page model (feeds: D24 workspace respec)

- **DaVinci Resolve — page model & panel system** (Blackmagic Design DR18 manual;
  resolve.html) — `distilled 2026-07-27`
  Takeaway: 7 pages (Media / Cut / Edit / Fusion / Color / Fairlight / Deliver), each a
  **complete purpose-built workspace** for one workflow stage. The bottom **page bar**
  switches between them, always visible, icons+lables or icons-only via right-click. Each
  page has a different **interface toolbar** with per-page controls. Panels are
  show/hide-able via the Workspace menu or toolbar toggle buttons; the same panel location
  can swap occupants (e.g. Media Pool ↔ Effects in the upper-left). Panels switch between
  **half-height** and **full-height** via a toolbar button (arrow icon), reclaiming work
  area. The **Fusion page** is the node-graph workspace: Node Editor as the default main
  area, splittable side-by-side with Spline Editor and Keyframes Editor; the Effects
  Library and Inspector collapse to half-height to make room. Workflow fact: the page bar
  is ~32px with icons only — the tool spends 7px per page label. Keyboard shortcuts map
  every page (Shift+1–7 by default). Unused pages can be hidden. Custom layouts can be
  saved as named presets.
  Spec-impact: workspace respec — the D24 Resolve model is the correct structural match:
  bottom rail switching complete purpose-built layouts, not one slot swapping occupants;
  each page gets its own toolbar tuned to the mode; side panels are toggles, never fixed;
  the Fusion page is the template for the Logic page (node graph as the dominant region);
  panel half-height/full-height is the collapse mechanic, not hide/reveal from a menu;
  the page bar is chrome-thin (≤32px).

- **Onlook — visual editor anatomy** (docs.onlook.com "UI Overview", github.com/onlook-dev,
  HN thread 2025-06 "Show HN: Onlook – open-source, visual-first Cursor for designers") —
  `distilled 2026-07-27`
  Takeaway: Onlook's editor is Figma-class layout applied to a live React app: **left layer
  panel** (component hierarchy), **center live preview** (iframe of the running app),
  **right style panel** (Tailwind CSS properties as visual controls — color picker, spacing,
  typography), **top toolbar** (insert, frame presets, device switcher, AI prompt). The
  frame tool drops device presets (phone/tablet/desktop) onto the canvas; edits write back
  to real JSX on disk. The AI chat sits in a bottom-docked panel. Key mechanical insight:
  edits hit the DOM immediately via mutation, then the code diff is computed and written
  back to source — visual-first, code-second. Branching is surfaced as a one-click UI
  action (like Git branches in a dropdown). The editor's layer panel shows the full React
  component tree, not a flat list — a production-app reader. The code panel opens side-
  by-side beside the canvas (not replacing it). Collaborative: multi-user comments,
  version history as snapshots.
  Spec-impact: workspace respec — confirms the D24 structural model (layer tree, live
  canvas, property panel, top toolbar with device frames). Onlook's "side-by-side code"
  validates the split-panel approach. Device frame presets in the toolbar match D24's
  requirement. The edit-writes-to-source mechanic is Onlook-specific (React AST mapping —
  not adopted per D24 amendment, but the *face pattern* of seeing your edits land in real
  source is the scan-test bar).

- **Device frames as the production-app signifier** (synthesis across Figma presets,
  Framer sections, Onlook device toolbar, Resolve's viewer aspect-ratio switching) —
  `distilled 2026-07-27`
  Takeaway: every production design tool uses device frames as the **primary signifier**
  that "you are designing an app, not drawing on a canvas." Figma's Frame tool (F) is the
  most explicit: activating it swaps the property panel to device presets, one click drops
  a named phone/tablet/desktop frame, and the frame name renders on canvas as chrome text.
  The three canonical form factors (phone / tablet / desktop) are universal across the
  class. Framer goes further: a new project opens inside a 1200px desktop frame — no void.
  Onlook surfaces device presets in the top toolbar, and selecting one resizes the preview
  iframe. Common rule: the device frame is always chrome, never content — it clips/scales
  the running app, never modifies it.
  Spec-impact: workspace respec — device frames are the first thing a new creation shows
  (no zero-frame void, per Framer); they live in the toolbar as a preset dropdown, not a
  modal dialog; the frame label on canvas is a Face Law noun ≤32 chars; the three form
  factors (phone/tablet/desktop) are the mandatory set, matching Figma's — presets as
  typed tokens in the IR, an additive enum for future devices.

## Distribution (feeds: D19 DISTRIBUTE, ship)

- **Figma / Framer / Rive — publish surfaces** — `distilled 2026-07-27`
  Takeaway: the class separates view-grade URLs (share/embed/prototype-link) from copy-grade
  URLs (duplicate/fork/remix) from runtime-grade artifacts (published site, .riv). Versioning
  attaches to the publish act, not to saving; Framer pins production while staging tracks
  latest; Rive's community publish exposes source for remix.
  Spec-impact: ship spec — three URL grades; version minted at publish; remix = copy-grade
  URL (already canon: remix is a URL parameter).

## Cross-cutting class invariants (feeds: D19 taxonomy directly)

- **Panel taxonomy & always-live preview** — `distilled 2026-07-27`
  Takeaway: invariant across the class — left structure, center canvas, right inspector,
  bottom/swapped slot for time/logic; the preview is NEVER a modal "run" step — edit and
  result share one screen; dialogs are rare, popovers the norm, true modals only at
  publish/share; chrome vs content rendering split at every scale; named typed connective
  tissue beats spatial mechanisms everywhere it must scale.
  Spec-impact: D19 respec — PROTOTYPE and MOTION are swapped-in slots, not separate pages;
  a separate "Run" page contradicts the class invariant — the artboard is always running;
  DISTRIBUTE is a toolbar verb + popover, not a page.

## Operability & design foundations (feeds: face-law, kid-operability bar D22)

- **Norman — The Design of Everyday Things** — `distilled`
  Takeaway: discoverability, signifiers, feedback, conceptual model, constraints — written as
  scenarios a person can fail, not adjectives.
  Spec-impact: acceptance criteria in face-law and every face review; D22's kid bar.
- **Cooper — About Face · Tidwell — Designing Interfaces · Apple HIG · Tufte** — `queued`
  Takeaway: pending per-volume distillation.
  Spec-impact: face-law density and chrome patterns.
- **Nystrom — Game Programming Patterns · Gregory — Game Engine Architecture** — `distilled`
  Takeaway: one dirty flag, one frame per rAF, retained scene graph submitted to a backend.
  Spec-impact: already law (canon 19 / D7, canvas frame loop).

## Screenshot reference corpus (feeds: D19 visual gates)

- **Banani** (banani.co/references) — `queued` — free, 100+ real app screens, no signup.
  Spec-impact: pattern evidence for DESIGN mode reviews.
- **VP0** (vp0.com) — `queued` — every design has an AI-readable source page.
  Spec-impact: fetchable during teacher sessions; demo-corpus reference for D18 apps.
- **UXArchive · Appshots** — `queued` — flows; motion-first references.
  Spec-impact: PROTOTYPE flow evidence; MOTION references.

## Market convergence (feeds: VALORIC.mdx landscape, ship scope, D23)

- **Foldkit — Elm architecture in TypeScript on Effect** (foldkit.dev, github.com/foldkit,
  Devin Jameson; Effect podcast 2026-07) — `read 2026-07-27`
  Takeaway: one immutable model as a schema, every change through one update fold, effects as
  *returned values* the runtime executes — Elm's discipline ported to TS for npm reach. The
  load-bearing move for Valoric: a built-in MCP endpoint where agents read the current model,
  inspect message history, rewind to past states, and dispatch messages — an LLM proposing
  through a typed channel against a replayable event history. That is Valoric's substrate shape
  (typed fold + ledger + agent-as-proposer), independently rediscovered as a *developer
  framework* — no grammar-as-product, no face, no creation ownership, no billing seam.
  Spec-impact: VALORIC.mdx landscape — nearest substrate neighbor, clock started; ship scope —
  the moat is the executed combination, so no protocol/infra work before the steel thread
  (user-directed 2026-07-27: market filling, do not overbuild).

## Production-app legibility & device frames (feeds: D24 workspace respec)

- **Figma & Sketch — frame presets as a tool mode** (help.figma.com "Frames in Figma Design";
  sketch.com/docs "Frames", "The Inspector") — `distilled 2026-07-27`
  Takeaway: activating the frame tool (`F`) swaps the property panel to a categorized preset
  list (Phone / Tablet / Desktop …); one click drops a correctly sized frame already *named
  after the device*, and that name renders on canvas above the frame — a single noun label
  does the entire "you are designing an iPhone app" signaling. Canonical sizes are Apple
  logical points (iPhone 16 393×852, 16 Pro 402×874, 16 Pro Max 440×956, SE 375×667), not
  marketing pixels.
  Spec-impact: workspace respec — device presets are a mode of the frame tool surfaced in the
  inspector region, never a menu or wizard; the frame's on-canvas label is chrome type, a
  noun ≤32 chars (Face Law-compatible); ship the exact point grid as typed tokens.
- **Framer — breakpoints & minimally styled sections** (framer.com/blog "responsive
  breakpoints"; framer.com/updates "Sections", "Insert Pages") — `distilled 2026-07-27`
  Takeaway: a new project opens *inside* a 1200px desktop page — there is no zero-frame void;
  wireframe starters are "minimally styled" premade sections in the Insert panel (in-canvas,
  keeps panel open, auto-zooms) — pre-decided structure, un-decided skin. Preview disables
  breakpoints wider than the monitor: honest by construction.
  Spec-impact: workspace respec — a new creation pre-places one device frame (no empty void);
  wireframe starters live in an insert surface on the Design page, minimally styled so
  inserting advances the app rather than pasting an aesthetic.
- **Webflow — Layouts tab in the Add panel** (webflow.com/updates "prebuilt layouts";
  university.webflow.com "Starter Library") — `distilled 2026-07-27`
  Takeaway: prebuilt layouts (navbar/hero/gallery/form/footer) are a tab of the Add panel,
  available on every site — the starter affordance is part of the everyday insert surface,
  not a blocking new-file dialog.
  Spec-impact: workspace respec — same home: starters live beside primitive parts in the one
  insert surface.
- **Play & Figma Mirror — preview is frame-granular and platform-true** (TechCrunch on Play,
  2021-11-01; help.figma.com "View prototypes on a mobile device"; Play's "Designing for
  Decisions", archival) — `distilled 2026-07-27`
  Takeaway: Play's canvas was made of real native components — production-true by
  construction; its thesis: a design is "a clockwork tapestry of decisions" and the tool's
  value is the platform judgment it encodes. Figma Mirror's contract: selected frame → phone
  screen, scaled to width, live while edited.
  Spec-impact: workspace respec + ship — the ease-of-use claim is architectural (the tool
  ships sizes/components/constraints so the canvas is production-true); a URL-per-frame web
  preview reproduces Mirror's loop with no native app — rides on canon 18 (every creation a
  live URL).
- **Quantel Paintbox and the 1980s CG pioneers** (Katsafouros, "Ep.2: The pioneers of
  computer graphics — 1980s", youtu.be/hET7R8gJm_c; Inigo Quilez, "Coding a procedural brick
  tower", youtu.be/DAMiS2PGTEE + shadertoy.com/view/33GyRV — both user-supplied direction
  2026-07-27) — `distilled 2026-07-27, VIDEO NOT WATCHED — see caveat`
  Caveat: entries below are drawn from the videos' titles/descriptions plus documented
  history, not from viewing. A scholar pass should watch both and correct this entry; any
  claim here that a spec leans on is provisional until then.
  Takeaway (Quantel): Paintbox (1981) was a dedicated instrument — pen-and-tablet direct
  manipulation, no mouse, purpose-built modal pages, sold to broadcast professionals who
  learned it as a machine rather than browsed it as an app. Its lineage runs Paintbox → Henry
  → Editbox → the broadcast finishing suites DaVinci Resolve descends from: D24's page rail
  and Resolve's page rail are the same idea inherited from the same source, not a borrowing.
  Every pixel on a Paintbox screen was either the work or a control acting on the work; there
  was no chrome that explained itself.
  Takeaway (Quilez / the 80s pioneers): the era's image-making was procedural by necessity —
  no assets, no memory, so structure came from functions (Perlin noise, Blinn's shading,
  SDFs). Quilez's brick tower is that tradition alive: bricks and mortar as pure math, the
  whole image a closed expression with zero stored data.
  Spec-impact: (1) confirms D24's page model at the level of lineage, and sharpens the Face
  Law density rule — "instrument, not page" has an 80s precedent to be judged against, not
  only Figma/Linear; (2) exposes an open gap — VALORIC.mdx §2 and canon 13/21 claim SDF
  worlds, procgen and seeded determinism as the medium's payoff, yet no wave schedules a line
  toward it and `BkCanvas2d` is the only backend that exists. Logged as todo P5 for the
  user's decision: does procedural earn a change, or stay a decade claim?
- **The computer-graphics pioneers series, all episodes — and Honeypot's developer
  documentaries** (Katsafouros, "Ep.4: The pioneers of computer graphics — 2000-2010",
  youtu.be/opWLybjwKSQ, and the full series of which Ep.2 above is one part;
  honeypot.io documentary strand — Vue, React, Node, GraphQL, Ember origin films — both
  user-supplied direction 2026-07-27, raised to *primary* inspiration) —
  `logged 2026-07-27, VIDEO NOT WATCHED — corpus entry only`
  Caveat: this is a corpus registration, not a distillation. No takeaway below is drawn from
  viewing; a scholar pass owns watching the series end to end and Honeypot's films, then
  rewriting this entry. No spec may cite it until that pass lands.
  Why it is corpus: the two strands are the same shape at different scales — the lineage of
  professional creative instruments (Sketchpad → SGI → Photoshop/Maya → the 2000s pipeline),
  and how a serious tool's origin gets told. Valoric claims a place in the first lineage and
  will eventually have to tell the second story.
  Spec-impact: none yet, by construction. Two questions the pass must answer: (1) what did
  each generation's tool make *possible* that the prior could not express — the capability
  test Valoric's waves should be judged against; (2) what did the origin stories share about
  who the first users were, as evidence for the professional-tool bar in CLAUDE.md Face Law.
