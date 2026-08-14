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
- **Nielsen Norman Group — the ten usability heuristics, and NN/g writing on grids,
  whitespace and visual hierarchy** (nngroup.com; user-supplied direction 2026-07-27:
  "good grid design and such like nielsen norman group… brevity and space") —
  `logged 2026-07-27, NOT STUDIED — corpus entry only`
  Caveat: corpus registration; a scholar pass owns the distillation. No spec may cite it
  until that pass lands.
  Why it is corpus: heuristic #1 (visibility of system status) is the D33 cooking-pane law
  stated 30 years earlier; the grid/whitespace writing is the acceptance language for the
  "brevity and space" bar the user set on the face.
  Spec-impact expected: scenario-form acceptance criteria for the D24 scan test, and the
  spacing rationale behind the workbench token scale.
- **Lazarus / Free Pascal (and Delphi before it) — the form-designer lineage**
  (lazarus-ide.org; user-supplied reference 2026-07-27, restating an earlier mention) —
  `logged 2026-07-27, NOT STUDIED — corpus entry only`
  Caveat: corpus registration; a scholar pass owns the distillation. No spec may cite it
  until that pass lands.
  Why it is corpus: the original live component palette + property inspector + WYSIWYG
  design surface — Valoric's pane anatomy, derived in 1995 and still shipping. Also the
  strongest existing proof that one codebase can project native-fidelity UI across
  platforms (LCL widgetsets), which is the cross-platform-day-one claim in tool form.
  Spec-impact expected: reference face for studio/editor pane anatomy — reference only,
  never architecture, same rule as Onlook (D24).

## Extensibility & composition (feeds: D37 cluster law, editor/studio node graph)

- **Grasshopper clusters & user objects — composition vs plugin SDK** (grasshopper3d.com,
  discourse.mcneel.com, mcneel.github.io) — `distilled 2026-07-27`
  Takeaway: a cluster is a saved subgraph with explicit input/output hooks behaving as one
  component; edits propagate to every in-document copy, and a cluster may reference a file on
  disk while keeping an embedded fallback copy so definitions survive the reference breaking.
  Sharing is file-based (`.ghcluster` with author metadata, `.ghuser` dropped into a folder to
  appear in the component tab). The second-language door is the .NET SDK (`.gha`) plus
  in-canvas C#/Python scripts — unsandboxed, full Rhino access, and the source of essentially
  all version-breakage complaints. Ports are typed on both sides of the boundary. Ecosystem
  split: compiled code carries new *primitives* (Kangaroo-class); clusters/user objects carry
  personal and studio-level *reuse*.
  Spec-impact: named-subgraph-as-node suffices for the reuse economy; share-by-reference with
  survive-by-copy is the pattern for remix-URL + ledger snapshot. New primitives — not new
  compositions — are what pulls ecosystems into a second language; typed-FFI must cover
  exactly that gap or the pressure returns (D37).
- **Origami Studio — JavaScript patch and patch components** (origami.design) —
  `distilled 2026-07-27`
  Takeaway: the JS escape hatch is one patch with declared typed inputs/outputs on Hermes —
  no modules, no libraries, no resource-backed types; logic only, inside the graph's type
  system. Patch components encapsulate subgraphs "similar to functions"; a JS patch inside a
  component stays single-sourced, but a duplicated standalone JS patch deep-copies its script
  and silently forks. No typed registry or store for user patches — sharing is paste-level.
  Spec-impact: even a deliberately crippled second language exists because some logic is
  miserable as nodes — Valoric's answer is that such logic is a typed node in the grammar,
  never a JS string. The deep-copy fork is the argument for ledger-named subgraphs: identity
  in a registry, never identity by paste (D37).
- **Figma plugin API — QuickJS sandbox, document-scoped surface** (figma.com/blog,
  developers.figma.com, macwright.com) — `distilled 2026-07-27`
  Takeaway: plugin logic runs in a QuickJS VM compiled to WASM; Figma's first Realms shim
  sandbox was abandoned after a confused-deputy vulnerability (one shared JS VM), and QuickJS
  makes host/guest confusion structurally impossible. The sandbox has no DOM, no network, no
  timers — its only capability is the `figma.*` API over the open document; UI lives in a
  null-origin iframe talking by message passing. Authority is document-scoped because it
  derives entirely from "user opened this file and ran you."
  Spec-impact: strongest precedent for external code touching only a typed, capability-scoped
  surface — and evidence that retrofitting a sandbox under an untyped language is a security
  treadmill. The closed algebra dodges the treadmill: no guest language in the document,
  typed-FFI entries as the sole registered capability grants (D37, canon 19).
- **Blender — geometry node groups vs Python add-ons** (docs.blender.org,
  developer.blender.org, extensions.blender.org) — `distilled 2026-07-27`
  Takeaway: a node group is a named subgraph with a typed interface panel (sockets with
  types, defaults, ranges); since 4.0 a group marked as an asset surfaces directly in the
  Add Modifier and tool menus — a user-built node becomes chrome-indistinguishable from a
  builtin, shared as a `.blend` asset library with zero code. Python `bpy` is unsandboxed
  (whole app, filesystem, network), which is why the extensions store needs review and API
  churn breaks add-ons every release. Non-programmers extend almost exclusively via
  node-group assets (the Gumroad/BlenderMarket geometry-node economy is asset files, not
  code); NodeToPython existing as a *converter* shows composition is the native authoring
  layer and code the packaging afterthought.
  Spec-impact: direct validation of D37 — typed-socket subgraphs promoted to first-class
  menu citizens is exactly "named IR subgraph in the ledger," and it demonstrably carries the
  non-programmer economy. The unsandboxed-`bpy` review/breakage burden is the cost Valoric
  refuses by having no add-on tier at all.

## Keyboard-first & command surfaces (feeds: D38, workspace/editor keymap law)

- **which-key.nvim — reachable-bindings overlay on a held prefix** (github.com/folke,
  neovim.io) — `distilled 2026-07-27`
  Takeaway: Neovim keeps mappings in a trie keyed by keystroke sequence; on an ambiguous
  prefix the editor waits (`timeoutlen`), and which-key renders every reachable continuation
  as `key → description`, grouped by named prefixes. The overlay is a pure projection of the
  live keymap — nothing registered twice, so a rebind updates the popup for free; fast users
  never see it, hesitant users get the full set. Rebinding is safe only when the mapping
  target is a named command; raw key-sequence targets cascade on remap.
  Spec-impact: the discoverability overlay is a query over the command registry filtered by
  typed prefix — derived, never authored; a keymap row binds a chord to a command id, never
  to another chord, so rebinding cannot cascade (D38).
- **Spacemacs — mnemonic leader hierarchy and transient states** (spacemacs.org) —
  `distilled 2026-07-27`
  Takeaway: one leader key, second key a mnemonic namespace (`f` file, `b` buffer, `w`
  window), third the verb — the keymap reads as a spoken sentence and is self-teaching via
  the which-key buffer. Continuous operations (resize, zoom) use transient states: single
  keys repeat until exit, with an on-screen legend. The hierarchy scales because namespaces
  stay stable as leaves grow.
  Spec-impact: command ids are hierarchical (`file.find`, `view.zoom`) so leader tree,
  palette grouping, and menu structure are one tree rendered thrice; nudge/zoom get
  transient-state semantics, not one-shot bindings (D38).
- **Alfred / Raycast — palette anatomy, typed extension manifests** (alfredapp.com,
  developers.raycast.com) — `distilled 2026-07-27`
  Takeaway: one text field fuzzy-matching named actions; Alfred frecency-ranks so learned
  abbreviations win. Grammar is verb-first with arguments after the verb; Raycast's manifest
  declares commands (name, mode, typed arguments) and *generates TypeScript types from the
  manifest*, so command surface and implementation cannot drift. Palette-first beats
  menu-diving: recall of a name is O(1) typing vs spatial search, and one surface exposes
  the whole command set including the unbound long tail.
  Spec-impact: the palette is fuzzy match + frecency over registry entries with typed
  arguments declared per command — manifest-generates-types is exactly IR-shaped; every
  command is palette-reachable even when unbound (D38).
- **⌘-number conventions in pro macOS tools** (blackmagicdesign.com, help.figma.com,
  developer.apple.com) — `distilled 2026-07-27`
  Takeaway: three stable layers — `⌘1–9` selects tabs/views/navigators (macOS system
  convention; Xcode navigators); Resolve switches pages on `Shift+1–8`, leaving `⌘` free;
  single unmodified letters are canvas tools when the artboard has focus (Figma `V/K/R/T`,
  Resolve `A/T/B`). `⌘0` is reset/show (Xcode toggles navigator; Figma `⇧0` = zoom 100%).
  Spec-impact: default keymap ships the conventions users arrive with — `⌘1–9` page/pane
  switching, bare letters as tools gated on artboard focus — and the ledger may rebind them
  (D38, D24 rail).
