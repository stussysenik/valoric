# Notes: data

## N1 — 6.2's path had no root (fixed in the spec, 2026-07-27)

`APatch(path, to)` named a `Path` the algebra did not define: the step grammar
closes at `PKey | PField`, and neither step names the value a path starts from.
Every other action names a `cell: CellId`, so a patch that could not name one
would have been the only address in the algebra with an unstated origin.

Fix, written into `specs/data-collections/spec.md` under the addressing
requirement: `Path = {root: CellId, steps: Array<Step>}`. The root of every path
is a cell — the same address every other action names — so no second kind of
origin enters. 6.2 stays unimplemented; the spec it will be implemented from is
now self-contained.

## N2 — 7.4 and 7.5 wait on the repeater (5.1)

Both were left unticked because their acceptance tests cannot be written
honestly against the current algebra, not because the rules are unclear.

- **7.4** asks that one pulse writing the list cell and the predicate cell
  "renders the view exactly once, from post-write values". An edge's only
  destination is a node slot, and every slot holds a str; `check` types
  `FFilter` to a list, so gate 2 refuses every edge that could carry a
  predicate. There is no view to render once until `NEach` (5.1) gives a
  filtered list somewhere to land.
- **7.5** asks gate 2 to refuse a predicate cycle. Edges read cells and write
  slots and nothing writes a cell from an edge, so the dependency graph is
  bipartite and a cycle is unrepresentable. A cycle gate written today could
  not be made to go red — a gate that cannot fail is the defect, not the proof.

Both become writable in the same step as 5.1/5.4. Section 7's typing rules
(7.1–7.3) stand on their own and are proven in `tests.TestIr`.

## N3 — the collection λs have no wire form yet

`FCount` is one word and round-trips through `readFn`/`fnName`. `FProject`,
`FSort` and `FFilter` carry payloads, so no single-word wire name exists for
them: `readFn` refuses all three and no parsed document can hold one. They are
reachable from a built `App`, which is what the typing rules are stated over.
The wire form belongs with the corpus documents (section 8), which are the first
artifacts that need to spell one.

## N-todo — §6 fixed literal payloads, §8.1 needs an application (2026-07-28)

`§6` states `AAppend(list, item: Val)` and `ADrop(list, key: String)`. `§8.1`
requires `kernel/corpus/todos.json` to exercise add, drop and toggle. Both
cannot hold: a literal payload cannot say "append what was typed" or "drop
this row".

Verified in code before raising it:

- `Eval.press` looked the node up by the unscoped id, while `childView`
  renders a repeater's children scoped by item key. Every per-row button
  refused with `no node named "del__i0"`.
- The duplicate-key refusal is gate 2 over authored `init` values only
  (`Parse.hx`). Nothing re-checks after an append, so a literal Add pressed
  twice yields two rows sharing a key, which one Drop then removes together.

Resolved by D64 (user-approved in session): payloads became `Operand`s,
`AToggle` generalised to a `Path`, `PRow` names the pressed row, and the key
is issued by the kernel from a counter cell. `§6`'s spec text needs amending
to match — the delta is written but the spec file is not yet re-authored.

Still blocked, and NOT part of D64:

- **count** — `FCount` yields `TInt`, every slot holds `TStr`, so gate 2
  refuses the edge. Needs either λ composition or an int-bearing slot.
- **filter by cell** — `FFilter` carries a payload and `readFn` has no wire
  word for it, so no parsed document can hold one.

`todos.json` therefore ships without the count and filter `§8.1` names.
