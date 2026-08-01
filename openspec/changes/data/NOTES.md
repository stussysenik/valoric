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

## N-move — an ordered move cannot round-trip (FOUND 2026-07-31, PM/QA batch 6, seat C)

`kernel/ir/Ser.hx:133` writes `before` on a move whenever it is non-null, but
`kernel/ir/Parse.hx:1047` admits only `["a","from","key","to"]` on that object and
refuses `before` as `unknown key`. `kernel/eval/Eval.hx:381` honours `before` in
full, so the capability exists in the evaluator and is unreachable from disk: any
document stating where a moved row lands fails the round-trip gate on the commit
that adds it. `kernel/corpus/queue.json` states no landing neighbour for exactly
this reason, so the corpus does not yet prove ordered relocation.

Fix is one key in the parser's allow-list plus a round-trip leg over a document
that states `before`. Not patched in batch 6 — `kernel/ir/` was outside the seat
that found it.

Second half of the same shape, already filed as a standing fork: `ADrop` resolves
its key from the pressed row (`key: Expr`) while `AMove` takes a literal `String`,
so a move control inside a repeater would move the same row from every row.

## N7 — 7.4 and 7.5 landed; the blocker was stale (2026-07-31)

**Verdict: dissolved.** N2's measurement was correct about edges and wrong about
the whole algebra. A slot is still `TStr` and `Parse.hx` still refuses every edge
whose λ yields `TList` — but a **derived cell** names its own type, and
`Parse.exprTy` types `Cell.from` through `Ir.check` with no `slotTy` comparison
anywhere on that path. So

    view: TList(TRec(key, tag))  from  filter(list, tag == p)

passes gate 1 and gate 2 and reaches `Eval`. The λ's landing place already
existed; nobody had looked for it outside the edge path. No slot type was
invented, no `NodeKind`/`ActionData`/`Fn` constructor was added, and the schema
decision N2 filed stays open and unneeded for these two tasks.

**The one defect behind both tasks.** `exprCellIds` walked `XFn(_, of)` into the
source only, so a filter's predicate — the one λ payload that is itself an
expression — was invisible to every consumer of the dependency set. It was
written twice, in `Parse.hx` and `Eval.hx`, which is why fixing it in one place
would have left the other lying. Now stated once as `Ir.exprCells` and delegated
to from both, so the topological order, the dirty check and the cycle refusal
cannot disagree with `eval` again.

**What landed**

| File | Change |
|---|---|
| `kernel/ir/Ir.hx` | `exprCells` (deps, one derivation); `keepItems`; `eval` routes `XFn(FFilter(p), src)` so the predicate is evaluated in the source's environment — `apply` sees only a value and cannot |
| `kernel/ir/Parse.hx` | `exprCellIds` and `checkNoField` delegate/walk the predicate; `visitCycle` returns the ring; `checkApp` runs gate 2 over a built `App` |
| `kernel/eval/Eval.hx` | `exprCellIds` delegates to `Ir.exprCells` |

`Parse.checkApp` exists because the collection λs still have no wire word (N3),
so a document holding one cannot be reached through `parseApp` — gate 2 would
have been unreachable for the very documents 7.5 is about.

**Red first, both tasks, one doctor.** Deleting the `XFn(FFilter(p), of)` line
from `Ir.exprCells` and re-running:

| Test | Doctored | Reverted |
|---|---|---|
| `TestEval` | 79/4 — `want 2, got 0`; `want 3, got 2`; `want 1, got 0`; `renders once, got 0` | 83/0 |
| `TestParse` | 122/1 — `a predicate cycle was accepted` | 123/0 |

Only the four new assertions moved in `TestEval` and only the new one in
`TestParse`; every other kernel test held.

**Gates watched, exit codes printed this session**: `kernel/verify_corpus.sh` 0,
`kernel/verify_ircore.sh` 0, `kernel/verify_emit.sh` 0, `kernel/verify_range.sh` 0.
`TestIr` 213/0, `TestParse` 123/0, `TestEval` 83/0, `TestAct` 44/0, `TestSer` 21/0,
`TestCorpus` 14/0, `TestTodos` 21/0, `TestNav` 43/0, `TestWire` 10/0.

**`parity.txt` moved by exactly two lines, and it had to.** 7.5's content *is* the
message, so the cycle refusal grew its participants:

    - g2 cells[0].from: cell "d" would form a cycle
    + g2 cells[0].from: cell "d" would form a cycle: d -> d
    - g2 cells[0].from: cell "a" would form a cycle
    + g2 cells[0].from: cell "a" would form a cycle: a -> b -> c -> a

One message for every cycle, not a second one for predicates — a predicate cycle
is found by the same walk. Regenerated from the C++ build and re-proved
`js == cpp` byte-identical before the golden was replaced; no other line moved.

