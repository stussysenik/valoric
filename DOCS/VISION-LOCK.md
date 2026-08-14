# VISION LOCK

Status: user-promoted direction, consolidated 2026-08-11 (supersedes the
2026-08-09 lock). This file prevents the product vision from being re-derived
or diluted between sessions. It is a direction lock, not a claim that every
target below is built. Where it conflicts with an earlier lock, this file wins.

---

## 0. The falsifiable claim (the whole product, stated so it can be disproved)

**Valoric is one typed document that a person edits three ways — by pointing at
it, by wiring it, and by describing motion over it — with no export step between
them.**

Falsifier: if a feature needs a bridge, a sync, or an export to keep those three
edits consistent on one log, the claim is false and the feature is `NOT BUILT`.
The three verbs are:
- **Point** (Figma-class): visual placement, layout, style, what a stranger sees first.
- **Wire** (Origami-class): behavior, data flow, intent, what makes it true.
- **Motion** (Framer-class): timing, transition, what makes it feel alive.

They are three products today only because each built its own document. One
document collapses them into three verbs on one append-only event log. This repo
builds the document; the verbs are projections.

---

## 1. No-code is the interface; the IR is the product

The person who builds with Valoric operates a **visual, agentic surface**. They do
not write the document's code — they point, wire, describe, and the surface
proposes edits that the IR either accepts or refuses with a named reason.

- The **IR (Intermediate Representation) is the product a client adopts**, not
  Haxe, not a framework, not a language. A client like Notion buys into one
  universal document model and gets every emitter (web, iOS, future targets)
  for free. The IR is target-agnostic by construction; an emitter never changes it.
- **Code is the implementation detail**, not the interface. Haxe is the
  workbench and the most mature emitter today; it is not the thing being sold.
- "Agentic layout intelligence" is the user's experience of the IR — the surface
  proposes, the IR disposes. A proposal that fails a gate is a named refusal,
  never a silent corruption.

---

## 2. Canonical ownership — the bounded production set

Three languages, three boundaries, no fourth without a named contract.

| Layer | Language | Owns | Does not own |
|---|---|---|---|
| GUI, workbench, all three verbs' native/web surface | **Haxe** | canvas, inspectors, command palette, graph, motion, typography, surface composition | the kernel fold, persistence, web adapters |
| Durable kernel | **Rust** | canonical fold, validation, replay, merge, persistence, WASM/native perf | the GUI, adapters |
| Adapters, generated runtimes, CLI, web seam, migration tooling | **TypeScript** (strict) | browser integration, provider bridges, the Notion migration procedure | a second workbench, the GUI |

**Haxe replaces TypeScript as the frontend language.** TypeScript shrinks to the
adapter seam. This is the commitment made 2026-08-11; the consolidation in §6
executes it. A new language enters production only with a named boundary, a
falsifiable benefit, an owner, and a dedicated gate (§5).

**The IR is the single versioned contract.** It lives in its own package
(`kernel/ir`), is owned by the kernel, and is consumed by every other package.
No package redefines a node kind, an edit event, or a validity rule.

---

## 3. The four-package monorepo

Valoric is one monorepo, one campus, one contract. Four barrier-separated
packages, each independently pick-up-able:

| Package | Home | Language | Role |
|---|---|---|---|
| `kernel/` | `kernel/ir`, `kernel/ledger`, `kernel/eval`, `kernel/canonical` | Rust + Haxe IR types | The universal: IR, fold, validation, persistence, merge |
| `gui/` | the workbench + three verbs | Haxe | The surface the person operates |
| `lab/` | the factory, gates, corpus, Lean4 spec, emitter factory | TS + Lean4 | The "Bell Labs" machinery: generates product, proves specs, never ships to clients |
| `seam/` | adapters, CLI, MCP, reference-client migration | TS | The replaceable integration layer; how clients adopt the IR |

Barriers are machine-checked (§5). `gui/` cannot import `kernel/` internals;
`seam/` cannot import `gui/`; `lab/` is a producer of code, not a consumer of the
GUI. A boundary violation fails CI.

---

## 4. The reference-client bet

**Notion is the reference client**, chosen by fit (multi-surface, early on a
stack that is now a liability, early-adopter culture), not by brand. They adopt
the IR; we provide the migration procedure (discover → design → emit) in `seam/`.
The bet: one reference client shipped on the standard is worth more than a dozen
slides. notion-haxe is not a separate product — it is the first deployment of
the Valoric IR into an existing codebase, and it lives in `seam/`.

---

## 5. Gates, barriers, and the language rule

- **Folder barriers are a lint gate**, not a promise. A script walks imports per
  package and fails on any out-of-boundary reference. The rule lives in the spec
  (`openspec/changes/consolidation`), and the gate enforces it — a gate that only
  passes because a sentence exists is defective (project law §5).
