# Valoric — The Final Take

*Author: Claude (teacher session), 2026-07-26. Synthesis of the full record: nine ancestor repos studied by four agents, the conviction memo, the thesis roadmap, the canon, and this week's conversation. This is a position, not a survey.*

## The one-line take

**Valoric is not a new project. It is the seventh attempt at one project — and attempt six already works.** The job is no longer to invent; it is to *continue* `ir-experiment`, wrap it in the projection surface the other attempts prototyped, and put it in front of one person whose app-breaking problem it ends.

## The empirical laws (from your own history, not theory)

Six lineages, one signature. These are laws because they held every time:

1. **Small deterministic kernels finish; maximal scope dies.** Finished: `ir-experiment` (3 days, M1–M9 gate-verified), `algorithmic-layout-shuffler` (1 day, complete + deployed), `lego-brick-builder` (coherent, tested), `hexa-math` core (1 day, compiled). Died: `nim-scribus` (a company in one commit), `mymind-clone` (37k lines of glue against a probabilistic substrate), PIE's second spec (checkboxes "substantially over-marked" — its own D13 audit).
2. **"Generation proposes, the grammar disposes" is your signature — implemented five independent times** before Valoric named it: hexa-math's rewrite rules, the shuffler's dual enforcement, lego's `sanitize()` + `placeableSubset()`, ir-experiment's parser-as-validator repair loop, mymind's calibrated closed vocabulary. This is what you build no matter what you think you're building.
3. **The architecture never changed; only the language did.** Closed ADT · pure core · projections-as-readers · reversible ops · deterministic emission — identical across TS, Nim, Haxe, six repos. Conclusion: the language was never the load-bearing decision. The IR is.
4. **Arrow direction is settled**: generate *from* IR wins (shuffler); recover IR *from* output loses (de-compiler, one commit, abandoned).
5. **You work in 1–3 day ferocious bursts.** Every success fit inside one; every failure required sustained months. Milestones must be burst-sized.
6. **Gates or death**: `verify.sh` cumulative milestones + "the gate prints what it did not prove" (ir-experiment) succeeded; over-marked checklists (PIE D13) collapsed trust. `[x]` means *verified present and wired* — no other meaning exists.

## What we are actually building

One sentence: **a workbench over `ir-experiment`'s spine.** The spine (already gate-verified): prompt → LLM emits IR → strict parser with pathed errors → ≤2-attempt repair → running app → morph with live state surviving → append-only branching version DAG → compile to native OS surface (Swift App Intents, byte-golden). The ancestors supply the missing organs:

| Valoric organ | Proven donor | Where |
|---|---|---|
| IR spine + repair loop + version DAG + native compile | ir-experiment (M1–M9) | `src/ir/`, `src/gen/`, `src/host/` |
| Event-granular reversible ledger | lego-builder `Op`/`invert`/`applyOp` — human, LLM, import are the same op | `domain/commands.ts` |
| Closed catalog / typed scale | lego catalog + integer lattice; PIE snap-ratio set; shuffler `FluidToken` | respective `domain`/`types` |
| Compile/emission discipline | shuffler: dual enforcement, semantic HTML, seeded byte-identity, 1,000-case fuzz | `src/{shuffle,compile}.ts` |
| Canvas projection surface | PIE split algebra + snapping + spatial nav (549-line pure core, 39 tests) | `packages/core/index.ts` |
| Vocabulary calibration method | mymind: empirically derived closed vocabulary + denylist + gate | `lib/tag-vocabulary.ts` |
| Ingestion (later) | de-compiler primitives as *proposals* the grammar validates | `src/{geometry,primitives}.ts` |

What none of the seven ever built — therefore the genuinely new work, scheduled FIRST, not last: **projectional editing of the IR by hand** (PIE edited geometry, not IR; ir-experiment edited only via LLM). That is Valoric's actual thesis-bearing wall; hit it in week one, per the hexa-math anti-lesson (the demo compiled the easy 1%, died at the hard 1%).

## The right calls

1. **D1 (contested, user promotes): continue `ir-experiment` in Nim (0.8).** My TS recommendation is retracted on evidence: the student-model objection was *empirically falsified* — Opus built M1–M9 in Nim autonomously, zero TODOs. Porting to TS now would itself be stack-hopping: abandoning a working, verified artifact for a rewrite. The user's "Use Nim" note was a verdict, not a whim. (Haxe: one real day + one empty repo — closed. C#: no artifact — closed.)
2. **Greenfield is cancelled.** Valoric's repo begins by adopting `ir-experiment` as the kernel. The typed-scale change is re-targeted: the closed scale enters the IR's theme/type layer (Nim enums + the workbench's token CSS), not a standalone TS package.
3. **Burst-sized, gate-verified milestones** (law 5+6): every milestone ≤3 days, lands with a `verify.sh` gate that prints what it did not prove. M10: event-granular ledger (lego's `Op` shape under ir-experiment's version DAG). M11: canvas projection — read-only first (render IR spatially, Mockup 04 look). M12: **hand-editing of the IR through the canvas** — the never-attempted wall. M13: typed scale in the IR. M14: sync + deploy = the value tier.
4. **Value-first, not selling** (the user's closing directive): no launch theater before the problem-ending moment. The first dollar arrives when one iteration victim's app *stays alive across edits* and they pay $40 to keep it synced and deployed. The split-screen demo is nearly free: ir-experiment's "morph with state surviving" IS the right-hand side. Charge for continuation of value (sync, deploy, ownership), never for generation — a failed generation is unrepresentable and therefore unbillable.
5. **Process laws adopted from the record**: commit the build files (hexa-math gitignored its own `.hxml`); no absolute-path symlinks; every repo self-contained from clean clone; `[x]` = verified-and-wired; specs sized to what a burst can verify.

## The falsifier that matters most now

Attempt six proved the loop. The unproven claim is **projectional hand-editing of a strict IR feels direct enough to love** (<100ms, refusals courteous, geometry/symmetry). If M12 can't make dragging-the-IR feel like PIE felt, the workbench thesis — not the compiler thesis — is what needs rework. Test it before polishing anything else.

## Status

- D1 recommendation revised in `DECISIONS.md`; still awaiting user promotion.
- Gates unchanged: Mockup 04 (visual), typed-scale re-target (now depends on D1 promotion), roadmap M10–M14 above supersedes the thesis roadmap's Cohort-1 ordering *if* D1 resolves to continue-in-Nim.