- **VS Code — command IDs as the contract, when-clause contexts** (code.visualstudio.com) —
  `distilled 2026-07-27`
  Takeaway: every action is a stable string id; keybindings are data rows
  `{key, command, when, args}` — the id is the contract shared by menus, palette, bindings,
  and `executeCommand`. `when` is a boolean expression over continuously-set context keys
  (`editorTextFocus`, `inDebugMode`), so one physical key safely means different commands in
  different surfaces; `-command` rows subtract defaults without editing them; conflicts are
  detected mechanically because bindings are data.
  Spec-impact: keymap ledger rows are exactly `{chord, command, when}` over
  registry-published context keys (selection kind, focused surface); user rebinds are
  additive/subtractive rows layered over defaults, never edits to them (D38).

## Blocks, instruments & layout (feeds: D40 block law, D41 demo corpus, workspace margins)

- **Notion — block as the universal data type** (notion.com/blog) — `distilled 2026-07-27`
  Takeaway: one record shape carries the product: `{id, type, properties, content, parent}` —
  `properties` a typed attribute bag rendered per `type`, `content` ordered child ids,
  `parent` owning permission inheritance. Pages are blocks, so document, database row, and
  paragraph are one storage type; changing `type` reinterprets the same properties rather
  than migrating. Buys: every operation (move, indent, drag, share, sync, undo) is one
  generic op on one shape. Costs: per-type invariants live in application code, not the
  schema, and every read is a recursive tree walk — at 200B+ blocks this forced sharded
  Postgres and heavy caching.
  Spec-impact: direct precedent for D40 — one typed record, chrome and content included;
  Valoric's typed IR enforces per-kind invariants in the compiler where Notion pays in app
  code.
- **TouchDesigner — operator families, everything-visible dataflow** (docs.derivative.ca) —
  `distilled 2026-07-27`
  Takeaway: six operator families partitioned by data type (TOP textures / CHOP channels /
  SOP geometry / DAT tables / MAT materials / COMP containers) with explicit conversion
  operators between families; every intermediate value inspectable live in-node at frame
  rate; the network is the UI, cooking per-frame on a pull-based dirty graph — editing while
  running is the only mode, there is no run button. The `.toe` file is the instrument,
  accreted over years, performable live; COMPs package sub-networks with custom parameter
  pages. Typed wires make wrong compositions unconnectable, so exploration is safe at show
  time.
  Spec-impact: families = block kinds with typed ports (D40/D37); demo corpus law (D41) —
  day-one examples must be instruments (audio-reactive visual, camera-in chain) running live
  while edited, first frame printed.
- **Max/MSP — patcher liveness, the patch as artifact** (cycling74.com) —
  `distilled 2026-07-27`
  Takeaway: two schedulers in one canvas — control messages (hot/cold inlets, right-to-left
  order) and `~` signal objects compiled into a DSP chain at audio rate; locked/unlocked is
  the sole mode switch and audio never stops while patching. `.maxpat` is plain JSON —
  diffable, shareable, the unit of a forty-year community economy; abstractions loaded by
  filename give composition without a package manager.
  Spec-impact: the artifact users trade must be the readable source (the IR/ledger), and
  edits never interrupt the running loop — liveness is the retention moat (D41, canon 17).
- **Ableton Live — session/arrangement duality, device chains** (ableton.com) —
  `distilled 2026-07-27`
  Takeaway: two views over one set — Session (non-linear clip grid, launched live) and
  Arrangement (linear timeline); recording Session into Arrangement bridges improvisation to
  composition on the same data. Device chains compose by containment; Racks map many internal
  parameters to eight macro knobs — abstraction with no code. Max for Live embeds the
  extensibility seam *inside* the device chain, so third-party depth accrues to the host.
  Spec-impact: a rack = a block containing blocks with promoted parameters (D40, D37
  clusters); the improvisation surface and the document as two renderings of one ledger;
  the extension seam lives inside the block, not beside the app.
- **Müller-Brockmann — grid systems as compositional law** (*Grid Systems in Graphic
  Design*, 1981) — `distilled 2026-07-27`
  Takeaway: a page reads as composed when every element sits on one modular grid — a type
  area placed asymmetrically by deliberate margin ratios (canons run narrow inner/top, wide
  outer/bottom, 2:3:4:6-family; equal margins read as default), columns *and* rows of
  modules with constant gutters, every vertical dimension derived from the baseline unit.
  The editorial register is fewer, larger modules with generous margins; density comes from
  subdividing the field, never from shrinking margins. Screen translation: 12-column region
  grid + 8px unit + baseline rhythm, three commensurable scales.
  Spec-impact: the D40 editorial-margin law becomes derived token values (margin ratios +
  module counts off one baseline unit) in `ds/tokens.json` — gate-checkable, not hand-picked
  paddings.
- **Expo / React Native — what "instant load, one binary" beats** (reactnative.dev,
  expo.dev) — `distilled 2026-07-27`
  Takeaway: even post-bridge the architecture is a federation — Hermes bytecode over JSI to
  a C++ shadow tree (Yoga, flexbox-only: no grid, no baseline) to per-platform native views;
  three trees reconciled per frame; startup pays engine init + bundle load + module
  registration. The DX is service-shaped: EAS builds binaries, EAS Update ships OTA JS
  patches (an admission the binary is not the unit of iteration); ejecting forfeits the DX.
  Concretely beatable: cold-start vs a native binary's first frame, per-frame loops crossing
  the JS↔native boundary, layout expressiveness, zero-service builds.
  Spec-impact: D41 positioning names measurable wins — first-frame time vs Hermes cold
  start, frame loop entirely compiled, grid/baseline layout, no EAS-shaped service
  dependency. The comparison enters marketing only as a gate result.

## Agentic grounding & ontologies (feeds: D56 research bet, D49 prompt-context law, canon 15 gates)

- **Coyle — Why Agentic Systems Need Ontologies (AI Engineer talk)** (ai.engineer;
  summary via finance.biggo.com/podcast/90b45a514ce2c438) — `distilled 2026-07-27`
  Takeaway: tool-calling loops make agents Turing-complete and therefore unsafe without
  guardrails (infinite loops, semantic drift, runaway token cost). Proposed architecture is
  two gates: Pydantic validates *syntactic* type shape at the door; an ontology reasoner
  (RDFS/OWL over a knowledge graph) enforces *semantic* domain constraints at the ledger —
  functional properties (single-valued: `hasRefundStatus` prevents double refunds), disjoint
  classes (Customer ⟂ SupportRep prevents role confusion), enumeration constraints (no
  "probably shipped"), identity inference. Quote: "catch type errors at the door, catch
  semantic errors at the ledger."
  Spec-impact: independent convergence on canon 15's two gates — schema parse = the door,
  graph type-check = the reasoner — with Valoric's closed algebra doing statically what
  OWL does at runtime. Steal the *constraint taxonomy* as named lint-rule classes in
  `validate()`: functional (one-writer-per-slot, already law), disjointness, closed
  enumeration (D52), identity. Confirms D56's claim is live in the field discourse — and
  that the field reaches for bolt-on reasoners where Valoric makes the constraints
  unrepresentable instead.
- **Eifrem — Thinner Agents on a Smarter Substrate (GraphSummit 2026-07-22)** (neo4j.com;
  summary via finance.biggo.com/podcast/d08203aa59cea9c6) — `distilled 2026-07-27`
  Takeaway: enterprises scale agents by moving from *thick* agents (each hand-wiring its
  data sources and tools) to *thin* agents over a shared ontology-based semantic layer —
  the intelligence migrates from the agent into the substrate it stands on.
  Spec-impact: Valoric's IR + ledger *is* the semantic layer; D49's prompt-context law
  (golem context = fold over the ledger, never a stateless template) is the thin-agent
  pattern stated as law. Positioning line for D41/D51: competitors ship thick agents over
  strings; Valoric ships a thin proposer over a typed substrate — the moat is the layer,
  not the agent.
- **AgentO — an ontology for agentic AI systems** (agentic-patterns.github.io;
  link.springer.com/chapter/10.1007/978-3-032-25159-6_16) — `distilled 2026-07-27`
  Takeaway: OWL/RDF ontology formalizing agents, tasks, workflows, tools, goals, and
  resource dependencies; instantiated as a knowledge graph of 66 agentic workflow patterns
  extracted from four major frameworks — agentic orchestration itself shown to be a closed,
  enumerable vocabulary.
  Spec-impact: D52 applied to the factory — the loop's own roles, gates, and unit states
  are a closed typed set, so the night-run orchestration is IR-shaped data too (tasks/state
  as typed events, not ad-hoc JSON); a candidate vocabulary check when the factory records
  harden.

## Engine-scale project structure (feeds: tooling law, D45 perf law, D53 lexicon, D54 walls, D55 loadables, night factory)

