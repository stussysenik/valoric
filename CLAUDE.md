# Valoric — Working Agreement

## Session Start (mandatory)

- **Read `DOCS/VALORIC.mdx` first** — the single live source of truth: thesis, canon, evidence, decisions, roadmap, journey, falsifiers, open gates. Every important point already said lives there; never make the user re-say direction. Other DOCS files are archive/evidence only.
- Then review `tasks/lessons.md` and `DOCS/DECISIONS.md` statuses before proposing anything.
- **`DOCS/FACTORY.md` is the operating manual** — roles, the loop, the six records and how they interlock, the provenance trace, gate rules, and where non-engineering roles attach. This file is the law (what must be true); FACTORY.md is the mechanism (how it is executed and verified). Where they disagree, this file wins and FACTORY.md is the bug.

## The Factory is the Team — the ultimate abstraction

CLAUDE.md + the automated factory **replaces iterations of staff-level output**. One document and one factory give anyone — a PM, a designer, a solo founder — the ability to build what teams of MTs would produce. The factory is not a tool that assists a team; the factory **is** the team.

**Product thinking and design thinking operate through this document.** A PM reads CLAUDE.md and directs the factory. A designer reviews gates and promotes decisions. A dev implements specs. The roles are the same; the headcount is one. The .md corpus is the org chart, the standup, the sprint board, and the retrospective — all at once.

**Distributed on local machines.** Every machine that has this repo has the working parts. No server dependency, no SaaS gate, no team coordination overhead. The factory runs locally, produces gate-verified output, and the user reviews and commits. The distribution is the repo itself.

**Highest optimization gains first.** Express exactly what we want. The factory chooses the highest-leverage work — the change that buys the most product per unit of spend. Every session asks: "what is the single change that moves the most needles?" and does that one. No filler, no scaffolding, no work that serves no demo.

**The abstraction compounds.** Each decision recorded, each gate passed, each spec written makes the next session cheaper. The factory learns from its own refusals (kintsugi). The corpus grows. The team gets better — not because people improved, but because the document improved.

## Compiler Law — Valoric is a compiler, not a generator

Valoric transforms intent into running applications through a typed IR. The grammar chooses widgets, elements, renders, layout trees, and compositions. The IR is the meta-programming layer. Every proposal faces the same two gates. A failed generation cannot exist and cannot be billed.

**The substrate is the product.** Performance is non-negotiable. The kernel's ≤5ms pulse bound is the law. Every action must complete in under 100ms. No lag, no waiting.

**Immediate revenue: generative web builder.** Compete with v0/Lovable/Claude Code/MagicPatterns for small business websites. BYOK model — users bring their own LLM keys, we charge for the substrate. Restaurants, comic shops, bookstores, portfolios.

**The DaVinci Resolve ambition.** Centralize the paradigm. Figma + Framer + Rive + Origami in one tool. WebGPU/OpenGL/Metal. Everything we know about graphics, composition, animation, and interaction — put together.

## One product, two repos — this tree is the GUI workbench (2026-08-09)

This tree authors the canonical GUI and the design system (`ds/tokens.json`).
The one-product home is `~/Desktop/valoric-typescript`: Rust kernel (`core/`),
TypeScript web seam (`ts/`/`apps/`/`api/`), Tauri desktop shell. The pinned
snapshot `sibling/valoric` is what its gates probe — compiled from, never
written; the pin is re-advanced deliberately. Every surface consumes the one
token store and the one document contract; a stack choice that creates a second
token set is refused.

## Product Direction — Haxe is the product (D137, 2026-08-07)

The product is Haxe, permanently — *"Haxe code will never go out of fashion"* (user). `~/Desktop/clojure-valoric` is a **proof bench, never a second product**: it exists because proving points in a Lisp is faster (the reader/printer, persistent data and REPL liveness are the organs a web product spends the most lines on), and what it proves folds back into this tree as direction. Its EDN/CLJS artifacts are evidence for this repo, not a sibling. Three folds, all product promises rather than dev conveniences:

- **Hot reload with every editor.** Edit in the canvas, the text surface (`Lisp.hx`) or the graph; the running creation and the served page update in place, state preserved — no restart, no session loss. The figwheel loop the proof bench measured from day one is a product law here, and D86's runtime plus canon 12's ≤100ms are its two halves.
- **The workbench is fully done.** Resolve page model, device frames, logic graph, history provisioned in every pane — a production instrument, never a demo shell.
- **Greenfield and brownfield alike.** New projects and existing codebases are equally first-class: the browser is the ingest machine (load → snapshot → fold to IR), git history becomes provenance (commit = version; the ledger DAG matches the repo), static-in-git is the launch-real tier; SPA-state, data-dense, canvas/WebGL and server monoliths are the post-launch ladder, refused honestly with teaching moments.
- **Pentagram design studio mode.** The IDE is a design studio, not a code editor — five organs in one surface, each built (never imported, D1): (1) a drawing-based file system — Adobe-style, the file *is* the canvas, folders and artboard are one thing; (2) python-style text inputs — code-shaped entry over the document model; (3) a sidebar ML/AI chat — inspiration from React implementations is read, then re-derived in vanilla Haxe; (4) explorer agents that simulate real-life product scenarios and full-app needs to stress-test the running creation before it ships; (5) the design agentic factory that grows its own components. The studio is the destination, not the on-ramp — Face Law applies to every organ.

## Primitive Law — the modern AST framework (D107/D108/D109)

**This is the AST framework, the compiler, and the kernel — and the metaprogramming
is rich exactly because the primitives are few.** Richness is a *consequence* of
smallness, never a trade against it: seven `NodeKind` constructors, seven
`ActionData` constructors, one closed ~100-word lexicon (D53) and `state =
fold(ledger)` compose into more than any wide API would, because a small total
algebra can be walked exhaustively, rewritten mechanically, and rendered many ways.
Every widening of the primitive set is a withdrawal from that account and must be
argued as one.

- **The IR is timeless; every frontend stack is a compilation target** (D108).
  React, Svelte and Vue are *rows in `Target.registry()`*, not languages the product
  is written in. TypeScript is a backend of this compiler. **No kernel type may exist
  because a target made it convenient** — the detector is `Emit`'s exhaustive match
  with no default branch, so a constructor no other target can walk is a compile
  error, not an opinion. Never add a kernel type in the same change as the target
  that wanted it.
- **The taste is studied, not invented.** Lisp (homoiconicity, the macro layer),
  Smalltalk (image-based liveness), Io (message-passing minimalism), Pascal
  (structure), Perl (text as a first-class medium) each solved one structural problem
  cleanly. The grounding canon's "study before asserting" applies: cite the
  mechanism, never the vibe.
- **The graph is a rendering, never a second source** (D107). n8n, xyflow, Retool
  and mermaid are one shape — typed graph + renderer + executor — and differ only in
  which organ they expose. Valoric holds all three and is the only one where the
  graph is *not* the source of truth. A node surface reads `Project.flow(rt)` and
  dispatches the **same named commands** the inspector does; a graph that authors
  through its own path is a parallel editor with its own bugs (D45, one statechart).
  Neither library is ever imported (D1) — re-derived or absent.
- **The same pattern from the data side names a real gap** (D110). refine (a fixed
  data-provider interface, many renderings) and directus (schema as source of truth,
  app derived from it) are the data instance of the graph pattern above. Valoric's IR
  describes structure, logic and presentation but has **no typed description of an
  external data source**, so every corpus archetype carries its data inline. Nothing
  is scheduled by this — act zero comes first — but when it is built it is a provider
  *interface* with three entries at once (D100's rule), never one vendor, because a
  vendor's pagination shape leaking into the IR is D108's exact failure.
- **The corpus pre-solves human notions, from public territory only** (D109).
  `kernel/corpus/` archetypes are structural claims about what parts an application
  has, distilled from observable convention, published standards, and our own
  accepted output — never a competitor's corpus or a customer's private data. Every
  entry names its provenance or it does not ship. An archetype served unmodified has
  become a theme, which the Face Law refuses.

- **One registry, four fields — everything knows about everything** (D111/D112).
  A feature, its lexicon word, its instrument (D106) and its rendering are **one
  registry entry**, never four lists that drift. A feature is complete when all four
  are populated. The detector is D53's sgrep test widened: a bare-word query returns
  the concept, its command, its instrument *and* its view — an entry missing a field
  is a feature invisible to the palette, and that invisibility is the gate output.
  The **HUD is that registry's index made visible** (D38's palette widened from
  commands to the whole system), so it renders and navigates but **never authors** —
  acting still goes through the named command (D45, one statechart). It is achromatic
  chrome and the 10 of 60/30/10; a HUD that shows everything is where D80's
  distillation law dies quietest.

**"Timeless" is not a gate and must never be written as one.** Its enforceable
residue is exactly three things: the lexicon stays closed, `Emit` stays exhaustive
without a default branch, and no kernel type ships beside the target that wanted it.

## Parametric Law — every property is a named parameter (D127)

**Nothing in a creation is a literal; everything is a parameter** — one row of
`(name, type, domain, value)` on a node. A colour, a rect, a gap, a type step, a
duration, a binding: same shape, same grain. **The visual state of an app is exactly
the vector of those values**, and nothing else is state — which is why undo,
hypertime (D32), morph, the code view and the served page are all reading one thing.

- **Editing writes the parameter, never the pixels.** A drag, an arrow-key nudge, an
  inspector field, a palette command and the code view are five instruments over the
  same row. An instrument that writes anywhere else is a second source of truth
  (D107) and is the defect, however good it looks.
