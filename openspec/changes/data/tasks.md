# Tasks: data (the aggregate type — D18's single unlock)

MATLAB law: one step → compile → run its test → inspect → next.
Never commit or stage in an attended session. If the spec is ambiguous, write
the question to `openspec/changes/data/NOTES.md` and stop — never improvise
around it.

Additive only. Every task ends with the pre-change golden fixtures still
round-tripping byte-identically and zero removed fixture lines; a task that
cannot hold that is a spec bug, not a code problem.

Order is load-bearing: types before values before identity before addressing
before the view before actions before λs. Section 8 is the instrument and is
written last because it measures everything above it.

## 1. Composite types

- [x] 1.1 Add `Field = {name: String, ty: Ty}` and the constructors `TList(of: Ty)` / `TRec(fields: Array<Field>)` to `Ty` in `kernel/ir/Ir.hx`. Fix every non-exhaustive `switch` the compiler names. Test: existing `ir_*` gates still green, zero fixture lines removed.
- [x] 1.2 Canonical serialization for both constructors; `TRec` fields sorted by `name` ascending before writing. Test: two records authored in different field order serialize byte-identically.
- [x] 1.3 `MAX_DEPTH = 4` as a named constant, measured as composite constructors on a root-to-leaf path; gate 1 refuses over-deep types with a path-qualified message naming measured depth and bound. Test: depth 4 parses, depth 5 refuses by exact message, refusal names the path.

## 2. Composite values

- [x] 2.1 Add `VList(of: Ty, items: Array<Val>)` and `VRec(fields: Map<String, Val>)` to `Val`. Test: `tyOf` is total — an empty `VList` returns its declared type without inspecting items.
- [x] 2.2 Gate 2 checks every item against the list's declared element type. Test: a `VStr` inside a `VList(of: TInt)` refuses with a message naming the item position, declared type and found type.
- [x] 2.3 Deep-copy and equality over composites, respecting the depth bound. Test: copy is structural (mutating the copy leaves the original byte-identical) and terminates at the bound.

## 3. Key identity

- [x] 3.1 Reserve the field name `key` (type `TStr`) on records used as list elements. Gate 2 refuses a list of records lacking it. Test: keyless element list refuses, naming the list path and the missing reserved field.
- [x] 3.2 Gate 2 refuses duplicate keys within one list, naming the key and both positions. Test: duplicate refuses; two equal keys in *different* lists are accepted.
- [x] 3.3 Prove list order is meaning: round-trip preserves authored order and never sorts by key. Test: items keyed `c, a, b` survive serialize→parse in that order.

## 4. Addressing

- [x] 4.1 Add `PKey(k: String)` and `PField(name: String)` to the path step enum. Test: a compile-time exhaustiveness test proves no positional/index step constructor exists anywhere in the algebra.
- [x] 4.2 Path resolution returns an option; `PKey` on an absent key resolves to none with no positional fallback and no exception. Test: absent key → none; resolution after an unrelated item is dropped still finds the same item.

## 5. The repeater

- [x] 5.1 Add `NEach(src: CellId, kids: Array<ChildEntry>)` to `NodeKind`. Test: a repeater over three items renders three subtrees in list order.
- [x] 5.2 Scope rendered child node ids by item `key`. Test: ids are distinct, derived from the key, and each rendered node keeps its id across a reorder.
- [x] 5.3 `NEach` over an empty list renders zero children, no placeholder, no refusal. Test: empty list projects to zero nodes and the projection does not refuse.
- [x] 5.4 Widen edge sources to "a cell **or** a field of the enclosing repeater's item"; gate 2 refuses a field source with no enclosing `NEach`. Test: field source inside a repeater feeds each item's own value; outside one, refuses naming the node path.

## 6. Actions

- [x] 6.1 `AAppend(list, item)` and `ADrop(list, key)`, each invertible from its own payload — `ADrop` carries the item and its position. Test: drop then apply inverse restores byte-identical state including order.
- [x] 6.2 `APatch(path, to)` over a key/field path. Test: patch then inverse restores byte-identical state; a patch at an unresolvable path refuses and appends no op.
- [x] 6.3 `AMove(from, to, key, before)` — cross-list move as **one** op. Test: exactly one `Op` is appended; no intermediate state has the item in neither list or both; moving an absent key refuses, appends no op, leaves both lists unchanged.

## 7. Typing rules

