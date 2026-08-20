# Spec: package boundaries and the barrier gate

> **For:** `openspec/changes/consolidation`. **Language:** the boundary rule is
> language-independent; the gate is a shell script reading this table.

## 1. The four packages and their boundaries

A package **OWNS** the modules it is responsible for, **REFUSES** imports from
packages it must not couple to, exposes an **INTERFACE** (the only surface
other packages may import), and tracks a **DONE-LIST** of what has been ported.

### 1.1 `kernel/` — the universal

| OWNS | REFUSES importing | INTERFACE |
|---|---|---|
| `ir/` (node kinds, edit events, types, values, fold, validity, gates G1/G2) | `gui/`, `lab/`, `seam/` — the kernel has no knowledge of surfaces, factories, or adapters | `Ir` (the `App` type, `Parsed`, `Refusal`, `Gate`), `Eval.fold`, `Canonical` serialize/parse, the validity gates |
| `ledger/` (append-only event log, rev, CAS) | any renderer, any emitter, any adapter | `Ledger.append`, `Ledger.head`, `Ledger.replay` |
| `eval/` (topological derived-cell evaluator, glitch-free pulse) | `gui/`, `seam/` | `Eval.fold`, `Eval.pulse` |
| `canonical/` (byte-stable cross-target serialization) | everything above it | `Ser`, `Parse` |

**DONE-LIST:** `ir/` (proven Haxe `kernel/ir/Ir.hx`), `ledger/`, `eval/`,
`canonical/` — all proven headlessly, dual-target byte-identical. The IR is the
single versioned contract; no other package redefines a node kind, edit event,
or validity rule.

### 1.2 `gui/` — the three-verbs workbench

| OWNS | REFUSES importing | INTERFACE |
|---|---|---|
| The Haxe workbench: canvas, inspectors, command palette, graph, motion, typography, the three verbs (point/wire/motion) | `kernel/` internals (the fold, the ledger, the evaluator internals) — `gui/` reads `kernel/` only through its INTERFACE; `lab/` internals; `seam/` adapters | `Gui.mount`, `Gui.commandRegistry`, the verb edit-event constructors (which produce `kernel/` edit events, not internal mutations) |

**DONE-LIST:** not yet ported. First slice: one notion-screen rendered from a
`kernel/` `App`, proving the `gui/`↔`kernel/` interface.

### 1.3 `lab/` — the factory, gates, and proof machinery

| OWNS | REFUSES importing | INTERFACE |
|---|---|---|
| The generative factory (brief → IR → projection → target), the gate corpus, the Lean4 IR spec, the repair-loop proposer seam, the emitter factory (Flutter/SwiftUI/web emitters built on demand) | `gui/` internals (the factory produces code, it does not render); `kernel/` internals (it reads the IR only through its INTERFACE) | `Lab.propose`, `Lab.verify`, the Lean4 IR module (consumed by the gate), emitter registration |

**Research languages** (may be used in `lab/` experiments, may NOT cross into
`kernel/`, `gui/`, or `seam/` without the §2 gate): MoonBit, Nim, Gleam,
Elixir, Phoenix, Ruby, Lua. A research language ships only with (1) a named
boundary, (2) a falsifiable benefit, (3) an owner, (4) a gate.

**DONE-LIST:** Lean4 IR spec + convergence theorem (this session); gate corpus;
verify.sh legs. Not done: Flutter emitter (scoped to reference-client demand),
the full factory pipeline.

### 1.4 `seam/` — adapters and reference-client migration

| OWNS | REFUSES importing | INTERFACE |
|---|---|---|
| Browser adapters, generated-runtime adapters, CLI, MCP tools, the Notion migration procedure (discover→design→emit), provider bridges | `gui/` internals; `kernel/` internals; `lab/` internals (adapters consume the IR and the factory output, they do not import the factory) | `Seam.adapt`, `Seam.migrate`, CLI commands, MCP tool surfaces |

**DONE-LIST:** haxe-visual `codex/` + `phases/` (migration procedure + SwiftUI
emitter stub). Not done: the Notion migration end-to-end (procedure only).

---

## 2. The barrier gate — `scripts/check-boundaries.sh`

The gate is mechanical. It SHALL:

1. Read the boundary table above (kept in machine form at
   `scripts/boundaries.json`, generated from this spec — a diff between the two
   is a failing test).
2. For each package, walk every source file's import/include/use statements.
3. For each import, resolve the target package. If the source package's
   REFUSES list contains the target package, print
   `<file>:<line> CROSS-BOUNDARY <src> → <target>` and set exit status 2.
4. A package that imports another package only through that package's declared
   INTERFACE passes. An import of an internal module (one not in the target's
   INTERFACE) fails.
5. Exit 0 on a clean tree, 2 on any violation, 1 on an internal error (a
   missing package, a malformed boundary table).

The gate runs in CI and locally before commit. A green cumulative gate on a
tree that violates a boundary is a defective gate and is itself a broken build.

---

## 3. The language rule

The production set is **Haxe, Rust, TypeScript**. A new language enters only
with all four of:

1. **Named boundary** — which package, which module.
2. **Falsifiable benefit** — the user outcome it enables that the current set
   cannot, stated so it can be disproved.
3. **Owner** — the person accountable for its correctness and removal.
4. **Gate** — a script that exits non-zero when the language's use violates its
   boundary.

Until all four, the language is research and lives in `lab/` only. The
research-language list and the bar are in §1.3.
