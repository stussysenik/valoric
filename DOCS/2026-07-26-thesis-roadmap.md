# Valoric — Thesis Roadmap: The Grammar, the Substrate, the Ledger

*Author: Claude (teacher session), 2026-07-26. Synthesis of: the conviction memo (2026-07-25), the typed-scale proposal, the 5-step build sequence, the Lazarus study (tsoding, "IDE we forgot about"), the stack lock, and the workbench design direction. This supersedes the stack notes in `07-25-2026.md`.*

---

## Abstract

Application construction can be a **closed algebra**: a typed intermediate representation whose every surface — visual canvas, text, running app — is a *projection* of the same artifact, so that invalid programs are unrepresentable and synchronization bugs are impossible by construction rather than handled. Within that algebra, the LLM is demoted from author to *proposer*: generation is selection over a closed space, gated twice (schema, then graph type-checker), which makes failed generations unbillable because they are unrepresentable. The by-product of this discipline is the asset incumbents cannot have: an append-only ledger of typed, valid transformations — simultaneously the product's version control, its sync (the revenue), and its proprietary data.

---

## Roadmap

```mermaid
gantt
    title Valoric — from substrate to first dollars
    dateFormat YYYY-MM-DD
    section Gate 0 · Look
    Mockup 04 (docked workbench, user gate): m0, 2026-07-27, 7d
    section Cohort 1 · Substrate
    typed-scale (student impl, OSS drop 1): t1, 2026-08-03, 14d
    ir-kernel spec + impl (OSS drop 2): t2, after t1, 21d
    reactive-state DAG evaluator (OSS drop 3): t3, after t2, 21d
    section Cohort 2 · Surface
    panel-shell + enactive canvas: t4, after t3, 35d
    golem boundary (two-gate LLM): t5, after t4, 21d
    section Cohort 2 · Revenue
    runtime + deploy + bottling tier ($40 flat): t6, after t5, 28d
    Split-screen wound demo + HN launch: milestone, after t6, 1d
```

Build in public throughout (X/GIF cadence per the memo); each OSS drop is independently demoable.

---

## Pillar I — The Grammar (what is true)

The IR is a closed algebra: discriminated unions + branded types, Zod-schema'd, canonically serialized, human-diffable. If a program can be represented, it compiles and runs. This was already the thesis; the Lazarus study (tsoding, 2026-07) sharpened it into law-level constraints:

Lazarus/Delphi proved the loop (palette → form → generated code → native binary) and users loved exactly the parts Valoric keeps: *"It keeps track of things"* — deterministic designer↔code sync, pre-AI codegen. But Lazarus syncs **two** sources of truth (.lfm + .pas), and every failure tsoding hit on stream lives in that seam. Valoric is **projectional**: one IR, zero sync. Graph / Layout / Text / Run are read-write projections of the same artifact (precedent: JetBrains MPS, made approachable).

Constraints promoted into the ir-kernel spec, each traceable to an observed Lazarus failure:

| Law | Lazarus failure it erases |
|---|---|
| Option types, never sentinels | `ItemIndex = -1`; "GetSelected should return an optional — literally no way except iterating" |
| Uniform property algebra (one name for one concept, all components) | `Caption` vs `Text` vs `Lines` — "they call it differently every time" |
| Copy semantics defined in the IR (duplicate = deep by law; sharing only explicit) | copy-pasted button silently shared `OnClick` — his one on-stream "bug" |
| Events are data (inspectable wiring in the IR) | the events tab was the *praised* part — keep it, as data not closures |
| Data-attached-to-view is first-class grammar (source → λ → view) | attaching typed data to a list item is where the stream stalled |
| Immutable snapshots; every mutation is a new IR state | undocumented ownership — "if it doesn't free it, oopsy daisy" |
| Two-gate LLM boundary: schema parse (shape), then graph type-check (meaning); failures rejected with error fed back for retry | — schema-valid ≠ semantically valid; the "cannot output a broken app" claim is false without gate two |

`typed-scale` (change already drafted) is the algebra's smallest complete proof: taste as a lower bound — the worst representable design is still coherent.

## Pillar II — The Substrate (what it runs on)

