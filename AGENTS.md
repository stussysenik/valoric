# AGENTS.md — Universal Agent Bootstrap & Multi-Implementation Harness

**Every model reads this file first.** DeepSeek V4 Flash, Claude, Gemini, GPT — none is the source of truth. The documents are the source of truth. The gates are the quality enforcement. The model is a replaceable builder.

## Multi-Implementation Lineage & Repository Map

Valoric is designed as a universal representation platform across three linked repository implementations:

1. **`~/Desktop/valoric` (Main Repo — Core Platform)**
   - **Engine**: Haxe / Rust / Native Metal & WebGPU Core.
   - **Role**: Universal IR compiler, multi-target emitter, statechart engine, and production desktop/web substrate (`verify.sh`, `exe.sh`).
   - **Kernel**: Ledger (event sourcing), Canonical JSON, IR (intermediate representation), Ops, Scale — all Haxe.
   - **UI**: Haxe components compiled to canvas.js via vite (Haxe `--js`). Canvas-based rendering.
   - **IR**: Complete document model — nodes (stack, grid, text, button, input, each, screen, img), cells, edges, layout, style. Corpus has full app documents (studio, feed, gallery, menu, queue, stock, tracker, split, todos, sect/hero, sect/feat, sect/price).
   - **Gaps for web**: DOM renderer, SSR, WebGPU, WASM kernel.
   
2. **`~/Desktop/valoric-typescript` (TypeScript Harness & Generative Loop)**
   - **Engine**: TS / React / Vite / Tauri / Oxlint (`pnpm check`, `npx tsx ts/test.ts`).
   - **Role**: High-velocity generative loop, web-native catalog validation (`ts/breakterapy/catalog.ts`), app ladder (`apps/rung-*`), dynamic token studio, and web emitter proof bench.
   - **`web/` (Scala.js)**: Web front end with Rust kernel compiled to WASM. `App.scala` (entry), `Surface.scala` (Point/Describe/Rewind/Propose verbs, DOM rendering), `WasmBinding.scala` (12 free functions + HistoryEngine/LogEngine over WASM). Already has event sourcing, undo/redo, permissions matrix, AI proposal gating.
   - **`core/` (Rust)**: Kernel with WASM support (wasm-bindgen). Exposes fold_events, coalesce_events, canonicalize_log, validate_state, apply_op_to_state, hash_op, invert_op, analyze_events. Also LogEngine and HistoryEngine classes.
   - **`ts/`**: React/Vite harness consuming the same WASM kernel.
   - **`templates/`**: hero, product, portfolio, tool, gate — generated document templates.

3. **`~/Desktop/ir-experiment` (Nim Attempt)**
   - **Engine**: Nim / Playwright / Web AST compiler (`ir_experiment.nimble`).
   - **Role**: Initial high-performance IR & AST experiment, Nim IR specification (`DOCS/NIM-IR-SPEC.md`), and deterministic grammar verification.

---

## Boot Sequence — In Order, Every Session

1. **This file** — `AGENTS.md` (shared bootstrap & repository map)
2. **`CLAUDE.md`** — local working law; what must be true
3. **`DOCS/AGENT-REASONING.md`** — the -1→0→1 execution contract
4. **`DOCS/EXECUTION-STYLE.md`** — the artisan loop: how an Opus-class session executes
5. **`tasks/state.json`** — where the build stands right now
6. **`DESIGN.md`** — closed design system tokens (`DESIGN.md` + `ts/design/tokens.ts` / `ds/valoric.css`)
7. **`DOCS/PICKUP.md`** — five-minute quick start
8. **`DOCS/VALORIC.mdx`** — live thesis, canon, evidence, decisions, and open gates

Do not read broadly. Read the slice's spec and its source. Research is 2–3 targeted reads per question, not a full-repo scan.

---

## The Document Map — Where Each Question Is Answered

