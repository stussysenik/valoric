# kernel/ — the universal core

> One IR, one log, one fold. Every verb reads the same state. No UI, no I/O.

## OWNS

- The intermediate representation (IR) — node kinds, cells, edges, layout, style
- The append-only event log (ledger) — the source of truth
- The deterministic fold — `fold(events) → state`, the convergence core
- Canonical JSON form — deterministic serialization
- Operations — the mutation vocabulary (apply, invert, coalesce, validate)
- Evaluation — pure interpretation of the document
- Scaling math — fractional positioning, layout algebra

## REFUSES

- UI code of any kind (canvas, DOM, inspectors, chrome)
- I/O (file system, network, database)
- Adapters, providers, target-specific code
- Any code that could leak business rules upward into a surface

## INTERFACE

Exposes:
- `@valoric/ir` — the IR types (consumed by gui, seam, lab)
- `@valoric/ledger` — the event log (consumed by gui, seam)
- `@valoric/fold` — the fold function (consumed by gui, seam, lab)
- `@valoric/canonical` — canonical serialization (consumed by seam)
- `@valoric/ops` — the operation vocabulary (consumed by gui, lab)

Consumes: nothing external. The kernel is the root of the dependency graph.

## DONE-LIST

- [x] IR core (9 node kinds, typed cells/edges, fractional positioning)
- [x] Append-only ledger with injected wall-clock
- [x] Deterministic fold with convergence proof (Lean4)
- [x] Canonical JSON form
- [x] Operation vocabulary (apply, invert, coalesce, validate)
- [x] Evaluation pass (expression trees)
- [ ] Rust port of fold (byte-identical to Haxe golden)
- [ ] WASM build target
- [ ] Native build target

## LANGUAGE

Rust (canonical), Haxe IR types (golden reference).