### Layering & modules

- **Runtime Engine Architecture — Gregory's strict layer stack** (gameenginebook.com,
  alain.xyz) — `distilled 2026-07-27`
  Takeaway: Gregory's *Game Engine Architecture* (3rd ed., the field's de-facto standard)
  organizes every runtime engine as one vertical stack — Core Systems (allocators, math,
  containers, asserts) → Resource Manager → peer subsystems (renderer, physics, HID, audio,
  profiling) → Scene Graph → Gameplay Foundation → game-specific code on top (layer list
  from the book, unverified via fetch). The one hard rule: an upper layer may depend on any
  lower layer, a lower layer never knows an upper one exists; circular dependencies between
  layers are architecture rot because they make layers untestable and un-replaceable in
  isolation. A deliberately thin platform-independence layer wraps OS/SDK APIs once so
  everything above it is platform-free. Core Systems sit below every visible subsystem
  precisely so renderer, physics, and audio share them without sharing each other.
  Spec-impact: name Valoric's layers explicitly (IR/eval below ledger below scene graph
  below chrome) and make the dependency direction a lintable gate — `kernel/` may never
  import from `ui/` or `ds/`; the ~8k kernel is Gregory's Core-Systems band, and everything
  above it enters as a loadable.
- **Doom 3 source — id's shipped module layout and its cost in lines** (fabiensanglard.net,
  github.com/id-Software/DOOM-3) — `distilled 2026-07-27`
  Takeaway: shipped idTech4 is 601,047 LOC across 1,481 files under one `neo/` tree with
  flat, single-word module folders: `idlib`, `framework`, `renderer`, `sound`, `cm`,
  `game`, `sys`, `tools`, `ui`. Templates appear only in `idlib` — "never seen in upper
  levels." The executable and gameplay split at a hard boundary: `doom3.exe` dynamically
  loads `gamex86.dll`, exchanging subsystem pointers through a single `GetGameAPI()` — one
  function is the entire engine/game contract. Fixed 60Hz main loop, one async thread for
  sound/input; Sanglard's review calls it "the best code release from id Software."
  Spec-impact: flat single-word module folders (D53) match shipped-engine practice, and
  even a "small" AAA engine is 75× the 8k kernel budget — the budget holds only if
  everything id keeps in-tree (renderer, tools, gameplay) goes through the loadable
  registry. `GetGameAPI()` argues for one narrow typed seam between kernel and every
  loadable, not per-loadable interfaces.
- **Unreal modules — dependencies as declared data, headers as visibility**
  (dev.epicgames.com) — `distilled 2026-07-27`
  Takeaway: every Unreal module is a folder with a `[Name].Build.cs` declaring
  `PublicDependencyModuleNames` (dependency's types appear in your public headers —
  transitively leaks to consumers) vs `PrivateDependencyModuleNames` (used only in `.cpp`;
  docs prefer private plus forward declarations for compile time). Visibility is enforced
  by folder layout: `Public/` headers are importable by dependents, `Private/` is
  mechanically unreachable — a filesystem rule, not a language access specifier. The build
  tool derives the compilation graph from these declarations; plugins are structurally
  identical to engine modules, so extension code obeys the same law as core code.
  Spec-impact: dependency edges should be declared data the build reads (state = data,
  applied to the module graph); `tasks/verify_layout.sh` is the home for a public/private
  rule — which kernel types a loadable may see is a manifest declaration, checkable by grep.
- **Godot servers — the scene tree is an optional frontend over command-based servers**
  (docs.godotengine.org) — `distilled 2026-07-27`
  Takeaway: Godot splits into four servers (Rendering, Physics2D/3D, Audio) that do all
  real work; the node/scene system is a convenience wrapper translating high-level
  constructs into server calls — the docs state "the whole scene system is optional."
  Server resources are addressed by RIDs: opaque handles, no reference counting, ownership
  one-directional. Servers run asynchronously; the documented discipline is command-only
  traffic — any call that *returns* a value stalls the pipeline and "severely decreases
  performance," so writes are fire-and-forget and reads the exception. Users needing tens
  of thousands of instances bypass the tree and talk RIDs directly; the engine stays
  correct either way.
  Spec-impact: the scene/chrome split (canon 19/D7) with a stronger claim — the retained
  scene graph should be a command stream keyed by opaque handles, reads deliberately rare,
  and the chrome layer *removable*: if kernel + backend cannot render a project with the
  chrome deleted, the layering is fake.

### Content as data (feeds D55 directly)

- **Type Object & Prototype — types as data, delegation over subclassing** (Nystrom,
  gameprogrammingpatterns.com) — `distilled 2026-07-27`
  Takeaway: Type Object collapses a subclass-per-kind hierarchy into one generic class
  holding a reference to a `Breed` record carrying everything shared by that kind — a
  "type" is a runtime value, not a compiled class. Breeds load from data files with single
  inheritance via a `parent` field resolved by **copy-down delegation** — attributes
  flatten at construction, not per-lookup, so the hot path pays nothing. New kinds ship
  without recompiling; the chapter frames DLC-with-new-breeds as the payoff. The Prototype
  chapter's data-modeling section is the authoring complement: records carry a `prototype`
  field, failed lookups delegate upward, so a goblin wizard is the grunt plus `spells`.
  Net rule: a small generic runtime plus a lightweight type system over data records;
  designers author deltas, not duplicates.
  Spec-impact: archetypes as typed registry records with a parent field and copy-down
  resolution at load — kernel stays generic, the loadable defines the kind; delegation
  composes naturally with state = fold(ledger).
- **Asset databases — GUID identity, meta files, registries that never load the asset**
  (docs.unity3d.com, dev.epicgames.com) — `distilled 2026-07-27`
  Takeaway: Unity mints every asset a unique ID in a sidecar `.meta`; all cross-asset
  references bind to the ID, never the path, so renames survive — but losing the `.meta`
  severs identity and every inbound reference breaks. Source files are never consumed
  directly: import produces processed artifacts (Gregory's asset-conditioning pipeline:
  authored source → offline import → platform-optimized runtime format). Unreal's Asset
  Registry is the query layer over the same idea — it scans asset headers asynchronously
  without loading them, indexing path/class/searchable tags, kept live by delegates.
  Invariant across both: identity is a stable ID minted at import, references bind to IDs,
  and a queryable metadata registry exists separately from the heavyweight bytes.
  Spec-impact: typed asset nodes get ledger-minted IDs at import, all references by ID —
  the ledger is the `.meta` system with none of its fragility, since identity lives in the
  append-only record, not a deletable sidecar. Registry queries (kind, tags) must answer
  from node metadata without touching the referenced bytes.
- **Hot reload split — data reimports live, code patches under constraint**
  (docs.unity3d.com, dev.epicgames.com) — `distilled 2026-07-27`
  Takeaway: the industry reloads data and code by different mechanisms with different
  rules. Unity's data path diffs the asset tree and re-cooks exactly what its tracked
  dependencies (importer version, shader refs, prefab relationships) say is reached.
  Unreal's Live Coding patches recompiled C++ into the running process: value/function-body
  tweaks apply directly, but structural changes force reinstancing of every live object,
  and stale pointers crash the editor. Lesson: data reload is routine and
  dependency-driven; code reload is exceptional, constrained, and state migration is the
  hard part.
  Spec-impact: Valoric wins this trade by construction — loadables are data, so hot reload
  is re-appending a record and re-deriving state, never binary patching. The real
  requirement is Unity's dependency tracking: the IR graph must answer "what does this
  loadable's change reach" so one reload re-derives exactly the affected projections.
- **Content as override-able records — Factorio's data stage, Creation Engine plugins**
  (lua-api.factorio.com; ESM details from memory, unverified) — `distilled 2026-07-27`
  Takeaway: Factorio's engine consumes no gameplay code at content-definition time — every
  mod runs three sandboxed Lua phases (`data`, `data-updates`, `data-final-fixes`) in
  deterministic load order, writing plain tables into a shared `data.raw`; the three-phase
  split lets mods patch each other without dependency knots. When the stage ends **the Lua
  state is discarded entirely**: the engine validates each table against its prototype
  schema (missing required field = error, unknown fields ignored, defaults filled) and
  constructs the real prototypes. Skyrim's ESM/ESP plugins are the same shape in binary:
  typed records keyed by FormIDs, later plugin with the same ID wholly replaces the
  master's record (unverified, from memory). Both prove at shipped scale: fixed engine +
  schema-validated, deterministically-ordered, override-by-ID content records = third
  parties ship whole games of content with zero engine changes.
  Spec-impact: the loadable registry adopts two rules — schema validation at registration
  (refusal at load, not crash at use) and deterministic override-by-ID ordering, which the
  ledger already gives as last-write-wins in the fold. Factorio's discard-the-authoring-
  state move is the grammar-decides stance shipped: authoring machinery proposes tables,
  the typed IR is all that survives.

