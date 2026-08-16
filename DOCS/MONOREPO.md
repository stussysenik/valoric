# MONOREPO — the campus convention

Status: proposal, 2026-08-16. Review target, not yet law. Executes the
direction in `DOCS/VISION-LOCK.md` §3, §6 (the four-package monorepo) and
the product framing the user set 2026-08-16: **visual-first synced builder**
= Figma (Point) + Origami (Wire) + GSAP (Motion).

---

## 0. The thesis — the structure is the message

**Valoric is one document, three verbs. The monorepo is one campus, three
verbs, many targets. A contributor who reads the tree should understand the
product before reading a line of code.**

The monorepo is not a filing system. It is the product's skeleton made
visible. Every top-level directory either *is* a verb the person uses, *is*
the document they edit, or *is* a machine that proves or ships it. If a
directory does not map to the product story, it does not exist.

Three claims, stated so they can be disproved:

1. **The tree teaches the product.** A new contributor reads the directory
   names and understands: one kernel, three verbs, one fold, many targets.
2. **The verbs are first-class.** Point, Wire, Motion are not features
   inside a generic GUI package — they are the top-level structure.
3. **The build pipeline speaks the product's language.** A build is a `fold`.
   A render is a `project`. A verify is a `gate`. An output is an `emit`.
   The orchestration vocabulary is the product vocabulary.

---

## 1. The framing — what we are

**A visual-first synced builder.** Three verbs, one document, no export step:

| Verb | Class | What the person does | Package |
|------|-------|---------------------|---------|
| **Point** | Figma | Places, styles, layouts. Visual placement — what a stranger sees first. | `gui/point/` |
| **Wire** | Origami | Wires behavior, data flow, intent. What makes it *true*. | `gui/wire/` |
| **Motion** | GSAP | Times, transitions, interpolations. What makes it *feel alive*. | `gui/motion/` |

One document (the IR), append-only log (the ledger), deterministic fold.
An edit in any verb is the same event on the same log; the other two see
it immediately. If a feature needs a bridge, a sync, or an export to make
that true, it is `NOT BUILT`.

---

## 2. The campus — exemplary tree