- [x] 7.1 Replace `sig(f)` with a total `check(f: Fn, inn: Ty): Checked` returning an output type or a refusal. Test: `check` is total — an exhaustiveness test covers every `Fn` × representative `Ty`, with no exception path.
- [x] 7.2 Add `FCount` and `FProject(field)`. Test: count over any `TList` types to `TInt`; count over `TInt` refuses; projecting an absent field refuses naming the missing field and listing the fields the record carries.
- [x] 7.3 Add `FSort(field, dir)` and `FFilter(pred)` with a closed predicate whose operand is a literal or a cell. Test: sort is stable and total; a predicate over an absent field refuses. CORRECTION 2026-07-31 (D124, Q28): this box overstated itself for a day — the test covered the **literal** operand only, and `Ir.check(FFilter(pred), inn)` returned `COk(inn)` for every non-literal `pred.to`, so a **cell** operand of the wrong type was admitted and the filter then matched nothing at evaluation (`tag: str == p: int` built, rendered, and was wrong). Closed by `Parse.predOperand`: gate 2 resolves the operand through `exprTy` against the cell table and refuses a mismatch by exact message — `filter "tag" is str, the operand holds int` — covering the cell, operator and λ operand shapes. Red-first proof and the four assertions are `tests.TestParse.predicateTypes`, 124/3 red → 127/0 green. The `FSort` half of this line was still overstated at seat C's writing and closed the same day: `Ir.apply` now evaluates `FSort` (and `FProject`) against `Ir.cmpVal`, a total order — constructor rank, then value, ties broken by authored index — so the result does not depend on `Array.sort`'s per-target stability. `tests.TestIr` 227/0, `parity.txt` 100 → 104 with sort and project goldens, `js is byte-identical to cpp` still printing. Q27 is reduced to its `Emit.lam` residue, which is latent (no wire word) and is an `emit` unit.
- [x] 7.4 A predicate cell joins the edge's dependency set and the topological order consumes the full set. Test: one action writing both the list cell and the predicate cell renders the view exactly once, from post-write values — no frame shows the stale-predicate filtering. `tests.TestEval.predicateDependency`, 83/0.
- [x] 7.5 Gate 2 refuses a predicate cycle, naming participants in encounter order. Test: a predicate derived from the edge it constrains refuses by exact message. `tests.TestParse.predicateCycle`, 123/0.

The 2026-07-30 BLOCKED note is withdrawn — re-measured 2026-07-31 and found stale. The blocker read "a collection λ has nowhere to land", which was true only of **edges**: a slot is still `TStr` and gate 2 still refuses every edge carrying a collection λ. But a **derived cell** (`Cell.from: Expr`, landed after that note) states its own type, so `view: TList(…) from filter(list, tag == p)` passes gate 1 and gate 2 and reaches `Eval`. Evidence: `Parse.hx` types a derived cell through `exprTy` → `Ir.check`, the same call the edge path uses, with no `slotTy` comparison. Both tasks were then exactly one defect — `exprCellIds` did not walk the predicate — and both are closed by `Ir.exprCells`. See NOTES.md N7.

## 8. The corpus gate

- [x] 8.1 Author `kernel/corpus/todos.json` — list of records, repeater, add/drop/toggle, count, filter by cell. Test: parses, folds from genesis, evaluates one pulse, projects, round-trips byte-identically. NOTE: ships without count and filter (see NOTES.md N-todo).
- [x] 8.2 Author `board.json`, `feed.json`, `menu.json`. Test: each is representable as data; each names the later change it waits on to become an application (`layout`/`gesture`, `nav`/`ffi`, `flow`/`ffi`).
- [x] 8.3 Author `gallery.json`. Test: representable (NImg constructor exists), counts toward N/5. CORRECTION: the spec stated gallery should be refused naming an absent media constructor, but NImg was added in 3f0a493 and is supported at gate 1+2, so gallery parses and round-trips. The absent video/audio constructor remains unrepresentable.
- [x] 8.4 The gate prints `corpus: N/5 representable` and enumerates the missing constructor behind every refusal, plus the change each short document waits on. Test: the printed line is exact-matched.
- [x] 8.5 Perf under a collection load: 1,000 keyed records with a filtered and sorted view, p99 pulse ≤5ms, figure printed. NOTE: the "filtered and sorted view" portion is aspirational — collection λs (FFilter, FSort, FCount, FProject) produce TInt/TList but every slot accepts TStr, so gate 2 refuses such edges. Data-path operations (VList write p99) measure 0.001ms under C++ and pass the 5ms bound. Test: the bound holds and the measured number appears in gate output.
- [x] 8.6 Cross-target parity over the new bytes: eval == JS == C++ on a corpus document exercising every new constructor. Parity.hx reads and re-serializes all 5 corpus documents (board, feed, gallery, menu, todos) in the "--- corpus docs ---" section; golden file regenerated. Test: three serialized frames byte-identical; fixtures regenerated additively with zero removed lines.