- **The domain is where the limits are felt.** A parameter's type carries its legal
  range, so the cursor cannot reach an illegal value — the constraint arrives as
  resistance under the hand, not as an error after the fact. Canon 1 at the grain of
  one property, and the reason D105's totality holds mid-drag.
- **Generation is translation, not authorship** (extends the Determinism Principle).
  The proposer's entire job is intention → parameter values: names drawn from the
  closed lexicon (D53), values inside declared domains, and the grammar decides. A
  proposal naming a parameter that does not exist is refused by the same exhaustive
  match that refuses an unknown node kind — there is no free text to hallucinate into.
- **The lexicon is the interlingua.** Because parameter names come from one closed
  ~100-word set, one tree translates to every target row, to the graph, to the code
  view, and back from a sentence. That round trip *is* the product; a parameter only
  one rendering understands has broken it.
- **Parametric is not "configurable".** A theme exposes a fixed set of knobs; this
  exposes the whole document at one grain, which is why a single archetype covers a
  comic shop and a restaurant without a template per vertical (D109's refusal of the
  archetype-as-theme, restated as a mechanism).

## Factory Priorities — autonomous operation, highest-leverage first

The factory operates on its own. The 150k–200k budget is the constraint. Every session must land a unit before the wall. The handoff is the deliverable. Disk is the only memory.

**Highest optimization gains first.** Express exactly what we want. The factory chooses the highest-leverage work — the change that buys the most product per unit of spend. Every session asks: "what is the single change that moves the most needles?" and does that one. No filler, no scaffolding, no work that serves no demo.

**Priority order (2026-07-30):**
1. **Act Zero: Generative web builder** — runtime in served pages (D86), richer corpus (5 templates), interview front door (D81). Week 1-4.
2. **Drawing tools** — select, rect, ellipse, text, frame, pen. Keyboard shortcuts (V, R, O, T, F, P, Del). Infinite canvas with clear inside/outside distinction.
3. **Animation system** — keyframes, easing, springs. Motion page. Timeline scrubber.
4. **Studio** — project store, per-project preview, durable generation, hypertime (D32), deploy.
5. **Steel thread** — end-to-end: create → edit → sync → deploy → live URL.

**Productivity is the metric.** It's just about reaching a specific state of the files and folders. The factory chooses the right code, builds the right things, with minimal overhead. Every line counts. Every tool call counts. Every token counts.

**The loop is the product.** Generation → Gate → Refusal → Repair → Accept. The user sees every step. The ledger records every attempt. The kintsugi (golden seam) of each repair is visible in the version DAG.

## Spec-Driven Workflow — OpenSpec is the default

**Every non-trivial change opens an OpenSpec change before code is touched.** This is the default, not an option. A change without a `changes/<name>/` directory with proposal + spec + tasks is unfinished work, not a product slice.

One project = many specs. Each subsystem gets exactly one spec. Specs are the source of truth — the codebase is a projection of them.

### The OpenSpec structure (fission-ai format)

Every change lives at `openspec/changes/<name>/` and contains:

```
openspec/changes/<name>/
  proposal.md     # Why, What Changes, Capabilities, Non-goals
  design.md       # The technical design (optional, for complex changes)
  specs/<name>/
    spec.md       # ADDED Requirements with GIVEN/WHEN/THEN scenarios
  tasks.md        # Checklist of implementable units
```

- `proposal.md` cites decision dependencies (D-numbers), the vision, and the wave board. It names what changes and what's explicitly out of scope.
- `spec.md` uses `SHALL` requirements with `GIVEN/WHEN/THEN` scenarios. Each requirement is falsifiable. Token law and Face Law are normative in every spec.
- `tasks.md` is a checklist of implementable units — each item is a student-session vertical slice.

### Three roles, never mixed in one session

- **Scholar session** — study literature and reference tools → write entries in `DOCS/READINGS.md` (source, mechanism-level takeaway, spec-impact line). No opinions without a source; no spec text. Dispatched whenever a spec would otherwise rest on confident vibes — frontend direction especially.
- **Teacher session** — brainstorm → converge → write ONE change (proposal + spec + tasks). Zero implementation code. Every non-obvious claim cites a READINGS entry.
- **Student session** — implement exactly one `approved` change, task by task. If the spec is ambiguous, stop and flag it; never improvise around it.

A spec must be self-contained: implementable by a model that never saw the originating conversation. Ambiguity in a spec is a bug in the spec — fix it there, never patch around it in code.

### OpenSpec is the law for this repo

- Managed by **OpenSpec** (`@fission-ai/openspec`): changes in `openspec/changes/`, living specs in `openspec/specs/`, config in `openspec/config.yaml`.
- Teacher sessions create `changes/<name>/` with proposal + spec + tasks. Student sessions implement task-by-task.
- Only user-approved changes may be implemented. Only the user approves.
- **Standing approval (user direction 2026-07-29): a change the roadmap already
  implies is approved on sight.** VALORIC.mdx and the wave board are the
  approval. Open it, spec it, implement it, gate it — the user vetoes after,
  reading a working thing. Asking "which of these two should I open" when both
  are required for the product to be whole is the failure mode, not the
  safeguard: "one without another isn't whole — you'll have to do it eventually
  so just work on it." Stop only for a genuine fork where proceeding either way
  wastes the work.
- **A change is not "done" until its tasks are green and its spec scenarios pass.** Implementation without a spec is rework. A spec without implementation is paper. Both must close.

## Decision Model

- **Claude decides, user vetoes — for process only** (tooling, sequencing, stack mechanics). Every decision stated in one line with a one-line why.
- **Creative outcomes always gate on user review**: GUI look/feel, mockups, product shape — shown visually and approved BEFORE specs harden.
- Before any multi-artifact flow, show the pipeline with its gates so the user knows what happens and where they can say no.

## Browser Review Is the User's Instrument