```
valoric/                              # the campus — one document, three verbs
│
├──────────────────────────────────────────────────────────────────────────────
│  KERNEL — the document source of truth
│  One IR, one log, one fold. Every verb reads the same state. No UI, no I/O.
├──────────────────────────────────────────────────────────────────────────────
│
├─ kernel/                            # the universal core (Rust + Haxe IR types)
│  ├─ ir/              # intermediate representation — the document model
│  ├─ ledger/          # append-only event log — the source of truth
│  ├─ fold/            # pure reduce: events → state (the convergence core)
│  ├─ canonical/       # canonical JSON form — deterministic serialization
│  ├─ ops/             # operations — the mutation vocabulary
│  ├─ eval/            # evaluation — interpret the document
│  └─ scale/           # scaling math — fractional positioning, layout
│
├──────────────────────────────────────────────────────────────────────────────
│  GUI — the three verbs (visual-first synced builder)
│  Point · Wire · Motion — three projections, one document.
├──────────────────────────────────────────────────────────────────────────────
│
├─ gui/                               # the surface the person operates
│  ├─ point/           # FIGMA-CLASS — visual placement, layout, style
│  │  ├─ canvas/       #   canvas rendering engine
│  │  ├─ inspectors/   #   property inspectors (what you point at)
│  │  └─ palette/      #   color, type, spacing tools
│  ├─ wire/            # ORIGAMI-CLASS — behavior, data flow, intent
│  │  ├─ graph/        #   node graph (the wiring surface)
│  │  ├─ bindings/     #   data bindings (state → view)
│  │  └─ commands/     #   command registry (Cmd+K doorway)
│  ├─ motion/          # GSAP-CLASS — timing, transitions, interpolation
│  │  ├─ timeline/     #   animation timeline
│  │  ├─ tween/        #   linear interpolation engine
│  │  └─ easing/       #   easing functions
│  ├─ command/         # command palette — the universal Cmd+K doorway
│  └─ ds/              # design system — tokens, emit, lint
│
├──────────────────────────────────────────────────────────────────────────────
│  SEAM — the replaceable integration layer
│  How the document reaches the outside world. Swappable, never load-bearing.
├──────────────────────────────────────────────────────────────────────────────
│
├─ seam/                              # adapters, CLI, reference-client migration
│  ├─ web/             # web adapter — DOM renderer, SSR, WASM bridge
│  ├─ cli/             # CLI tooling — headless document operations
│  ├─ mcp/             # MCP server — AI tool integration
│  ├─ notion/          # Notion reference-client migration procedure
│  └─ providers/       # provider bridges (auth, storage, AI)
│
├──────────────────────────────────────────────────────────────────────────────
│  LAB — the factory, the gates, the proof
│  Generates product, proves specs, never ships to clients. The "Bell Labs."
├──────────────────────────────────────────────────────────────────────────────
│
├─ lab/                               # the factory machinery
│  ├─ factory/         # generation pipeline — brief → IR → projection
│  ├─ gates/           # gate scripts — the mechanical half
│  ├─ corpus/          # corpus of creations — the replay buffer
│  ├─ lean4/           # Lean4 IR spec + convergence theorem
│  └─ emitters/        # emitter factory — web, iOS, future targets
│
├──────────────────────────────────────────────────────────────────────────────
│  SHARED INFRASTRUCTURE — cross-cutting, not load-bearing
├──────────────────────────────────────────────────────────────────────────────
│
├─ bus/                               # event bus — cross-package communication
├─ sync/                              # sync relay (valoricd) — the network seam
├─ golem/                             # AI proposal surface — the agentic verb
│
├──────────────────────────────────────────────────────────────────────────────
│  FACTORY OPERATIONS — decision records, specs, tasks (the paper trail)
├──────────────────────────────────────────────────────────────────────────────
│
├─ tasks/                             # task management — state, session, corpus
├─ openspec/                          # spec changes — the decision log
├─ reference/                         # reference implementations
├─ templates/                         # generated document templates
│
├──────────────────────────────────────────────────────────────────────────────
│  RESEARCH — not in production. Named boundary, falsifiable bar to cross.
├──────────────────────────────────────────────────────────────────────────────
│
├─ research/
│  └─ moonbit/         # MoonBit — agent-friendly, compact, verifiable
│
├──────────────────────────────────────────────────────────────────────────────
│  ORCHESTRATION — the build pipeline (speaks the product's language)
├──────────────────────────────────────────────────────────────────────────────
│
├─ scripts/                           # fold / project / gate / emit
├─ pnpm-workspace.yaml                # workspace links
├─ Cargo.toml                         # Rust workspace (kernel)
├─ build.hxml                         # Haxe build (gui)
├─ turbo.json                         # task orchestration config
├─ verify.sh                          # cumulative gate
└─ package.json
```

---

## 3. The four packages — OWNS / REFUSES / INTERFACE

Per the consolidation spec (`openspec/changes/consolidation/`), every package
carries a README with four sections. The summary:

### `kernel/` — the universal

| Section | Content |
|---------|---------|
| **OWNS** | IR node kinds, edit events, the fold, canonical form, validation, merge, persistence |
| **REFUSES** | UI, I/O, adapters, any target-specific code |
| **INTERFACE** | `@valoric/ir` (the IR types), `@valoric/ledger`, `@valoric/fold` |
| **LANGUAGE** | Rust (canonical), Haxe IR types (golden reference) |

### `gui/` — the three verbs

| Section | Content |
|---------|---------|
| **OWNS** | Point (placement/style), Wire (behavior/data), Motion (timing/interpolation), canvas, inspectors, command palette |
| **REFUSES** | Direct kernel internals (consumes `kernel/` through its public IR), adapters, persistence |
| **INTERFACE** | `@valoric/point`, `@valoric/wire`, `@valoric/motion`, `@valoric/command`, `@valoric/ds` |
| **LANGUAGE** | Haxe |

### `seam/` — the replaceable

