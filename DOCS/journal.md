# Valoric — Product Journal

> Machine-readable factory state for multi-modal agents. Every agent session
> starts here: read the current iteration, check the reference triad, consult
> the research corpus, dispatch the next action. The journal is the loop;
> VALORIC.mdx is the thesis; DECISIONS.md is the ledger; READINGS.md is the
> evidence. All four are the factory.

---

## State · 2026-07-27

| Field | Value |
|-------|-------|
| Wave | 3 (canvas) |
| Change | `workspace` — D24 respec complete |
| Gate | **Visual gate — awaiting user approval of D24 shape** |
| Task | 0.1 — user reviews design.md wireframe + specs |
| CAN build | kernel, ledger, face tokens, canvas substrate |
| Cannot build (yet) | edit, scale, ship, golem, data |
| Blocked | No — user holds the gate |

### Artifact status

| Artifact | Status | Notes |
|----------|--------|-------|
| Kernel (IR + eval) | BUILD & TESTED | 2341 nodes / 2048 edges, p99 0.41ms |
| Ledger | BUILD & TESTED | 36K events in 387ms, byte-golden JS+CPP |
| Face tokens | BUILD & TESTED | ds/ tokens, lint, verify_ds.sh |
| Canvas substrate | BUILD & TESTED | render, hit map, dirty-flag loop, extension |
| Workspace D19 shell | BUILT & REJECTED | "experimental interface" — replaced by D24 |
| Workspace D24 spec | DRAFTED | proposal, design.md, ws-shell spec |
| Edit spec | NOT STARTED | wave 4 |
| Scale spec | NOT STARTED | wave 4 |
| Ship spec | NOT STARTED | wave 5 |
| Golem spec | NOT STARTED | D21, sequenced after wave-4 |

---

## The Product — what an agent must see

Valoric is a **single-substrate design + development environment** where
invalid software is unrepresentable. One grammar. One ledger. One workspace.
User-owned. Local-first. Sold at $40/mo for sync + deploy — never per-credit.

### The object on screen (multi-modal readout)

When the workspace renders at 1440×900, an agent should see:

```
┌────────────────────────────────────────────────────────────────────┐
│  BOTTOM RAIL (28px)                                                │
│  [Design] [Logic] [Motion]                      [Publish]          │
├────────────────────────────────────────────────────────────────────┤
│                                                                    │
│  ONE OF THREE PURPOSE-BUILT PAGE LAYOUTS:                          │
│                                                                    │
│  Design page:  toolbar + layers panel + device-framed canvas +     │
│                inspector — like Figma's design view                │
│                                                                    │
│  Logic page:   toolbar + node palette + node graph (dominant) +    │
│                device preview + inspector — like Fusion/Origami    │
│                                                                    │
│  Motion page:  toolbar + layers panel + device-framed canvas +     │
│                timeline (bottom) + inspector — like Webflow/Rive   │
│                                                                    │
│  ALL PAGES: device frame on canvas (phone/tablet/desktop),         │
│             collapsible side panels via toolbar toggles,           │
│             live running app (never a "run" mode),                 │
│             one dominant region per page,                          │
│             scan-test pass (alignment, spacing, hierarchy)         │
│                                                                    │
│  ANY PAGE:  status strip at bottom: "N parts · M selected · X ms" │
│             Publish popover: 3 URL grades, "Copy link" live        │
│             selection = one value, three renderings                │
└────────────────────────────────────────────────────────────────────┘
```

### What a user can do right now

1. See their creation running inside a device frame (phone/tablet/desktop)
2. Switch between Design / Logic / Motion page layouts via the bottom rail
3. Collapse side panels via toolbar toggles
4. See the creation's structure as plain-language rows in Layers
5. See behaviors as named rows (Design page) or as a node graph (Logic page)
6. See motion tracks as a timeline (Motion page)
7. Press buttons on the running app — presses work on every page
8. Copy the creation's live URL from the Publish popover

### What a user cannot do yet (wave 4+)

1. Edit the IR directly on the canvas (edit ≤100ms wall — wave 4)
2. Wire nodes in the Logic page (wave 4 — v0 is read-only)
3. Place keyframes in the Motion timeline (wave 4 — v0 is read-only)
4. Scale/taste properties via typed tokens (wave 4 scale)
5. Deploy the creation to a live URL (wave 5 ship)
6. Generate via an LLM (wave 5 golem)
7. Define data models, flows, gestures, nav, media (post-1.0 registry)