| Question | Primary File | Cross-Repo Path |
|---|---|---|
| What must be true? | `CLAUDE.md` | `~/Desktop/valoric/CLAUDE.md` |
| How is it built and verified? | `DOCS/FACTORY.md` | `~/Desktop/valoric/DOCS/FACTORY.md` |
| How does an artisan session execute? | `DOCS/EXECUTION-STYLE.md` | `~/Desktop/valoric-typescript/DOCS/EXECUTION-STYLE.md` |
| What are we pointing at? | `DOCS/VISION.md` & `DOCS/VISION-LOCK.md` | `DOCS/VISION.md` |
| What can a person actually do? | `DOCS/PRODUCT.md` + `DOCS/PRODUCT-FULL.md` | `DOCS/PRODUCT-FULL.md` |
| What is the Nim IR specification? | `DOCS/NIM-IR-SPEC.md` | `~/Desktop/ir-experiment/SPEC.md` |
| What is the TS harness & catalog? | `ts/breakterapy/catalog.ts` | `~/Desktop/valoric-typescript/ts/breakterapy/catalog.ts` |
| When, and behind which gate? | `DOCS/ROADMAP.md` | `DOCS/ROADMAP.md` |
| Who decided what, at what confidence? | `DOCS/DECISIONS.md` | `DOCS/DECISIONS.md` |
| How does a third party parse the log? | `DOCS/FORMAT.md` | `DOCS/FORMAT.md` |
| Where does the build stand? | `tasks/state.json` | `tasks/state.json` |
| What happened, in order? | `tasks/session.log` | `tasks/session.log` |
| What colors, sizes, spacing? | `DESIGN.md` | `DESIGN.md` |
| What apps, which order? | `DOCS/APP-LADDER.md` | `DOCS/APP-LADDER.md` |
| How does the generative loop work? | `DOCS/GENERATIVE-LOOP.md` | `DOCS/GENERATIVE-LOOP.md` |
| What is the product strategy? | `DOCS/PRODUCT-STRATEGY.md` | `DOCS/PRODUCT-STRATEGY.md` |
| How do parallel agents work? | `DOCS/LAUNCH-FACTORY.md` | `DOCS/LAUNCH-FACTORY.md` |
| What is the git discipline? | `DOCS/GIT-PROTOCOL.md` | `DOCS/GIT-PROTOCOL.md` |
| How does the night loop work? | `DOCS/NIGHT.md` | `DOCS/NIGHT.md` |
| What keeps the machine the user's? | `DOCS/DEV-OPS.md` | `DOCS/DEV-OPS.md` |
| What is the competitive position? | `DOCS/PAPER-VS-VALORIC.md` & `DOCS/FIGMA-VS-VALORIC.md` | `DOCS/PAPER-VS-VALORIC.md` |

A settled question is re-read, never re-derived.

---

## Before Acting — The Five Gates

1. Translate the raw request from `-1 -> 0`: user, job, artifact, constraints, approval boundary, loss functions, mode, and falsifiable gate.
2. Translate the brief from `0 -> 1`: relevant context, red repro, smallest vertical slice, focused verification, critic pass, and durable checkpoint.
3. State facts, inferences, hypotheses, and `NOT PROVEN` claims separately.
4. Ask only a blocking question. Otherwise choose a reversible default and act.
5. Never use generated LOC, agent activity, or green internal tests as a substitute for user value, trust, payment, or artifact quality.

---

## Design System Discipline — Every Pixel, Every Session

The token set is closed (`DESIGN.md`). Every surface paints `UI = f(theme, document)`.

- **12 colors** (dark/light): bg, surface, surface2, border, borderStrong, text, textDim, textFaint, accent, accentHover, accentPressed, danger
- **6 type sizes**: display 28, title 20, heading 15, body 13, label 12, caption 11
- **9 spacing values**: 2, 4, 8, 12, 16, 24, 32, 48, 64
- **5 radii**: control 2, card 4, panel 6, dialog 8, pill 999
- **5 motion durations**: instant 0, fast 90, base 150, slow 240, deliberate 360

A hex literal, a px literal, or a color outside this set is a defect. A new token is a decision, not a convenience.

---

## Generative Quality — The Depth Gate

Every generated app, template, or component must pass:
1. Grammar-valid fold (`validateState` returns null)
2. Component count ≥ MIN_COMPONENTS
3. Deterministic (build twice, same bytes)
4. Responsive (readable at 320/768/1440 px)
5. Named refusals (every rejection names rule + path)
6. Token-only (no literal colors/sizes outside the seam)

See `DOCS/GENERATIVE-LOOP.md` for the full protocol.

---

## Operational Rules & Kintsugi Learning

The repository law is `CLAUDE.md`. The sprint cadence is `CODEX.md`. Gemini-specific surface rules remain in `GEMINI.md`. All agents share the execution harness in `DOCS/AGENT-REASONING.md` and the session shape in `DOCS/EXECUTION-STYLE.md`.

- **Git Protocol (`DOCS/GIT-PROTOCOL.md`)**: Every agent commits its finished work automatically — a phase whose gates are green on a settled tree is committed by the agent so the next agent starts clean; in-flight churn is never committed. Commits are local and frequent — one closed slice, one commit.
- **Kintsugi Learning**: Refusals are recorded automatically as labeled data. Every error logged with path and rule informs the next repair. Context shrink target: $200\text{k} \rightarrow 150\text{k} \rightarrow 100\text{k}$.
- **Overnight Loop (`DOCS/NIGHT.md`)**: The unattended overnight loop (`night.sh` + `.opencode/agent/night.md`) runs one gate-green phase per session.

