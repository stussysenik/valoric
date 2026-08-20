# Proposal: consolidation — one monorepo, four barrier-separated packages

> **For:** VISION-LOCK.md §3, §6 (2026-08-11 consolidation).

## Why

Valoric today is four overlapping trees (`valoric` Haxe kernel+workbench,
`valoric-typescript` TS+Rust seam, `notion-haxe` empty migration shell,
`/Users/s3nik/haxe-visual` built platform) with two IRs and no enforced
boundary between them. A contributor who wants to "reach for a tool" reaches
into the wrong tree, and the lack of a machine-checked barrier means a `gui/`
module can silently import a `kernel/` internal and couple the surface to the
fold. This change makes **valoric the single monorepo home**, folds the other
trees into four barrier-separated packages, and enforces the boundaries with a
lint gate that fails CI on any out-of-bounds import. The rule is mechanical, not
memorized: a boundary violation is a broken build, not a conversation.

## What Changes

- **valoric becomes the monorepo home.** The other trees fold in as packages
  per VISION-LOCK.md §6. `kernel/` (the universal IR + fold), `gui/` (the
  three-verbs Haxe workbench), `lab/` (factory + gates + Lean4 spec + corpus),
  `seam/` (adapters, CLI, reference-client migration).
- **A barrier-enforcement lint gate** (`scripts/check-boundaries.sh`) walks
  every import edge per package and fails on any that crosses a declared
  boundary. The boundary table lives in the spec (`specs/boundaries/spec.md`);
  the script reads that table, so the rule and the gate can never drift.
- **The language rule, mechanical:** a new language needs a named boundary, a
  falsifiable benefit, an owner, and a gate. The `lab/` package lists the
  research languages (MoonBit, Nim, Gleam, Elixir, Phoenix, Ruby, Lua) and the
  bar to cross into production. A `lab/` experiment that wants to ship promotes
  through the same gate — no silent drift.
- **`openspec/changes/ir-contract`** (companion change) states the IR as a
  Lean4 spec whose convergence theorem is checked by `lean`. The IR is the
  single versioned contract; no package redefines a node kind, edit event, or
  validity rule.

## Dependencies

- **VISION-LOCK.md (2026-08-11)** — this change executes §3 and §6 of it.
- **ir-contract change** — the barrier gate references the IR package as the
  contract owner; the two changes land together.
- No dependency on the Notion migration, the Flutter emitter, or any UI slice.

## Non-goals

- **No code moves this change** — this is the *boundary contract* and the *gate*.
  Porting code into the packages is a later change per package, each module
  ported with its tests as the gate (VISION-LOCK §6 "port, don't rewrite").
- **No new IR** — the IR is the proven Haxe `kernel/ir/Ir.hx`. This change
  does not extend it; the ir-contract change formalizes it.
- **No Flutter/SwiftUI emitter** — emitters are scoped to reference-client
  demand (VISION-LOCK §1); this change only reserves `lab/` as the place they
  would be built.

## Success criteria

- A clean clone runs `scripts/check-boundaries.sh` and exits 0 on the current
  tree and exits 2 on a fabricated out-of-bounds import in each package.
- The boundary table in the spec and the script agree — a diff between them is
  a failing test.
- Every package has an OWNS / REFUSES / INTERFACE / DONE-LIST README; a
  missing or contradictory README fails the gate.