---

## The Reference Triad

Every surface is judged against these three tools. An agent should study
screenshots of all three before writing any chrome code.

| Tool | Page model | Agent takeaway |
|------|-----------|----------------|
| **DaVinci Resolve** | Bottom rail switches complete purpose-built pages; each page has its own toolbar and panel set; panels collapse to half-height via toolbar toggles; Fusion page = node graph as dominant region | The D24 structural model: purpose-built pages, not one slot |
| **Figma** | Frame tool (F) drops device presets onto canvas; left layers, center design, right inspector; canvas is the creation, not a stage | Frame-preset-in-toolbar pattern; device-frame label on canvas; three-panel layout |
| **Onlook** | Visual editor for live React apps; Figma-class layer tree + style panel + live preview; device presets in toolbar; AI chat docked | Confirms the D24 panel layout; reference for how "edits write to real code" reads as production-grade |

**Non-reference:** VS Code (text editor, not a design tool — layout patterns
only, re-derived same as Onlook).

---

## The Research Corpus — for auto-research loops

An agent tasked with a "scholar session" should fetch and distill from this
list. Each entry has its distillation target in `DOCS/READINGS.md`. A
research loop: fetch → extract mechanism-level takeaway → write spec-impact
line → add to READINGS.md → flag the corresponding change for update.

### Core — read before any design decision

1. **Norman — The Design of Everyday Things** — discoverability, signifiers,
   feedback, conceptual model, constraints. Every face review criterion.
2. **Cooper — About Face** — interaction patterns, goals, personas.
3. **Apple Human Interface Guidelines** — macOS-first target platform.
4. **Tufte — The Visual Display of Quantitative Information** — data-ink
   ratio, chartjunk, density. Inspectors and status strips.

### Canvas & scene graph — feeds DESIGN mode

5. **tldraw engineering writing** (tldraw.dev, Steve Ruiz) — shapes on DOM
   signal store, spatial-index culling, session vs document state.
6. **Figma engineering blog** — tiled WebGL renderer, C++/WASM core,
   per-property LWW sync, fractional indexing.
7. **Excalidraw — dual-canvas pipeline** — chrome/content split on canvas.

### Node & logic canvases — feeds LOGIC/PROTOTYPE mode

8. **Origami Studio — patch editor** (origami.design) — typed ports,
   left-to-right flow, Broadcaster/Receiver names replace wires.
9. **UE Blueprints / natto / Rete.js** — node-graph legibility patterns,
   spaghetti countermeasures.

### Motion & animation — feeds MOTION mode

10. **Rive — state machines & renderer** (rive.app) — states as timeline
    animations, typed inputs, one slot two occupants.
11. **Webflow — interactions model** — element triggers, timeline clock as
    bindable axis.

### Production-app legibility — feeds D24 workspace

12. **DaVinci Resolve — page model & panel system** (Blackmagic DR manual)
    — 7 purpose-built pages, bottom rail, collapsible panels, Fusion node
    graph, half-height toggle, per-page toolbar.
13. **Figma & Sketch — frame presets as a tool mode** — F key, device
    presets, frame label on canvas.
14. **Framer — breakpoints & minimally styled sections** — no zero-frame
    void, wireframe starters in Insert panel.
15. **Webflow — Layouts tab in Add panel** — starters live beside primitives.

### Distribution — feeds PUBLISH & SHIP

16. **Figma / Framer / Rive — publish surfaces** — three URL grades,
    versioning attaches to publish act.
17. **Play & Figma Mirror — preview is frame-granular** — URL-per-frame,
    platform-true canvas.

### Market & convergence — feeds scope

18. **Foldkit** (foldkit.dev) — Elm-in-TS, agent-as-proposer through typed
    channel, nearest substrate neighbor.

---

## Current Iteration: v0.3 — D24 Workspace Face

### What changed from v0.2 (D19 — REJECTED)