| Section | Content |
|---------|---------|
| **OWNS** | Web adapter (DOM/SSR/WASM), CLI, MCP server, Notion migration, provider bridges |
| **REFUSES** | GUI code, kernel internals, any second definition of the document |
| **INTERFACE** | `@valoric/web`, `@valoric/cli`, `@valoric/mcp` |
| **LANGUAGE** | TypeScript (strict) |

### `lab/` — the factory

| Section | Content |
|---------|---------|
| **OWNS** | Generation pipeline, gate scripts, corpus, Lean4 spec, emitter factory |
| **REFUSES** | Shipping to clients — lab produces code, it is not the product |
| **INTERFACE** | `@valoric/factory`, `@valoric/gates`, `@valoric/corpus` |
| **LANGUAGE** | TypeScript + Lean4 |

---

## 4. The orchestration — the build speaks the product's language

A build pipeline that uses generic verbs (`build`, `test`, `lint`) is a
build pipeline that could belong to anything. Ours speaks Valoric. The
four orchestration verbs mirror the product's own philosophy:

| Verb | Meaning | Product analog | What it does |
|------|---------|----------------|--------------|
| **`fold`** | build source → artifact | fold events → state | Compile, bundle, transform |
| **`project`** | render state → surface | project state → view | Render IR to a target surface |
| **`gate`** | verify (exit non-zero) | gate a change | Lint, typecheck, test, barrier check |
| **`emit`** | output to target | emit to web/iOS/native | Generate target code, publish artifacts |

The pipeline for every package is the same four-step chain:

```
fold → gate → project → emit
```

### How it maps to packages

| Package | `fold` | `gate` | `project` | `emit` |
|---------|--------|--------|-----------|--------|
| `kernel/` | `cargo build` | `cargo test && cargo clippy` | fold IR to state | `wasm-pack`, native lib |
| `gui/point/` | `haxe build.hxml` | `bash verify.sh` | render to canvas | Haxe → JS |
| `gui/wire/` | `haxe build.hxml` | `bash verify.sh` | bind state → view | Haxe → JS |
| `gui/motion/` | `haxe build.hxml` | `bash verify.sh` | animate over timeline | Haxe → JS |
| `seam/web/` | `vite build` | `pnpm check` | DOM render IR | SSR HTML |
| `seam/cli/` | `vite build` | `pnpm check` | — | CLI binary |
| `lab/factory/` | `node --experimental-strip-types` | `bash verify.sh` | generate from corpus | emit templates |

### Task orchestration config (`turbo.json`)

Turborepo is the reference implementation. We configure it, we don't fork
it — but the task names are ours:

```json
{
  "pipeline": {
    "fold": {
      "dependsOn": ["^fold"],
      "outputs": ["dist/**", "pkg/**", "target/**", "bin/**"]
    },
    "gate": {
      "dependsOn": ["fold"],
      "outputs": []
    },
    "project": {
      "dependsOn": ["gate"],
      "outputs": ["dist/**"]
    },
    "emit": {
      "dependsOn": ["project"],
      "outputs": ["emit/**"]
    }
  }
}
```

`dependsOn: ["^fold"]` means: fold this package's dependencies first, then
fold this one. The topological order IS the dependency graph. Turborepo
caches per-task per-package per-input-hash — a `fold` that has already
run on the same bytes returns in milliseconds.

### The barrier gate — machine-checked boundaries

Per the consolidation spec, a script walks every import edge per package
and fails on any that crosses a declared boundary. This is not a
convention — it is a lint gate that breaks CI:

```sh
scripts/check-boundaries.sh   # exits 0 = clean, exits 2 = violation
```

The boundary table lives in the spec (`specs/boundaries/spec.md`); the
script reads that table. The rule and the gate can never drift.

Enforcement:
- `gui/` cannot import `kernel/` internals (only `@valoric/ir` types)
- `seam/` cannot import `gui/`
- `lab/` is a producer, not a consumer of the GUI
- `research/` cannot be imported by any production package

---

## 5. Cross-target — one IR, many projections

The product claim is target-agnostic by construction. The monorepo makes
this mechanical: every package declares its targets, and the orchestration
handles multi-target builds.

### Target matrix

