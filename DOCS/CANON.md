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
8. Data-to-view is grammar: `source → λ → view`; edges type-checked; graphs are **DAGs** by construction.

## Kernel — state & logic
9. **Event sourcing**: an append-only ledger of typed transformations; state = fold(ledger).
10. **Immutable snapshots** with structural sharing; undo, replay, versioning, diff are ledger *reads*.
11. Reactive evaluation: topologically ordered, glitch-free DAG propagation; budget **≤5ms per pulse**.
12. Kernel is headless, zero DOM dependencies, zero renderer knowledge; proven by type-level + property-based tests.

## Projections — the workbench
13. One IR, zero sync: Graph, Layout, Text, Run are read-write projections (**CQRS read models** over the ledger).
14. Shell: **VSCode workbench grammar** (docked regions, hard 8u grid, geometry/symmetry) × **Resolve page modality**; Run is the persistent viewer.
15. **Direct manipulation ≤100ms**; invalid connections refuse visibly, quietly, with the reason.
16. **Renderer-agnostic by law**: the DOM is workbench chrome, never the creations' substrate. Stage and runtime draw through one swappable render backend — Canvas/WebGL today, **WebGPU** when boring, XR/spatial when the hardware earns it. The IR carries semantics, so the accessibility tree and the render tree are both projections.
17. Identity is kept: Instrument Serif, warm paper, golem, refusals in plain language.

## Golem — the LLM
18. **Generation proposes; the type system disposes.** The LLM emits IR only — never code strings.
19. **Two gates**: schema parse (shape), then graph type-check (meaning); failures return the error and retry. A failed generation is unrepresentable — therefore unbillable.
20. Every accept/reject is a labeled preference pair over a closed action space — the corpus compounds.

## Runtime & distribution
21. **Runtime-first**: an interpreter over the IR; creations run wherever the host runtime runs — web now, **Tauri** wrap later. Cross-platform is inherited, not carried.
22. Export-to-code (React/Swift) is escape hatch + paywall, not the product.
23. Ship **self-contained**: one URL, one binary, no dependency chains; one typed config artifact (config is IR too).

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
