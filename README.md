# Valoric

## Own thoughts

Valoric is a machine, representation, teaching, general frontend, run anywhere hardware, cross-platform and like supported stack and generation: React/Svelte/Vue. Maybe at the beginning if we solved Lit components, then the idea is that you could choose any like motion.dev, GSAP library. This is a testament to the test of time. Build something atomic, that will still hold true in the next decade of frontend.

**The product is Haxe, permanently** (D137). `clojure-valoric` was the proof bench — a Lisp proves points fastest — and what it proved is direction here, never a second product: **hot reload with every editor** (edit in the canvas, the text surface or the graph; the running creation and the served page update in place, state preserved), a **fully done workbench** (Resolve page model, device frames, logic graph, history in every pane), and **greenfield and brownfield alike** (the browser is the ingest machine, git history becomes provenance, static-in-git is the launch-real tier). Haxe code will never go out of fashion.

Essentially we're trying to solve the one and same problem. How do we have one universal represenation?

**The open-source substrate where invalid software is unrepresentable.**
Application construction is a closed algebra. Apps are data — a strict typed IR — and the canvas, the text, and the running app are *projections* of one artifact. Invalid programs and sync bugs are unrepresentable, not handled. The LLM is demoted from author to proposer behind two gates (schema parse, then graph type-check), so a failed generation cannot exist and cannot be billed. Every mutation, down to the keystroke, is a typed event in an append-only, user-owned ledger: infinite history, undo/replay/branch/diff for free — and the revenue object and the data moat are the same object.

> **The sentence no incumbent can say:** *you cannot be billed for a failure — failures are unrepresentable.*

### Multi-Implementation Ecosystem & Lineage

Valoric's architecture spans three synchronized repositories representing its evolution and multi-target substrate:

1. **[`~/Desktop/valoric`](file:///Users/s3nik/Desktop/valoric) (Main Core Platform)** — Haxe / Rust / Native Metal & WebGPU substrate. The primary compiler, universal IR engine, statecharts, and production desktop/web workbench (`verify.sh`, `exe.sh`).
2. **[`~/Desktop/valoric-typescript`](file:///Users/s3nik/Desktop/valoric-typescript) (TypeScript Harness & Generative Loop)** — TS / React / Vite / Tauri harness (`pnpm check`, `npx tsx ts/test.ts`). Features high-velocity generative loops, breakterapy catalog validation (`ts/breakterapy/catalog.ts`), app ladder (`apps/rung-*`), and web emitter proof bench.
3. **[`~/Desktop/ir-experiment`](file:///Users/s3nik/Desktop/ir-experiment) (Nim Attempt)** — Nim / Playwright AST compiler (`ir_experiment.nimble`). High-performance IR proof of concept and deterministic grammar specification ([`DOCS/NIM-IR-SPEC.md`](DOCS/NIM-IR-SPEC.md)).

| Door | Start here |
|---|---|
| **Developer** | [Architecture](#architecture) · [Build and verify](#build-and-verify) · [Repo map](#repo-map) |
| **Designer** | [Face Law](#face-law) · [The workbench](#the-workbench) · [Review is the user's instrument](#review-is-the-users-instrument) |
| **Product** | [The wound](#the-wound) · [User journey](#user-journey) · [Pricing](#pricing-and-economy) |
| **Investor** | [Evidence](#evidence) · [Roadmap](#roadmap) · [Falsifiers](#falsifiers) · [Decisions](#decision-ledger) |

Everything below the status line is derived from disk on every regeneration — see [how this file stays true](#how-this-file-stays-true). Depth beyond this file lives in [`DOCS/VALORIC.mdx`](DOCS/VALORIC.mdx), the single live source of truth.

### Documentation Knowledge Base & Index

The repository contains a complete, self-contained documentation suite in [`DOCS/`](file:///Users/s3nik/Desktop/valoric/DOCS):

| Domain | Document | Key Purpose & Spec |
|---|---|---|
| **Thesis & Vision** | [`DOCS/VALORIC.mdx`](file:///Users/s3nik/Desktop/valoric/DOCS/VALORIC.mdx) | Single live source of truth: thesis, canon, evidence, decisions, roadmap. |
| | [`DOCS/VISION.md`](file:///Users/s3nik/Desktop/valoric/DOCS/VISION.md) & [`DOCS/VISION-LOCK.md`](file:///Users/s3nik/Desktop/valoric/DOCS/VISION-LOCK.md) | Locked one-product Haxe/Rust/TS direction. |
| | [`DOCS/CONSTRUCTIVE_MODELING.md`](file:///Users/s3nik/Desktop/valoric/DOCS/CONSTRUCTIVE_MODELING.md) | Positive space typing & "Parse, Don't Validate" paradigm (Alexis King SSW 2026). |
| | [`DOCS/transcript_alexis_king.md`](file:///Users/s3nik/Desktop/valoric/DOCS/transcript_alexis_king.md) | Transcript of SSW 2026 talk on constructive data modeling. |
| **Generative Quality** | [`DOCS/GENERATIVE-LOOP.md`](file:///Users/s3nik/Desktop/valoric/DOCS/GENERATIVE-LOOP.md) | Generative depth gate protocol: grammar fold, component count, determinism, responsiveness. |
| | [`DOCS/APP-LADDER.md`](file:///Users/s3nik/Desktop/valoric/DOCS/APP-LADDER.md) | Progressive app ladder (Rung 01 to Rung 25) from intake to enterprise multi-tenant. |
| | [`DOCS/LAUNCH-FACTORY.md`](file:///Users/s3nik/Desktop/valoric/DOCS/LAUNCH-FACTORY.md) | Parallel agent swarm launch protocol and worktree partitioning. |
| | [`DOCS/FORMAT.md`](file:///Users/s3nik/Desktop/valoric/DOCS/FORMAT.md) | Machine-readable log and transcript format specification. |
| **Operational Rules** | [`DOCS/AGENT-REASONING.md`](file:///Users/s3nik/Desktop/valoric/DOCS/AGENT-REASONING.md) | The -1→0→1 agent execution contract & discovery gates. |
| | [`DOCS/EXECUTION-STYLE.md`](file:///Users/s3nik/Desktop/valoric/DOCS/EXECUTION-STYLE.md) | Artisan session loop: red repro, minimal diff, focused verification. |
| | [`DOCS/GIT-PROTOCOL.md`](file:///Users/s3nik/Desktop/valoric/DOCS/GIT-PROTOCOL.md) | Automated commit discipline: one closed slice, one local commit. |
| | [`DOCS/NIGHT.md`](file:///Users/s3nik/Desktop/valoric/DOCS/NIGHT.md) | Unattended overnight Ralph loop (`night.sh`). |
| | [`DOCS/DEV-OPS.md`](file:///Users/s3nik/Desktop/valoric/DOCS/DEV-OPS.md) | Stale-session guard (`pnpm devops:stale`) & resource governance. |
| | [`DOCS/PICKUP.md`](file:///Users/s3nik/Desktop/valoric/DOCS/PICKUP.md) | 5-minute session pickup guide for fresh agents. |
| **Design System** | [`DESIGN.md`](file:///Users/s3nik/Desktop/valoric/DESIGN.md) | Closed token set: 12 colors, 6 type sizes, 9 spacing scale, 5 radii, 5 motion durations. |
| | [`DOCS/PAPER-VS-VALORIC.md`](file:///Users/s3nik/Desktop/valoric/DOCS/PAPER-VS-VALORIC.md) | Competitive analysis vs Paper, Figma, and legacy web builders. |
| | [`DOCS/FIGMA-VS-VALORIC.md`](file:///Users/s3nik/Desktop/valoric/DOCS/FIGMA-VS-VALORIC.md) | Structural comparison between Figma scene graph and Valoric's closed IR. |
| **Historical & Spec** | [`DOCS/NIM-IR-SPEC.md`](file:///Users/s3nik/Desktop/valoric/DOCS/NIM-IR-SPEC.md) | Canonical Nim IR JSON schema and AST specification (`~/Desktop/ir-experiment`). |
| | [`DOCS/NIM-IR-README.md`](file:///Users/s3nik/Desktop/valoric/DOCS/NIM-IR-README.md) | Nim IR runtime v0 documentation and Playwright e2e harness notes. |
| **Product & Business** | [`DOCS/PRODUCT-STRATEGY.md`](file:///Users/s3nik/Desktop/valoric/DOCS/PRODUCT-STRATEGY.md) | BYOK economic model, substrate pricing, and competitive positioning. |
| | [`DOCS/ROADMAP.md`](file:///Users/s3nik/Desktop/valoric/DOCS/ROADMAP.md) | Master wave roadmap and falsifiable milestone gates. |
| | [`DOCS/DECISIONS.md`](file:///Users/s3nik/Desktop/valoric/DOCS/DECISIONS.md) | Decision ledger with confidence scores and user promotion state. |

---

## Where the build stands

<!-- gen:pulse -->
| | |
|---|---|
| Wave | **4 of 5** |
| Tasks | **265 done · 68 open** (80% of implementable) |
| Gates | **82 of 100 passing** — `verify.sh` cumulative |
| State recorded | 2026-08-07 |
| Blocked | no |
<!-- /gen:pulse -->

<!-- gen:repo -->
**58 commits** on `main` · HEAD `a9865f2 docs: investor note 2026-08-02, records extended by strikethrough` · 2026-08-02 03:08
<!-- /gen:repo -->

### Progress by wave

Each change is one subsystem with exactly one spec. `[x]` means verified-and-wired — never merely written.

<!-- gen:progress -->
| Wave | Change | What it is | Progress | Tasks |
|---|---|---|---|---|
| 1 | ✓ `face` | the look — tokens, emitter, lint | `████████████` | 5/5 |
| 1 | ✓ `ledger` | the book that remembers — canonical format, append-only store, version DAG | `████████████` | 9/9 |
| 2 | ✓ `kernel` | the brain that proves — IR types, parser, repair, evaluator | `████████████` | 8/8 |
| 3 | → `canvas` | where the app is seen — spatial render, backend seam | `███████████░` | 9/10 |
| 4 | → `workspace` | the workbench — Resolve page model, device frames, logic graph | `█████████░░░` | 34/43 |
| 4 | ✓ `scale` | taste as a type — typed scale into the IR | `████████████` | 6/6 |
| 5 | ✓ `ship` | sync, one-click deploy, the paid tier | `████████████` | 9/9 |
| — | `data` | collections in the algebra — the aggregate type | `████████████` | 29/29 |
| — | `studio` | many projects — project store, per-project preview | `████████████` | 6/6 |
| — | `golem` | the proposer seam — provider as a registry entry | `████████████` | 14/14 |
| — | `body` |  | `████████████` | 8/8 |
| — | `clock` |  | `██████████░░` | 6/7 |
| — | `console` |  | `░░░░░░░░░░░░` | 0/33 |
| — | `edit` | direct manipulation, Nim-era | `░░░░░░░░░░░░` | superseded by `editor` (D27) |
| — | `emit` |  | `████████████` | 16/16 |
| — | `expr` |  | `████████████` | 12/12 |
| — | `graft` |  | `███████░░░░░` | 8/13 |
| — | `grain` |  | `░░░░░░░░░░░░` | 0/13 |
| — | `intake` |  | `░░░░░░░░░░░░` | 0/12 |
| — | `justify` |  | `░░░░░░░░░░░░` | 0/10 |
| — | `mac` |  | `████████████` | 7/7 |
| — | `morph` |  | `████████████` | 9/9 |
| — | `nav` |  | `████████████` | 10/10 |
| — | `palette` |  | `██████████░░` | 6/7 |
| — | `place` |  | `█████████░░░` | 9/12 |
| — | `proof` |  | `░░░░░░░░░░░░` | 0/10 |
| — | `range` |  | `████████████` | 8/8 |
| — | `sect` |  | `██████████░░` | 9/11 |
| — | `summon` |  | `███████████░` | 12/13 |
| — | `swap` |  | `███████████░` | 16/17 |
| — | `tile` |  | `············` | 0/0 |
| — | archived | `2026-07-30-editor`, `2026-07-30-golem`, `typed-scale` | `████████████` | — |
<!-- /gen:progress -->

### Gates

<!-- gen:gates -->
**82 passing · 18 open or informational.**

Gates print what they did not prove; a gate is never restated as fresh without being re-run.

| Gate | State |
|---|---|
| `D1` | agreed — Haxe for everything |
| `canvas` | GREEN 2026-07-31 batch 4 (seat A landed, PM/QA re-run watched printing): ui/verify_canvas.sh EXIT 0, 27 PASS zero FAIL, ALL GATES PASSED — baseline E… |
| `canvas_audit` | PORTED 2026-07-30T20:40+02 (agent C) — ui/tests/audit.py is ui/tests/Audit.hx, 830 lines of Haxe for 702 of Python, and the .py is deleted. Identity… |
| `editor_falsifier` | PASSED 2026-07-30 — FALSIFIER #5 DID NOT TRIGGER, first and only run. p95 = 4.3ms against the 100ms bound (23x margin); p50 2.7ms, max 16ms, per-kind… |
| `editor_refusal` | CONTESTED 2026-07-31 (PM/QA) — THIS PASS IS FICTION IN PART AND MUST NOT BE BUILT ON. The record below claims Shell.hush() clears the refusal sentenc… |
| `emit` | kernel/verify_emit.sh ALL GATES PASSED 2026-07-31, RE-RUN AND CONFIRMED BY PM/QA (exit 0, not self-reported) after emit 8b landed: 25 golden projects… |
| `face_tokens` | respec pending — achromatic neutrals, 11/12/14px chrome, 2/4/6 radii, tracking scale; macOS register default 2026-07-27 (user direction): platform-fi… |
| `golem` | PASS 2026-07-30 — TestGolem 73/0; scorecard 10/10 valid, 0 copied, avg 21973ms (gpt-oss-120b) |
| `golem_proposal` | drafted — proposal.md written; openspec validate reports no deltas, which is the normal state for a proposal-only change (data behaves identically).… |
| `ir_core` | PASS-EXCEPT-PERF 2026-07-30T02:10 — re-run on the expr 1-2 tree. Green: 4 negative compiles, ir types 174/0, serialize 21/0, parse 92/0, repair 17/0,… |
| `ircore` | kernel/verify_ircore.sh ALL GATES PASSED 2026-07-31 |
| `nav` | CONTESTED 2026-07-31 (PM/QA) — THE D68 LEG OF THIS PASS IS FICTION; the rest is unaudited. The claim below names Shell.boxes serializing ten chrome-r… |
| `ship_retarget` | CORRECTED 2026-07-27T04:40 — the prior text claimed "openspec validate --strict green"; audit found it FAILING (2 errors, first-line SHALL quirk in s… |
| `site` | TestSite 38/0 static and 44/0 with --resource bin/kernel.js@kernelrt, both re-measured 2026-07-31 by PM/QA after emit 8c. NOT TWO NUMBERS IN CONFLICT… |
| `studio` | OPENED AND IMPLEMENTED 2026-07-31 (seat C), PM/QA-verified not self-reported: `openspec validate studio --strict` prints `Change 'studio' is valid`,… |
| `workspace_inspector_logic` | closed 2026-07-27T23:20 — task 4.5 (Inspector on Logic, same component as Design). Already satisfied by task 3.5: the `prop` verdict crosses to Logic… |
| `workspace_motion_inspector` | closed 2026-07-27 — task 5.5. Inspector on Motion (same component as Design). Already satisfied by existing code: panes(PMotion) returns ['Layers', '… |
| `workspace_surfaces` | PARTLY CONTESTED 2026-07-31 (PM/QA) — its 13.1 and 13.2 legs inherit the nav fiction. This record says 13.1 hold reuses nav's boxes() instrument (one… |

<details><summary>All gate results</summary>

| Gate | Result |
|---|---|
| `D1` | agreed — Haxe for everything |
| `body` | passed 2026-07-31 batch 4 (seat C + PM/QA re-run): body 1-8 all ticked, openspec validate body --strict valid. tasks/Body.hx (22KB) owns typed regions in DOCS/… |
| `canvas` | GREEN 2026-07-31 batch 4 (seat A landed, PM/QA re-run watched printing): ui/verify_canvas.sh EXIT 0, 27 PASS zero FAIL, ALL GATES PASSED — baseline EXIT 1 with… |
| `canvas_audit` | PORTED 2026-07-30T20:40+02 (agent C) — ui/tests/audit.py is ui/tests/Audit.hx, 830 lines of Haxe for 702 of Python, and the .py is deleted. Identity proof, run… |
| `canvas_clock` | passed 2026-07-30 — ui/tests/TestClock 58/0: Play absent from table and menu without a clock and present once with one, advance() null on a clockless document,… |
| `canvas_code` | passed 2026-08-07 (closing seat, settled tree) — ui/verify_canvas.sh exit 0, 39 PASS / 0 FAIL, ALL GATES PASSED with the code pane live: selftest code: ok, act… |
| `canvas_creation` | passed 2026-08-07 — ui/verify_canvas.sh exit 0, 39 PASS / 0 FAIL, ALL GATES PASSED, first full completion since the creation work. Repairs: chrome_dump now --h… |
| `canvas_extension` | passed — a dummy BackendKind compiles with Shell.hx/Project.hx untouched |
| `canvas_frame` | passed 2026-07-27T05:40 — re-measured on the 4.2 tree: eval == js == cpp byte-identical vs the committed golden frame, which now carries the logic graph's fram… |
| `canvas_lint` | passed — no raw value in ui/, dirty fixture fails naming hex + off-lattice px |
| `canvas_live` | passed — counter reaches 3 through Eval.press with document bytes unchanged (51/0) |
| `canvas_neg` | passed — NegDraw/NegColor refused by the type checker |
| `canvas_pick` | passed 2026-07-30 — one handler serves both canvases (own=0 shared=1 bound=2 role-img=0), TestProject 1239/0, headless verdict `pick` ok, first render 19.7/22.… |
| `canvas_project` | passed — 20/0 determinism, never-writes, grammar-only highlight, hit order |
| `canvas_render` | passed — cold load fixed: golden document ships as a compile-time resource (XHR round-trip was the gap); 13.2ms under gate load, 11-13ms idle (was 102.4ms), bo… |
| `canvas_shell` | passed 2026-07-30 — 3122/0 after Shell.samples gained NImg and NGrid; the insert list now speaks all 8 parts the grammar declares |
| `canvas_tok` | passed — 72/0 every role resolves to a Face Law token |
| `canvas_usability` | passed — audit.py structural gate all green (named thing, labelled switcher, command, parts by kind, >=2 property values, part count in strip, zero grammar wor… |
| `corpus_five` | passed 2026-07-31T19:22+0200 (seat B, PM/QA dispatched) — kernel/verify_emit.sh, kernel/verify_corpus.sh and kernel/verify_ircore.sh all exit 0. Five archetype… |
| `editor_corpus` | passed — 17/0 order and index, fourteen keystrokes one op, a mark splits the run, a pause past the 12ms window breaks it, a refusal patches nothing and keeps i… |
| `editor_dirty` | passed 2026-07-29 — into() sets contentDirty only on head change, overlayDirty always. A selection-only tap (into with same rt) no longer re-projects content. |
| `editor_drag` | passed 2026-07-29 — task 5.1. New ui/Edit.hx (pure reorder/reparent) + ui/tests/TestEdit.hx 22/0, wired into ui/verify_canvas.sh as `edit`. Doc.snap/diff/resto… |
| `editor_falsifier` | PASSED 2026-07-30 — FALSIFIER #5 DID NOT TRIGGER, first and only run. p95 = 4.3ms against the 100ms bound (23x margin); p50 2.7ms, max 16ms, per-kind p95 drag… |
| `editor_gate` | passed 2026-07-30T12:31+02 — ALL GATES PASSED re-run from the gate's NEW home ui/verify_editor.sh after the archive; 8 legs green (3 seal, 4 refusal, falsifier… |
| `editor_golem` | passed 2026-07-30T18:00+ — 8.1/8.2/8.3 closed. verify_editor.sh proves Ledger.commit, Ledger.state, Ops.applyOp sealed in ui/Hist.hx. Repair.tryProposal (8.2)… |
| `editor_history` | passed — 33/0 ui.tests.TestHist: snap/restore round-trip, one step one op, undo/redo, fold agrees with incremental head, sibling on fork, quiet step writes not… |
| `editor_morph` | passed 2026-07-29 — morphs() test: counter at 7 survives property edit + undo + redo. 150/0 on TestEdit (was 54/0 before 6.1+6.2+6.3). |
| `editor_nostack` | passed — no undo stack outside the ledger's own versions/ops; rt moves through one seam (2 assignments: mount, land) |
| `editor_prop` | passed 2026-07-29 — editor 4.1 + 4.3. The inspector's fields ACT: Edit.prop (pure) -> Doc.morph -> into, one op per commit. Edit.fed refuses a slot an edge wri… |
| `editor_refusal` | CONTESTED 2026-07-31 (PM/QA) — THIS PASS IS FICTION IN PART AND MUST NOT BE BUILT ON. The record below claims Shell.hush() clears the refusal sentence and that… |
| `editor_undo_live` | passed — selftest undo verdict on the served page: 2 presses, 2 undos, 1 redo, fork unreachable, document byte-identical |
| `emit` | kernel/verify_emit.sh ALL GATES PASSED 2026-07-31, RE-RUN AND CONFIRMED BY PM/QA (exit 0, not self-reported) after emit 8b landed: 25 golden projects / 35 file… |
| `emit_tape` | passed 2026-08-01T17:05+0200 -- 14 of 16 recordings emit through all 5 targets (70 projects), both sides of the count derived: records on disk, refusals the wr… |
| `expr` | passed 2026-07-31 batch 4 (seat B): expr task 8 ticked — golem grammar rows for read-int + the five operators + the derived cell in golem/Golem.hx; TestGolem 8… |
| `face_tokens` | respec pending — achromatic neutrals, 11/12/14px chrome, 2/4/6 radii, tracking scale; macOS register default 2026-07-27 (user direction): platform-first type s… |
| `golem` | PASS 2026-07-30 — TestGolem 73/0; scorecard 10/10 valid, 0 copied, avg 21973ms (gpt-oss-120b) |
| `golem_proposal` | drafted — proposal.md written; openspec validate reports no deltas, which is the normal state for a proposal-only change (data behaves identically). Validation… |
| `golem_seam` | passed 2026-07-30 (agent A) — kernel/verify_golem.sh, 9 legs, all offline, exit 0. TestGolem 32/0 key-unset and 37/0 with a canary key; TestRepair 24/0. Legs:… |
| `golem_vocab` | passed 2026-07-31 batch 4 (seat B): golem/verify_golem.sh vocabulary leg no longer mutates tracked golem/Golem.hx — shadow-copy REG/SHADOW pattern (doctored co… |
| `golem_wire` | passed 2026-07-31 (agent D) — kernel/verify_golem.sh 11 legs, exit 0, ALL GATES PASSED. Two legs added for Q-golem-3: tests.TestWire on interp (8/0 — a wire th… |
| `ir_act` | passed — 36/0 counter reads 3, toggle/set/incr, edit-through-input, wrong-kind refusals, render determinism |
| `ir_core` | PASS-EXCEPT-PERF 2026-07-30T02:10 — re-run on the expr 1-2 tree. Green: 4 negative compiles, ir types 174/0, serialize 21/0, parse 92/0, repair 17/0, eval 67/0… |
| `ir_eval` | passed — 77/0 genesis pulse, diamond one-eval-per-edge, snapshot independence, write refusals, derived-cell init/topo-order/eval, derived-write refusal in pulse |
| `ir_lisp` | passed — 32/0, 25 apps of 60 documents: print → read → Canonical.serialize is byte-identical to Ser.serializeApp over the whole tree; 7 syntax refusals; reach… |
| `ir_parity` | passed — cpp == js == eval byte-identical on serialize, 20 refusals, repair, 20-step trace (golden parity.txt) |
| `ir_parse` | passed — 117/0 gate-1 shape + gate-2 graph, exact path: msg renderings, 1000-app round-trip byte identity, expression type checks, XField-in-from refusal, deri… |
| `ir_perf` | passed — 256 cells / 2341 nodes / 2048 edges: p50 0.15ms p99 0.41ms (bound 5ms, C++ release); 6ms injection exits non-zero |
| `ir_repair` | passed — 17/0 attempts 0/1/2, identical-bytes early stop, trail of 3 with no third call |
| `ir_serialize` | passed — 21/0 golden counter+kitchen byte-stable, escaping, copy law in bytes |
| `ir_types` | passed — 62/0 branding negative-compiles, sig/slotTy totality, deep-copy law, ds rank set equality |
| `ircore` | kernel/verify_ircore.sh ALL GATES PASSED 2026-07-31 |
| `ledger_canonical` | passed — 1012/0 round-trip, float refusal, key sorting |
| `ledger_coalesce` | passed — 29/0 boundary rules, determinism |
| `ledger_dag` | passed — 28/0 dag, version names are hashes, genesis is a root |
| `ledger_events` | passed — 20/0 uniform writer path, torn-file skip |
| `ledger_fold` | passed — 109/0 determinism, 100 random cases (structural sharing NOT PROVEN) |
| `ledger_js` | passed — byte-identical JS+CPP state hash |
| `ledger_ops` | passed — 30/0 applyOp, invert, opHash, insert/remove |
| `ledger_perf` | passed — 36K events in 387ms (bound: 6000ms, C++ release) |
| `mac_shell` | passed — clean build, Mach-O bundle, Info.plist lints, 3/3 resources byte-identical to the tree, self-contained, 2018/0 menu-derivation asserts, launch alive;… |
| `morph` | passed 2026-07-30 — TestMorph 29/0 (90-pair corpus golden), kernel/verify_morph.sh 6 legs ALL GATES PASSED, all six proven red; Doc.morph collapsed to one poli… |
| `nav` | CONTESTED 2026-07-31 (PM/QA) — THE D68 LEG OF THIS PASS IS FICTION; the rest is unaudited. The claim below names Shell.boxes serializing ten chrome-region boxe… |
| `openspec_validate` | passed 2026-07-27T04:40 — all 9 task-bearing changes OK --strict: canvas kernel ledger workspace ship scale edit editor face. data + golem report no deltas, wh… |
| `run_seat` | passed 2026-08-01T17:05+0200 -- `npm run build` in run/ exit 0, 415 modules transformed, 1.62s: 39 documents (25 corpus + 14 generated) x 4 mounted targets com… |
| `run_stage` | passed 2026-08-07 — swap 4.5. kernel/verify_emit.sh exit 0, 41 PASS / 0 FAIL, ALL GATES PASSED; 'run/ is a stage' leg green (no docs/picker/files/code in run/i… |
| `scale_retarget` | passed — openspec validate --strict green; Nim->Haxe bindings, 3 stale token facts corrected (NOTES N3), non-monotonic type ladder raised as N2 for the user |
| `ship_retarget` | CORRECTED 2026-07-27T04:40 — the prior text claimed "openspec validate --strict green"; audit found it FAILING (2 errors, first-line SHALL quirk in sync-deploy… |
| `ship_serve` | passed 2026-07-30 — task 6. sync/verify_ship.sh exit 0, ALL GATES PASSED: wire 64/0, store 37/0, http 29/0, serve 46/0, layering, four round-trip legs (seed/se… |
| `ship_sync` | passed 2026-07-31, RE-RUN AND CONFIRMED BY PM/QA (not self-reported): bash sync/verify_ship.sh EXIT=0, 25 PASS zero FAIL — wire 64/0, store 46/0, http 41/0, se… |
| `site` | TestSite 38/0 static and 44/0 with --resource bin/kernel.js@kernelrt, both re-measured 2026-07-31 by PM/QA after emit 8c. NOT TWO NUMBERS IN CONFLICT — the sam… |
| `site_web` | passed — 38/0 tests.TestSite static (renderPage deterministic, editorial corpus served, control-bearing document refused not drawn, theme moves the pack only,… |
| `steel_thread` | passed 2026-07-31T19:22+0200 (seat C, PM/QA dispatched) — sync/verify_ship.sh exit 0, 36 PASS / 0 FAIL (28 at session open, 30 after the seam probe). NEW `---… |
| `studio` | OPENED AND IMPLEMENTED 2026-07-31 (seat C), PM/QA-verified not self-reported: `openspec validate studio --strict` prints `Change 'studio' is valid`, and `bash… |
| `summon` | passed 2026-07-31 batch 4 — see canvas key; summon 4.2a + 4.2 ticked, 6/12 done. Remaining in-seat: 4.3 strip legs and up. The Enter-submit served witness is t… |
| `workspace_bezel` | passed 2026-07-27T21:30 — new gate record for 3.6. Token roles 83/0, workspace 1598/0, first render 33ms, all 15 selftest verdicts ok, audit bezel checks green… |
| `workspace_dom` | passed — 19.3ms first render, six regions exactly once, selftest verdicts swap/press/pop/act all ok, four-state CSS audit with named-failure fixture, 150ms slo… |
| `workspace_frame` | passed 2026-07-27T04:46 — task 3.2. Served-page proof: the `frame` verdict measures the device frame on Design and on Motion — the frame's box against frameSiz… |
| `workspace_graph` | passed 2026-07-27T05:40 — task 4.2. Served-page proof: the `wire` verdict enters Logic and asserts the centre holds exactly one canvas.gv, its box equal to the… |
| `workspace_gutter` | passed 2026-07-27T22:15 — new gate record for 3.7. Token roles 85/0 (+2: gutter() + lattice check), workspace 1598/0, first render 37ms, all 16 selftest verdic… |
| `workspace_insert` | passed 2026-07-27T05:02 — task 3.4. Served-page proof: the `part` verdict opens the list through the named command and reads its rows back against Shell.parts(… |
| `workspace_inspector` | passed 2026-07-27T05:12 — task 3.5. Served-page proof: the `prop` verdict clears the selection with a pointerdown on empty artboard and reads the creation's ro… |
| `workspace_inspector_logic` | closed 2026-07-27T23:20 — task 4.5 (Inspector on Logic, same component as Design). Already satisfied by task 3.5: the `prop` verdict crosses to Logic, asserts… |
| `workspace_layers` | passed 2026-07-27T04:39 — task 3.1. Served-page proof: the `rows` verdict clicks the first layer row (the root stack, so selection only — nothing pressable fir… |
| `workspace_motion_canvas` | passed 2026-07-27 — task 5.2. The code was already proven by task 3.2: the `PDesign \|\| PMotion` branch in buildPage() gives Motion the same device frame as Des… |
| `workspace_motion_inspector` | closed 2026-07-27 — task 5.5. Inspector on Motion (same component as Design). Already satisfied by existing code: panes(PMotion) returns ['Layers', 'Inspector'… |
| `workspace_motion_layers` | passed 2026-07-27T23:50 — task 5.1. panes(PMotion) already returned ["Layers", "Inspector"]; the generic if (side[0] == "Layers") layers = rows in buildPage()… |
| `workspace_motion_play` | passed 2026-07-27 — task 5.4. Play ▶ button on Motion toolbar: st.playing session field on dup() copy path, Shell.play() mutator, tick() (incr all Int cells vi… |
| `workspace_palette` | passed 2026-07-27T05:22 — task 4.1. Served-page proof: the `cat` verdict enters Logic and asserts the left panel's .cat rows equal Shell.parts() in order and b… |
| `workspace_panel` | passed 2026-07-27T04:33 — task 2.4. Served-page proof: the `low` verdict measures the panel and the separator beside it straight after the click, so the number… |
| `workspace_peek` | passed 2026-07-27T13:51 — task 4.3. Served-page proof: the `peek` verdict measures the Logic preview — .stage.peek holding .frame-label + .device-frame at peek… |
| `workspace_preset` | passed 2026-07-27T04:54 — task 3.3. Served-page proof: the `dev` verdict drives run(cap(d)) for every device in ds/tokens.json and after each asserts st.frame… |
| `workspace_rail` | passed 2026-07-27T05:10 — task 2.2. Served-page proof: the `dense` self-test verdict dispatches contextmenu on the rail and measures it, asserting 56px with la… |
| `workspace_run` | passed 2026-07-27T23:15 — new gate record for 4.4. Run button added to Logic toolbar: glyph (play triangle), named command (Eval.init + fill), ctl()-built butt… |
| `workspace_shell` | passed 2026-07-27T13:51 — measured 1598/0 on the 4.3 tree (1562/0 before task 4.3's 36 new asserts from previews() and carry()). passed 2026-07-27T05:22 — re-m… |
| `workspace_surface` | passed 2026-07-30 — task 12.1. audit.py now asserts both surfaces are on the paper ramp, the desk at least 2 keys darker than the panels. Paper-20 vs paper-0 p… |
| `workspace_surfaces` | PARTLY CONTESTED 2026-07-31 (PM/QA) — its 13.1 and 13.2 legs inherit the nav fiction. This record says 13.1 hold reuses nav's boxes() instrument (one body) and… |
| `workspace_timeline` | passed 2026-07-27 — task 5.3. Timeline panel built: St.tlh (copy path), Tok.timeline() accessor, buildTimeline() appended at workspace level (full width below… |
| `workspace_tokens` | passed 2026-07-27T13:51 — re-measured 82/0 on the 4.3 tree: workbench.preview added to ds/tokens.json, emitted as --wb-preview by ds/Emit.hx, asserted on the l… |
| `workspace_toolbar` | passed 2026-07-27T04:22 — task 2.3. Served-page proof: the `keep` verdict closes Layers on Design through the toolbar toggle, finds Logic still standing with i… |
| `workspace_zero` | passed 2026-07-27T22:30 — new gate record for 3.8. Workspace 1598/0 (unchanged — no unit asserts), tokens 85/0, projection 284/0, first render 37ms, all 17 sel… |

</details>
<!-- /gen:gates -->

### Next actions

<!-- gen:next -->
1. **FACTORY** — Q-swap-4 FILED 2026-08-02 by the swap 3.1 student: a shipped project has no token pack. Every skin's rules read var(--space-*), var(--ink-*) and nothing in frame, skin or ship registries writes the :root block, so a served static project renders with collapsed spacing and default colour while every emit leg is green.…
2. **FACTORY** — ui/verify_canvas.sh OWES FOUR RUNS (was three), 2026-08-01: two banked drag-feedback runs, seat B's overlap leg from batch 12, and seat A's NEW `pal` selftest leg which has never been run at all. The palette's whole DOM behaviour (openPal, the .pal box, run(c.name), Escape, outside-dismiss) is #if js and reachable by…
3. **FACTORY** — UNOWNED WRITER IN ui/, filed 2026-08-01 by PM/QA. ui/HarnessEdit.hx rewritten at 01:57:34 mid-session by no batch-13 seat (A diffs clean against its backups, B was kernel-only, C wrote zero bytes). The change converts the harness from a native select to drawn pick controls and makes refuse() return null, DELETING a me…
4. **FACTORY** — workspace 10.1 UN-TICKED 2026-08-01 by PM/QA (seat C audit, counts re-run). The id-keyed command registry is fiction: perform( 0 across all 12 ui/*.hx, group( 0, TestShell.registry() 0, Shell.table() returns {name,key,menu} with no id, run(cmd) matches c.name. Dispatch survives as run: Void->Void closures from act(nam…
5. **FACTORY** — workspace 4.4 FLAGGED (left ticked) 2026-08-01: Reset's act is real but the genesis compare died with valOf. The `run` selftest takes base = live() AFTER pressing Reset, so it compares Reset against its own last answer. One of the eight standing red selftests.
6. **FACTORY** — THE TWELVE UNVERIFIED SURVIVORS, filed 2026-08-01 by PM/QA from seat C. Of the 19 functions c639b1e dropped, seven were audited; the other twelve were called 'survives elsewhere' and that claim has never been checked. 10.1 shows what the class costs: a whole subsystem claimed by a ticked box with a gate that does not…
7. **FACTORY** — ui/verify_canvas.sh OWES THREE RUNS (was two) — the two banked drag-feedback runs plus seat B's new overlap leg. Port 8011 is bound by the owner's live review (pid 70590). One run with the port free closes three things no agent may self-grade: the in-page Accept check under weld semantics, the `rule` rename actually s…
8. **FACTORY** — sect 4.2 — ui/Shell.hx Accept welds through Sect.weld and commits ONE op through ui/Hist.hx; a weld refusal renders in the status strip as the kernel's own text and the phase stays holding. Sect.weld and the section ask both landed 2026-08-01, so this is the last code between the tree and the demo's section-by-section…
9. **FACTORY** — MERGE-LOSS RESIDUE narrowed 2026-08-01 by PM/QA: of the 19 functions c639b1e dropped, 7 are truly absent from every file in ui/ — boxOf, hushed, landNo, openPal, perform, shut, valOf. The other twelve survive elsewhere. Audit those 7 against their ticked tasks before trusting any workspace box.
10. **FACTORY** — Q-sect-3 (filed 2026-08-01 by seat B, NOTES.md): tests.Parity.corpus() is a TEST fixture, so product code reading it drags kernel/tests onto the classpath and package `tests` collides with golem/tests. Worked around by classpath ordering. The real repair is moving corpus() into product code — a kernel unit.
11. **FACTORY** — OVERLAP FIX IS UNGATED (seat C, 2026-08-01): flex:none on the device select is what stops Rulers clipping it to 'esktop', and deleting it leaves TestShell 12568/0 green. The only instrument that can go red is a headless box dump in ui/verify_canvas.sh — one leg asserting no two .top > * rects intersect at 1440px.
12. **FACTORY** — DEMO 2026-08-02 (South Park Commons, filed 2026-08-01 by PM/QA from user direction) — the deadline is TOMORROW, not 08-05, and the paying target is comic-shop + restaurant websites with customers wanted in August. The demo script, in order: a sentence builds a comic-shop page SECTION BY SECTION (hero, features, hours,…
13. **FACTORY** — EMIT GOLDEN NAMESPACE IS FLAT while the corpus read is now two-level — filed 2026-08-01 by PM/QA from seat A. kernel/tests/Emitted.hx stem() takes the BASENAME, so kernel/corpus/sect/hero.json emits to kernel/tests/golden/emit/hero.react with the sect/ prefix dropped. No collision today (the four section names are dis…
14. **FACTORY** — Q-sect-1 NOW COVERS SIX BARE WORDS, not two — filed 2026-08-01 by PM/QA from seat A. Beyond `sect` and `weld`, the four shipped section files spend `hero`, `feat`, `price` and `foot` in the closed lexicon (D53). USER CLOSES. sect task 3 stays shut until then; tasks 1-2 are landed and verified.
15. **FACTORY** — sect — NEW CHANGE written 2026-08-01 (teacher, attended): proposal + three specs (sect-corpus, sect-weld, sect-loop) + tasks. Next unit is task 1.1 (kernel/tests/Parity.hx, corpus() descends one level). Q-sect-1 (two lexicon words, `sect` and `weld`) blocks task 3 ONLY — tasks 1 and 2 proceed. USER CLOSES Q-sect-1.
16. **FACTORY** — ui/verify_canvas.sh OWES A RUN — the drag-feedback unit (Edit.landing + Project.overlay bar + TestEdit.previews) landed 2026-08-01T00:25+0200 with TestEdit 9229/0, TestProject 1293/0, TestShell 9644/0, but the gate refused because port 8011 was bound by the live review. Run it once the review ends; nothing else in tha…
17. **FACTORY** — TOOLBAR OVERLAP — filed 2026-08-01 by PM/QA from the user's screenshot: the Rulers button overlaps the device select ('esktop' visible), and Publish renders twice (top-right and bottom-right). Space is conserved (D68 rule 1: a box is sized by its slot) — this is a chrome defect, not a face preference. A `workspace` un…
18. **FACTORY** — Q27 RESIDUE — Emit.lam (kernel/emit/Emit.hx:265) throws for FProject \| FSort \| FFilter, and Emit.app reaches it through expr() because derived cells are emitted. LATENT, not live: Ir.readFn has no wire word for any of the three, so no parsed document builds one. An `emit` unit. This is all Q27 now names; DOCS/DECISION…
19. **FACTORY** — place task 12 — USER GATE, live review. The owner drives the canvas: wheel-zoom, space-pan, rulers, guides, snapping, the six align acts. No agent closes it. place is otherwise 10/12 with tasks 8 and 10 held by the D127 fork.
20. **FACTORY** — place task 8 + Q29 — one D127 fork, not two: geometry is not a parameter today, which is why both reorder-within-stack and the two distribute acts are blocked. Route 2 (no kernel type) recommended, confidence 0.75. USER PROMOTES — no agent closes it.
21. **FACTORY** — emit task 9 and expr 9b remain recorded forks; no agent may close them. Then act zero unchanged (generative web builder + D86 runtime in served pages), then the index (D111/D112), then component-library rows inside emit (D114). D107-D127 are proposed, not agreed — the user promotes.
<!-- /gen:next -->

### Parked — the user's call, never the factory's

Visual judgment, one-way doors, and anything requiring a decision promotion stay here. No automated run may mark a visual gate passed.

<!-- gen:parked -->
- D93 (the executor is fungible: rigor lives in the records and gates, never the model; CLAUDE.md now carries the Executor Contract binding every session, any model, to the read order and loop.md budgets) and D94 (the company is built around the blog post — wor…
- D86 (dynamism: a served creation runs, its runtime is the kernel it was made with) and D87 (session = project) are proposed 2026-07-30 from user direction and recorded in DECISIONS.md. Two picks in one sitting: (a) promote or veto both — D86's gate writes its…
- SHIP BLOCKER RESOLVED AT SPEC LEVEL 2026-07-29 (teacher). The version-hash recipe is now normative in kernel/LEDGER-FORMAT.md (one recipe, applied per hashed field: Op->id, Version->v, each emptied not omitted) and required by the ledger spec's new requiremen…
- workspace 3.7 spec text CORRECTED 2026-07-29 (teacher). The sentence was wrong, not the ramp: it demanded one neutral-ramp step between stage and panel, but the adjacent pair is #FFFFFF against #FCFCFC, a separation no low-contrast display survives — which is…
- workspace 5.4 Play: NAMED 2026-07-29 (teacher) as the new `clock` change (proposal + motion-clock spec + 7 tasks, openspec strict-valid). The recorded premise 'a real motion clock is a kernel change' is true but far smaller than it sounded, checked in code be…
- canvas task 10 live review, D24 scan test, all face judgment. The loop may NEVER mark a visual gate passed.
- commit review: waves 1-3 artifacts (baseline 3942d66)
- D20 escalation: hand-rolled chrome vs library fork, if the face fails review a second time
- GTM/sales/growth playbooks: speculative now, or held until pricing is agreed
- kernel NOTES N2 non-monotonic type ladder; N6 perf superset; N7 reference parity is refusal-category not byte
- P5 procedural gap: VALORIC.mdx claims SDF/procgen, no wave schedules it, BkCanvas2d is the only backend
- CG-pioneers + Honeypot documentary pass. Requires viewing; no headless unit can do this. No spec may cite it until done.
- designer-process pass (D49): Schön The Reflective Practitioner, Double Diamond, design-critique and pair-design practice → READINGS. Gates the golem/studio teacher session; no spec may cite D49's 'elaborate, revealing, together' until distilled.
- Rive pass (D75, Q7): the .riv format, the small client runtime, and above all the animation state machine — closed input vocabulary (number/boolean/trigger), states, guarded transitions, interpolation — read as the existence proof for D45's Harel statechart a…
- root verify.sh: the only run that launches Valoric.app and proves the binary stays alive. It throws a window on screen, so no session runs it mid-change; it runs once, by the user, when a unit is finished.
- the served pages, web fit (FILED FROM next 2026-07-31 by the PM; it was printing as MISFILED because only the user can close it). `bash ui/serve.sh` then http://127.0.0.1:8011/bin/site/ — one page per corpus document x 5 mode packs (base, essential, brutal, c…
- the inspector edits, and the drag has a threshold (FILED FROM next 2026-07-31 by the PM, same reason). editor 4.1/4.3 closed 2026-07-29 — choosing an axis or a gap, or typing a label and pressing Enter, commits one reversible step; an off-scale value refuses…
- "one verify_*.sh per subsystem" (CLAUDE.md, Tooling & Layout) is contradicted by the tree in five places and enforced nowhere. MEASURED 2026-07-30 (agent A): kernel/ holds verify_m10, verify_ircore, verify_corpus, verify_scale, verify_range — five gates for o…
- Q-golem-1 2026-07-30 (agent A, teacher/user to close). Does `Gate` grow a third branch for the wire, or does a provider fault stay `G1Shape` with a `golem/<provider>/<fault>` path? `Gate` is closed at the document's two gates, and a network error, timeout, ma…
- AMove's key cannot name a clicked row, FILED 2026-07-31T19:22+0200 by PM/QA on seat B's corpus finding. `AMove` takes `key: String`, a literal, while `ADrop` takes an `Expr` that can read the row. A board can therefore DROP a card but cannot MOVE one between…
- ship 5b spec wording, FILED 2026-07-31 by PM/QA on seat C's finding. specs/sync-deploy/spec.md still requires "a façade exposing only `Ledger` and `renderPage`", which NOTES N8 proved unbuildable: the wire records carry ledger/canonical/events/ops BY LAW, so…
- Q-golem-2 2026-07-30 (agent A, user to close). The Cerebras model id pinned in kernel/golem/Provider.hx is `gpt-oss-120b` at cap 32768 (changed 2026-07-31 batch 6: the two provider registries collapsed onto the closed enum, and the pair kept is the one task 7…
<!-- /gen:parked -->

### Recent units

<!-- gen:log -->
| When | Role | Unit |
|---|---|---|
| 2026-08-07 05:15 | Agent | C (kernel seat, continuation) |
| 2026-08-07 05:10 | Student | (continuing seat) — swap 4.4/4.5 re-verified on the settled tree after the 32-session stampede |
| 2026-08-07 | Closing | SEAT (main) — swap 4.4 + 4.5 verified on the settled tree |
| 2026-08-07 | Seat-b | (verification + record) — swap 4.4/4.5 verified from disk, not on report (D124): TestShell 14045/0, TestEmit 126/0, ker… |
| 2026-08-07 | Agent | N — swap 4.4 implemented (pane half) + merged with agent Q |
| 2026-08-07 | Seat-w | (verification, continuation) |
| 2026-08-07 | Agent | Q — swap 4.4 verified + ticked (implementation by the concurrent seat) |
| 2026-08-07 | Agent | Q — swap 4.5 verified + kernel repair |
| 2026-08-07 | Student | swap 4.5 — run/ reduced to the stage: index.html holds the stage and nothing else (docs/picker/files/code all gone, wra… |
| 2026-08-07 | Student/d | seat D, swap 4.3 closure verified + gate diagnosis |
<!-- /gen:log -->

---

## Developer

### Architecture

One language to every target: **Haxe** (D1, agreed) compiled to JS, C++ and an evaluator, with byte parity proven across all three. No FFI seam between kernel and canvas.

```
grammar (IR)  →  kernel (fold over the ledger)  →  projections (canvas, text, run)
     ▲                      ▲
  proposer               ledger
  (LLM emits IR,      (append-only typed
   never code)         events, user-owned)
```

The laws that bind the code, in short form — the full canon is [`DOCS/VALORIC.mdx` §5](DOCS/VALORIC.mdx):

- **Closed algebra.** Discriminated unions and branded types; parse, don't validate; illegal states unrepresentable. Option types, never sentinels; exhaustive matching; every scale a closed enum.
- **Canonical serialization.** RFC 8785-shaped, byte-stable, human-diffable. The ledger format is the first commit's contract — fidelity hierarchy: **ledger format > IR schema > kernel > projections.**
- **Event sourcing at keystroke granularity.** State is `fold(ledger)`. Undo, replay, versioning and diff are ledger *reads*, not features.
- **Kernel headless.** Zero DOM, zero renderer knowledge. Reactive evaluation is topological and glitch-free within a 5ms pulse bound.
- **DOM is chrome only.** The artboard is a retained scene graph submitted to a swappable backend (Canvas2D now → WebGL → WebGPU → Metal). Motion is a typed token in the IR, never a CSS string; CSS is an emission target, never an authoring surface.
- **The IR is the scripting language.** Extending a creation means adding IR nodes to the ledger — no second language, no plugin SDK. Typed-FFI is the only extension boundary.
- **Canon compiles.** Lintable laws become lint rules; human code and generated code pass the same gates.
- **The kernel fits in one mind forever** (≤~8k lines). All growth lives in registries; new capability is a registry entry, never an engine flag.

### Build and verify

```sh
./verify.sh          # cumulative gate suite — every wave built so far
./status.sh          # three-horizon board, derived every run, stored nowhere
tasks/timeline.sh    # the full story from session.log
./v web              # the one dev command: build + serve the workbench at http://127.0.0.1:8011/bin/dom.html
```

`verify.sh` composes the repository gates (`tasks/verify_layout.sh`, the rundown check) and the per-subsystem gates (`ds/verify_ds.sh`, `kernel/verify_m10.sh`, `kernel/verify_ircore.sh`, `ui/verify_canvas.sh`). Gates print what they did **not** prove. Requires Haxe 4.3.7 + hxcpp; `bin/` is regenerable build output and is gitignored.

### Tooling language and layout

Two languages, split by category, enforced by `tasks/verify_layout.sh`:

- **`sh` orchestrates** — run a thing, check its exit code, sequence gates. No data structures.
- **Haxe computes** — anything that reads the project's own data. Same compiler as the product, so a tool is typechecked rather than trusted. `haxe -cp tasks --run <Tool>` runs one in ~0.1s with no build step.

A third language in the tree is a **gate failure**, not a preference — that is what keeps D1 ("Haxe for everything") true in the tooling as well as the product. `ui/tests/audit.py` is the one recorded exception, named and dated in the gate, with its port to Haxe an open task. The rest of the convention: root holds two entry points only; a gate lives beside the subsystem it proves; script names are short and imperative from a fixed registry; `bin/` is generated and never tracked.

<!-- gen:code -->
| Tree | Haxe lines |
|---|---|
| `ds/` | 75 |
| `golem/` | 605 |
| `golem/tests/` | 406 |
| `kernel/` | 10,667 |
| `kernel/tests/` | 8,491 |
| `sync/` | 1,306 |
| `sync/tests/` | 1,551 |
| `tasks/` | 1,740 |
| `ui/` | 7,447 |
| `ui/tests/` | 5,313 |
| **total** | **37,601** |
<!-- /gen:code -->

### Repo map

| Path | What lives there |
|---|---|
| `kernel/` | IR types, parser, repair loop, evaluator, ledger, canonical serialization, ops |
| `ui/` | Workbench shell, projections, backend seam, canvas |
| `ds/` | Face tokens, CSS emitter, lint |
| `openspec/changes/` | One directory per subsystem: proposal, spec deltas, `tasks.md` |
| `DOCS/` | `VALORIC.mdx` (source of truth) · `FACTORY.md` (operating manual) · `DECISIONS.md` · `READINGS.md` (literature) |
| `tasks/` | `state.json` (factory state) · `loop.md` (unattended contract) · `night.sh` (runner) · `session.log` |
| `reference/` | `ir-experiment` pinned read-only — the proof being re-derived, never modified |

### How work is organised

One project, many specs; each subsystem gets exactly one spec, and the codebase is a projection of them. Three roles, never mixed in one session:

- **Scholar** — study literature and reference tools, write entries in `DOCS/READINGS.md`. No opinions without a source.
- **Teacher** — brainstorm, converge, write ONE spec. Zero implementation code. Every non-obvious claim cites a reading.
- **Student** — implement exactly one approved spec. Ambiguity in a spec is a bug in the spec, fixed there, never patched around in code.

Specs are managed by [OpenSpec](https://github.com/fission-ai/openspec) and must be self-contained: implementable by a model that never saw the originating conversation. Unattended runs read `tasks/loop.md` — one unit per process, resumable from disk alone, committing per unit on a `night/YYYY-MM-DD` branch cut from `main`. `main` is only ever written by the user.

---

## Designer

### Face Law

Target class: Figma, Framer, Webflow, Linear, Blender, DaVinci Resolve, Xcode, Logic Pro. macOS-first fidelity; the web build is the same face, never a lesser one. Held beside those, a screenshot that reads as a web page, a demo, or a template has failed — regardless of green gates.

**Valoric is the professional tool, not the toy people outgrow.** No training wheels, no simplified mode a serious user must abandon, no ceiling that forces an export somewhere else. "It's early" is not a defense.

**Neutral voice.** Every chrome string is exactly one of three kinds, or it is illegal:

1. **Noun** — what a thing is: `Layers`, `History`.
2. **Value** — what is true right now: `100%`, `3 layers`, `1.4 ms`.
3. **Command** — an imperative of ≤2 words on a control: `Reset`, `Share`.

Forbidden anywhere in the surface: second person, instruction, explanation of what a panel is for, roadmap state (`yet`, `coming soon`), apology or exclamation, IR vocabulary (`node`, `slot`, `edge`), any chrome string over 32 characters.

**The three questions are answered structurally, never in prose.** *What is this* = the name in its title row. *What can I do* = a visible control carrying a command label. *What just happened* = the value that changed, changing on screen. An empty surface shows its real structure with zero rows — never a sentence about the future. **A gate that passes only because a sentence exists is itself the defect.**

**Density is the signal of a tool.** Chrome type 11/12/14px; rows 24px; controls 24px; panel gutter 8px; hairlines 1px; radii 2/4/6. Editorial sizes belong to documents. **Monochrome carries the interface**; the four crayons (grammar / golem / alive / refusal) only ever mark state.

### The workbench

The shape is the Resolve page model (D24, agreed): a bottom rail switches complete purpose-built layouts — **Design**, **Logic**, **Motion** — each with one dominant region; side panels collapse via labeled toolbar toggles. The canvas carries device frames (phone / tablet / desktop presets) so the surface reads as production-app design on sight. Logic is a Fusion-class node graph. Reference triad: **Resolve** (page model) · **Figma** (canvas) · **Onlook** (editor anatomy), with *2001: A Space Odyssey* as the fidelity and restraint register — achromatic instrument panels carrying the whole surface, one saturated colour reserved for state.

Acceptance is a **scan test**: alignment lines, consistent spacing, and the most important action and information identifiable in a screenshot without narration.

The workbench is itself a creation — the shell is an IR document rendered by the same kernel as user creations, and every panel is a projection.

### Review is the user's instrument

Claude never drives the browser. When a page needs looking at: build it with `./v web`, hand over the URL, stop. Norman's criteria — discoverability, signifiers, feedback, conceptual model, constraints — are acceptance criteria written as scenarios a person can fail. The face has been vetoed three times; each veto is recorded in the [decision ledger](#decision-ledger) rather than argued away.

---

## Product

### The wound

Sub-$50 AI builders retain **23% of gross revenue**. The #1 complaint everywhere is **paying for failures** — half of Bolt's tokens burned on errors, Figma Make charging 75 credits for a failed prompt. The #2 is **regeneration roulette**: every edit risks breaking the last feature. Traffic since the 2025 peaks: Lovable −40%, v0 −64%, Bolt −27%.

Incumbents cannot fix it, because probabilistic generation *is* their COGS — their architecture chose their pricing.

**Wedge buyer: the iteration victim.** Used Lovable/v0/Bolt, got 80% done, watched the AI break it. Pays because their app must *stay alive after creation*.

### User journey

- **World 1-1, no tutorial.** Open a creation's live URL → touch it → remix it. The **mushroom** is the first edit that breaks nothing — the aha no incumbent can give. The **goomba** is the first courteous refusal, teaching that the grammar protects.
- **Power-up curve.** Remix → owned edits surviving forever → accepting proposals safely → ledger mastery (branch, replay, time-travel) → publishing creations others remix. A superuser is someone other people's apps depend on.
- **The remix loop.** Every creation is a live URL with one-click remix — each shipped creation an ad, each remix an onboarding. Flagship story is the split-screen wound demo: left, an incumbent breaking the nav while the meter runs; right, Valoric at 100 edits with the counter reading `failures billed: 0`.
- **Value-first.** The first dollar arrives when one person's problem stops existing. Charge for continuation of value; never for generation.

### Pricing and economy

**$40/month flat, no credits, ever** (D9, agreed). Open-core: the substrate is OSS — the recipe public *is* the distribution — and the bottling plant is what sells: hosted sync and one-click deploy. Local-first, ledger user-owned, telemetry opt-in. **The paid tier is the ledger, replicated** — the revenue object and the data object are the same object.

Compliance is architectural, not bolted on: the local-first user-owned ledger *is* the privacy posture. TLS, encryption at rest, and export/delete of a user's ledgers are blocking gates before any public hosting — export is a ledger read, delete is real.

---

## Investor

### Evidence

Valoric is the **seventh attempt at one project**; attempt six works. Nine prior repos were studied; the laws they proved:

| # | Empirical law | Proof / counter-proof |
|---|---|---|
| 1 | Small deterministic kernels finish; maximal scope dies | ir-experiment (3 days, M1–M9 gated) · shuffler (1 day, deployed) vs nim-scribus (1 commit) · mymind (37k lines of glue) |
| 2 | "Generation proposes, the grammar disposes" — implemented 5× independently | hexa-math rewrite rules · shuffler dual enforcement · lego `sanitize` · ir-experiment parser+repair · mymind calibrated vocabulary |
| 3 | The architecture never changed, only languages did → the IR is the load-bearing decision | identical shape across 6 repos, 6 languages |
| 4 | Generate-from-IR wins; recover-from-output loses | shuffler vs de-compiler |
| 5 | Work happens in 1–3 day bursts → milestones must be burst-sized | ~1,200–1,300 verified LOC/day |
| 6 | Gates or death | ir-experiment `verify.sh` vs PIE's "the checkboxes were wrong" |

**The spine**, already gate-verified in the pinned reference: prompt → LLM emits IR → strict parser with path-qualified errors → ≤2-attempt repair → running app → morph via prompt *with live state surviving* → append-only branching version DAG → compiled to native code, byte-golden and typechecked. Honest status: a toy as product, a proof as mechanism — the distance to serious is **work-shaped, not language-shaped**.

**Landscape.** No commercial product claims unrepresentability, no-failure-billing, or typed-IR-with-LLM-as-proposer. Nearest neighbours: **Paper** ($34M Series A, 2026-07) bets on *fidelity* — orthogonal to Valoric's *validity*, and proof that substrate-for-agents narratives get funded; **Rive** is the closest architectural cousin (deterministic state machines, graphics-scoped, no proposer, no ledger); **Foldkit** is the closest substrate convergence (typed fold + event history + agent-as-proposer) with no grammar-as-product, no face, no ownership, no billing seam. The propose/dispose pattern is now published research and grammar-constrained decoding is commodity infrastructure — **the moat is the combination executed (IR + ledger + ownership + billing), not the idea.**

### Roadmap

Waves are burst-sized (≤3 days) and gate-verified; live progress is [above](#progress-by-wave).

| | Wave | Gate |
|---|---|---|
| 1 | `face` ∥ `ledger` | byte-golden round-trip, face-law compiles |
| 2 | `kernel` | behavior parity with the pinned reference |
| 3 | `canvas` | live workbench review |
| 4 | `workspace` ∥ `editor` ∥ `scale` | scan test, direct-edit <100ms, scale round-trip |
| 5 | `ship` | end-to-end: create → edit → sync → deploy → live URL |

**Targets.** First dollars September 2026 · Cohort 1 (mo 0–3): steel thread live, first HN moment · Cohort 2 (mo 3–6): first 50–60 paying (ramen ≈ 55 subs) · Year 1: $40K MRR = 1,000 subscribers · Years 2–3: extension surface, multiplayer (CRDT-shaped ledger), game/sim profiles · Years 5–10: WebGPU/XR backends, the ledger corpus as the moat. Funding stance: **default-alive; capital only to amplify a working wedge.**

**The budget is arithmetic, not vibes.** ~14k product lines + roughly equal tests ≈ 25–30 burst-days from a verified historical rate of ~1,200–1,300 correct LOC/day. Every organ that ever worked was under 1,000 lines; everything over 30k drowned.

### Falsifiers

Stated in advance, so the project can be proven wrong rather than defended:

1. Student sessions can't implement the specs without heavy correction → the leverage model leaks. *(Passed once already.)*
2. The closed algebra needs space-reopening escape hatches to express real apps → the core claim dies.
3. The split-screen benchmark shows no measurable win on retries-to-valid or behavior-preserved-under-edit → determinism is marketing.
4. The ledger's data proves inert by Cohort 2 → the moat is a story.
5. Hand-editing the IR can't feel direct at <100ms → the workbench thesis needs rework.

### Decision ledger

Status is `proposed | contested | agreed`. **Only the user promotes to `agreed`**; a veto is binding and reverts dependent artifacts the same turn. Confidence is stated 0–1, one counter-argument maximum, then both positions are recorded. Full text with positions and confidences: [`DOCS/DECISIONS.md`](DOCS/DECISIONS.md).

<!-- gen:decisions -->
**21** agreed · **6** contested · **1** superseded · **111** proposed

| # | Decision | Status |
|---|---|---|
| D1 | Kernel + app language | agreed |
| D2 | Styling layer | contested |
| D3 | Workbench design: VSCode docked shell × Resolve page modality, 8u grid | proposed |
| D4 | Runtime-first: creations run on IR interpreter | proposed |
| D5 | Projectional editing: one IR, zero sync (vs Lazarus two-artifact sync) | proposed |
| D6 | Event-sourced ledger (append-only typed transformations) as pillar | proposed |
| D7 | Renderer-agnostic law: DOM = chrome only | proposed |
| D8 | Linter-level canon enforcement (same gates for human + golem code) | agreed |
| D9 | $40/mo flat, no credits; open-core | agreed |
| D10 | Roadmap order: mockup → typed-scale → ir-kernel → reactive-state → canvas → golem → revenue | proposed |
| D11 | typed-scale change (openspec/changes/typed-scale) | superseded |
| D12 | Tonight compression: all specs authored at once | agreed |
| D13 | M11 workbench face (rail letters `B/R/H`, IR-vocabulary dock, projection-only stage) | contested |
| D14 | Claude never drives chrome-devtools MCP | agreed |
| D15 | Target class: a production toolset (Figma / Framer / Webflow / Linear / Resolve / Xcode), m… | agreed |
| D16 | Face-law token values (warm `paper` cream ramp, amber, IBM Plex Sans + Instrument Serif, 13… | contested |
| D17 | Prose-mandating gates (`audit.py` ≥20-char `class="sub"`, `TestShell.pageWhat` >20 chars) | contested |
| D18 | Algebra expansion to the target app class: eight further changes (`data`, `flow`, `layout`,… | proposed |
| D19 | Workbench taxonomy: **DESIGN** (Figma-mode canvas) / **PROTOTYPE** (Origami-style node logi… | contested |
| D20 | Chrome built hand-rolled vs on a production UI library | proposed |
| D21 | Golem seam: one typed provider interface (`key + prompt + document bytes in → proposed byte… | proposed |
| D22 | Frontend research grounding before D19 respec: study corpus = tldraw engineering writing (p… | proposed |
| D24 | Workspace = Resolve page model: bottom rail switches complete purpose-built layouts (Design… | agreed |
| D23 | Protocol seams for the ledger: cryptographic signing of ledger events (identity = keypair,… | proposed |
| D25 | Editor canvas: property-grain ops via ledger, fractional indexing, overlay selection, mark-… | agreed |
| D26 | Overnight factory run: the whole spec corpus is greenlit for implementation | agreed |
| D27 | `edit` (m12-direct-edit, 9 Nim tasks) superseded by `editor` (D25, 31 Haxe tasks) | proposed |
| D28 | The build is **compiler + user infrastructure + GUI** over the kernel: a durable generation… | proposed |
| D29 | Unattended runs get a per-unit wall clock (`MAX_MIN`, default 25) and a zellij watch window… | proposed |
| D30 | Automation is gated on task-readiness | agreed |
| D31 | Tooling language and folder convention: `sh` orchestrates, **Haxe computes**, no third lang… | proposed |
| D32 | **Hypertime surface**: the ledger's version DAG becomes a first-class product surface | proposed |
| D33 | **The cooking is a surface**: the generation/build process must be *visible and voiceable* | proposed |
| D34 | **macOS application first**: the first shipped artifact is a real Mac app | proposed |
| D35 | **Precision layout organ | agreed |
| D36 | **Live code projection (REPL feel)**: the code pane ships as a first-class read-write proje… | proposed |
| D37 | **Extensibility law — Rhino joins the reference set, extension surface enters the Face Law*… | proposed |
| D38 | **Keyboard-first customizability | proposed |
| D39 | **Kanban agentic board**: agent/generation work rendered as a kanban surface | proposed |
| D40 | **Everything is a block + editorial margins**: every interactive piece (panel, window, insp… | agreed |
| D41 | **Adoption positioning — two pies, one binary**: the wedge is greenfield creations (new app… | proposed |
| D42 | **Super-app seams — payments, stores, CMS, wiki as registry profiles**: Stripe global + Rev… | proposed |
| D43 | **Deep observability from day one | proposed |
| D44 | **Displayed means ready**: anything rendered on a surface is real, wired, and working the m… | agreed |
| D45 | **One statechart, zero-cost off-branch**: the full application is a single centralized pare… | agreed |
| D46 | **AI compliance as a product posture (Sierra-class)**: the golem's auditability | proposed |
| D47 | **Niche: 2D physics engine + canvas engine | proposed |
| D48 | **Two-act strategy — one user, then servers**: act one proves the ultimate super-builder on… | proposed |
| D49 | **The designer is generated, not scripted | proposed |
| D50 | **Assets are creations too | proposed |
| D51 | **The axiom set — selling the memory**: (1) the product's asset is the **IR/ledger | agreed |
| D52 | **Enums and set theory are the semantic spine | proposed |
| D53 | **Everything is sgrep by default | proposed |
| D54 | **Two-day startup — runway is the constraint, build-out is the product**: once the laws are… | proposed |
| D55 | **Everything is a loadable | proposed |
| D56 | **The unreasonable effectiveness of constructive data modeling | proposed |
| D57 | **Day-one tri-platform: iPhone, Android, web**: creations must *run* from day one on all th… | proposed |
| D58 | **Spec-less day workflow | proposed |
| D59 | **Youth is the future audience | proposed |
| D60 | **Bring the data, we solve everything else | proposed |
| D61 | **Everything is viewable as a graph | proposed |
| D62 | **A terminal talking to the live application | proposed |
| D63 | **Objective-C at the platform boundary, `mac/` only | proposed |
| D64 | **Payloads are operands, not literals | proposed |
| D65 | **App Intents needs a language decision before code**: exposing Valoric creations to Siri,… | proposed |
| D66 | **Lean 4 is a proof channel, never a generation gate**: formal verification enters the prod… | proposed |
| D67 | **A version is named by its own hash | proposed |
| D68 | **Space is conserved — geometry is a function of the slot, not the content**: a box is size… | proposed |
| D69 | **Queue doctrine — a board verdict is not a request for the user's opinion**: `state.json.n… | proposed |
| D70 | **Independent stewardship | proposed |
| D71 | **Absolute dogfood rule — nothing load-bearing lives in chat**: any direction, verdict, or… | proposed |
| D73 | **Generation is built and works | proposed |
| D72 | **The agency is act one's customer | proposed |
| D74 | **The designer's gathered material is a typed ledger register, not chat context** | proposed |
| D75 | **Cloud-rendered engines are refused | proposed |
| D76 | **The IR learns to compute by widening one existing type, and D73's gap had a second half.*… | proposed |
| D77 | **The Cassowary-class constraint solver is carved out of D35 and stays scholar-gated.** D35… | proposed |
| D78 | **The logic algebra completes to Turing-complete, with a fuel bound, and `expr` is its floo… | proposed |
| D79 | **"Adaptable to any codebase" is two mechanisms, and only one of them is unbounded.** User… | proposed |
| D80 | **Distillation is the second loss function, and on the face it is a ratio.** User direction… | proposed |
| D81 | **The product's front door is one interview, and every app after it is a downstream transfo… | proposed |
| D82 | **The omniapp is the release gate: nothing ships publicly until one Valoric build can repla… | proposed |
| D83 | **Motion ships by default from day one, and the mode picks the parameter.** User direction… | proposed |
| D84 | **The growth loss function is a named instrument, not a feeling | proposed |
| D85 | **The manual is a deliverable, and its subject is technical artistry.** User direction 2026… | proposed |
| D86 | **Dynamism: a served creation runs, and its runtime is the kernel it was made with.** The s… | proposed |
| D87 | **`session = project`**: a visitor's session and an authored project are one object | proposed |
| D88 | **The emitter set is four targets, and upstream is pinned by manifest rather than vendored.… | proposed |
| D101 | **D1 reaffirmed against the Nim-runtime proposal | agreed |
| D102 | **The coordinator seat, and the factory is model-agnostic.** Two bindings, user-originated… | proposed |
| D103 | **The workbench is the universal semiconductor | proposed |
| D104 | **Machine-upward: memory access is the ceiling, computation is not.** User-originated 2026-… | proposed |
| D105 | **Totality of preview: every intermediate state compiles.** User-originated 2026-07-31 | proposed |
| D106 | **BTS-transparent-first: a feature is proven by the instrument that reveals it.** User-orig… | proposed |
| D89 | **wasm, entire — and "entire" is ≤8k lines, not 18,316, because everything above the kernel… | proposed |
| D90 | **The frontend is an event table, so the GUI is a controls problem**: the user's reading is… | proposed |
| D91 | **Take Fortran's representation, refuse Fortran**: the time-saving in "math-first represent… | proposed |
| D92 | **The module's size bound is physical, and ESP32 is its falsifier.** The user's portability… | proposed |
| D93 | **The executor is fungible, and the factory is the reinforcement loop.** The user's RL read… | proposed |
| D94 | **The company is built around the blog post.** The announcement is not marketing written af… | proposed |
| D95 | **The record is the legendarium.** The .md tree is an evergreen digital garden and it is th… | proposed |
| D96 | **Enterprise-ready is the delivery and the hosting, never an accounts system.** D72 stands… | agreed |
| D97 | **The Compiler Thesis: Valoric is a compiler, not a generator | agreed |
| D98 | **150k–200k is the band, 200k the hard ceiling (widened 2026-08-07)** | agreed |
| D99 | **The factory is the team | agreed |
| D100 | **The stack is a choice made after the app exists, and it is scheduled.** D79 named the out… | proposed |
| D107 | **The graph view is a rendering of the IR, not a feature to build | proposed |
| D108 | **The IR is the timeless layer | proposed |
| D109 | **The corpus is where pre-solved human notions live, and it may only be built from public t… | proposed |
| D110 | **The same pattern again from the data side: refine and directus derive the app from a type… | proposed |
| D111 | **TypeScript's real advantage is the language service, not the type system | proposed |
| D112 | **One registry, four fields: a feature, its keyword, its instrument and its visualization a… | proposed |
| D113 | **Curry-Howard is the right frame and it is stronger than "code is data" | proposed |
| D114 | **Component libraries, inbound codebases and runtime motion assets are three more registry… | proposed |
| D115 | **The shortlist: three things, and everything else on this page waits.** D107-D114 recorded… | proposed |
| D115 | **The front door is an interview, and its output is a wizard the user walks | proposed |
| D116 | **Emitters are grown by mirroring real forked codebases, not written from first principles.… | proposed |
| D117 | **The record admits only statements that are true at every stage of the build | proposed |
| D118 | **The auteur bet: the niche is lived, the market is winner-take-all on harnessing rather th… | proposed |
| D119 | **A mode is a closed sub-algebra, and it binds the model exactly as it binds the hand | proposed |
| D120 | **Multi-page and SPA are two evaluation strategies over one type, not two products | proposed |
| D121 | **We are optimizing *away* from lambda calculus, deliberately | proposed |
| D122 | **Public design systems become a scored gate on emitted output | proposed |
| D123 | **The session loss function is `L = (tokens × attempts) / units_landed_green`, and it is wr… | proposed |
| D124 | **`summon` 3.1 and 3.2 were ticked and absent | agreed |
| D125 | **The bootstrap is the product: the hard part is connection, and the thing you need to conn… | proposed |
| D126 | **A target method leads with the node's id.** `Target`'s eight NodeKind methods took the no… | proposed |
| D127 | **Everything is parametric: a creation is a vector of named parameters, and generation is a… | proposed |
| D128 | **Lean 4 enters as an emit target and a proof of the *checker*, never as a kernel dependency | proposed |
| D133 | **Haxe is the moat, and the moat is that every competitor emits the language it is written… | proposed |
| D129 | **Haxe's own ecosystem enters as target rows, never as our chrome or our organs.** The user… | proposed |
| D130 | **HaxeUI for Valoric's own chrome is the standing D20 escalation and is the user's to close… | contested |
| D131 | **The publishable library already exists | proposed |
| D132 | **The demo is two customer sites building themselves from a sentence | proposed |
| D134 | **One route holds the rest of the spend: React generation into a publishable, deployable, r… | proposed |
| D128 | **The generative loop is an end-to-end test, and the ledger's devtool is the instrument tha… | proposed |
| D135 | **The IR gets a text surface: an s-expression reader and printer, and it decides nothing.**… | proposed |
| D136 | **The stack stays three languages | proposed |
| D137 | **The product is Haxe, permanently | proposed |
<!-- /gen:decisions -->

---

## How this file stays true

Every region between `<!-- gen:NAME -->` markers is written by `tasks/Readme.hx` from records the factory already maintains — `tasks/state.json`, the `tasks.md` checkboxes, `DOCS/DECISIONS.md`, `tasks/session.log`, and git. No figure in those regions is typed by hand, so the rundown cannot drift from the build.

```sh
haxe -cp tasks --run Readme            # regenerate
haxe -cp tasks --run Readme --check    # exit 1 if stale — a gate inside verify.sh
haxe -cp tasks --run Readme board      # the same derivation, rendered for a terminal
```

`status.sh` is the third rendering of that one derivation rather than a second copy of the wave list — which is what it used to be, and why it was still printing a wave the build had left. Regeneration is part of the unattended loop's record step, so each committed unit carries a README that matches it. Prose outside the markers is never touched by the generator.

---

## License

Substrate open-source; license chosen at repo birth per the open-core law. Sync and deploy are the paid surface.