| Package | web | iOS | macOS | native | WASM |
|---------|-----|-----|-------|--------|------|
| `kernel/` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `gui/point/` | ✓ | ✓ | ✓ | — | — |
| `gui/wire/` | ✓ | ✓ | ✓ | — | — |
| `gui/motion/` | ✓ | ✓ | ✓ | — | — |
| `seam/web/` | ✓ | — | — | — | ✓ |
| `seam/cli/` | ✓ | ✓ | ✓ | ✓ | — |
| `lab/emitters/` | ✓ | ✓ | ✓ | ✓ | ✓ |

### Target declaration

Each package declares targets in its `package.json` (or `moon.mod` for
MoonBit, `Cargo.toml` for Rust):

```json
{
  "name": "@valoric/point",
  "targets": ["web", "ios", "macos"],
  "defaultTarget": "web"
}
```

The orchestrator reads this and only `fold`s the relevant targets. A
change to `gui/motion/tween/` does not rebuild the `seam/cli/` native
binary. The target matrix is the cache key.

---

## 6. Workspace linking — three package managers, one graph

The campus uses three package managers, each for its language boundary:

| Manager | Scope | Config |
|---------|-------|--------|
| **pnpm** | TypeScript packages (`seam/`, `lab/`, `gui/ds/`) | `pnpm-workspace.yaml` |
| **Cargo** | Rust packages (`kernel/`, `sync/`) | `Cargo.toml` |
| **Haxe** | Haxe packages (`gui/point/`, `gui/wire/`, `gui/motion/`) | `build.hxml` |
| **moon** | MoonBit packages (`research/moonbit/`) | `moon.mod` |

The link: each package exposes a typed interface consumed by the next.
`kernel/` exposes `@valoric/ir` (the IR types). `gui/` consumes
`@valoric/ir` and exposes `@valoric/point`, `@valoric/wire`,
`@valoric/motion`. `seam/web/` consumes the GUI's compiled JS and the
kernel's WASM.

The barrier gate enforces that these are the ONLY cross-package links.

### pnpm workspace config

```yaml
# pnpm-workspace.yaml
packages:
  - seam/*
  - lab/*
  - gui/ds
  - bus
  - golem
```

### Cargo workspace config

```toml
# Cargo.toml
[workspace]
members = ["kernel", "sync"]
resolver = "3"
```

### Haxe build config

```
# build.hxml
--class-path kernel
--class-path gui
--class-path ds
--class-path gui/point
--class-path gui/wire
--class-path gui/motion
```

---

## 7. The naming — ubiquitous language

Every name derives from a root intent. A term that does not trace to a
root verb is a defect.

### Product verbs (the three ways to edit)

| Verb | Root | Meaning |
|------|------|---------|
| **Point** | to point | Visual placement, layout, style |
| **Wire** | to wire | Behavior, data flow, intent |
| **Motion** | to move | Timing, transition, interpolation |

### Kernel nouns (the document model)

| Noun | Root | Meaning |
|------|------|---------|
| **IR** | intermediate representation | The document model |
| **Ledger** | ledger | The append-only event log |
| **Fold** | to fold | The pure reduce: events → state |
| **Op** | operation | A mutation event |
| **Seam** | seam | The adapter boundary |

### Orchestration verbs (the build pipeline)

| Verb | Root | Meaning |
|------|------|---------|
| **Fold** | to fold | Build source → artifact |
| **Project** | to project | Render state → surface |
| **Gate** | gate | Verify (exit non-zero) |
| **Emit** | to emit | Output to target |

The orchestration verbs are the product verbs recycled. A build IS a fold.
A render IS a projection. A verify IS a gate. An output IS an emit. This
is not cleverness — it is the same algebra applied at two scales.

---

## 8. Migration — from two trees to one campus

Per VISION-LOCK §6: **port, don't rewrite.** The proven Haxe IR in
`kernel/ir` is the golden reference. Each module is ported with its tests
as the gate. Nothing is rewritten from scratch.

### Phase 0 — this document

This proposal. Review, amend, agree. `NOT BUILT` until the user signs off.

### Phase 1 — the skeleton