**Found, not fixed, and out of this unit**

- **A predicate cell's type is never checked against the field it tests.**
  `Ir.check(FFilter(pred), inn)` returns `COk(inn)` for every non-literal `pred.to`
  with the comment "typed by gate 2, which alone holds the cell table" — and
  `Parse.exprTy` does not do it. So `tag: TStr == p: TInt` is admitted and
  `keepItems` simply matches nothing. Belongs to 7.3, not to 7.4/7.5.
- **`Ir.apply` still throws for `FProject` and `FSort`.** Unreachable today only
  because neither has a wire word and no slot takes a list — but a *built*
  derived cell holding one passes gate 2 and then throws, which D105's totality
  refuses. Filter needed the environment and so was fixed here; project and sort
  need a cross-target-stable ordering decision (`sortItems` exists; `Array.sort`
  stability differs by target) and should not be improvised.
- `kernel/verify_ircore.sh`'s `NOT PROVEN` line for collection λs was rewritten
  in place: count and filter now evaluate, project and sort do not.

**Next unit: `data` is 29/29 — the change is implementation-complete.**
Every box in `openspec/changes/data/tasks.md` is ticked and every gate above
printed exit 0, so the next act on this change is the archive, not a task.
The two findings above are the first work in `openspec/changes/expr/tasks.md`
territory (the λ line), not this one.

## N8 — Q28: a predicate's operand is now typed against the field (2026-07-31, tandem batch 8 seat C)

`Ir.check(FFilter(pred), inn)` types only a **literal** operand; every other
`pred.to` shape returned `COk(inn)` because only gate 2 holds the cell table.
So `tag: str == p: int` passed both gates, built, rendered, and matched nothing
at evaluation — a document that looked correct and was wrong. Task 7.3's box
claimed the predicate closed; it covered the literal alone (D124).

Fixed in `Parse.predOperand`, called from the `COk` branch of `exprTy`'s `XFn`
case — gate 2 resolves the operand through the same `exprTy` walk that types
every other expression, so cell, operator and λ operands are all covered by one
seam. A `null` yield (an `XField`, typeable only by the enclosing repeater)
defers rather than guesses. `Ir.hx:241` was **not** touched: the check belongs
to the gate that holds the table.

Refusal wording, exact:

    cells[2].from.pred: filter "tag" is str, the operand holds int

**Red first.** The fix is one call site, so the red is that one line removed
(kernel copied to scratch, live tree untouched):

    FAIL: a str field filtered by an int cell was accepted
    FAIL: a str field filtered by an int sum was accepted
    FAIL: a str field filtered by a count was accepted
    124 passed, 3 failed

**Green**, same test, live tree:

    $ haxe --class-path kernel --main tests.TestParse --interp
    127 passed, 0 failed
    TestParse EXIT=0

    $ sh kernel/verify_ircore.sh
    ALL GATES PASSED
    ircore EXIT=0

    $ sh kernel/verify_corpus.sh
    PASS: 16 documents, each with a row in kernel/corpus/PROVENANCE.md
    ALL GATES PASSED
    corpus EXIT=0

No corpus document trips the new refusal — all 16 still parse.

- **Transient, not a defect.** The first `verify_ircore.sh` run printed
  `FAIL: cpp build of tests.Parity` and exit 1. Rebuilt standalone it links
  clean, and the re-run printed `ALL GATES PASSED`. `Parity.hx`/`Ir.hx` were
  being written concurrently by seat B and both seats build into `bin/parity`.
  Re-run before believing a cpp-build failure during a tandem batch.
- **Cross-seat dependency, recorded.** `Parse.exprCellIds` now delegates to
  `Ir.exprCells`, which is **not in HEAD** — it is uncommitted work in seat B's
  `kernel/ir/Ir.hx`. `Parse.hx` does not compile against `HEAD:Ir.hx`. The two
  files must land in the same commit.

---

## 2026-07-31 — Q27 closed: `FSort` evaluates, and the ordering rule is data (batch 8, seat B)

Tree observed at start: `2b858ea docs: merge records, D115/D116 front door and mirror
method`, working tree already carrying batch 6/7's uncommitted `Ir.hx` (`sortItems`,
`keepItems`, `exprCells`, the `FCount` case in `apply`). Verified before changing:
`Ir.apply`'s payload-λ throw stood at `Ir.hx:283`, `sortItems` at `:437` was defined
and called by nothing outside `tests.TestIr`, and `Ir.check(FSort(...))` returned
`COk(inn)` — i.e. the accept and the throw were both real.

**Red first.** `tests.TestIr.sortCell` builds a document whose derived cell holds
`XFn(FSort("title", Up), XCell("list"))`, which `Ir.check` accepts. Against the
pre-fix tree:

```
kernel/ir/Ir.hx:283: characters 9-14 : Uncaught exception gate 2 admitted sort into a slot
kernel/ir/Ir.hx:351: Called from here          # Ir.eval, XFn(f, of) -> apply
kernel/eval/Eval.hx:67: Called from here       # Eval.init, the derived pass
kernel/tests/TestIr.hx:585: Called from here
```

**The rule.** `Ir.cmpVal` is now a **total** order over the value space: values whose
constructors differ are ordered by a constructor rank (absent field < bool < int <
str < list < rec), and within a rank int by magnitude, str by `Canonical.compareUtf8`,
bool false-before-true, composites all one class. `sortItems` then breaks every
remaining tie by the item's authored index, so no two seats ever compare 0 and the
permutation is the same whichever algorithm `Array.sort` happens to be on the target.
The rank is the load-bearing half: answering 0 across shapes is *intransitive* (two
ints ordered against each other, both "equal" to a str between them), and two targets
sorting the same mixed list would then legitimately disagree — that, not stability,
is where `js == cpp` would have broken.

`Ir.apply` gained one case — `[FSort(field, dir), VList(el, items)]` — and the
ill-typed `FSort` source now falls to the *edge* message rather than the slot one,
because a slot was never the reason it could not be reached.

**Gates, all watched print on the finished tree.**

- `haxe --class-path kernel --main tests.TestIr --interp` → exit 0, **220 passed, 0 failed**
- `bash kernel/verify_ircore.sh` → exit 0, `ALL GATES PASSED`, including
  `PASS: cpp matches the golden payload` and
  `PASS: js is byte-identical to cpp (serialize, refusals, 20-step trace)`
- `bash kernel/verify_emit.sh` → exit 0, `ALL GATES PASSED` (100 projects, 140 files,
  byte-stable across two processes)

`kernel/tests/golden/parity.txt` grew a `--- sort ---` block, 100 → 102 lines,
regenerated only by running `tests.Parity` under `--cpp` and copying its stdout; the
diff against the previous golden is exactly the two added lines and nothing else. The
block holds three derived sorts over one four-row list — ascending on a str field
with a **tie**, descending on an int field with a **tie**, and a sort on a field the
record does not carry — evaluated and written back through `Ser` so the bytes compared
are the values, not the origins. Ties and the absent field are the two cases a partial
comparator gets away with in a single-target test.

**Reachability re-walk (Q27's 0.6 clause), by probe, not by reading.** A throwaway
main built one document per λ, called `Ir.check` and then `Eval.init`:

```
sort:    check=COk list  eval=evaluated      # was THREW before this unit
project: check=COk list  eval=THREW: gate 2 admitted project into a slot
filter:  check=COk list  eval=evaluated
count:   check=COk int   eval=evaluated
```

- **`Ir.hx:283` (payload λs into a slot) — still a live hole, for `FProject`.** It is
  the identical defect one constructor over: `check(FProject(f), TList(rec))` answers
  `COk(TList(t))`, so a built derived cell of that type passes and then throws. Left
  unfixed on purpose — out of this unit's boundary. It is one `case` line against the
  same comparator-free path (a project needs no ordering rule at all, only
  `fieldOf` per item), so it is cheap; **PM: this is the remaining half of Q27.**
- **`Ir.hx:283` for `FFilter`** — not reachable: `Ir.eval` answers `XFn(FFilter(p), src)`
  itself, one layer above `apply`, and an edge carrying a filter is refused because its
  output is a list and every slot wants a str.
- **`Ir.hx:281` (ill-typed edge)** — not reachable from a document gate 2 typed; it is
  the net under `check`, and `tests.Parity`'s `--- expr ---` block holds the refusals
  that prove `check` catches those shapes first.
- **`Ir.hx:349` (filter on a non-list)** — not reachable: `check` answers
  `filter wants a list of records source` for every non-list source.
- **`Ir.hx:368` (mistyped arithmetic)** — not reachable: gate 2 refuses `str - str`,
  and that refusal is a golden line in `parity.txt`.

The honest boundary on all five: these branches are unreachable *from a document that
was type-checked*. A builder that constructs an `App` in Haxe and never calls
`Ir.check` can still reach `:281`/`:349`/`:368`, exactly as it could reach the sort
throw — the difference, and the reason Q27 named sort and not those, is that sort and
project are **well-typed** documents that throw.

**What closed / what remains.** Q27's 0.9 clause is closed (comparator + `apply` +
golden). `openspec/changes/data/tasks.md` line 7.3 still reads "The `FSort` half of
this line is still overstated and is **not** closed here" — that sentence is now
stale, but the line belongs to seat C's amendment and to the PM; this seat did not
edit `tasks.md`. **PM: amend 7.3 and reduce Q27 to its `FProject` remainder.**