### Determinism, testing & the build farm

- **Chronobreak — LoL's deterministic server replay as a regression instrument**
  (technology.riotgames.com) — `distilled 2026-07-27`
  Takeaway: Riot made the game server deterministic (~a year of work; the biggest obstacle
  was six clock APIs, collapsed into one) so a recorded network session replays to exact
  server state. Divergence detection deliberately rejects memory checksums for
  **hierarchical key-value logging of game state per frame**, written differentially — a
  diff between runs both proves divergence and *locates* it in the state tree. Their farm
  replays 2,000–3,000 real games per day to catch nondeterminism before live; a
  1-in-5,000-games divergence (uninitialized float) was isolated by binary-search
  instrumentation over ~580k call sites in ~20 replay iterations.
  Spec-impact: the ledger *is* the recorded session — replaying real ledgers against every
  build is the regression farm, a standing gate, not a debug tool. When the cross-target
  hash gate fails, structured per-field state logging localizes; the hash only detects.
- **Factorio — deterministic lockstep, desync reports, heavy mode** (factorio.com FFF #62,
  #186, #188, #366) — `distilled 2026-07-27`
  Takeaway: multiplayer sends only inputs; every peer simulates every tick identically, so
  any nondeterminism surfaces as a desync — and a cheating client desyncs itself rather
  than corrupting others. On desync the game auto-writes a report zip: desynced client's
  save + server's reference save + log; debugging is diffing serialized states. **Heavy
  mode** saves and reloads *every tick* and compares state before/after, catching state
  that isn't round-trip-stable through serialization. The test server runs the suite 24/7
  and emails the developers on the latest commits when it breaks; daily test releases
  across all OS/config combinations had caught 8 desync bugs pre-release by 0.11.4.
  Spec-impact: the byte-identical C++/JS hash is Valoric's desync check — on mismatch,
  dump both targets' serialized state so the gate localizes, not just fails. A heavy-mode
  gate (serialize → deserialize → re-hash every N ledger events) proves fold-state
  survives round-trips, which the hash gate alone does not.
- **Sea of Thieves — automated testing as the release mechanism** (gdcvault.com GDC 2019/
  2021, gamedeveloper.com) — `distilled 2026-07-27`
  Takeaway: Rare built automated testing in from inception and shipped **weekly releases
  with a tiny manual QA team** — continuous delivery for live AAA, gated entirely on the
  suite staying green. The framework's core design goal was lowering the cost of *writing*
  tests so every developer writes them as day-to-day work. The stated hard problem is
  keeping tests reliable on an evolving game, because a flaky suite destroys the gate's
  authority. Industry norm alongside: nightly builds plus boot-and-play smoke tests on
  every change, and whoever broke the build fixes or reverts within the hour.
  Spec-impact: night.sh is already the autobuilder; the missing disciplines are the smoke
  tier (does the built product boot and render frame one — cheap, per unit, fails the
  unit) and the flakiness law: an intermittently-failing gate is itself a defect to fix
  immediately, or agents learn to ignore red.
- **Performance budgets as CI gates — per-system ms caps that fail the build**
  (dev.epicgames.com, unity.com; synthesis, specific numbers unverified) — `distilled 2026-07-27`
  Takeaway: the shipped-studio pattern treats the 16.67ms frame as an allocated ledger —
  each system gets an explicit ms slice, and automated perf tests on fixed scenes assert
  the slices in CI, failing the build and tagging the offending changelist with an
  annotated profile. Known false-positive source is machine variance, so mature setups pin
  dedicated perf hardware, use percentiles over means, and require explicit justified
  overrides rather than silently widening budgets. Riot's replay farm doubles as the
  instrument: deterministic playback makes before/after perf comparison noise-free because
  the workload is bit-identical.
  Spec-impact: first-frame and pulse-p99 gates are already this pattern; upgrades are
  pinning the measurement environment, asserting percentiles against fixed replayed
  ledgers so the workload is deterministic, and requiring a recorded decision — never a
  silent edit — to raise a budget.

### Small-team scope discipline (feeds D54 walls, garden math)

- **Hades — <20 people, monthly milestones with code lockdown** (gamedeveloper.com) —
  `distilled 2026-07-27`
  Takeaway: Supergiant replaced 2.5–3-month milestones with a strict monthly cadence, each
  month phased: early phase permits major code changes, middle phase is **code lockdown**
  where only data-driven adjustments continue, late phase is testing/polish only. The
  cadence is a hard wall — whatever isn't ready ships in a later update, which made ~1.5
  years of continuous Early Access sustainable for a tiny team. They cut platforms rather
  than dilute cadence; project selection is scoped by "the overlap of preoccupations on
  the team"; roles are one-owner (Kasavin all narrative, Zee all art, Korb all audio) —
  no committees, no handoffs.
  Spec-impact: waves get an explicit lockdown phase — the last portion of every two-day
  wall is data/gate/polish only, never new fronts. Cutting a target to protect cadence is
  the Supergiant move; the wall prices what gets attempted, exactly as D54 states.
- **Semantic compression — Muratori/Blow on writing only what the game needs**
  (caseymuratori.com) — `distilled 2026-07-27`
  Takeaway: Muratori's method (developed on The Witness's UI code) is anti-architecture:
  "make your code usable before you try to make it reusable" — write the concrete case
  first, extract shared structure only after the pattern exists at least twice; abstraction
  designed before two real instances is where wrong generality enters. His Witness refactor
  shows architecture *emerging* from compression of working duplicated code. Blow's
  position at system scale: big engines "try to be everything for everybody"; The
  Witness's custom engine (~7 people, ~8 years) is scoped to exactly one game's needs,
  anything speculative refused.
  Spec-impact: the ≤8k kernel law is semantic compression at engine scale — the kernel
  holds only what the product has needed twice, never a facility for a future loadable.
  Enforceable wave rule: no abstraction (registry entry, helper, generic node kind) lands
  before its second concrete use exists in the tree.
