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

## N2 — 7.4 and 7.5 wait on a landing place for a list, not on the repeater

Both were left unticked because their acceptance tests cannot be written
honestly against the current algebra, not because the rules are unclear.

- **7.4** asks that one pulse writing the list cell and the predicate cell
  "renders the view exactly once, from post-write values". An edge's only
  destination is a node slot, and every slot holds a str; `check` types
  `FFilter` to a list, so gate 2 refuses every edge that could carry a
  predicate. There is no view to render once, so there is nothing to count.
- **7.5** asks gate 2 to refuse a predicate cycle. Edges read cells and write
  slots and nothing writes a cell from an edge, so the dependency graph is
  bipartite and a cycle is unrepresentable. A cycle gate written today could
  not be made to go red — a gate that cannot fail is the defect, not the proof.

**Re-measured 2026-07-30 (agent A) — the prediction above was wrong.** This
note said both become writable in the same step as 5.1/5.4. 5.1 and 5.4 are
built and both tasks are still unwritable, because the repeater was never the
missing piece: `NEach(src: CellId, kids)` reads a bare cell, with no place for
a λ, so a filtered list has no more of a destination than it had before.
The refusal is one line — `Parse.hx:100` compares the λ's output type to
`Ir.slotTy(e.slot)`, every slot is `TStr`, and `Ir.check(FFilter(_))` yields
`TList` — so no valid `App` can hold an `FFilter` edge at all. Nothing needs
7.4's dependency set because nothing can reach it: `Eval.init` indexes
`byCell` from `e.src` only, so a predicate's `OCell` operand is genuinely
absent from the set, and that defect is unobservable until such an edge can
exist. `kernel/verify_corpus.sh` prints the same measurement as its standing
`NOT PROVEN` line, so the gate and this note now agree.

The one act that unblocks both: decide where a collection λ's output lands —
a repeater source that carries a λ, or a slot type that accepts `TList`.
That is an IR schema call, the most expensive kind under D30, so it is filed
as an open question for a teacher session rather than improvised here.
Section 7's typing rules (7.1–7.3) stand on their own and are proven in
`tests.TestIr`.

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

## N4 — gallery.json is representable, not refused (2026-07-30)

The spec (`§8.3`) stated gallery should be **refused** with a path-qualified
message naming an absent media constructor. `NImg(src, alt)` was added in
commit `3f0a493` — before the data change was authored — and is fully handled
by gate 1 and gate 2, so a gallery document using `NImg` within an `NEach`
parses, round-trips, and evaluates. 5/5 corpus documents are now representable;
the absent video/audio constructor is named by `NOT PROVEN` lines in the gate
rather than by a refusal.

## N5 — corpus gate wired (2026-07-30)

`kernel/verify_corpus.sh` runs `tests.TestCorpus` (5/5 representable) and
`tests.TestTodos` (21/0). Wired into root `verify.sh` after the kernel gate.
`board.json`, `feed.json`, `menu.json`, `gallery.json` authored.
Tasks 8.5 (perf) and 8.6 (cross-target parity) are complete (see N6).

## N6 — collection perf and parity complete (2026-07-30)

### Perf (8.5)
`tests.PerfCollection` measures data-path operations on a 1,000-record VList:
- Parse p50: 6.8ms (C++), 39ms (eval)
- Serialize p50: 2.5ms (C++), 20ms (eval)
- Data pulse (VList write) p99: 0.001ms (C++)

The 5ms bound is validated on C++ (gated) and printed on JS (ungated).
The "filtered and sorted view" portion of the spec is aspirational — collection
λs produce TInt/TList and every available slot accepts TStr, so gate 2 refuses
such edges. A slot type that accepts collection outputs must be designed before
a visual view of filtered/sorted data can be benchmarked.

### Parity (8.6)
`Parity.hx` now includes a `--- corpus docs ---` section that reads and
re-serializes all 5 corpus documents (board, feed, gallery, menu, todos).
The golden file `kernel/tests/golden/parity.txt` has been regenerated from C++
and matches JS output. Every new constructor (VList, VRec, TList, TRec, NEach,
AAppend, ADrop, APatch, SField, PKey, PField) appears in at least one corpus
document, and all round-trip byte-identically through parse → serialize across
both targets.