- **The language rule:** a new language needs (1) a named boundary, (2) a
  falsifiable benefit, (3) an owner, (4) a gate. Until all four, it is research
  (MoonBit, Nim, Gleam, Elixir, Phoenix, Ruby, Lua inform; they do not enter the
  runtime).
- **The IR contract is Lean4-verified.** The IR's core — node kinds, edit events,
  validity, the fold — is stated as a Lean4 spec whose convergence theorem
  (`fold` independent of projection order, the property that makes three verbs
  one document) is proved and checked by the `lean` compiler. The proof is the
  gate; prose is not.

---

## 6. Consolidation — this repo is home

**valoric is the monorepo home.** The other trees fold in as packages:

| From | Becomes | Into package |
|---|---|---|
| `valoric` kernel/ir, ledger, eval, canonical, scale, morph | the universal core | `kernel/` |
| `valoric` ui/, golem (the workbench verbs) | the three-verbs surface | `gui/` |
| `valoric` golem (factory), tasks/corpus, openspec, verify.sh | the factory + gates | `lab/` |
| `valoric-typescript` ts/web adapters, notion-haxe migration, haxe-visual codex/phases | adapters + reference client | `seam/` |

**Execution rule: port, don't rewrite.** The proven Haxe IR in `kernel/ir` is the
golden reference. The TypeScript work (the `ts/` seam, the notion migration) is
ported into `seam/` incrementally, each module ported with its tests as the gate.
Nothing is rewritten from scratch.

---

## 7. Interaction contract (preserved; still binding)

- `Cmd+K` is the universal command and locator doorway.
- Native GUI, web GUI, CLI, tests, and agents consume one command registry.
- Component identity is typed internally and serialized as a stable string path.
- Relationships are first-class data: parent, child, dependency, event, motion,
  projection, documentation, and ticket edges are inspectable and searchable.
- Presentation is a `presentation` namespace in the same document: windows,
  visibility, layout, responsive rules, and panel composition are editable and
  replayable.
- Raw IR and event log are the second doorway, never a requirement for ordinary
  work.

---

## 8. Factory contract (preserved; still binding)

Every product change traces:

```text
vision lock -> decision -> spec -> task -> gate -> artifact -> review
```

The factory refuses work that adds a language, fork, provider, or surface without
naming the user outcome, canonical state, approval boundary, refusal behavior,
deterministic gate, and rollback path. Agents draft tickets and proposals. The
user accepts product direction, destructive changes, publication, billing, and
permission changes.

---

## 9. Borrowed philosophies, bounded runtimes (preserved; still binding)

Valoric may learn from a language or tool without adding it to the production
artifact: MoonBit (agent-friendly, compact, verifiable generation), Elixir/OTP
(supervision, restartability, observable failure), Gleam (typed functional
boundaries), Phoenix LiveView (reconnectable relay, live projection), Nim (fast
native experiments), Ruby/Lua (development automation only — never document
semantics). A philosophy must become a measurable behavior before it becomes a
dependency.

---

## 10. Fork policy (preserved; still binding)

Origami, Penpot, Onlook, and similar projects are references or possible
upstreams, not automatic code to copy. Before importing or forking, the factory
records: (1) license and attribution, (2) the exact capability needed, (3) the
boundary where it lives, (4) why an adapter or clean-room impl is insufficient,
(5) maintenance cost and exit path, (6) a headless compatibility gate. Until
that packet exists, mine their public ideas and APIs; do not pollute the product
repo with a speculative fork.

---

## 11. Current truth

- **PROVEN:** the Haxe IR core in `kernel/ir/` (9 node kinds, typed cells/edges,
  fractional positioning, gates G1/G2 with named refusals); the append-only
  ledger; deterministic fold; the repair loop; byte-identical cross-target
  arithmetic. The TypeScript/Rust seam has projections, local persistence, and
  named refusals.
- **PROVEN (this session, target):** the IR contract stated as a Lean4 spec with
  its convergence theorem checked by `lean`; the four-package monorepo boundaries
  with a machine-checked barrier gate.
- **INFERRED:** Haxe as the workbench is the strongest canonical surface because
  it already expresses the intended verbs and native packaging shape.
- **NOT BUILT:** the Haxe GUI migration into this repository as `gui/`; the
  unified native/web source tree; the Flutter emitter (scoped to reference-client
  demand); the Notion migration (lives in `seam/`, procedure only); the
  six-year-old creation benchmark.
- **NEXT:** land the IR-contract Lean4 spec and the barrier gate (this session);
  then port the first `gui/` slice (one notion-screen) against the existing IR,
  proving the spec against a real artifact.