- **Stardew Valley — one mind, 4.5 years, everything rewritten** (gamedeveloper.com,
  pcgamer.com) — `distilled 2026-07-27`
  Takeaway: Barone built it alone over ~4.5 years at ~10 hours/day, every role in one head
  — the game's coherence is a direct product of zero coordination cost and one taste
  applied uniformly. The stack was deliberately boring (C#, XNA, xTile) so the game, not
  the platform, absorbed all effort. He "redid pretty much everything multiple times" as
  skill grew — the project survived the restart loop only because the target (a Harvest
  Moon-shaped game) was fixed and legible, so rewrites converged instead of wandering.
  RollerCoaster Tycoon (~99% solo, ~2 years) and Dwarf Fortress (two brothers, 20+ years)
  share the shape: one mind, one fixed conceptual model, tiny trusted stack (unverified,
  from memory).
  Spec-impact: the one-mind constraint is a feature — the kernel cap and the ~100-word
  lexicon (D53) keep the project holdable in one head, the precondition every solo
  engine-scale ship shares. Rewrites are survivable only against a fixed target: laws
  locked before agents burn spend, or rewriting becomes wandering.
- **Finishing a Game — the two death loops and their structural prevention** (derekyu.com,
  makegames.tumblr.com) — `distilled 2026-07-27`
  Takeaway: Yu names the two killers: the *loop of restarting* (skills improve, early work
  looks inadequate, developer remakes it forever) and the *loop of polishing* (polish is
  unbounded, so near the end it becomes a hiding place from shipping). Prevention is
  structural, not motivational: scope the next project by the size of the last one
  *finished*; build the whole game playable end-to-end as a rough draft before refining
  any section; when behind, identify the core mechanic and cut everything else; save
  polish for a bounded final phase and expect "the last 10 percent is really 90 percent."
  If a project dies, scale the next one *down* — finishing is a trained skill with its own
  ladder.
  Spec-impact: the steel thread is Yu's draft-first mandate — a full end-to-end path
  (parse → eval → render → ship) before any subsystem is deepened; M14/1.0.0 stays defined
  that way. D44 plus the two-day wall is the built-in defense against both death loops;
  when a wave overruns, the law is *cut to the core mechanic*, never extend the wall.

## The intent continuum (feeds: D81 interview, D86 nLPCLI, `grain`, golem surface)

Scholar pass 2026-07-30, user-directed: *"kittl … hasn't the one progressive continuum user
generative pattern … the standards of the generative ui commerce interface … has been not
finished."* The claim is checkable and it holds — but not because the field lacks the pattern.
**The pattern is thirty years of published HCI; no shipped generative tool implements it.**
Every entry below is a mechanism the incumbents' prompt-box surface violates.

- **Kittl — the shipped generative surface, measured from one screenshot**
  (app.kittl.com, user screenshot 2026-07-30) — `distilled 2026-07-30`
  Takeaway: five discontinuities, each visible without using the product. (1) **Two languages,
  two surfaces** — a chat box floats over the artboard, detached from the selection it acts on;
  language and manipulation share an artifact but not an instrument. (2) **Intent is a dead
  record** — the right panel's `Prompt Details` is a truncated frozen string behind a `More`
  link; the sentence that produced the art cannot be edited, re-run, or re-scoped. (3) **A
  modal wait** — a `Thinking…` pill replaces feedback for the duration; object constancy breaks
  between ask and answer. (4) **The result is a leaf** — generation returns raster pixels, so
  refinement means re-prompting from zero rather than adjusting what exists; the AI verbs
  (`Remove BG`, `Remix`, `Generate Video`, `8 more`) are one-shot commands on an opaque blob,
  eight of them already hidden. (5) **History is a rollback list** — undo/redo plus a history
  icon, no branch, no addressable point to re-ask from.
  Spec-impact: these five are the acceptance scenarios for `grain` inverted — each must fail to
  reproduce in Valoric, and each is gate-checkable (one op stream, editable intent op, no
  spinner state, generated nodes carry grips, fork-from-any-version).

- **Beaudouin-Lafon — Instrumental Interaction** (CHI 2000) — `distilled 2026-07-30`
  Takeaway: interaction decomposes into **domain objects** and **instruments** — a mediator with
  its own reification, degree of indirection, integration and compatibility. Power comes from
  instruments being first-class and few, applied polymorphically across objects, not from one
  command per capability. An instrument is judged by three measurable properties, so
  "is this control good" becomes arithmetic rather than taste.
  Spec-impact: the language line is **an instrument**, not a panel — the same instrument the
  drag handle is, differing only in indirection. Directly grounds D40 (one block library, many
  placements) and forbids a second, chat-shaped interaction model bolted beside the canvas.

- **Mackay & Beaudouin-Lafon — Interaction Substrates: Combining Power and Simplicity**
  (CHI 2025, HAL hal-05058495) — `distilled 2026-07-30`
  Takeaway: today's GUIs are *simple but limited* or *powerful but complex*; substrates —
  "places for interaction" that structure data, enforce user-defined constraints among objects,
  and manage dependencies with other substrates — are the proposed exit. Two principles are
  added to instrumental interaction: **Adjustment** (tune/tweak a relationship in place) and
  **Specialization** (curry a general instrument into a specific one; abstract a relationship
  into a reusable template).
  Spec-impact: Valoric's thesis published by someone else, in HCI vocabulary — the substrate
  claim (§2 shapeless water) is now citable rather than invented. Specialization is precisely
  D37's cluster law (a named IR subgraph is a curried instrument); Adjustment is the reason an
  intent op must stay editable in place rather than being consumed on submit.

- **Horvitz — Principles of Mixed-Initiative User Interfaces** (CHI 1999) —
  `distilled 2026-07-30`
  Takeaway: twelve principles for coupling automation to direct manipulation. The load-bearing
  ones here: consider the **uncertainty** about the user's goal rather than acting as if certain;
  **scope the precision of the service to match that uncertainty**; **minimize the cost of poor
  guesses** about action and timing; allow **efficient direct invocation and termination**;
  maintain a **working memory of recent interactions**; use dialog only to resolve uncertainty
  that matters. A system confident enough to act fully, and wrong, is worse than one that
  proposes at the grain it can defend.
  Spec-impact: "scope precision to uncertainty" is the **grain dial** stated as a principle —
  the model proposes at property grain when it is sure of the property and at document grain
  when it is not. "Minimize cost of poor guesses" is Valoric's billing law arriving from the
  1999 literature: a refused proposal costs the user nothing.

- **Tanimoto — A Perspective on the Evolution of Live Programming** (2013; four levels 1990)
  — `distilled 2026-07-30`
  Takeaway: six liveness levels — (1) informative, (2) informative+executable, (3) edit-triggered
  re-execution, (4) **live** (the running program continuously reflects the notation, feedback
  immediate), (5) **tactically predictive** (the environment infers future behaviours and the
  programmer selects among them), (6) **strategically predictive** (large-scale functionality
  inferred). The levels are a ladder, not a taxonomy: 5 and 6 are only coherent *on top of* 4.
  Spec-impact: the field's own name for the continuum the user says is missing. Incumbents ship
  level 6 (a whole app inferred) standing on level 2 (regenerate and reload) — which is exactly
  why an edit risks the last feature. Valoric holds level 4 already (`canvas_live`: a counter
  presses to 3 with document bytes unchanged), so the golem is level 5 *on a live substrate*.
  Acceptance line for `grain`: no proposal may leave the artifact non-live while it is pending.

- **Heer, Hellerstein & Kandel — Predictive Interaction for Data Transformation**
  (CIDR 2015; shipped as Trifacta/Wrangler) — `distilled 2026-07-30`
  Takeaway: the user supplies **guides** (a selection, a highlight — cheap, low-precision), the
  system infers a *ranked set of typed transforms*, each **previewed on the real artifact**, and
  the user picks or edits the inferred program. Specification burden moves to the algorithm;
  judgment and expressive power stay with the user. Field-reported order-of-magnitude gains,
  and non-technical users wrangling their own data.
  Spec-impact: the shipped, commercially validated shape of propose/dispose, ten years before
  the prompt box — and it is *selection-scoped*, not conversation-scoped. `grain` adopts it
  literally: selection is the guide, proposals are ranked and previewed in place, accepting one
  writes a typed op the user can then edit by hand.

- **Hempel, Lubin & Chugh — Sketch-n-Sketch: Output-Directed Programming for SVG**
  (UIST 2019; PLDI 2016 *Programmatic and Direct Manipulation, Together at Last*) —
  `distilled 2026-07-30`
  Takeaway: direct manipulation of the output **infers a program update** (live
  synchronization), and anything the mouse cannot express stays available as a text edit to the
  same program — one artifact, two authoring channels, no mode. Later work exposes intermediate
  execution products for manipulation, provides GUI refactorings, and traces domain-agnostic
  provenance; a recursive function was built entirely by output-directed manipulation.
  Spec-impact: proof the continuum is implementable, not aspirational — and the strongest
  argument that the generated result must be *structure with handles*, never pixels. Valoric
  has the easier half of this problem: the drag already writes the op (`editor`), so no program
  inference is required — only that the language channel writes ops into the same stream.

- **Subramonyam, Pea, Pondoc, Agrawala & Seifert — Bridging the Gulf of Envisioning**
  (CHI 2024) — `distilled 2026-07-30`
  Takeaway: a third gulf beside Norman's execution and evaluation — the distance between an
  intention and a prompt that anticipates what the model can do. It decomposes into the
  **capability gap** (what can it do), the **instruction gap** (how do I say it), and the
  **intentionality gap** (what will come back). Prompting fails at all three at once, which is
  why users iterate blindly.
  Spec-impact: the empirical reason a prompt box is the wrong primary instrument, citable in
  the `grain` proposal. Valoric closes the capability gap structurally — the lexicon is closed
  and ~100 words (D53), so what can be said *is* what can be built, and a refusal is
  path-qualified rather than a shrug. The instruction gap shrinks when selection carries the
  scope the sentence would otherwise have to describe.

- **Hutchins, Hollan & Norman — Direct Manipulation Interfaces** (HCI 1985) ·
  **Shneiderman** (1983) — `distilled 2026-07-30`
  Takeaway: directness is not a feature but the felt **distance** across two gulfs, reduced by
  *semantic* and *articulatory* directness plus **engagement** — the sense of acting on the
  objects themselves rather than commanding an intermediary. Their own caution: direct
  manipulation is bad for the repetitive and the abstract, where a language is superior. The
  1985 conclusion is explicitly that the two are complementary, not rival.
  Spec-impact: settles the composition question at the root — language earns its place for the
  abstract and the repeated ("every card gets a due date"), manipulation owns the specific.
  A tool that ships only one has read half the paper. Valoric's version: both write the same op.

- **Vermeulen, Luyten, van den Hoven & Coninx — Feedforward** (CHI 2013) ·
  Djajadiningrat's earlier framing — `distilled 2026-07-30`
  Takeaway: Norman's loop is missing a term. **Feedforward** answers *what will happen if I do
  this* — before commitment, distinct from a label (which names the action) and from feedback
  (which reports the past). Its absence is what makes powerful actions feel unsafe.
  Spec-impact: the acceptance criterion that kills the spinner. A pending proposal must render
  its effect on the artifact *before* acceptance — a ghost of the change, at the grain it will
  land — which is also how `Displayed means ready` (D44) survives contact with generation: the
  ghost is honestly labelled as pending state, not a dead control.

- **Heer, Mackinlay, Stolte & Agrawala — Graphical Histories for Visualization**
  (InfoVis 2008; shipped in Tableau) — `distilled 2026-07-30`
  Takeaway: history rendered as a **branching, thumbnailed, addressable space** rather than a
  linear undo stack — chunked by semantic operation, revisitable, forkable, and shareable as an
  artifact in its own right. Users navigate by recognizing states, not by counting undos.
  Spec-impact: the missing surface behind Kittl's history icon, and the exact projection D32
  (hypertime) already owns. Constrains `grain`'s re-run act: an intent op is re-runnable
  *from its own point*, so re-asking forks rather than destroys — the ledger DAG makes this a
  read, not a feature.

- **Parasuraman, Sheridan & Wickens — levels of automation** (IEEE SMC 2000; Sheridan
  1978 ladder) — `distilled 2026-07-30`
  Takeaway: automation is a ten-level continuum applied independently across four stages
  (acquisition, analysis, decision, action), not a binary. The durable empirical finding is the
  **out-of-the-loop performance decrement**: fixed high automation degrades the operator's
  ability to detect and recover from its failures; *adaptable* level, chosen by the operator,
  outperforms fixed high automation on exactly the cases automation gets wrong.
  Spec-impact: the safety argument for the grain dial being *user-held*, and an answer to
  "why not just generate the whole app": at fixed maximum automation the user cannot see the
  error they are billed for. The dial is also the D43 cost lever — grain bounds the tokens.

- **The 2026 industry state — generative UI has protocols and no interaction model**
  (CopilotKit developer guide 2026; A2UI, Open-JSON-UI, MCP Apps) — `distilled 2026-07-30`
  Takeaway: the shipped meaning of "generative UI" is *an agent selecting from a catalogue of
  pre-approved components and passing structured arguments*, rendered natively — never raw
  markup. Three competing wire protocols exist and one framework advertises supporting all of
  them, which is what an unfinished standard looks like from the inside. Every one of them
  standardizes the **wire format**; none standardizes the **interaction** — how a person steers,
  scopes, previews, refuses, or re-runs.
  Spec-impact: confirms the user's claim with a source, and locates the opening precisely.
  Valoric already has the typed catalogue (the IR + closed lexicon) that these protocols are
  converging on, so the contested ground is the interaction model — which is `grain`.

**The finding, distilled.** The continuum is not missing from the literature; it is missing
from the products. Predictive Interaction (2015) shipped selection-scoped ranked previews;
Sketch-n-Sketch (2016–19) shipped manipulation and language over one artifact; Tanimoto (1990)
named the ladder; Horvitz (1999) specified the uncertainty coupling; Heer (2008) shipped
branching history. Incumbents replaced all five with one text box because their artifact is a
**string** — strings cannot carry a grain, a handle, a preview, or a fork. Valoric's artifact
is a typed graph, so every mechanism above is a projection it can afford and they cannot.

## Queued (scholar pass owns distillation; no spec may cite until distilled)

- **AI-Engineer-circuit sweep — context engineering, spec-driven agents, agent memory**
  (ai.engineer talk corpus; user direction 2026-07-27, D56/D58) — `queued 2026-07-27`
  Why: the ontologies talk proved the circuit is converging on Valoric's laws from the
  outside; a systematic pass (context engineering, spec-as-prompt, agent evaluation,
  memory/state architectures) should be distilled into this section before the `golem`
  spec hardens, so the vocabulary is grounded rather than parallel-invented.
- **Argent hands-on — `@swmansion/argent` as the mobile verification instrument**
  (argent.swmansion.com, github.com/software-mansion/argent; user video 2026-07-27, D56/D57)
  — `queued 2026-07-27`
  Why: adopted by decision as the device-real escalation channel for the tri-platform gate;
  needs one evaluation pass (skills vs MCP surface, token cost, simulator/emulator coverage,
  what it proves that unit tests cannot) before it enters any verify script.
- **Harel — Statecharts (1987) + XState docs** (sciencedirect.com, stately.ai; user
  direction 2026-07-27, D45) — `queued 2026-07-27`
  Why: the one-statechart law needs the reference semantics exact — hierarchy, parallel
  regions, history states, run-to-completion — before any spec cites details; XState is
  reference only, re-derived in Haxe per D1.
- **Sierra — trust/compliance posture + EU AI Act transparency articles** (sierra.ai,
  eur-lex.europa.eu; user direction 2026-07-27, D46) — `queued 2026-07-27`
  Why: D46 promotes golem auditability to a stated compliance posture; the exact disclosure
  and transparency obligations must come from the sources, not memory, before `golem`/`ship`
  specs cite them.
- **The principal's canon — official manuals as absorption corpus** (Apple HIG,
  DaVinci Resolve reference manual, Ableton Live manual, Figma help corpus, NN/g
  heuristics; user direction 2026-07-27) — `queued 2026-07-27`
  Why: canon §2 says research compounds into law — the user's sharpening is that the
  corpus includes the official interaction references principal-level employees know by
  heart, not only papers. Absorption target is structural (a token, a rule, or a registry
  entry per finding — canon §2's three insertion points), never prose. Each manual gets
  its own distillation pass before any spec cites it.
- **Lean 4 — theorem prover as proof channel** (leanprover.github.io; de Moura & Ullrich,
  "The Lean 4 Theorem Prover and Programming Language"; lambdaclass "if it compiles it is
  correct"; Mistral Leanstral notes; LLM-proof-generation surveys arXiv 2411.19275 /
  2502.05714; user direction 2026-07-28, D66, feeds `proof`) — `queued 2026-07-28`
  Why: the shape is decided (D66 — prove laws once offline, ship proof provenance in the
  registry, never per-generation proof search), but every toolchain claim — `lake` build
  mechanics, Lean→C compilation and its ABI, proof-artifact hashing, realistic LLM
  proof-completion rates and their cost — must come from the sources before any `proof`
  task cites them.

## Designers in the terminal — the 2026 field evidence (feeds: ship, emit, golem, D53/D86/D105/D108)

Provenance note: the raw YouTube/Spotify audio for these shows is not machine-readable
from here (no transcript endpoint; `metacast` 403s, YouTube returns chrome only). What
follows is distilled from the **published written artifacts** of the same shows — the
Dive Club field report, the Lenny's/How-I-AI write-up, and episode notes. Anything that
needs a verbatim quote from the audio is filed `queued` below, not asserted.

- **Dive Club — 2026 AI Design Field Report** (dive.club/ideas/2026-ai-design-field-report,
  Ridd) — `read 2026-08-01`
  Takeaway: the migration is real and the tools named are Claude Code and Cursor, over
  the standalone prototyping tools — teams start from the current app rather than
  recreating production UI. The costs it names are all *infrastructure*, not intelligence:
  **"the new localhost problem"** — the work moved off a shareable Figma URL back onto a
  local machine, so sharing a coded prototype and collecting feedback is "surprisingly
  tricky" again; and a standing tax of "environment variables, local databases, linting,
  deploys, etc." that designers on larger teams need an engineer to clear. A second split:
  at startups designers ship PRs daily, at large companies handoff survives AI adoption
  intact, because there is no path from the prototype to production.
  Spec-impact: this is the strongest external case for `ship` — a creation that is a URL
  and never a localhost is not a nicer deploy, it is the removal of the entire named
  friction class (no env file, no database, no lint step, no build to break). It also
  reframes `emit` (D108): emitting React/Svelte/Vue means the prototype *is* the
  production artifact, which is the "fork gap" answered structurally rather than by
  handoff docs.

- **How I AI / Lenny's — Notion's design team prototypes in Claude Code**
  (lennysnewsletter.com, Brian Lovin) — `read 2026-08-01`
  Takeaway: a shared Next.js "playground" repo where designers turn Figma frames into
  running code, because — their words — you cannot design in Figma what the thing will
  actually feel like; loading states, screen sizes and interactions stay invisible until
  code exists. Two mechanisms worth stealing. (1) The failure they hit repeatedly is the
  model **inventing names that do not exist in the design system** (wrong icon names), and
  their fix is a lookup Skill plus a self-correction loop. (2) The operating rule: when the
  model asks you to do something, teach it to do that thing itself, rather than doing it by
  hand.
  Spec-impact: (1) is direct outside evidence for the Determinism Principle and D53 — a
  closed ~100-word lexicon plus `Emit`'s exhaustive match means an invented name is a
  refusal at the grammar, not a runtime bug a Skill has to patch around; the industry is
  currently paying for this with retrieval where we pay for it with a type. (2) is D106
  restated from the outside: the instrument is the deliverable. Their "invisible until code
  exists" is exactly D105 totality-of-preview and D86 (the served page runs) — our claim is
  that there is no state where the preview is unavailable, which is a stronger promise than
  a playground repo can make.

- **Dive Club — "Designer's toolkit for Claude Code"** (Kyle Zantos, UX Tools Labs) ·
  **"Meaghan Choi — Designing Claude Code and what's coming next"** ·
  **AI & Design — "taste, not coding speed, is the bottleneck"** — `queued 2026-08-01`
  Why queued: the mechanism-level detail lives in the audio and is not fetchable here.
  What to extract when a human consumes them, and nothing else: the exact shape of Zantos's
  design-engineering *skill* (what it stores, what it refuses), Choi's account of what the
  Claude Code surface deliberately *omits*, and whether "taste is the bottleneck" is argued
  from a mechanism or asserted. Files to `parked` as a SCHOLAR sitting — no spec may cite
  this bullet until it moves to `read`.

**The convergent reading, stated once so no session re-derives it.** Every pain point the
field evidence names is a *substrate* pain point, not a model one: sharing, environment,
deploy, hallucinated names, no route to production.

## 2D scene graph, picking & free drag — the canvas substrate (feeds: canvas respec rebuild, D19 DESIGN, D105 totality)

Scholar pass 2026-08-12, user-directed: *"the substrate has a drag bug (elements don't move freely) — rebuild it engine-style, in Haxe, leaning on game dev."* This entry is the mechanism-level ground truth for that rebuild. Five sources, one architecture.

- **Heaps h2d — the transform hierarchy, picking, and retained-mode renderer** (Heaps.io,
  `h2d/Object.hx`, `h2d/Interactive.hx`, `h2d/Scene.hx` source, Nicolas Cannasse /
  HeapsIO) — `read 2026-08-12`
  Takeaway: the canonical Haxe-native scene graph, and the single closest prior art to a
  Valoric canvas rebuilt "in Haxe, engine-style." Three subsystems compose the whole thing.

  **(1) Transform hierarchy (`h2d.Object`).** Every node stores *local* transform only:
  `x, y, scaleX, scaleY, rotation` (radians), all `(default, set)` — mutating any sets the
  dirty flag `posChanged = true`. Hierarchy via `parent : Object` + `children : Array<Object>`.
  World (absolute) position is *never stored*; it is recomputed on demand into a 2×2 rotation
  scale matrix plus translation: `matA, matB, matC, matD : Float` and `absX, absY : Float`.
  The recurrence (`calcAbsPos`, `M(abs) = M(rel) · P(abs)`):
  ```
  // local S·R
  tmpA = scaleX * cos(rotation);  tmpB = scaleX * sin(rotation);
  tmpC = scaleY * -sin(rotation); tmpD = scaleY * cos(rotation);
  // compose with parent
  matA = tmpA*parent.matA + tmpB*parent.matC;   ... (full 2×2 multiply)
  absX = x*parent.matA + y*parent.matC + parent.absX;
  absY = x*parent.matB + y*parent.matD + parent.absY;
  ```
  `posChanged` propagates *down* (a parent dirty flag forces children to recompute next sync).
  **`syncPos()` recurses to the parent first** then `calcAbsPos()` — this ordering is what
  keeps the transform stack consistent. The dirty flag is cleared in `sync(ctx)`.

  **(2) Coordinate conversion — the load-bearing math for drag.** Two exact routines:
  ```
  localToGlobal(pt):  syncPos();
      px = pt.x*matA + pt.y*matC + absX;   py = pt.x*matB + pt.y*matD + absY;
  globalToLocal(pt): syncPos();
      pt.x -= absX; pt.y -= absY;
      invDet = 1/(matA*matD - matB*matC);
      px = (pt.x*matD - pt.y*matC)*invDet;  py = (-pt.x*matB + pt.y*matA)*invDet;
  ```
  `globalToLocal` is the standard 2×2 matrix inverse (divide by determinant). **This is the
  single routine a drag implementation must call** to turn a screen pointer position into the
  local space of the dragged element — and the routine the current Valoric substrate is
  suspected of getting wrong (the inverse is computed off stale `absX/absY` if `syncPos()`
  wasn't forced first, or the transform stack is inconsistent between the pick test and the
  move update). `getAbsPos()` returns a fresh `Matrix` populated post-`syncPos()`; `getBounds`
  and `getSize` are the picking primitives.

  **(3) Picking & event flow (`h2d.Interactive`).** An `Interactive` is a *component* attached
  to an `Object`, not a node itself — it registers with `scene.addEventTarget(this)` on
  `onAdd`. Hit testing is a 3-mode shape model checked in priority order: (a) `shape :
  h2d.col.Collider` (detailed, offset by `shapeX/shapeY`), (b) `isEllipse` test
  `(dx²+dy²)>1` against `width/height`, (c) plain `width×height` rectangle. The event state
  machine inside `handleEvent` (gated by bounds/shape first):
  ```
  Idle ──EPush──▶ Pressed(mouseDownButton = e.button)
  Pressed ──ERelease (same button)──▶ onRelease → onClick (frame check) → Idle
  Pressed ──EReleaseOutside (same button)──▶ onRelease → onReleaseOutside → Idle
  ```
  Plus `EOver/EMove/EOut` (hover), `EWheel`, `EFocus/EFocusLost`, `ECheck` (every-frame
  hover-while-idle), `EKeyDown/ETextInput`. **Pointer capture is explicit, not magic:**
  `startCapture(callb,onCancel,touchId)` wraps `scene.startCapture`; inside the callback
  every event's `relX/relY` is converted to local coords via `eventToLocal` (the same
  `globalToLocal` inverse math), then restored after. `preventClick()` resets
  `mouseDownButton=-1` to suppress the trailing click. The deprecated names `startDrag`/
  `stopDrag` confirm **capture is the intended drag primitive**. The idiomatic pattern:
  `onPush` → `startCapture`; capture callback reads `e.relX/relY` in *local* space;
  `stopCapture` on release.

  **(4) Retained-mode renderer (`h2d.Scene`).** The frame entry is `Scene.render(engine)`:
  `sync(ctx)` (walk the graph, recompute dirty transforms via `syncPos`/`calcAbsPos`,
  cameras sync) → `ctx.begin()` → `ctx.drawScene()` → `ctx.end()`. `drawContent` iterates
  cameras front-to-back or back-to-front; per camera, `cam.enter(ctx)` sets the camera
  transform, then for each visible layer calls `children[i].drawRec(ctx)` — the recursive
  `Object` method that calls the actual `draw(ctx)` (GPU batch) then recurses into children.
  Retained mode = the scene graph lives in memory and is *traversed* each frame, not
  re-issued as draw calls from scratch. `viewportA/D`, `viewportX/Y`, `offsetX/Y`,
  `viewportScaleX/Y` are derived from `ScaleMode` in `checkResize`. **The dirty flag
  (`posChanged`) is the only thing that makes this cheap** — only moved subtrees recompute.

  Spec-impact: the canvas substrate rebuild adopts (a) local-only transform + dirty flag +
  `syncPos` ordering as the node model (matches the IR's "visual state = vector of named
  params"); (b) `globalToLocal` via forced `syncPos` as the *single* coordinate conversion
  for both picking and drag — the suspected current bug is a stale-flag / wrong-ordering
  failure in exactly this routine; (c) capture-based drag over a component-attached
  Interactive, not a per-element drag handler; (d) retained-mode traverse with dirty-flag
  culling as the render model (validates canon 19/D7 and D45's one-frame-per-rAF). The whole
  thing is Haxe and open-source, so it is reference code, not just reference prose.

- **tldraw — shapes-as-records reactive store + the "strange bet" rendering model**
  (tldraw.dev: "Introducing Signia" 2023-03-02, "make real, the story so far" 2023-11-18,
  Steve Ruiz / tldraw) — `read 2026-08-12`
  Takeaway: the data model and rendering trade that makes an infinite canvas legible at
  scale — and the one Valoric should *not* copy for the engine-style rebuild (it's the
  DOM-rendered counter-reference). Two halves.

  **(1) Signia reactive store** (the data substrate). A single global integer **logical
  clock** increments on every root-state write. Computed values are cached *always-on* by
  comparing clock values — never discarded for lack of an observer (this is what fixes the
  "recompute every frame" death that popular reactive frameworks hit on large derived
  collections like shape display-order, which update every frame). Signals optionally emit
  **diffs** (descriptions of recent change) alongside the value, so a derived collection
  e.g. a filter only runs the predicate against *new/updated* items, not the whole set.
  Transactions have built-in rollback. Pair with Immer for incrementally-computed immutable
  collections. Net: fine-grained reactivity with incremental derivation = the canvas never
  recomputes a full collection per frame.

  **(2) The "strange bet" — shapes as DOM/React.** tldraw's canvas is "regular HTML":
  shapes are DOM nodes rendered by React, not canvas draw calls. This buys live web content
  on the canvas (real iframes, real inputs) and is what made "make real" (sketch →
  generated website shown back on the canvas as a live iframe) possible without a separate
  preview surface. Cost: a DOM perf ceiling — the very thing Figma's tiled-renderer post
  exists to escape. Selection and drag sit on top of this: selection and camera are *session
  state, never document* (already Valoric law); the pointer model is a flat bounds-test
  against the shape store, culled by a spatial index, with LOD — not a hierarchical
  scene-graph pick.

  Spec-impact: **steal the Signia model** (always-on cached computed values + incremental
  diffs + transactions-with-rollback) for the canvas store's reactivity layer — it is the
  exact fix for per-frame full-recomputation. **Reject the DOM-rendered shape model** for
  the engine-style rebuild (it's the Figma-rejected path: "baggage… slower than canvas").
  The session-state selection/camera split and spatial-index culling both already match
  Valoric law (selection is one value, session-side) — confirmation, not a change.

- **Figma — scene graph, tiled renderer, and fractional-index child ordering**
  (figma.com/blog: "How Figma's multiplayer technology works", "Building a professional
  canvas UI in the browser", "Serving a 3D globe with Image Tile Renderer", Figma
  engineering) — `read 2026-08-12`
  Takeaway: the production-engineered reference for the *document* and *rendering* halves of
  a canvas — what a retained-mode scene graph looks like at shipping scale, and the data
  structures that keep it consistent. Three mechanisms.

  **(1) Scene graph = `Map<ObjectID, Map<Property, Value>>`.** A single root object is the
  document; pages are children; each page holds a hierarchy of objects. The parent link is
  stored as a *property on the child*, so reparenting preserves object identity (no
  copy-on-move). Children are ordered by **fractional indexing** — each child's position is
  a `Float` in (0,1), sorted ascending; inserting between two siblings uses the *average* of
  their fractions. This gives O(1) reorder without renumbering siblings — the same trick
  Valoric's ledger uses for ordered entries, now confirmed at the scene-graph level.

  **(2) Tiled renderer.** Figma rejected DOM/SVG for the artboard ("baggage… slower than
  canvas") and built a **tiled WebGL engine** (C++/WASM core, pre-allocated memory): the
  viewport is split into tiles, each tile renders only the objects whose bounds intersect
  it — viewport culling at tile granularity, so off-screen and occluded geometry costs
  zero. The "Image Tile Renderer" post details the tile-coverage math. This is the
  retained-mode render model taken to production: traverse once, cull per tile, batch per
  tile. WebGPU is the documented next step (lower-level GPU, compute, parallelization).

  **(3) Per-property last-writer-wins sync + the undo invariant.** Document sync is
  property-grain LWW per `(ObjectID, Property)`; the undo invariant is *undo → copy → redo
  must not change the document*. Perf is cultural: per-PR benchmarks plus a lab of old
  laptops (measure on weak hardware, not the dev machine).

  Spec-impact: (a) confirms the retained-mode + tile-culled render model for the rebuild
  (and the dirty-flag culling Heaps does is the lightweight version of the same idea);
  (b) fractional indexing for child order is the scene-graph expression of the ledger's
  ordered-entry trick — adopt it for z-order/reparent; (c) property-grain LWW is the sync
  shape (already in prior Figma entry); (d) the perf-on-weak-hardware discipline is a gate
  requirement for the rebuild (measure first frame + pulse p99 on the weakest target).

- **Game-engine picking & drag FSM — the canonical pipeline** (synthesis: Heaps
  `Interactive` source, Jason Gregory *Game Engine Architecture* 3rd ed. §Scene Graph &
  Picking, Robert Nystrom *Game Programming Patterns* — Transform/Compose/Scene Graph
  chapters, and the SDL2 mouse-model reference at lazyfoo.net) — `read 2026-08-12`
  Takeaway: the field-standard pipeline for "pointer hits a thing and the thing moves
  freely," stated as a contract a rebuild can be tested against. The bug class the user
  named ("elements don't move freely") is almost always a failure at exactly one of these
  four steps — so the steps are also the debugging checklist.

  **(1) Screen → world → local (the coordinate transform).** Pointer events arrive in
  *screen* pixels. The scene graph stores *local* transforms; world (absolute) position is
  recomputed by composing up to the root (Heaps `calcAbsPos`, Nystrom's parent-compose).
  Picking and drag both need the *inverse*: screen→world (apply camera/viewport inverse —
  Heaps `Scene.viewportA/D/X/Y` and `checkResize`), then world→local (Heaps
  `globalToLocal`, the `invDet = 1/(matA*matD - matB*matC)` 2×2 inverse). **The rule that
  prevents the bug: always call `syncPos()` (force the parent chain to recompute) *before*
  reading `matA…matD/absX/absY` for either the pick test or the move update.** Reading the
  inverse off a stale transform stack is the single most common source of "the element
  jumps / doesn't move freely / drifts from the cursor."

  **(2) Picking: bounds-test against scene-graph leaves.** Two tiers, both standard:
  - *Broad phase:* spatial index (quadtree or spatial hash) culls candidates to the
    pointer's tile/region — O(log n) or O(1) vs O(n). Heaps does a flat per-`Interactive`
    bounds test (the `shape`/ellipse/rect model); Figma does tile-culled bounds tests;
    large-world engines add the quadtree/spatial hash broad phase.
  - *Narrow phase:* exact bounds test against each candidate's world-space bounds
    (`getBounds` in Heaps), topmost-first (last-drawn = highest z). The pick returns the
    leaf `Object` whose local-space test passes.
  Picking is a *read-only* traversal; it must not mutate the transform stack.

  **(3) The drag FSM: press → capture → move → release.** The canonical 4-state machine
  (Heaps `Interactive` source is the literal implementation):
  ```
  Idle ──pointer-down inside hit-bounds──▶ Pressed  [record capture]
  Pressed ──pointer-move──▶ Dragging      [update transform each move]
  Dragging ──pointer-up──▶ Idle           [release capture, commit]
  ```
  The load-bearing mechanics:
  - **Capture on press.** On `EPush` (or `pointerdown`), call `startCapture` — this routes
    *all* subsequent pointer events to the captured target even if the cursor leaves the
    hit rect. Without capture, a fast drag loses the element the instant the cursor exits
    its bounds (the exact "don't move freely" symptom). Heaps `startCapture` wraps
    `scene.startCapture`; the capture callback converts each event to local coords via
    `eventToLocal`.
  - **Move in local space, by delta.** On each move event while captured, convert the
    pointer to the element's *local* space via `globalToLocal`, then update the element's
    `x/y` by the delta from the press anchor (or set absolute local position from the
    converted point minus the grab offset). **Do not accumulate screen deltas into a
    local-space transform** — that is the second classic bug (scale/rotation of ancestors
    makes screen-delta ≠ local-delta, producing drift). Convert once, apply in local.
  - **Release commits.** On `ERelease`/`pointer-up`, `stopCapture`, fire `onClick` only
    if `mouseDownButton == e.button` and the frame differs (Heaps de-dupes click per
    frame via `lastClickFrame`). `preventClick()` cancels the trailing click by resetting
    the button tracker.

  **(4) Avoiding coordinate-mismatch bugs — the checklist.** Every shipped engine that
  gets free-drag right enforces these invariants:
  - Transform stack is *consistent* before any pick or move: force `syncPos()` up the
    parent chain; never read a cached inverse off a dirty flag.
  - One conversion routine owns screen→local: `globalToLocal` (the 2×2 inverse). Both
    picking and the drag-move call the *same* routine — no second path that can drift.
  - Capture is established on press, before the first move.
  - Deltas are applied in *local* space, not screen space (ancestor scale/rotation break
    screen-delta application).
  - The pick test and the move update run in the *same* coordinate frame (world bounds
    for the hit test, local transform for the move) — never mix frames.

  Spec-impact: the rebuild is this pipeline, in Haxe, on the Heaps-proven model. The
  acceptance scenarios are exactly the five invariants above written as falsifiable gates:
  (a) drag an element through a scaled/rotated parent — cursor stays pinned (no drift);
  (b) drag fast so the cursor leaves the hit rect — element keeps following (capture
  works); (c) pick returns the topmost leaf under a stack of overlapping elements; (d) the
  pick test and the move update agree on which element was hit (no frame mismatch); (e) a
  whole drag is one undo mark (tldraw's mark-bounded undo, already in prior entry). The
  current substrate fails (a) and/or (b) — the rebuild makes all five green.

**The convergent reading, stated once so no session re-derives it.** Every pain point the
field evidence names is a *substrate* pain point, not a model one: sharing, environment,
deploy, hallucinated names, no route to production. None of them get better with a smarter
proposer, which is D121 arriving from the outside. Valoric's answer to each is already law
rather than roadmap — served URL over localhost (`ship`), no environment to configure
(the kernel is the runtime, D86), a closed lexicon that cannot be hallucinated into (D53),
and targets that make the prototype the production code (D108). The open question this
raises is not "what do we build" but **which of those four a stranger can feel in under a
minute**, and that is a demo question, filed to the PM seat, not a new subsystem.