Create the four package directories with their OWNS/REFUSES/INTERFACE/DONE-LIST READMEs. Wire `pnpm-workspace.yaml`, `Cargo.toml`, `turbo.json`. No code moves yet.

**Gate:** `scripts/check-boundaries.sh` exits 0 on the empty skeleton.

### Phase 2 — kernel fold

Port `kernel/ir`, `kernel/ledger`, `kernel/fold`, `kernel/canonical`
from their current Haxe locations into `kernel/` as Rust crates. The Haxe
IR remains the golden reference; the Rust port is gated by byte-identical
fold output on the existing corpus.

**Gate:** `cargo test` passes; the Rust fold produces the same canonical
bytes as the Haxe fold for every event in `kernel/corpus/`.

### Phase 3 — gui verbs

Port `ui/` into `gui/`, split into `point/`, `wire/`, `motion/`. The
split is structural (separate directories), not necessarily separate
build targets yet.

**Gate:** `gui/` compiles; the canvas renders; the barrier gate passes.

### Phase 4 — seam port

Port the TypeScript seam from `valoric-typescript/` into `seam/`. Each
module ported with its tests as the gate.

**Gate:** `pnpm check` passes; the barrier gate passes.

### Phase 5 — lab + emitters

Port `tasks/corpus`, `openspec`, `verify.sh`, `templates/` into `lab/`.
Wire the generation pipeline.

**Gate:** `lab/factory/` generates a valid document from a brief; the
corpus replay is byte-identical.

### Phase 6 — retire the second tree

`valoric-typescript/` is archived. All development happens in `valoric/`.
The `sibling/` pin in `valoric-typescript` is the last reference, updated
once more to point at the new `kernel/ir` location, then frozen.

**Gate:** `git log` shows no commits to `valoric-typescript/` after the
freeze; all CI runs in `valoric/`.

---

## 9. What this tree refuses

A tree that accepts everything accepts nothing. The refusals:

1. **No generic `src/` or `lib/` at the top level.** Every top-level
   directory is either a verb, the document, or a machine. Generic
   containers hide the product story.
2. **No `gui/` as a flat blob.** The three verbs are structurally
   separate. A flat `gui/` with `Point.hx`, `Wire.hx`, `Motion.hx`
   files is refused — the verbs are packages, not files.
3. **No second definition of the document.** The IR lives in `kernel/ir/`.
   No package redefines a node kind, an edit event, or a validity rule.
4. **No language without a contract.** MoonBit, Nim, Gleam, Elixir,
   Ruby, Lua live in `research/` until they have a named boundary, a
   falsifiable benefit, an owner, and a gate.
5. **No package without an OWNS/REFUSES/INTERFACE README.** A package
   that cannot say what it owns is not yet a package.

---

## 10. The measurable bar

A proposal that cannot be verified is a mood. The gates:

- [ ] A new contributor reads the tree and names the three verbs without
      prompting. (user verdict)
- [ ] `scripts/check-boundaries.sh` exits 0 on the current tree and
      exits 2 on a fabricated out-of-bounds import in each package.
- [ ] `turbo.json` `fold` task produces the same artifact as the current
      `build.hxml` / `vite build` / `cargo build` for each package.
- [ ] The dependency graph in `turbo.json` matches the actual import
      edges (mechanical proof, not assertion).
- [ ] Every package has an OWNS/REFUSES/INTERFACE/DONE-LIST README; a
      missing or contradictory README fails the gate.
- [ ] `pnpm check` exits 0 at the campus root.

---

## NOT PROVEN

- That the three-verb split (`point/`, `wire/`, `motion/`) is the right
  granularity — it may be that `motion/` is a sub-package of `point/`
  or `wire/`. The first vertical slice will tell.
- That Turborepo is the right orchestrator vs. Nx or a custom script.
  Turborepo is the default; the gate is task-level caching + parallel
  execution + remote cache, which any of the three can provide.
- That Haxe can cleanly produce three separate build targets for the
  three verbs, or whether `gui/` compiles as one unit with the verb
  split being purely structural. The `fold` step will tell.
- That the Rust kernel fold can match the Haxe fold byte-for-byte on
  the full corpus. The phase 2 gate will tell.