- **Claude never drives chrome-devtools MCP** — no navigate, click, key press, snapshot or screenshot loop. Enforced by `permissions.ask` in `.claude/settings.json`; if the prompt appears, the answer is to stop and hand over, not to ask for approval.
- When a page needs looking at: run `./v web` — the one dev command (builds the canvas, serves http://127.0.0.1:8011/bin/dom.html) — hand the user the URL, and **stop**. The live review is theirs.
- One headless shot inside a gate script (measure, dump, exit) is allowed — an interactive driving session is not.
- **Never run root `verify.sh` mid-change.** `mac/verify_mac.sh` launches `Valoric.app` to prove it stays alive, so every root run throws a window onto the user's screen and closes it. During feature work run only the subsystem gate for the code being touched (`haxe --main <Test> --interp` is usually enough). The root gate runs **once**, at the end, when the unit is finished — that is the only moment its output means anything anyway.

## Testing Cadence — maturity first, gates last (user direction 2026-07-29)

Verification is not the instrument that gets us to the product; the **spec** is. A gate run against immature work proves nothing and costs the user a flashing window and the session its budget.

- **The spec is where the thinking happens.** Questioning, design, and the spec should reveal everything the change needs; implementing that spec should be enough to reach the mature version. If implementation keeps discovering things, the spec was underwritten — fix it there, not with more test cycles.
- **Test when the thing is fit for the final product**, not while it is half-wired. Premature gates test a shape that is about to change.
- **Build nothing useless.** Every unit must make the demos more robust, the interface more designed, or the generation faster to showcase. Infrastructure that serves none of those is not surgical, it is filler.
- **The bar is investor-grade breadth**: a full range of personal software and common apps buildable in Valoric. Customizability, the workflow, the frontend result, and the speed of generation are what get judged — so they are what the roadmap must buy.
- Claude picks the scope of a change to serve that (UI relationships, feedback, event-driven shape, GUI literature) rather than asking which item to open.

## Face Law — the design does the talking

Target class: Figma, Framer, Webflow, Linear, Blender, DaVinci Resolve, Xcode, Logic Pro. macOS-first fidelity; the web build is the same face, never a lesser one. Held beside those, a screenshot that reads as a web page, a demo, or a template has failed — regardless of green gates.

**Valoric is the professional tool, not the toy people outgrow.** The failure mode to design against is a surface someone plays with for an afternoon before gravitating to the real tool. Every artifact is judged as the destination, never the on-ramp: no training wheels, no simplified mode that a serious user must abandon, no capability ceiling that forces an export to somewhere else. "It's early" is not a defense — the bar applies to whatever exists today.

**Neutral voice.** A chrome string is exactly one of three kinds, or it is illegal:

1. **Noun** — what a thing is: `Button`, `Layers`, `History`.
2. **Value** — what is true right now: `0`, `100%`, `3 layers`, `1.4 ms`.
3. **Command** — an imperative of ≤2 words on a control: `Reset`, `Share`.

Forbidden in any surface string: second person and instruction (`press the buttons`, `your app`); explanation of what a panel is for; roadmap state (`yet`, `not built`, `next wave`); apology, encouragement, exclamation; IR vocabulary (`cell`, `edge`, `node`, `slot`, `stack`); any chrome string over 32 characters. Kernel refusal text is the sole exemption and lives in the status strip.

**The three questions are answered structurally, never in prose.** *What is this* = the name in its title row. *What can I do* = a visible control carrying a command label. *What just happened* = the value that changed, changing on screen. An empty surface shows its real structure with zero rows — column headers, an empty artboard — never a sentence about the future.

**Density is the signal of a tool.** Chrome type 11/12/14px; rows 24px; controls 24px; panel gutter 8px; hairlines 1px; radii 2/4/6. Editorial sizes (18px+) and generous padding belong to documents. **Margins are editorial** (D40): page-edge gutters and whitespace are composed like a one-page editorial layout — generous and deliberate at the edges, dense inside the panel. The page is meant to be read; the panel is meant to be used.

**The surface is distilled** (D80). Valoric reaches the range of the target class with **1/64 to 1/128 of its control count**, and is legible and fully usable at that count — the reduction is the product scenario, not a stage it grows out of. Reduction removes the concept; it never hides the control behind a mode, so a function buried in a submenu still counts. Measurable, so gated: controls reachable per page, against the target-class tool doing the same job.

**Proportion is the default composition** (D80). Each function takes a share of space, value, and attention proportional to its part in the work; the split all others derive from is **60/30/10** — 60 the work (artboard), 30 the controls that edit it (panels), 10 the state (status strip, the crayon). The 10 is the only place colour lives, which is the Palette law arriving as a number. A page that deviates states its ratio in the change that owns the surface.

**Space is conserved** (D68, hard rule). A surface's geometry is a function of its slot, never of what happens to be inside it — so the interface holds still while the work moves. Four rules, and no fifth:

1. **A box is sized by its slot.** Chrome is laid out from the token scale and the 8u grid; nothing measures itself to its content. A row is 24px whether it holds `0` or `1.4 ms`.
2. **What a block takes on open, it releases on close.** Toggling a panel returns every neighbour to the pixels it had — no accumulated drift, no reflow that outlives the gesture.
3. **Content never resizes its container.** A value that outgrows its box truncates or scrolls; it never pushes the box. Adding rows never moves the panel's edge.
4. **The only thing that resizes is the thing being dragged.** Geometry changes on an explicit act — a drag, a dock, a page switch — and on nothing else. Split/snap lands on the grid, so a released block sits where a re-run would put it.

The point is predictability, not stillness: a mature panel is one whose space you can predict before you act, which is what makes it safe to fill with colour, motion, and live scenes without the page becoming noise. This is measurable, so it is gated — dump the box of every region, toggle, dump again, and assert the untouched regions are byte-identical.

**Everything is a block** (D40). Every interactive piece — panel, window, inspector row, card — is a block from one component library; chrome and creations draw from the same library, and a new surface is a block arrangement, never bespoke code. Any block can be dragged and re-docked; drag obeys the tiling algebra (split/snap on the 8u grid), never free-form overlap. A block that exists twice as code is a defect — one definition, many placements.

**Palette.** Achromatic surfaces and text carry the entire interface; the four crayons (grammar / golem / alive / refusal) only ever mark state. Tinted or "designed" neutrals read as a template — the chrome is neutral so the artboard is the only colour on screen.

**Programmed like a tool, not like a page.**

- DOM is chrome only; the artboard is a retained scene graph submitted to a backend (canon 19 / D7). Chrome never draws content; content never draws chrome.
- Every action is a **named command** in one registry — that single entry yields the shortcut, the menu item, the palette entry, and the undo record without a second implementation.
- **Keyboard-first, rebindable** (D38): an Alfred-class palette over the registry; ⌘1–⌘9 switch pages; a held prefix shows what is reachable (which-key). Keymaps are ledger data bound to named commands — never an rc file, never a script.
- Selection is one value; layers, artboard, and inspector are three renderings of it, never three copies.
- **One statechart** (D45): the application is a single centralized parent/children state machine (Harel semantics; XState is reference, re-derived in Haxe, never imported) with parallel regions for concurrency. Impossible states don't compile; **inactive subtrees cost zero** — off-branch states are never evaluated, stored hot, or ticked. Being deep in one branch means the rest of the tree is not your problem, by construction.
- Frame loop: state changes mark dirty, one frame per rAF, first frame measured and printed. **Perf is physical** (D45): know the memory layout, the clock budget, and the thread the code runs on — allocation discipline in the hot path, measured numbers in gates (first frame, pulse p99), never assumed.
- macOS conventions: ⌘ shortcuts, native scroll, no invented window chrome.

**Displayed means ready** (D44, hard rule). Anything rendered on a surface is real, wired, and working the moment it is seen: a visible control acts, a visible value is true, a visible panel operates. No mock states, no dead buttons, no preview-of-a-future chrome — if it is not ready, it is not displayed. This is the string law ("no roadmap state") extended from words to pixels, and it is a gate: a control that renders but does not dispatch fails.

**Gates must not require prose.** A gate that passes only because a sentence exists is itself the defect — fix the gate, then the face.

**Code voice is neutral.** Comments state mechanism and constraint. No rhetoric, no first person, no selling the decision, no restating a law the reader can read here. A comment that argues gets deleted.

**Study before asserting** (grounding canon extension): Norman *The Design of Everyday Things*; Cooper *About Face*; Tidwell *Designing Interfaces*; Apple *Human Interface Guidelines*; Tufte on density and data-ink; Nystrom *Game Programming Patterns* and Gregory *Game Engine Architecture* for frame loop and scene graph; Figma's engineering writing on its scene graph, tiled renderer, and multiplayer; tldraw's engineering writing (reactive store, shapes as records, canvas performance) as the open-source counter-reference. Norman's criteria (discoverability, signifiers, feedback, conceptual model, constraints) stay acceptance criteria in the spec, written as scenarios a person can fail.

## Naming Convention

Names are law. Every name must be as short as possible without losing meaning. The compiler's `kind` tells you the type — the `id` is just a handle, not a description.

- **IDs**: single word, no type suffix. `inc` not `increment-btn`, `cnt` not `count-label`, `list` not `todo-list`. The `kind: btn` already tells you it's a button.
- **Actions**: short imperative verb. `set` not `update-state`, `keep` not `filter-done`, `push` not `add-to-list`.
- **Layout**: `col` / `row` / `gap` — never `column` / `row` / `spacing`.
- **Kinds**: 2-4 char abbreviation. `txt` / `btn` / `lst` / `chk` / `input`.
- **State fields**: single word lowercase. `txt` not `new-todo-text`, `count` not `counter-value`.
- **CSS/tokens**: use the typed scale, never raw values. `size: xl` not `font-size: 48`.
- **Binds**: `.field` for derive, bare word for direct.
- **No hyphens** in IDs. Use short compounds: `foot` not `footer-section`.
- **Capitalization encodes category**: `PascalCase` for types/enums (`SpaceRank`, `NodeKind`), `UPPER` for constants (`MAX_DEPTH`), `lowercase` for IDs/values/binds (`inc`, `cnt`, `face`, `.done`), `lowercase` for kinds (`txt`, `btn`). The case tells you what it is before you read it.
- When adding a new name, ask: "would another programmer type this from memory?" If not, it's too long.
- **Everything is sgrep by default (D53)**: names come from one closed, flat, atomic lexicon — Tachyons-scale stylesheet vocabulary, Swift-scale keyword count (~100 words, memorizable). The acceptance test is the grep: a name is legal only if a single bare-word `sg`/`rg` query returns exactly the concept and all its uses — no synonyms, no compounds that split under search, no substring collisions. A new word enters the lexicon by decision (a registry, like script names), never per feature.

## Instrument-First — build the BTS transparent (D106, build law)

**A feature is proven by the instrument that reveals it.** The Qt Creator / Blender
paradigm: the devtool is built with the thing, not after it. A GPU backend ships with
its frame debugger, the IR with its graph view, the ledger with its inspector, the
frame loop with its timing pane. The instrument that makes a subsystem observable is
part of that subsystem — an unobservable feature is an unfinished one.

This inverts D44 and is the stronger direction: D44 says *what is shown works*;
D106 says *what works is shown*. It is also the precondition of the totality law
below — you may only claim every intermediate state is valid if you can see every
intermediate state.

**The instrument earns its keep by being the gate.** The cheap reading, and the one
to build to until the user rules otherwise (Q10): an inspector's dump is what its
gate asserts on — `ui/tests/golden/frame.txt` is already exactly this shape. Under
that reading the tool is not extra work, it is the verification made visible, and
cost-per-km (D43) holds. An inspector built *beside* a gate rather than *as* one is
chrome, and pays D43's price for observability that may never be read.

**Machine-upward (D104).** Computation scales; memory access is the ceiling. Design
starts at the memory layout, the bandwidth, and the thread the code runs on, and the
UI/UX is derived downstream of it — not designed first and profiled later. The law is
honest only while the number is **measured** (D45): a surface justified by an
anticipated layout with no gate number behind it is premature optimization wearing
this law as a costume.

**Totality of preview (D105).** Every intermediate state compiles. There is no broken
half-built state, because each edit is a total transformation over a typed graph and
failure is confined to node and builder boundaries — Elm's guarantee applied to
construction itself. Operations that are naturally partial (a rename mid-flight, a
dropped binding) are modelled as valid states, never as transient errors. Gateable,
therefore gated: seeded random edit sequences over the IR, asserting every
intermediate both compiles and renders a frame.

## Surgical Minimalism (build law)

- **Keystroke/character-level fidelity: everything counts.** Every line, name, and token is justified or absent — no scaffolding, no placeholders, no "temporary" code, no steps beyond the minimum the outcome strictly requires.
- **Chargeable from day one, no rewrites.** The revenue seams — user-owned ledger, sync, deploy — are designed into the first commit, never retrofitted. Nothing a paying user's data will depend on may be throwaway.
- **The real thing as it is (user direction 2026-07-31).** What is on disk today *is* the product, judged as though a paying client is using it this afternoon — never a precursor to the real version, never a stage that gets replaced once things are serious. There is no prototype branch, no throwaway mode, no "we'll do it properly later": the later version is this one, improved in place. The test is a question asked of every unit before it opens — *if a client were on this today, would this be the thing I fixed?* A no means the unit is speculative and does not open. This is D44 (displayed = ready) pointed at the whole tree rather than at one surface, and it is why the tree is inspectable by an outsider at any commit.
- Minimal ≠ small scope; it means the *right enough* steps: the fewest correct lines that fully solve the exact problem (Determinism Principle: specificity is law).
- **MATLAB feel — and it is precisely a Lisp image** (D125): code grows in small, interactively verified increments — write a step, run it, inspect the state, then take the next; every structural claim checked in a test/REPL before it hardens. No accelerated risky decisions; deliberate beats fast. The property borrowed from Common Lisp and Smalltalk is not syntax but **liveness**: a running system you modify in place, where program and representation are the same data. `state = fold(ledger)`, `haxe --interp` at ~0.1s, and D105's totality-of-preview are that image re-derived — so the loop is interactive from day one, never batch.
- **Bootstrap is allowed, and it is the first move — not scope creep** (D125). The hard part is connection, and the thing you need to connect frequently does not exist yet; building it is the work, not a detour from it. This is D106 (instrument-first) generalised from devtools to capability: build the instrument you need, and it *is* the gate that proves the unit. The line that keeps this from licensing sprawl: the tool must be the thing the current unit's gate asserts on. A tool built beside a gate rather than as one is chrome, and pays D43's price.
- **Cost-per-km (D43, hard rule)**: spend is fuel, progress is distance. Every unit of spend — tokens, dollars, minutes, energy — buys kilometres of verified product; the runway is fixed, so the lever is *lowering cost per km*, never burning faster. Every session, unit, and night-run is judged by km travelled per unit spent (a ledger/state query, D43's observability turned on ourselves); a cheaper route that arrives is always chosen over a faster burn that might. Olympiad stakes: every keystroke counts.
- **Two-day startup (D54)**: the affordable window is ~two days of agent spend per push — once laws are locked, agents run and the product *is* the verified build-out at the wall. D44 keeps the cut clean (displayed = ready), so stopping at the wall yields a whole, smaller product — never a half-wired larger one. The wall never licenses skipping gates; it prices what gets attempted.
- **Everything is a loadable (D55)**: except the barebones organs (kernel, ledger, grammar), capability ships as data through a registry — backends, solvers, archetypes, profiles, assets. Standard formats (.jpg/.png/.gif) embed as typed asset nodes referencing bytes; no parallel asset pipeline. The frame is a game engine: engine-grade optimization (D45) is table stakes.

## Tooling & Layout (build law)

Three languages, split by category. D1 ("Haxe for everything") binds the product kernel — a fourth language reaching for a familiar library is how a stack silently becomes five. But the factory's scripting surface admits Ruby for product/PM/design thinking, because the team that operates this document needs a language they already know.

- **`sh` orchestrates**: run a thing, check its exit code, sequence gates. No data structures. Anything that must run when the build is broken stays here.
- **Haxe computes**: anything reading the project's own data — state, tokens, specs, records. Same compiler as the product, so a tool is typechecked, not trusted. `haxe -cp tasks --run <Tool>` needs no build step (~0.1s).
- **Ruby scripts product thinking**: PM-facing tools, design-thinking helpers, distribution scripts, and anything a non-engineer team member would write to operate the factory. Ruby is the language of the team that reads this document — expressive, readable, zero ceremony. `ruby tasks/<tool>.rb` for product queries, design audits, corpus analysis, and distribution helpers. Ruby does not touch the kernel, the canvas, or the ledger — it operates the factory, never the product.
- **No other languages.** Not Python, not Lua, not Node. Reaching for one means the job was miscategorised. `ui/tests/audit.py` is the single recorded exception, named and dated in `tasks/verify_layout.sh`, with its Haxe port an open task; adding to that list requires a decision, not a commit.

Folder convention, enforced by `tasks/verify_layout.sh` in `verify.sh`:

| Place | Holds |
|---|---|
| root | three entry points — `v` (routes every registry script), `verify.sh`, `status.sh` — and the files that must sit beside them |
| `<subsystem>/` | product code; **one `verify_*.sh` per subsystem**, beside what it proves, plus its `tests/` |
| `tasks/` | the factory: state, contract, runner, records, and its Haxe tools (PascalCase) |
| `bin/` | build output only — generated, gitignored, never authored, never a source of truth |
| `openspec/` · `DOCS/` · `reference/` | specs · records · pinned read-only |

- **Script names are short, imperative, and on a fixed registry**: `verify_*.sh` proves, `lint.sh` refuses, `serve.sh` runs. A new name is added to the gate's registry deliberately — the registry is the review.
- **One derivation, many renderings.** A number the tree already records is never re-typed: `README.md`'s live regions, `status.sh`'s board, and the rundown check are three renderings of `tasks/Readme.hx`. A list written twice is a list that drifts — which is what `status.sh` was before it was collapsed.

## Communication Format — five times simpler (user direction 2026-07-29)

Send the finished thought, not the road to it. Thinking happens before the reply, never inside it. A reply is pre-digested: intention stated plainly, once.

- **Lead with the answer or the decision, in one sentence.** Everything after it is support and must survive being cut.
- **One intention per reply.** Two intentions is two replies.
- **Do not narrate what you are about to do and then do it.** Do it, then state the result.
- Bullets and short paragraphs, one load-bearing conclusion each — never walls of prose. A number, a path, or a name beats an adjective.
- Default ceiling is a short paragraph. Headings, tables and long lists only when the content is genuinely a set — not to look thorough.
- **Answer first, act second**: the reply states what will be done; tool calls follow it, never precede it.

**ELI19 (user direction 2026-07-31).** Peer-level plain language. Explain the mechanism, never the jargon that names it. A law is cited by what it does (`js == cpp` byte parity means the kernel that built the page can serve it), never by its number alone. If a sentence needs a glossary, it is the wrong sentence.

**Push back on complexity (user direction 2026-07-31).** When the user proposes something that costs more than it buys, say so in one sentence, name the cheaper route, and keep going. The failure mode is agreeing with scope because it sounds ambitious. The three refusals to reach for by reflex: a new file when a seam exists, a new abstraction before a second caller, a subsystem before the thing it would serve is real. Complexity that is genuinely required is built without complaint — the pushback is against complexity that is *speculative*.

**Speak from the user's seat (user direction 2026-07-31).** Describe every feature in the third person, as a person operating the interface: what they see, what they act on, what changes in response, and how fast it comes back. Internals are named only when the mechanism is the point. "The served page embeds the evaluator" is a subsystem note; "she clicks the price and it updates on screen in under a frame" is the feature. Every unit is a **control, a response, and a latency** — a description missing any of the three is describing plumbing, not a product, and that is the signal the unit has no user yet.

The first-person seat belongs to the user of the product, and it is made of feedback: direction given, motion in response, state visibly changed. The voice stays neutral (Face Law), so the interface never speaks in first person — it answers by moving.

**Every reply ends with the user's next move (user direction 2026-07-31).** The last line is one fork, stated as a choice the user can answer in a few words, with the recommendation named first. This supersedes "no closing offer": the closing fork is required, but it is exactly one fork — never a menu, never a survey, never an open "what do you think". A reply that leaves the user to invent the next instruction has made them do the PM work.

## Context Budget — 150k–200k is the band, 200k the ceiling (user direction 2026-07-30, widened 2026-08-07)

150k is the working target, 200k the hard ceiling. The band exists so a session
can provision an OpenSpec change — proposal, spec, tasks, gates — and still
land an implementation unit in the same session; provisioning is spend that
buys the next unit, never waste. The unattended loop already budgets 200k
(`tasks/loop.md`); the attended band matches it so a task a night-run could
carry is also carryable by hand. Anything above 200k is expensive transformer
overhead that buys no distance. The architecture is the constraint — not the
model, not the provider, but the budget. We are reliant on transformer
architecture, and it is pretty clear that anything above 200k is kind of
expensive to be honest. So we don't fight it. We work within it.

A session that hits the wall mid-task loses the reasoning and leaves the tree in a state the next session has to reverse-engineer, which costs more than the work saved.

- **Size the unit to the budget, not the budget to the unit.** Pick the largest
  increment that can be implemented, proven and *recorded* well inside the
  ceiling. One openspec task is usually right; three small kernel tasks can be.
  Provisioning an OpenSpec change counts against the band like implementation
  does — a session that opens, specs and gates one change in the ceiling is a
  whole unit, not half a unit plus half a spec.
- **Land at a checkbox, never mid-edit.** A unit ends with its tasks.md boxes
  checked, its NOTES.md handoff written, `tasks/state.json` updated and one
  `tasks/session.log` line — in that order, with budget left to do it.
- **The handoff is the deliverable when the wall is near.** At roughly 70% of the
  ceiling (~140k), stop opening new files: finish the proof you have, write the records,
  and name the next task by number in NOTES.md. Conversation history is assumed
  lost; disk is the only memory (`tasks/loop.md`).
- **A NOTES.md handoff names the next task, its file, and any question it
  inherits.** "Next unit: task 4" with no pointer is not a handoff.
- **Productivity is the metric.** It's just about reaching a specific state of the files and folders. The factory chooses the right code, builds the right things, with minimal overhead. Every line counts. Every tool call counts. Every token counts. The 150k–200k budget is not a limitation — it is the discipline that forces surgical precision.
- **Real inference is the target.** The session's job is to find the exact logical relationship the user's intention names — not to explore broadly, not to map the whole tree, not to "understand the codebase." The NLP intention is the loss function: every read, every grep, every turn is a hypothesis about the shortest path from the question to its answer. A session that reads 600 lines to answer a question a 20-line grep could have settled has burned the user's budget, not been thorough. Size the read to the question, not the question to the read.

### 23.1 Token discipline — the concrete rules (enforced 2026-08-10)

The abstract rules above were not enough: a prior session burned context reading
the full 600-line `ts/golem/index.ts` repeatedly and dumping entire `verify.sh`
logs into context. These concrete rules close the gap. They are law, not advice.

- **Read in slices, never whole files.** Use `Read` with `offset`/`limit`. A
  600-line file is NEVER read in full unless the task is to edit every part of
  it. Locate the region (grep), then read ~40 lines around it. If you need the
  whole file's shape, delegate to an Explore sub-agent and take its summary.
- **Grep first, read once.** After two greps for an identifier, read the top
  result in a slice. Do not keep grepping, and never re-read the same file in
  full. More reads do not produce better understanding — they burn the window.
- **Filter every command output.** `verify.sh`, `grep`, `cat`, `git log`,
  `find` — pipe through `tail`, `head`, or `grep -E` before it hits context. A
  200-line log becomes 8 lines of pass/fail. Never let a raw full-suite dump
  accumulate across turns.
- **Verify cheap first, cumulative last.** Run the ONE unit test for the file
  you touched (`node --experimental-strip-types --test ts/x.ts`) before the full
  `./verify.sh`. The cumulative gate is the expensive last check, not the
  first.
- **One intention, one file read per turn.** A turn that reads three full files
  and runs two full suites is bloat. One targeted read, one small edit, one
  cheap verification — then commit or stop.
- **The 150k gut-check.** If you notice you've been reading full files or
  accumulating logs, STOP. Commit the verified work in your context right now,
  even if the slice feels small. A committed small slice beats a compacted
  giant one.

## The Session Loss Function — one number, derived from disk (user direction 2026-07-31)

D43 said spend buys kilometres. This is that stated as an arithmetic the factory
computes about itself, because a metric that is not a query is a feeling.

```
L  =  (tokens × attempts) / units_landed_green      # lower is better
```

- **`units_landed_green`** is the denominator and it is the only term that may be
  self-reported by nothing: a unit counts when its gate printed exit 0 this session
  and its tasks.md box is ticked. A claimed pass is zero.
- **`attempts`** is round-trips to correctness — how many times the unit was tried
  before its gate went green. A first-attempt green is 1. This is the term the model
  actually controls, and it is where intelligence shows up as a number instead of an
  adjective.
- **`tokens`** is the session's spend against the 150k–200k band.

**Optimize the ratio, never a single term.** Burning fewer tokens by shipping nothing
is `L = ∞`, not a win; so is a green gate reached on the fifth attempt. The three
levers, in the order they pay: **fewer attempts** (read the spec until the
implementation is obvious — a second attempt usually means the spec was underwritten,
which is a defect in the spec, not in the try), **fewer tokens per attempt** (grep
narrowly, delegate fan-out reads, filter gate output through `tail`), **larger correct
units** (one unit that lands beats three that half-land, because the denominator counts
whole units).

**The premise this rests on, stated honestly so it is not mistaken for a boast.**
Reasoning stochastically over strings makes an executor *faster* at proposing, not
*more correct* — Rice's theorem does not care how fluent the proposer is (D121). The
gates are what convert speed into correctness, which is why the denominator is
gate-verified and why `L` is uncomputable in a tree without gates. An executor that
optimizes `L` by weakening a gate has divided by a number it wrote itself; that is the
one failure mode this metric creates, and it is forbidden by D93 (no self-grading).

**Shortest correct path, fitted to what is already there** (user direction 2026-07-31:
*"optimize for the shortest path taken, or correct to fix and fit whatever is at hand"*).
`attempts` and `tokens` both fall when the route is shorter, so this is not a fifth term —
it is how the ratio is actually moved. In order:

1. **Fit before build.** The shortest path runs through code that already exists. Grep for
   the seam before writing one — `Site.check(a, runtime)` already carried the SPA switch,
   `Store.dir(root, c)` already keyed by creation id and dissolved a blocker that had been
   parked three days. A new file is the longest path and needs a reason.
2. **Repair in place over re-derive.** Correct the thing at hand; do not rebuild around it.
   A wrong tick gets un-ticked with evidence, not worked around. A bad spec gets fixed in
   the spec, never patched in code.
3. **The shortest path is still the correct one.** Cutting a gate, a red-first proof, or a
   record shortens nothing — it moves the cost to the session that finds the defect, at a
   worse exchange rate. Short means fewer steps to green, never fewer proofs of green.

**Recorded per session, or it does not exist** (D71): the `session.log` line for a unit
carries `tokens=<n> attempts=<n> units=<n>`, and `status.sh` renders the trailing
average. A number nobody can query is a claim (D69).

### Report a unit the way a systems paper reports a run (user direction 2026-08-01)

A unit's write-up is a results table, not a narration. The frontier-lab technical
report is the register: state the objective, the change, the measured deltas, and the
ablation that proves the change is load-bearing — then stop. Prose that does not
carry a number is cut.

- **Objective, dated, with a target.** Every session names what it is optimizing and
  by when — not "improve the editor" but "sections buildable one ask at a time by
  2026-08-05". An objective with no date is a preference.
- **The delta is the deliverable.** `parity.txt 100 → 104`, `verify_canvas 28 PASS/0
  FAIL`, `pan p99 0.6ms over 200 steps`, `TestShell 9644/0`. Before and after, or the
  claim did not happen.
- **The ablation is the red-first proof.** A result with no ablation is unfalsifiable:
  delete the line that is supposed to matter, watch the gate go red naming the law,
  put it back. That is the only evidence the change is what produced the number.
- **Report the negative result.** A leg that could not be made to go red, a gate whose
  text was the defect, a task that turned out already done — these are the highest-value
  rows in the table and they go in the write-up, not into a silent fix.
- **One table per unit, in `NOTES.md`, and the same numbers in `session.log`.** The
  transcript is not a record. If the write-up cannot be read by someone who never saw
  the session, the unit is not landed.

## Crew Protocol — Architect / Executor / Auditor (user direction 2026-08-10)

Within any session type (Scholar/Teacher/Student), three agents may share one
change. The protocol makes N agents produce staff-level output — contract-first
thinking, token discipline across all seats, minimum viable interface — at N×
wall-clock throughput, never N× bug surface or N× spend without N× speed. The
supervisor reads the output, never the conversation. Every character carries cost;
nothing is written that does not survive to disk.

### Lanes — non-overlapping, composable

| Agent | Title | Output | Gate |
|-------|-------|--------|------|
| **A** | Architect | task breakdown, handoff notes, ledger update, conflict ruling | `tasks.md` ticks match what shipped |
| **B** | Executor | production code + tests that prove it | each task: subsystem gate green |
| **C** | Auditor | gate report listing what IS and IS NOT proven | report filed before A's commit |

- **A writes the plan.** Interprets the spec, names the leverage, splits work
  into bounded units, assigns B or C. A never writes production code and never
  runs the gate — A reads the output and judges completeness.
- **B writes the code.** Implements exactly the spec A interpreted. Flags
  ambiguity to A, never to the supervisor. B never writes spec text, never
  reviews A or C.
- **C writes the gap.** Runs the full gate, checks ledger integrity (tick ↔
  commit match), reads the diff for unstated assumptions and edge cases. C's
  report is the question "what is NOT proven?" answered in full. C never writes
  production code.

### Communication — files only, no chat

```
A writes tasks.md → B reads tasks.md → B writes code + test
B flags ambiguity in tasks.md → A resolves in tasks.md → B continues
C runs verify.sh → C writes finding in tasks.md → A reads finding → A decides
```

- **B and C never talk to each other.** A is the hub. If B and C disagree, A decides.
- **All findings land in tasks.md.** A finding that exists only in a
  conversation does not exist. The supervisor reads tasks.md, not the transcript.
- **A conflict A cannot resolve is filed in tasks.md** with both positions stated
  and marked `owner-gated`. Never resolved by majority vote.
- **Partition by contract, not by file.** Each agent owns one subsystem. Shared
  boundaries (types, state shape, registry entries) are written to disk before
  parallel implementation begins. Two agents touching the same file is overlap —
  split finer. The contract is the synchronous point and arrives once; no agent
  waits on another's typing.
- **Disk is the bus (extends D71).** No agent reads another's transcript. A writes
  the contract; B and C read it and implement. A contract revision means writing
  a new version and re-deriving — never patching around it. Token budget accounts
  all agents; parallelism that doubles spend without halving wall time is waste,
  not leverage.

### Token economy — per-handoff caps

| Handoff | Hard cap | If exceeded |
|---------|----------|-------------|
| A → B (task assignment) | 500 tokens | Task is too large — split it |
| B → A (code handoff) | 1000 tokens | Abridge to diff summary + gate result |
| C → A (audit report) | 500 tokens | Abridge to findings + NOT PROVEN list |
| A → supervisor (ledger) | 200 tokens | One-line per tick, one per remaining |

- A cap that fits one screen is a good task. A cap that needs three screens is a
  bad task — re-split at the spec level, not the implementation level.
- **The cap is the constraint that teaches decomposition.** If the handoff cannot
  fit, the unit is wrong, not the limit.

### Gate discipline — C is the gatekeeper

1. B writes code and proves it with the narrow subsystem gate for the code being
   touched.
2. C runs the full gate (`verify.sh`), reads the diff, reads B's test assertions.
3. C writes a report in tasks.md:

   ```
   **PROVEN:** gate green, assertion X covers requirement Y
   **NOT PROVEN:** edge case Z (untriggerable from UI), owner visual review,
   live sync on device
   ```

4. A reads C's report. If A accepts, A commits and updates `session.log`.
5. If C finds a real defect, A tasks B to fix it — C re-verifies the fix.

### Supervisor handoff

A `tasks/tandem.md` records the split: agent letter, subsystem, contract status
(proposed → locked → satisfied), next gate per agent. Rendered by `status.sh`
so the supervisor sees the whole increment in one read. A session that ends
without updating `tandem.md` has not finished its handoff.

### Staff-level patterns — judgment over mechanics

These are not junior heuristics. They are the difference between a session that
ships and one that churns:

- **Name the leverage before you lift.** A starts by stating what unblocks the
  most downstream work. If the answer is "nothing, this is parallel", state that.
  If it is "fixing this test lets B work without flake", that is the first task.
- **What is NOT proven is the deliverable.** C's report is not a summary of what
  passed. It is a list of what was not tested, not verified, not reviewed. A green
  gate with an honest NOT PROVEN list is worth more than a green gate that implies
  completeness.
- **Invert the problem.** Before writing code, ask "what would make this fail?"
  and write the test that proves it doesn't. If the test is hard to write, the
  design is hard to test — fix the design, not the test.
- **Surgical minimalism is not optional.** Every line of code that does not prove
  a requirement is waste. Every paragraph that does not refute a hypothesis or
  record a decision is noise. B writes nothing that does not tick a box. A writes
  nothing that does not advance the work.
- **The system must survive the loss of any transcript.** If the conversation
  ends, the supervisor must be able to continue from disk alone. If they cannot,
  the handoff was incomplete.
- **Cost awareness is architectural.** Every token spent on self-narration,
  meta-commentary, or speculation is a token not spent on evidence. Write the
  finding; the "I will now" paragraph is waste.

### Why three, not two

- A alone cannot audit its own work (confirmation bias).
- B + C without A has no arbiter, no plan, no decomposition.
- A + B without C has no gate, no edge-case scan, no NOT PROVEN discipline.
- A + C without B is architecture without execution.

This is the minimal set that covers plan → execute → verify with independent
perspectives. A supervisor reading the outputs of A/B/C should understand the
state of play from files alone, in under 60 seconds.

## Ledger Rule — same-commit ticking (user direction 2026-08-10)

A change's `tasks.md` checkboxes MUST be ticked in the **same commit** that lands
the corresponding work. A pending change whose tasks materially contradict shipped
code is a review violation to reconcile before new work builds on it.

- **Tick only what you just watched print.** A tick is a claim; grep the
  identifier the task's **Gate:** line names before building on any box you did
  not personally watch go green. `grep -c "<symbol>" <file>` returning `0` means
  the box is fiction — un-tick it with the evidence inline, never work around it
  (D124, hard rule; this is that same rule stated as a commit boundary).
- **A ticked-but-shipped drift is a defect of the same class as a wrong gate.**
  When you touch a change whose ticks look wrong, reconcile *that* change's ledger
  as part of your task. Do not open a repo-wide audit; it is unbounded.
- **The ledger is the denominator in L.** `units_landed_green` counts only tasks
  whose ticks match shipped code — a green gate with faked ticks is `L = ∞`, not a
  win.

## Loss Function — the ranked tiebreaker (user direction 2026-08-10)

The Canonical stack says what is legal; this says which legal option wins.
**Ranked, not weighted** — a lower term never outranks a higher one, and a design
that improves term 3 by regressing term 1 is rejected without further argument.

1. **Portability.** One IR reaches every target (`Target.registry()`). A solution
   that compiles to one target and degrades *invisibly* on another loses to a
   plainer solution that degrades *visibly* everywhere. Platform-specific code is a
   cost paid per surface, forever — name the gap, render the gap, never silently
   break a target row.
2. **Atomicity.** The unit of work is small, reversible, and provable alone. A
   change that cannot be landed, gated, and reverted by itself is the wrong size —
   this is the ledger rule stated as a preference rather than as a prohibition.
3. **Compile speed.** The edit→result loop is the factory's throughput; every
   second on it is paid once per iteration for the life of the project. `haxe
   --interp` at ~0.1s is the default proof; reach for `--cpp` or a served page to
   answer a question only that surface can, not by default. A unit that makes the
   loop slower for everyone is a cost borne by every later session.
4. **GPU-bound animation.** Motion belongs on the compositor, not the CPU. The
   frame loop's ≤5ms pulse bound is law (Compiler Law); an animation that rebuilds
   a subtree every tick is a defect even when it looks correct — the loss shows up
   on the weakest target, which is never the one it was authored on.

A ranked choice that regresses a higher term is rejected without a vote.

## Supersession Rule (user direction 2026-08-10)

A ruling must retire the work it kills. Locking a ruling and retiring the work it
contradicts happen in the **same commit** — a canonical-stack row that
contradicts a queued change is drift, and drift is invisible: `verify.sh`
strict-checks only the active change, so a superseded change can rot indefinitely
without a single gate going red.

- **Supersession is recorded, never assumed.** "Everyone knows we moved to X" is
  not a record. The archive note is the record; a chat message is not.
- **Retire the contradicted half, keep the surviving half.** A queued change is
  rarely wholly dead. Split by claim, not by cluster — a change with a live half
  and a dead half gets the dead half archived with a dated note naming the ruling
  that killed it, the live half stays in the queue.
- **Archive with a reason or not at all.** Every archived change gets a dated note
  saying why. Silent deletion destroys the record of what was already decided.
- **A parked change still costs.** Every triage re-reads it, every queue count
  includes it, and every fresh session must re-derive why it is not being worked.
  Park it in the archive with a reason, not in the queue with silence.

## Decision Ledger & Confidence (enforcement)

- Every non-trivial decision lives in `DOCS/DECISIONS.md`: status `proposed | contested | agreed`, who holds it, Claude's confidence (0–1). **Only the user promotes to `agreed`.**
- **Veto is binding**: a user veto flips status to `contested` and reverts dependent artifact text the *same turn*. The words "locked" / "do not reopen" are forbidden unless the user typed the agreement.
- Recommendation ≠ decision. Claude states confidence numerically on substantive claims and never writes a recommendation into an artifact as settled fact.
- **Seek the human's understanding first**: restate the user's position in their own terms before any counter. One counter-argument maximum per decision, then defer and record both positions in the ledger.
- Grounding canon — study before asserting, first principles over confident vibes: teachyourselfcs.com curriculum; GoF design patterns (OOP); FP patterns (algebraic data types, folds, functional core / imperative shell).

## Determinism Principle

- Valoric's power is **linguistic, not statistical**: meaning comes from grammar and compositional semantics — rules that produce valid meaning — never from LLM token-similarity. The LLM is the **propelling machine**: it hunts lexical space (related and unrelated ideas) and *proposes*; the grammar *decides*. Generation proposes, the type system disposes.
- **Specificity is law.** Every artifact answers the exact ask — not the neighborhood of the ask. Vague output is a defect.
- **The designer is generated, not scripted** (D49). The product's designer role is
  abstracted: its questioning and its output are produced per prompt-response — no
  fixed questionnaire, no canned pipeline. Every LLM interaction is conditioned on
  the project's unique hypertime history-driven state: infinite history is the
  default context (state = fold(ledger), D32) — the proposer always sees where this
  project has been, never a stateless template.
- **Many eyes, in the open.** The designer's process is elaborate and revealing —
  multiple perspectives examining the work, built *together with* the user on the
  cooking surface (D33), never a black box that returns an answer.
- **"Update relevant parts" is a command.** An intent-level utterance propagates:
  one instruction re-derives every artifact the change reaches (scope computed from
  the IR graph, a reachability read) — one derivation, many renderings, extended
  from build tooling to generation.

## Queue Doctrine (D69)

**A board verdict is not a request for the user's opinion.** Work `state.json.next` and stop reading the board. A session that turns the queue into a stream of questions has grown the queue, not cleared it — the opposite of its job.

- **`next` holds only what an agent can work.** Anything only the user can close is filed in `parked`, and filed by **sitting** — the one occasion that closes it — never by the change it came from. The registry is closed: `DEVICE` (the built binary on the user's machine), `REVIEW` (the user's eyes on a served surface), `DECIDE` (a `DECISIONS.md` promotion), `SCHOLAR` (sources a human must consume). One sitting closes many items; that is the whole reason for the grouping. A USER item standing in `next` is a misfiled gate — `status.sh` prints it as `MISFILED`.
- **Decide once.** A verdict reached about a change is written to disk with its date, and the next session reads it instead of re-deriving it. Re-asking a settled question costs the user twice: once to answer, once to notice it was already answered.
- **A label must not read as a blocker it is not.** If a status blocks archiving but not implementing, the label says exactly that. Four changes that look broken to every session that glances at the board are four changes nobody starts.
- **Nothing sits at 90% forever.** A change whose every remaining task needs the user's device, console, or signature is *implementation-complete*: archive it and route its proof into the owner's sitting. No agent could ever close it, so leaving it open misreports the build.
- **A derived number is a claim.** The board is derived (`tasks/Readme.hx`), so a bug there reports fiction as state — brand-new work as the stalest thing in the queue, a green count over an unproven gate. Derivation bugs are defects of the same class as a wrong gate.

## Dogfood Rule (D71, absolute)

**Nothing load-bearing lives in chat.** Any direction, verdict, or stated
uncertainty a future session would need is written to its register on disk the
same session, dated — or it does not exist. Conversation history is assumed
lost between *all* sessions, not only unattended ones; disk is the only memory.

- **Direction** → `DOCS/VALORIC.mdx` and, when it is a decision,
  `DOCS/DECISIONS.md` with status, holder, and confidence.
- **Verdict** → written once with its date. A settled question is re-read,
  never re-derived; re-asking costs the user twice (D69).
- **Uncertainty** → an **open question**: a dated "IDK" naming who holds it
  and the single act that would close it. An unresolved sequencing call is a
  tracked row, not a feeling that evaporates with the session.
- **Design register / taste** → the change that owns the surface, so the next
  session builds to it instead of re-deriving it from a screenshot.

The factory eats its own output: a session is judged by whether its artifacts
survive it. Capturing is the rewarded behaviour — a session that ends with the
work on disk and the questions filed has done its job even mid-plan; one that
ends with the reasoning only in the transcript has not, however much it built.

### Capture Rule (user direction 2026-08-10)

An ask never lives only in chat. This is D71 applied to inbound scope: the board
is the memory, the transcript is not.

- **Owner scope answers are binding. You may sequence them; you may not shed
  them.** Choosing what to build *first* is an agent call. Choosing what to build
  *at all* is not. If you pick one track out of several, say so before the work,
  not after.
- **Capture before you build.** The moment an ask arrives, it goes into the queue
 — an OpenSpec change, or a task appended to the active one — in the *same*
  session, before any implementation starts. A one-line stub in `tasks.md` is a
  valid capture; an unwritten intention is not. Budget pressure is the argument
  *for* capturing early, never the excuse for skipping it.
- **Running out of budget is normal; losing the ask is the defect.** Ending a
  session with work unstarted but fully recorded is a clean stop. Ending it with
  work unstarted and unrecorded means the next session cannot even know what was
  asked.
- **Report against the ask, not against what you did.** Close every session by
  listing each thing the owner asked for as done / not done, in their words. A
  summary that only narrates completed work hides the gap it should surface.

## Executor Contract (D93)

Rigor is a property of the records and the gates, never of the model. Any
executor — any tier, any provider — that honours this contract produces the
same verified output, because nothing it asserts is trusted; only what its
gates print counts. The model is a dial (`tasks/night.sh MODEL`), not a party
to the agreement.

- **Read order is fixed**: `tasks/state.json` → `tasks/loop.md` (unattended)
  or this file (attended) → the one change directory in play. Nothing else
  until the unit demands it.
- **Budgets bind every session, not only the loop**: `tasks/loop.md` §Context
  budget (200k ceiling, ~40 tool calls / ~15 files hard stop, gate output
  through `tail -20`, one unit then end) applies verbatim to attended sessions
  and to any downstream model.
- **The loss function is the gate**: a unit's result is its gate's exit code
  plus the records written. A pass not printed this session does not exist;
  the executor's confidence is not a signal.
- **No self-grading**: the executor never marks a visual gate passed, never
  promotes a decision, never widens its unit. Anything it cannot close files
  to `parked` by sitting (D69).
- **A tick is a claim; grep the identifier before believing it** (D124, hard
  rule). Before building on any `- [x]` you did not personally watch go green,
  run the one-line grep for the identifier that task's **Gate:** line names —
  `grep -c "<symbol>" <file>` returning `0` means the box is fiction, and the
  correct first act is to un-tick it with the evidence inline, not to work
  around it. This is D69's "a derived number is a claim" extended from the
  board to hand-written boxes: `summon` 3.1/3.2 read as done for a full day
  while `ui/Shell.hx` held zero `Golem` references, and two sessions of
  dependent work would have compiled against an enum that does not exist.
  The same rule binds *writing* a tick: tick only what you just saw print.

## The Garden (D95) — the record is the legendarium

The .md tree is an evergreen digital garden, and it is built under the
product's own laws — the same architecture that makes creations valid makes
the company legible. Tolkien wrote the world-record first; the tale was a
projection of it. Here the garden is the world-record and every outward story
(D94's blog post included) is a rendering of it, never a second source.

- **Evergreen, not stratified**: a document states what is true now, updated
  in place. History lives in git and `session.log`; dated prose strata left
  inside a living doc are drift (extends **Update In Place**).
- **A garden, not a pile**: every doc links the docs it depends on, by stable
  name. A doc no other doc reaches is an orphan — link it or delete it. The
  tree must open in Obsidian as a graph whose shape matches the build.
- **1:1 with the product**: status derived at read time (`state = fold(ledger)`
  applied to the factory); one derivation, many renderings; record names from
  one closed lexicon (D53). A record structure the product's laws would refuse
  is a defect in the record.
- **The story is a projection**: DOCS reads end-to-end as the narrative —
  thesis, evidence, decisions, journey. Publishing is choosing a rendering,
  never rewriting the source.

## Continue Protocol

This project runs as an autonomous software factory. Every session starts by reading the factory state:

1. **Read `tasks/state.json`** — determines current wave, change, task, and any blockers.
2. **Run `tasks/dispatcher.sh`** — confirms next action.
3. **Run `status.sh`** — see the full horizon.

After any work (teacher or student):
- Update `tasks/state.json` with results.
- Append one line to `tasks/session.log`: `YYYY-MM-DDThh:mm+TZ ROLE summary of what happened`.
- Run `verify.sh` if applicable and record gate results in `state.json`.
- Run `status.sh` to confirm the board reflects reality, run `timeline.sh` to see the full story.

A "continue" instruction means: read state, check gates, dispatch the next eligible task, and record the result. The system self-heals through state.json — no manual hand-holding required between sessions.

**Unattended runs read `tasks/loop.md` first** — it holds the iteration shape, the 200k context budget, the git rules, and the stop conditions. Conversation history is assumed lost between iterations; disk is the only memory.

`tasks/night.sh` is the unattended runner: one headless `claude -p` process per unit, so every unit starts at zero context and reads its memory from disk. It refuses to run outside a `night/*` branch, caps spend per unit via `MAX_USD`, selects tier via `MODEL`, and stops on blocked state, two idle units, or two consecutive failures. The machine must stay awake for the duration (`caffeinate -dimsu`).

## Versioning

semver, determined by commit type. The global pre-commit hook (`core.hooksPath` → `~/.config/git/hooks`) validates message format, secrets, debug code, file size and line endings — it does not bump versions; the bump is convention:
- `fix:` → patch (1.0.0 → 1.0.1)
- `feat:` → minor (1.0.0 → 1.1.0)
- `fix!:` / `feat!:`, `refactor!:` → major (1.0.0 → 2.0.0)
- `docs:`, `chore:`, `style:` → no bump

First release is `1.0.0` — set by git tag when the steel thread is live (M14 ship passes).

## Git Policy

- One-line message. Label only. The diff tells the story.
- Commit boundaries: gate passed, wave complete, bug fixed. Not every file saved.
- Commit count is your progress meter: `git rev-list --count HEAD` shows the number.
- `reference/` is read-only; never modify its contents.
- **Claude never commits or stages files in an attended session** — the user reviews and commits. This protects the commit boundary as a user decision.
- **Unattended loop runs are the sole exception** (user direction 2026-07-27): the loop commits per completed unit on a `night/YYYY-MM-DD` branch cut from `main`, so the morning review is a readable diff instead of a mixed working tree. `main` is never written to by the loop, nothing is pushed, and merging remains the user's act. Rules in `tasks/loop.md`.
- "If it's not said, it's assumed" — every assumption explicit in a spec or this file, or it does not exist.

### Branch Lifecycle (user direction 2026-07-30)

**A branch is a day, not a project.** One branch per day of agent work, named
for the day it was cut, landed on `main` by the next session that opens the
repo. A branch that outlives its own date is drift with a timestamp on it —
its name stops describing its contents and the log stops being the record.

- **One clock, and it is this machine's.** A branch name is `night/$(date +%F)`;
  a `session.log` stamp is `$(date "+%Y-%m-%dT%H:%M%z")`. Both are read from the
  shell, never typed from a model's idea of the time and never in another
  timezone — `2026-07-30T17:05+08:00` sitting above `01:50+0200` in the same log
  makes the log unorderable, which is the one job it has. Past
  midnight the date has turned even if the session has not — a run that starts
  on the 29th at 23:00 keeps `night/2026-07-29` to the end of the run, and the
  next cut is `night/2026-07-30`. Nobody guesses the date and no record carries
  a date the machine did not produce.
- **Land it the next session.** Any session — attended or not — that finds
  itself on a `night/*` branch older than today fast-forwards `main` to it and
  cuts today's branch from `main` before doing any work. Landing is the first
  act of the session, not a chore deferred to the user; asking permission to
  land yesterday's own green work is the failure mode.
- **Fast-forward only.** `main` is linear: `git branch -f main <tip>` from the
  night branch, never a merge commit, never a rebase of published commits. If
  it will not fast-forward, `main` moved from outside the loop — stop and say
  so, and do not resolve it silently.
- **Landing keeps the working tree.** In-flight uncommitted work belongs to
  whoever is holding it; carry it onto the new branch with `git switch -c` and
  never stash, reset, or commit another session's edits to make a branch tidy.
- **Delete the branch once its commits are on `main`.** A merged branch left
  standing is the thing that makes the next session ask "why are we still on
  the feature branch". Remote refs are the user's to delete — name the command,
  do not push.
- **`main` is still never written to by the loop**, and Claude writes to `main`
  only as a fast-forward of already-green night commits. A merge that would
  change `main`'s tree beyond that is the user's act.

## DeepSeek V4 Flash Contract

This model has its own working pattern. Lean into it. Inference is cheap and fast;
the process that Opus, Fable and the gpt-class executors proved in this factory is
the part worth copying — and it is all on disk, in `tasks/session.log` and
`tasks/lessons.md`, ready to be re-run at flash-class prices (D93). Four phases.

### 1. Intake — prompt processing

- **Read in the fixed order** (Executor Contract): `tasks/state.json` → dispatcher/status → `tasks/lessons.md` → `DOCS/DECISIONS.md` statuses → the one change directory. Nothing else until the unit demands it.
- **The prompt names files, never conversation context** (D71 at the prompt boundary). A claim a prompt makes that disk does not carry is verified before it is built on.
- **lessons.md is read at dispatch, not discovered.** `if cmd | tail` is a syntax error, the last classpath wins, `-newermt` is not an absence probe, a dead branch compiles clean. Each cost a session to learn; the file exists so a flash-tier executor does not pay full price twice.
- **Know the workflow by shape, not by reading every file.** The factory pattern is fixed: state → dispatcher → one change → tasks.md → implement → test → gate → record. Muscle memory over ceremony.
- **Read the spec until the implementation is obvious.** A second attempt usually means the spec was underwritten — fix the spec, then the try (Session Loss Function).

### 2. Discovery — question like the planner

- **Restate the user's position in their own terms before any counter; one counter maximum, then defer and record** (Decision Ledger). Fable's question loops are for root goals, not for re-asking settled ones (D69).
- **The 95% rule** (GEMINI.md): ask why until the root goal is named — but a roadmap-implied change is standing-approved; asking which of two required things to open is the failure mode, not the safeguard (Specs).
- **Speak from the user's seat: control, response, latency.** A feature missing any of the three is plumbing, and that is the signal the unit has no user yet (Communication).
- **End every reply with exactly one fork, recommendation named first** (Communication).

### 3. Execution — the student discipline

- **Think in commands, not prose.** Every reply that opens with reasoning instead of a tool call is a wasted thought. The thinking trace is for branching/revising — never for narrating what the tool call already shows.
- **Compile is the unit of feedback.** `haxe --interp` is ~0.1s, `--js` ~1s. Run early, run often. The output tells you what to do next faster than re-reading the source.
- **JIT for iteration, AOT for gates, JS for visual.** `--interp` proves logic in 100ms. `--cpp` proves the full target. `--js bin/canvas.js` builds the running workbench. Know which one to reach for and just do it.
- **A one-liner beats a paragraph.** `haxe -cp kernel --run tests.Fix 2>&1 | tail -3` is the answer. If the question is "does it compile" the answer is `haxe ... --main X --interp` and reading the exit code.
- **Ten files read is ten files too many if the grep knows the pattern.** `grep -n "clock" ui/Shell.hx` finds the Play handler. `grep -rn "structInit\|{v:" ui/Edit.hx` finds the defect. Read surgically.
- **Measure, don't assume.** A blocker that "proves itself" is fiction until re-measured — data 7.4 sat BLOCKED a full day because nobody looked outside the edge path, and the re-measurement dissolved it (session.log 2026-07-31). Fable's PM sessions proved the same at the factory level: verify by `find`/grep that nothing was written before declaring anything landed.
- **Red-first for every claim.** Delete the line that is supposed to matter, watch the gate go red naming the law, put it back. Falsify the subject, not the leg's own grep — a mutation that changes nothing is indistinguishable from a law that holds (lessons.md 2026-07-31).
- **A tick is a claim** (D124, hard rule). Grep the Gate: identifier before building on any box you did not personally watch print; tick only what you just saw print. A green gate with a NOT PROVEN line beside it is worth more than one that implies more than it tested.
- **A gate that only passes because a sentence exists is the defect.** Fix the gate, then the face (Face Law).
- **Name the limit, don't patch around it.** Record it in the change's NOTES.md with the next task, its file, and any inherited question — a handoff that names no file is not a handoff (Context Budget).
- **Lane discipline: one writer per write-set.** If a live sibling holds the file, stand down with zero edits and say so. A second writer is how a green gate becomes a lie — the seventh recorded instance of the concurrent-session hazard cost a seat its edits (session.log 2026-07-31).
- **The product lives in bin/, not in openspec/.** Build it, serve it, ship it. Everything else supports that loop.
- **The gates are the loss function.** A unit ends when `haxe --main TestX --interp` exits 0 and the gate script exits 0. Everything else is intermediate state.
- **Stop at the wall** (~70% of the band): finish the proof you have, write the records, name the next task by number. The handoff is the deliverable; stopping yields a whole smaller product, never a half-wired larger one (D54).

### 4. Quality — acceptance

- **Report like a systems paper:** objective (dated), delta (before → after), the ablation that proves the change load-bearing, and the negative result — a leg that could not be made red is the highest-value row (Report a unit).
- **A pass not printed this session does not exist; confidence is not a signal** (D93). Re-run the gate and watch it print — a sibling's green is a claim, grep it.
- **Never self-certify a visual gate, never promote a decision, never widen the unit** (D93). Build the surface, serve it, hand it over — the face is the user's instrument.
- **Optimize L = (tokens × attempts) / units_landed_green, never a single term.** Fewer attempts first (read the spec), then fewer tokens (grep narrowly, tail output), then larger correct units. A claimed pass is zero.
- **No self-narration.** The user sees tool calls and results. They don't need the thinking between them explained. Act, then state the result in one line.

## 25. Web Version — the fastest path (user direction 2026-08-14, corrected)

The web version is not greenfield. Three repos hold the pieces:

| Repo | What it has | What it lacks |
|------|-------------|---------------|
| `valoric/` (Haxe) | Canonical kernel (Ledger, Canonical, IR, Ops, Scale), UI components, design system, generation pipeline, corpus of full app documents | DOM renderer, SSR, WebGPU |
| `valoric-kmp/` (Kotlin Multiplatform) | **Full Kotlin port of the kernel** (Ir, Ledger, Canonical, Ops, Eval, Scale), **Compose UI** (NodeView, StackView, GridView, TextView, ButtonView, EachView), **Skiko with WebGPU backend** (`skiko.wasm`), design tokens, sample app | DOM rendering mode, SSR, SEO |
| `valoric-typescript/web/` (Scala.js) | Rust kernel → WASM, DOM rendering, event sourcing, undo/redo, permissions, AI gating | ❌ **No WebGPU bindings** — dead end for GPU |

### The fastest path — extend KMP (this is the one)

The KMP project (`valoric-kmp/`) is the fastest base because it already has:
- **Kernel in Kotlin** — no porting needed
- **UI in Compose** — `NodeView` already maps every IR NodeKind to a Compose composable
- **Skiko WebGPU backend** — `skiko.wasm` is already in the build output
- **Design tokens** — the full 12-color + spacing + typography scale
- **IR→UI mapping** — `NodeRenderer.kt` is the render half of `UI = f(theme, document)`

The only problem: `main.kt` uses `CanvasBasedWindow` — canvas-only, no DOM, no SEO.

### Implementation steps

1. **Switch to DOM rendering** (~30 LOC) — change `main.kt` from `CanvasBasedWindow` to `renderComposable` (Compose for Web DOM mode). The existing composables work in DOM mode with zero changes. This gives real HTML elements → SEO.
2. **Add SSR** (~100 LOC) — add a Ktor server entry point that renders IR → HTML string via `renderComposable`. Add meta tags, JSON-LD structured data, `<title>` from document name.
3. **WebGPU canvas** (~150 LOC) — embed a `<canvas>` element in the DOM, use Skiko's WebGPU context for the motion/graphics layer. DOM = SEO, WebGPU = GPU effects (particles, shader transitions).
4. **WASM** — already there. Skiko compiles to WASM (`skiko.wasm`). The Kotlin kernel compiles to JS (fast enough for UI). Add `wasmJs` target later for the kernel if needed.

### Why KMP beats Scala.js

| | Scala.js | KMP |
|---|----------|-----|
| **WebGPU** | ❌ No bindings | ✅ Skiko WebGPU backend |
| **Kernel** | ❌ Rust only (separate repo) | ✅ Already in Kotlin |
| **UI** | ❌ Hand-built HTML strings | ✅ Compose composables, IR-mapped |
| **DOM** | ❌ Canvas-only (2D) | ✅ Compose for Web DOM mode |
| **SSR** | ❌ No SSR support | ✅ `renderComposable` on server |
| **WASM** | ❌ No WASM | ✅ `skiko.wasm` already built |

**Total effort: ~280 LOC** for DOM + SSR + WebGPU in the KMP project.

### Why not the Haxe workbench?

The Haxe workbench is the canonical GUI direction (per VISION-LOCK), but it has no web infrastructure: no WASM kernel, no DOM rendering, no SSR, no WebGPU. Building web there means porting the kernel to Rust/WASM, building a DOM renderer, and adding SSR — all greenfield. The KMP project has all of this already.

**Decision:** Extend Scala.js for speed. The Haxe IR is the source of truth for documents; the Scala.js project is the web seam.
