# Valoric — Canon

*Condensed from `2026-07-26-thesis-roadmap.md`. Each law names its standard pattern — the keyword IS the solution set. Boring, proven, medium-to-fast patterns only.*

## Identity
1. Valoric is a **visual compiler**: apps are data (a typed IR), not code; editing is **projectional** (one artifact, many surfaces; sync bugs unrepresentable).
2. Position: *the open-source app substrate that can't break your app.* Buyer: the iteration victim. Moat: determinism + the ledger.

## IR — the grammar
3. The IR is a **closed algebra**: discriminated unions + branded types; **parse, don't validate**; **make illegal states unrepresentable**.
4. One schema source (**Zod**); serialization is **canonical JSON** (RFC 8785 style) — byte-stable, human-diffable.
5. **Option types, never sentinels**; exhaustive matching; no open integers — all scales are closed enums (`typed-scale`).
6. **Uniform property algebra**: one name per concept across every component.
7. Copy is deep by law; aliasing only explicit. **Events are data**, not closures.
8. **Motion is a typed token**, not a CSS string. Easing/Duration/Spring are closed enums in the IR, interpretable by any render backend.
9. Data-to-view is grammar: `source → λ → view`; edges type-checked; graphs are **DAGs** by construction.

## Kernel — state & logic
9. **Event sourcing**: an append-only ledger of typed transformations; state = fold(ledger).
10. **Immutable snapshots** with structural sharing; undo, replay, versioning, diff are ledger *reads*.
11. Reactive evaluation: topologically ordered, glitch-free DAG propagation; budget **≤5ms per pulse**.
12. Kernel is headless, zero DOM dependencies, zero renderer knowledge; proven by type-level + property-based tests.

## Projections — the workbench
13. **The workbench is a creation**: the shell (panels, tabs, layout) is an IR document, rendered by the same kernel as user creations. Every panel is a projection — graph, code, run, properties — chosen by the user, composed by the same layout algebra.
14. **Tiling, not stacking**: the workbench layout is a **closed split/snap algebra** (proven in PIE's 549-line core). Regions dock to edges at a hard 8u grid. No free-form overlap — every panel has a geometric place, keyboard-navigable. This is komorebi for design tools: predictable, composable, never fighting alignment.
15. One IR, zero sync: Graph, Layout, Text, Run are read-write projections (**CQRS read models** over the ledger).
16. **Direct manipulation ≤100ms**; invalid connections refuse visibly, quietly, with the reason.
17. **Renderer-agnostic by law**: the DOM is workbench chrome, never the creations' substrate. Stage and runtime draw through one swappable render backend — Canvas2D now → WebGL → WebGPU → Metal → Vulkan — a closed `Backend` enum in the kernel. The IR defines the scene; the backend executes the frame. Motion tokens (easing, duration, spring) are backend-interpreted, never CSS-emulated. The IR carries semantics, so the accessibility tree and the render tree are both projections.
17. Identity is kept: Instrument Serif, warm paper, golem, refusals in plain language.

## Golem — the LLM
18. **Generation proposes; the type system disposes.** The LLM emits IR only — never code strings.
19. **Two gates**: schema parse (shape), then graph type-check (meaning); failures return the error and retry. A failed generation is unrepresentable — therefore unbillable.
20. Every accept/reject is a labeled preference pair over a closed action space — the corpus compounds.

## Runtime & distribution
21. **Runtime-first, cross-platform from commit one**: an interpreter over the IR, compiled to any target through Haxe's compile chain. Web (Canvas/WebGL/WebGPU), desktop (Metal/Vulkan), mobile (OpenGL ES). The same IR, the same kernel, one binary per target. Cross-platform isn't inherited — it's designed into the render interface at the IR schema level.
22. **Shareable from first keystroke**: every creation is a live URL — no build or deploy step between making and sharing. **Remix is a URL parameter**: a ledger fork with a parent pointer. The runtime is the distribution.
23. **The IR is the scripting language**: extending a creation means adding IR nodes to the ledger — no second language, no plugin SDK. The kernel interprets every node identically whether authored by canvas, text, or golem. **Typed-FFI** is the extension boundary: external calls (API, file, database) go through IR-gated wrappers that preserve validity.
24. Export-to-code (React/Swift) is escape hatch + paywall, not the product.
25. Ship **self-contained**: one URL, one binary, no dependency chains; one typed config artifact (config is IR too).

## Stack — CONTESTED (ledger D1–D2, not agreed)
24. Language: **contested — user prefers Haxe for everything (2026-07-26).** Claude rec revised to **Haxe everywhere (0.75)** — prior Nim rec and TS/React rec both retracted. Haxe gives ADTs with exhaustiveness, compiles to JS/C++/C#/JVM, one codebase from kernel to spatial. Risks: GC on native, indirect WASM — both manageable. Styling still contested (D2). No downstream artifact may assume a winner until the user promotes.

## Enforcement — the canon compiles
25. **Machine-enforced canon**: what can be linted becomes custom lint rules in the chosen stack's strictest toolchain (no sentinels, no off-scale literals, no open unions, no raw hex); what can't be linted becomes types; what can't be typed becomes tests. Human code and golem code pass the **same gates**. (Agreed — D8; tooling awaits D1.)

## Economy
26. **Open-core**: the substrate is OSS — the recipe public is the distribution. Sell the bottling plant: hosted sync + one-click deploy, **$40/mo flat, no credits ever**.
27. **Local-first**: the ledger is user-owned; telemetry opt-in; the paid tier *is* the ledger, replicated.

## Order of work (every step user-gated)
28. Mockup 04 (visual gate) → typed-scale → ir-kernel → reactive-state → panel-shell + canvas → golem boundary → runtime + deploy + $40. Spatial/XR backend is a Cohort-3 projection, funded by revenue — never built before first dollars.

## Falsifiers
29. Dead if: the student LLM can't implement the specs; the algebra needs space-reopening escape hatches; the split-screen benchmark shows no measurable win; the ledger's data proves inert.