| v0.2 (D19 — failed) | v0.3 (D24 — proposed) |
|---------------------|----------------------|
| One workspace, one slot swaps occupants | Three purpose-built pages (Design / Logic / Motion) |
| Segmented control in toolbar | Bottom rail (Resolve model) |
| Side panels always visible | Side panels collapse via toolbar toggles |
| Bare stage canvas | Device frame on canvas (phone/tablet/desktop) |
| Blank new creation | Pre-placed desktop device frame |
| Logic = rows in a bottom slot | Logic = node graph (dominant region) |
| Motion = rows in a bottom slot | Motion = timeline (resizable bottom panel) |
| No scan test | Mechanical scan test: alignment, spacing, dominance, hierarchy |

### What must render for the gate to pass

The `design.md` wireframe (three ASCII layout diagrams) must be reproducible
in DOM by an agent reading this journal. The scan test criteria are:

1. **Alignment** — horizontal/vertical panel edges align within 1px
2. **Spacing** — gutters between regions consistent (`unit` token)
3. **Dominance** — one region per page is visually largest
4. **Hierarchy** — most important action identifiable in a screenshot

### Token set for this iteration

All under `ds/tokens.json`, prefixed `workbench.*`:
- `.rail` — bottom rail height (default + icon-only)
- `.page.{design,logic,motion}.toolbar` — per-page toolbar height
- `.page.{design,logic,motion}.{panel1,panel2}` — side panel widths
- `.frame.{phone,tablet,desktop}` — device frame logical point sizes
- `.timeline.{min,max}` — motion timeline panel bounds

### Files an agent must read before building

1. `DOCS/journal.md` — this file, factory state
2. `DOCS/VALORIC.mdx` — thesis, canon, roadmap, open gates
3. `DOCS/DECISIONS.md` — decision ledger, D24 entry
4. `DOCS/READINGS.md` — evidence for every structural claim
5. `openspec/changes/workspace/design.md` — wireframe + region contract
6. `openspec/changes/workspace/specs/workspace-shell/spec.md` — normative spec
7. `openspec/changes/workspace/tasks.md` — task list
8. `ui/Shell.hx` — current shell (to be replaced)
9. `ds/tokens.json` — token scale
10. `ds/lint.sh` — enforcement gate

---

## The Factory Loop — how an agent auto-builds

This project runs as a closed loop. An agent dispatches itself through these
roles; each reads from the journal and writes back to it.

```
┌──────────────────────────────────────────────────────────────────┐
│                     FACTORY LOOP                                  │
│                                                                  │
│  journal.md → agent reads state → dispatches role:                │
│    │                                                             │
│    ├─ SCHOLAR → study literature → write to READINGS.md          │
│    │            → update journal "research updated"              │
│    │                                                             │
│    ├─ TEACHER → design spec grounded in readings                 │
│    │            → write proposal + design.md + spec.md           │
│    │            → update journal "spec drafted"                  │
│    │            → halt for USER APPROVAL                         │
│    │                                                             │
│    ├─ STUDENT → implement exactly one approved spec              │
│    │            → code + tests + gates green                     │
│    │            → update journal "task N done"                   │
│    │            → run verify.sh                                  │
│    │                                                             │
│    └─ USER → review shape (visual gate)                          │
│              → approve or veto                                   │
│              → promote D to agreed or revert                     │
│              → update journal "user verdict"                     │
│                                                                  │
│  After any role:                                                  │
│    → update tasks/state.json                                     │
│    → append one line to tasks/session.log                        │
│    → run status.sh → verify.sh if applicable                     │
│    → loop back to journal.md                                     │
└──────────────────────────────────────────────────────────────────┘
```

### Auto-research sub-loop (SCHOLAR)

An agent running in scholar mode:

1. Read `DOCS/READINGS.md` — find a `queued` entry
2. Fetch the source URL
3. Extract mechanism-level takeaway (no marketing, no vibes)
4. Write a spec-impact line naming which change it feeds
5. Append the entry to `DOCS/READINGS.md` under the correct section
6. If the finding contradicts a current spec decision, flag it in
   `DOCS/DECISIONS.md` as a proposed amendment
7. Update `journal.md` research section with timestamp

Loop: one entry per turn. Multiple agents can parallel-distill different
entries. The READINGS.md corpus is complete when every queued entry is
distilled — currently 4 queued (Cooper, Tidwell, Apple HIG, Tufte, plus
3 screenshot references).