**Stack: CONTESTED — see `DECISIONS.md` D1.** User's lean: Nim / Haxe / C#. Claude's recommendation is TypeScript everywhere (0.85), reasoning recorded once here: (1) the LLM-training-distribution argument (the leverage model requires a language the student model speaks natively — kills Nim, Haxe; C, C# survive it but lose on 2–3); (2) one language = the IR defined once, kernel and canvas share one type system, no WASM↔JS serialization on the hot path (the 5ms-propagation / 16ms-feedback budgets live or die there); (3) every target platform already embeds a JS engine — cross-platform is inherited, not carried. VSCode is the existence proof: one TS codebase → Windows/macOS/Linux/browser. Haxe's real appeal was a category error: its superpower (one source, many targets) is the thing Valoric *is* — the IR is the source language, export backends are the targets. You don't write a compiler in a multi-target language; you ship one.

**Runtime-first, not export-first.** "A better moldable Flutter": creations run on a Valoric runtime that interprets the IR — cross-platform (web everywhere; Tauri wrap for desktop) from the first drag, no export step required to *run* anywhere. Export-to-code (React/Swift) demotes to escape hatch + paywall. Lazarus's loop on Flutter's architecture. Incumbents sell code generation; Valoric sells a living artifact.

**Workbench design grammar: VSCode's docked shell × Resolve's page modality.** Everything docked (activity bar / side region / stage / status bar), hard 8u grid, geometry and symmetry; Graph/Layout/Text/Run as page-modal toolbars over the stage; Run persists as the ever-present viewer (Resolve's viewer pattern). Valoric identity (Instrument Serif, warm paper, golem, quiet refusals) is kept deliberately — adopt the shell's discipline, not its slate-gray anonymity. Mockup 03's floating-panel grammar is retired; Mockup 04 gates on user visual approval before the canvas spec hardens. One more Lazarus lesson, distribution-side: ship self-contained — one URL, one binary, never a dependency chain.

## Pillar III — The Ledger (the under-used data growth)

The intuition "data growth is under-developed" — named and made structural:

Every mutation in Valoric is a **typed transformation appended to a ledger** (the immutable-snapshot rule makes this free). Incumbents' equivalent is a pile of string diffs and discarded chat logs — process exhaust. Valoric's process *is* structured data, and it compounds four ways:

1. **Product features for free:** undo, replay, time-travel debugging, versioning, human-readable diffs — all reads of the ledger. "12 steps · replayable · local file" was already in Mockup 03's footer; this makes it architecture, not caption.
2. **The proprietary corpus:** every golem proposal + accept/reject is a *labeled preference pair over a closed action space* — fine-tuning and eval data of a kind no string-generating incumbent can collect. Every finished creation is a provably-valid program for the few-shot library.
3. **The benchmark:** the split-screen demo's metrics (retries-to-valid, behavior-preserved-under-edit) are ledger queries, not instrumentation built later. Falsifier #3 from the conviction memo becomes measurable in week one.
4. **Roadmap signal:** refusals ("can't be said") logged against grammar rules show exactly where the algebra pinches — which rules to extend next, evidenced not guessed.

The alignment that closes the loop: the ledger is **local-first and user-owned** (telemetry strictly opt-in — this is load-bearing for the "owned, not rented" positioning), and the $40 bottling tier is *the ledger, synced and deployed*. The revenue object and the data object are the same object. Obsidian sells Sync; Valoric sells the ledger's movement.

## The Economy (unchanged from the conviction memo, restated)

Open-core: the substrate (scale, kernel, graph, canvas, runtime) is OSS — the recipe is public because the recipe being public is the distribution. Revenue is the bottling plant: hosted sync + one-click deploy, **$40/mo flat, no credits ever** — a sentence incumbents cannot say without abandoning text-as-truth. Wedge buyer: the iteration victim. Launch string: *the open-source app substrate that can't break your app.* Default-alive math: ramen ≈ 55 subs; 1,000 subs = $40K MRR.

## Falsifiers (memo's three, plus one)

1. Student LLM can't implement formal specs without heavy correction → leverage model leaks.
2. The closed algebra can't express a real app without space-reopening escape hatches → core claim dies (typed-FFI is a first-class ir-kernel requirement).
3. Split-screen benchmark shows no measurable win → determinism is marketing.
4. **New:** ledger data proves inert — if accept/reject pairs and refusal logs don't measurably improve proposal quality or roadmap decisions by Cohort 2's end, Pillar III is a story, not a moat.

## Decision log (today)

- Stack: TS recommended (0.85); user veto stands — **contested**, tracked in `DECISIONS.md` D1; nothing downstream assumes it.
- Runtime-first adopted; export demoted to paywall/escape hatch.
- Projectional (one IR, zero sync) adopted over Lazarus-style two-way sync.
- Workbench grammar: VSCode shell × Resolve pages; Mockup 04 is Gate 0.
- Ledger promoted to pillar; falsifier 4 added.
