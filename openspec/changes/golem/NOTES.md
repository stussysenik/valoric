# golem — notes

## N1 — the ceiling is arithmetic, and it is not this change's to fix (2026-07-30)

Generation works. `10/10 valid, 0 copied, avg 21973ms` on `gpt-oss-120b`, create
plus at most two repairs, with the pathed refusals demonstrably teaching the
model (`id "tipText" is not [a-z][a-z0-9-]{0,63}` → fixed; `input binds cell
"bill" which is int` → fixed).

And it does not matter as much as the number suggests. `Ir.Fn` is five scalar
λs with a wire form; `ActionData` tops out at `incr` (+1); `EdgeData.src` is one
source. **Nothing in the algebra derives a value from another value.** So the
tip calculator emitted `{"a":"set","cell":"tip","to":"15%"}` — a literal faking
a computation — and both gates passed it, because both gates judge shape and
graph and neither judges whether the app computes.

Consequence for whoever reads this next: **do not tune the prompt to raise the
scorecard.** The number is already above its bar and the apps behind four of the
ten passes are dead by construction. The unit that matters is task 11, and it
belongs to `kernel`: a derived value computed from one or more cells, and
arithmetic. Until it lands, generation's honest offer is list, counter and grid
apps.

## N2 — a generated document is the cheapest parser fuzzer (2026-07-30)

`Parse.hx` crashed on a document whose grid child omitted `"pos"`: the `str`
seat dereferenced null. 88/0 parse tests missed it for one reason — a person
writing a fixture by hand always types `pos`, and a proposer does not. Fixed in
the four seats rather than at the call sites, with `found(null)` reading
"nothing", so a missing key and a wrong type are now the same refusal shape at
the same path.

Worth repeating deliberately: run generated documents at the parser and treat
every uncaught exception as a totality defect. It found one on its first pass.

## N3 — a coverage gate went vacuous twice before it worked (2026-07-30)

The assertion "the grammar teaches every node kind" passed twice while being
false.

1. `indexOf` matching: renaming the table row to `xgrid` left `grid` a
   substring, so the search succeeded over a grammar that no longer taught it.
2. Whole-grammar matching: after the row was deleted outright, the prose
   sentence "A child of stack, each or grid also carries `pos`" satisfied the
   word-boundary search. A mention is not a definition.

Fixed by asserting against the rendered *table* (`Golem.rows()` /
`Golem.acts()`), and by deriving the names from `Ir.kindName` / `Ir.actName` so
a rename cannot drift in the first place. `verify_golem.sh` proves the failure
by deleting a row mid-gate and requiring a non-zero exit — the check on the
check, because this one earned it.

## N4 — open question, held by Claude, closed by a measurement

Whether the proposer should target the canonical wire form (as now) or a looser
sketch dialect lowered by a total pure function. The canonical form costs
repairs on exactly its unnatural parts: `pos` fraction strings, and
`{"t":"rec","fields":[{"k","v"}]}` for values. The scorecard records repair
counts per prompt, so the distribution decides this — not taste, and not before
task 11 changes the shape of what is being emitted anyway.

## Next unit

**Task 11, in `kernel`, not here.** Expressions: a value derived from one or
more cells, and integer arithmetic, so `valid` can start to mean `useful`.
Read D73 in `DOCS/DECISIONS.md` first — it carries the measurement and the
deduction that four of ten green passes are dead apps.