### Reward signal for auto-research

A research entry is "good" if:
- It contains a falsifiable mechanism claim (not marketing)
- A spec author can cite it to justify a requirement
- It names which change it feeds
- No sentence is vibes-based ("delightful", "seamless")

A research entry is "bad" if:
- It restates the README
- It has no spec-impact line
- It uses subjective language without mechanism

---

## Architecture (for agents that need the stack)

| Layer | Technology | Gate | Lines |
|-------|-----------|------|-------|
| Kernel | Haxe 4.3.7 + hxcpp | byte-golden against JS+CPP | ~5k |
| Ledger | Haxe, append-only typed event log | 36K ops in 387ms | ~1.5k |
| IR types | Haxe ADTs, branded types, closed enums | exhaustive match, deep-copy | ~2k |
| Face tokens | `ds/tokens.json` → `ds/lint.sh` | no raw values in ui/ | ~0.5k |
| Canvas | Haxe → DOM (backend-submitted scene graph) | 13.2ms render, first frame | ~2.5k |
| Workspace | Haxe Shell.hx + per-page layouts | ~~1774 workspace-shell tests~~ → 14004 / 0 (2026-08-02) | ~2k |
| Emit line | `Emit.project(app, target, skin, ship)` | 25 legs / 40 PASS, 125 projects, 175 goldens unmoved | ~2k |

### Cross-change bindings

| Binding | Source | Consumed by |
|---------|--------|-------------|
| `IrDoc`, `Rt`, `NodeId` | kernel (ir-core) | every change |
| `golden document` | kernel committed fixture | every test |
| `Say` (plain-language derivation) | kernel | workspace panels |
| `project` (pure fold) | kernel | canvas, workspace |
| `workbench.*` tokens | face (ds/tokens.json) | workspace shell |
| `BackendKind` | canvas (Backend.hx) | extension gate |
| `Skin` / `Ship` registries | kernel (emit/Skin.hx, emit/Ship.hx) | every emitted project |
| `bin/creations.json` | `tasks/Creations.hx` (corpus + tape) | workbench project pane (swap 4.2) |

---

## Version History

| Iteration | Date | Change | Gate |
|-----------|------|--------|------|
| v0.0 | 2026-07-25 | Conviction memo + thesis | — |
| v0.1 | 2026-07-26 | Waves 1-2: face + ledger + kernel | ~~verify.sh green (241 assertions)~~ → superseded 2026-08-02: 14004 workspace + 122 emit units |
| v0.2 | 2026-07-27 | Wave 3: canvas + D19 workspace | Built, then REJECTED at live review |
| v0.3 | 2026-07-27 | D24 Resolve page model respec | AWAITING USER VISUAL GATE |
| v0.4 | — | D24 student build + canvas task 10 | gates + live review |
| v0.5-pre | 2026-08-01 | `sect` / `nav` / `golem` — corpus sections, router, grammar in the prompt | archived; nav 10/10, golem 14/14 |
| v0.5-pre | 2026-08-02 | `swap` 2.x–4.1 — the emit line: frame × skin × ship | verify_emit 25 legs / 40 PASS ×2, TestEmit 122/0, `js == cpp` |
| v0.5-pre | 2026-08-02 | `tasks/Creations.hx` — one index over 35 creations | exit 0, membership by file shape not path list |
| v0.5 | — | Edit wave (direct manipulation ≤100ms) | edit acceptance test |
| v0.6 | — | Scale wave (typed sizes in IR) | scale round-trip |
| v0.7 | — | Ship wave (sync, deploy, $40 tier) | e2e: create → edit → deploy |
| v1.0 | Sep 2026 | Steel thread live, first dollars | — |

---

## Quick-start for a new agent

```
1. Read DOCS/journal.md       ← this file
2. Read DOCS/VALORIC.mdx      ← thesis + canon + roadmap
3. Read tasks/state.json      ← current wave + task + blockers
4. bash tasks/dispatcher.sh   ← confirms next action
5. bash status.sh             ← see the full horizon
6. bash timeline.sh           ← see the story
7. Execute the next task from state.json
8. Append one line to tasks/session.log
9. bash verify.sh             ← if code was written
10. Update tasks/state.json   ← record results
```
