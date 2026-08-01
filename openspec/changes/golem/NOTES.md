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

---

## Handoff 2026-07-31 (seat C, batch 5) — task 12 landed, task 13 refused as a fork

### N5 — task 12: the async claim was vacuous, and that was the whole gap

The extraction the task asks for was already on disk when this seat opened —
`Repair.start` / `step` / `take` / `halt` (pure, total, no I/O), `parseWithRepair`
and `parseAsync` over it, and a `Wire` typedef that takes a continuation so
`Wires.post` can answer with `haxe.Http` on sys and `XMLHttpRequest` on js. Per
D124 that tick was not believed on sight; it was grepped and read.

**What it did not have was a measurement.** Every leg that claimed to exercise the
async driver fed it `Wires.taped`, which calls its continuation *inside the call*.
A continuation-passing driver over an in-call wire runs synchronously — so
`TestGolem.bound()`'s "the async driver spends the same 2" was true of a driver
that had never deferred. Same class of defect as the nine hard-coded
`Shell.selfTest` verdicts seat A is repairing: a green line with no computation
behind it.

Closed with two things, both falsified by name first:

1. **`TestGolem.slow` / `flush` / `awaited` / `awaitedStop`.** `slow` wraps the
   same tape and pushes the answer onto a queue instead of calling it; `flush`
   drains in a *loop*, because each answer may open the next request and a single
   pass would leave one standing. `awaited` asserts nothing is delivered before
   the wire answers, that exactly one request stands open at that moment, that
   deferral spends the same 2 provider calls, and that the trail is byte-identical
   to the sync driver's. `awaitedStop` proves the identical-bytes stop belongs to
   the policy and not to a driver.
   - Red 1 (shadow copy, `slow` → answers inline): `FAIL: the deferred driver
     finished before the wire answered` and `FAIL: one request stands open before
     the first answer, got 2` — 37 passed, 2 failed.
   - Red 2 (shadow copy, `slow(["same"])` → `slow(["fix"])`): `FAIL: the deferred
     early stop keeps one refusal, got 0` — 38 passed, 1 failed.
   - Green: **39 passed, 0 failed** (was 30/0).
2. **`kernel/verify_golem.sh` leg 10 — one policy, two targets.** Leg 9 compiled
   the seam to js and grepped the *emitted source* for `XMLHttpRequest`; it never
   ran it. A dead branch compiles too, and a driver that never reaches its
   continuation on js compiles just as well. Leg 10 runs the js build under node,
   requires exit 0, and diffs `--interp` output against `node` output byte for
   byte — with a spiked copy of the node output proving the diff can fail. Gate
   went 11 → **14 ok legs, 0 FAIL**.

Both red-first falsifications used the shadow-copy pattern (write the mutated
module to `bin/golem/red/`, put that classpath **last** so Haxe resolves it
first). No tracked file was mutated under a trap — sibling sessions hold this
tree.

Two gate NOT PROVEN blocks were stale and now are not: `golem/verify_golem.sh`
still said "the js target — haxe.Http blocks on sys targets only", which stopped
being true when the js wire landed. It now names the honest residue instead: **no
XHR has ever completed**, because no gate leg may open a socket. Only a served
page with a key closes that, and it is the user's sitting (`REVIEW`), not an
agent's.

### N6 — task 13 is a fork and this seat refused it (holder: user, confidence 0.7)

Two provider registries are on disk with **contradictory shapes**:

    golem/Golem.hx:17         Prov  { name: String, url, model, cap, temp, waits }
    kernel/golem/Provider.hx  enum ProviderKind { Cerebras; } + Reg.of/name

The first says in its own comment "a provider is a registry entry, not a branch
in the call path: adding one is adding a record". The second is a **closed enum**
where adding a provider is adding a constructor and two switch arms. Task 1 of
this change claims the record shape; the 14 gate legs prove the enum shape. They
cannot both be the registry, and a second provider written into either one
hardens the wrong answer.

This is the same fork already recorded as `emit` task 9 in
`openspec/changes/emit/NOTES.md` (§ "Next unit"), stopped there for the same
reason on 2026-07-31. Filing it a second time rather than closing it, because the
dispatch named it a live tension and D93 forbids an executor settling one.

**Route 1 — the enum is the registry.** Add `Groq` (or whichever second
endpoint speaks the OpenAI chat/completions shape) to `ProviderKind`, one row in
`Reg.of`, one arm in `Reg.name`; delete `golem/Golem.hx`'s `Prov` and have the
CLI read `Reg`. Measured argument in favour: gate leg 3 already compiles a dummy
`ProviderKind` constructor and asserts it fails **only** at the registry's
switches — so the cascade is bounded and *printed*, not assumed. Cost: the sed
in leg 3 keys on the literal line `enum ProviderKind { Cerebras; }` and must be
rewritten with the enum. Confidence this is the right arm: **0.7**.

**Route 2 — the record is the registry.** Drop `ProviderKind`, key `Provider` by
`name: String`, keep `Reg.pinned()` as the one place that knows which row is the
product's. Matches task 1's stated intent and makes "adding a provider is adding
a record" literally true. Cost: deletes the exhaustiveness that leg 3 proves, so
a call site *could* start switching on a provider string with nothing to catch
it; leg 4's "no .hx outside the registry names a provider" grep becomes the only
guard. Confidence: **0.3**.

**Why this seat did not simply take route 1.** The D108 residue is exactly three
things and the third is *never add a kernel type in the same change as the target
that wanted it*. Nothing wants a second provider except the task asking for one,
and the constructor would land in the same unit — which is that sentence's
shape, even though `ProviderKind` is not walked by `Emit` and so does not trip
the mechanical detector. A judgement call inside a recorded tension is the user's,
not an implementer's.

**What settles it in one line:** which of the two files is the registry. Everything
else follows.

### Next unit

**Task 13 is blocked on the fork above (user DECIDE) and task 14 is a user DECIDE
from the repair-count distribution** — neither is agent-workable. `golem` is
therefore implementation-complete at 12/14 with both remaining boxes owned by the
user's sitting; per D69 it should be archived and its two rows filed to `parked`
under `DECIDE` rather than left reading as open work.

The nearest agent-workable thing this change points at is not in this change:
**task 11 (expressions)** is `kernel`'s, and batch 5 seat B is in `kernel/ir`.

Gates as left, both re-runnable from anywhere:

    kernel/verify_golem.sh   EXIT 0   14 ok / 0 FAIL   (TestGolem 39/0, TestWire 10/0 interp == node)
    golem/verify_golem.sh    EXIT 0   strategy 85/0, parse 117/0, scorecard SKIP (no key)

### N7 — task 13 landed: the fork was closed by direction, and the enum won

Batch 6, seat B. `golem` 13 and `emit` 9 were the same work and are ticked
together. The route was directed, not chosen here: `kernel/golem/Provider.hx`'s
closed `ProviderKind` is the registry, `golem/Golem.hx`'s `Prov` record is
deleted. N6's route 1, at the confidence it was filed with.

**What the collapse actually cost, measured rather than predicted.** N6 named one
cost (leg 3's sed keys on the literal enum line). It was real, and the repair is
strictly better than a re-typed row list: the overlay now inserts `Dummy;` before
the closing brace (`sed 's/^\(enum ProviderKind {.*\)}$/\1 Dummy; }/'`), so it
survives every future row instead of failing to match and reading as "the enum's
shape moved". Two costs N6 did not name:

1. **The two registries disagreed on the model and the ceiling**, not only on
   shape — `Prov` held `gpt-oss-120b` / `cap 32768`, `Reg` held `llama-3.3-70b` /
   `cap 4096`. Collapsing forces one. `Reg` now carries the pair task 7's 10/10
   scorecard was measured on; the 4096 ceiling would truncate a larger app
   mid-JSON, which is the failure the `CUT` repair turn exists for. **This is a
   live change to what `ui/Shell.hx` and `sync/Valoricd.hx` send**, since both
   read `Reg.pinned()`.
2. **`temp` and `waits` were never per-provider.** They are this subsystem's
   request policy and are the same for every row, so they became `Golem.TEMP` /
   `Golem.WAITS` rather than fields on the kernel type. Moving them onto
   `Provider` would have widened a kernel type for a caller's convenience —
   D108's exact refusal.

**The "no network call" clause, and how honest it is.** `pick` returns `PNone`,
which carries no provider and no key, so `make` is unreachable from that branch
by construction — the type is the proof, not a discipline. On top of that
`Golem.trips` counts round trips at the one place `post` opens one, the suite
asserts it is unmoved across a keyless run, and a gate leg asserts `trips++` is
inside `post` so the assertion is not true of a number nothing writes. What is
*not* proven: that a counter which never increments in any offline leg would
catch a real call. Falsifying that needs a socket, which no gate leg may open.

**Red first, all three, on a shadow classpath** (`bin/golem/red*`, added last so
haxe resolves it first; no tracked file mutated):

| Falsification | Printed |
|---|---|
| `pick` returns `Reg.of(order()[0])` regardless | `FAIL: the first key absent selects the second, got cerebras` + `FAIL: a blank key falls through` — 107/2 |
| the refusal drops its variable list | `FAIL: … "CEREBRAS_API_KEY" is absent`, `… "GROQ_API_KEY" is absent`, `FAIL: the variables are named in the order they were looked for` — 106/3 |
| `Reg.order()` cut to `[Cerebras]` | `FAIL: the fallback order holds more than one provider, got 1` — 95/1 |

Two guards were added while falsifying and they are not padding: `fallback()` and
`keyless()` returned past `order()[1]` and **crashed** on the one-row overlay
instead of reporting. A red-first proof that dies with a null access is a proof
that cannot tell a failure from a defect in itself.

### Next unit

`golem` stands at 13/14. Task 14 (sketch dialect) is the only open box and it is
a user DECIDE from the repair-count distribution the scorecard records — not
agent-workable. Per D69 this change is implementation-complete: archive it and
file task 14 to `parked` under `DECIDE`.

**One thing a later session must not rediscover:** the pinned model changed. Any
record that reads `llama-3.3-70b` is stale. `ui/Shell.hx:483` and
`sync/Valoricd.hx:166` both call `Reg.pinned()` and now send `gpt-oss-120b` at
`cap 32768`.

Gates as left, both re-run from a clean tree with true exit codes read from `$?`:

    kernel/verify_golem.sh   EXIT 0   14 ok / 0 FAIL
    golem/verify_golem.sh    EXIT 0   strategy 109/0 (was 85/0), parse 117/0,
                                      scorecard SKIP (no provider key set)

## N5 — task 11's ceiling was measured and is gone (2026-08-01, seat C, batch 6)

**Objective:** decide whether task 11 ("Expressions in the IR") still names a real
kernel limit, before spending a line on closing it. Re-measurement, not
implementation.

**Verdict: the ceiling has dissolved.** N1 and task 11 both record that "no `Fn`
or `ActionData` derives a value from another value and an edge reads one `src`."
The first half is false as of today. The second half is true and irrelevant — the
derivation never needed the edge.

Evidence, read at the line:

| claim (2026-07-30) | state (2026-08-01) | file:line |
|---|---|---|
| nothing derives value from value | `Expr` is closed and recursive | `kernel/ir/Ir.hx:44` |
| no arithmetic in the algebra | `Bin` = add/sub/mul/div/mod | `kernel/ir/Ir.hx:55` |
| a cell holds only a literal | `Cell.from: Null<Expr>` | `kernel/ir/Ir.hx:141` |
| an edge reads one `src` | still true — and not the seam | `kernel/ir/Ir.hx:145` |
| a document cannot compute | `XBin(op, XCell, XCell)` evaluates | `kernel/ir/Ir.hx:364` |
| a tip calculator does nothing | `Fix.tip()` already exists | `kernel/tests/Fix.hx:85` |

The edge was the wrong place to look. A derivation is a **cell** whose `from` is
an `Expr` over other cells; the edge is only how one value reaches one slot.
`Cell.from` closed the ceiling without widening the primitive set — no new
`NodeKind`, no new `ActionData`, still 7 and 7. Nothing needs adding, so nothing
was added (D108).

**What was genuinely missing, and is now proven.** `Fix.tip()` was reachable but
never driven: `tests.Parity` printed only its `t0` bytes, and no test wrote into
`bill`. Added `tests.TestEval.tipCalculator` — the archetype end to end, through
the existing kernel:

| step | assertion | result |
|---|---|---|
| `t0` | `tip == 0`, label reads `0 (15%)` | pass |
| write `bill = "100"` | `tip == 15` | pass |
| | `tip-val` slot reads `15` | pass |
| | `tip-label` slot reads `15 (15%)` | pass |
| write `rate = 20` | `tip == 20` — the *second* source is live | pass |
| write `bill = "7"` | `tip == 1` — int truncation, not rounding | pass |

The chain exercised is `FReadInt(str) → XBin(BMul, ·, XCell(rate)) →
XBin(BDiv, ·, XLit(100)) → FShowInt → XBin(BAdd, ·, XLit(" (15%)"))`: a str read
to int, a two-source multiply, a divide, and a str concat, in one document.

**Deltas.** `tests.TestEval` 83 → 90 assertions, 0 failed.
`kernel/verify_ircore.sh` EXIT 0, 22 PASS / 0 FAIL.
`golem/verify_golem.sh` EXIT 0, ALL GATES PASSED.

**Ablation (the red-first proof).** Perturbed three expectations (`15→99`,
`"15"→"16"`, `20→15`) and re-ran: `87 passed, 3 failed`, each FAIL printing the
true computed value (`got VInt(15)`, `got 15`, `got VInt(20)`). Restored: `90
passed, 0 failed`. The asserts read the real derivation, not a constant.

**Negative result — the gate was reporting fiction.** `kernel/verify_ircore.sh`
printed, on every run, `NOT PROVEN: a generated document computes anything — no
Fn or ActionData derives a value from another value, so a valid document can be a
dead app`. That sentence had been false for some time and every session that read
the gate output inherited the wrong ceiling. Repaired in place: the line now
states the residue that *is* still true — **no `ActionData` writes a `from`**, so
a derivation is authored upstream of the runtime and never by a press. That is a
smaller and honest claim, and it is the real successor to D73.

**The residue, stated precisely so nobody re-measures it.** What a user cannot do
today is *create* a derivation by acting. `ActionData`'s 7 constructors write
values (`ASet`, `APatch`, `AIncr`, `AToggle`) or rows (`AAppend`, `ADrop`,
`AMove`); none writes a `Cell.from`. So Valoric can *run* a tip calculator but the
tip calculator must arrive already written — from the proposer, the corpus, or the
inspector. That is a **face** gap (an instrument that authors `from`), not a
kernel gap, and it must not be closed by adding an eighth `ActionData`: a press
that rewrites the document's own derivation graph is a different act from a press
that writes a value, and D45 says it goes through a named command, not through the
action algebra.

**N1 and task 11's recorded text are superseded by this section.** Both are left
in place as history; neither is current.

## N8 — task 14 decided: stay canonical, no sketch dialect (2026-08-01, batch 14 seat B)

**The question:** the canonical wire form "costs repairs on the unnatural
parts" (`pos` strings, `{"t":"rec","fields":[{"k","v"}]}`); task 14 says decide
from the repair-count distribution the scorecard records, not from taste.

**What was examined:**

1. `golem/Score.hx` — the scorecard records `repairs=$tries` per prompt at
   live-run time (one line per prompt, `PASS repairs=…`), and skips with exit 0
   when no provider key is set.
2. **No run output is archived.** `grep -rn 'repairs='` over every `.md`,
   `.txt` and `.log` in the tree: zero hits. The only recorded scorecard
   number is task 7's result line: `10/10 valid, 0 copied, avg 21973ms
   (gpt-oss-120b)` — create plus at most two repairs per prompt, no
   per-prompt distribution.
3. The unnatural parts are real: `pos` strings and the rec/fields shape stand
   in `kernel/corpus/board.json` (and every composite corpus document).
4. The repair loop (task 12): create + ≤2 proposer invocations, the refusal
   carried pathed verbatim into the repair turn — the kintsugi signal.

**The choice: keep the canonical wire form. No code, and that is the landing.**

The deciding evidence the task names — the repair-count distribution — is not
recorded anywhere in the tree. The single recorded number says the canonical
form cleared **all ten** prompts within the two-turn bound, and the ten
include the prompts that must spell the unnatural parts ("a grid of six colour
swatches" — `pos`; "a recipe view: a title, an ingredient list and a method
paragraph" — rec/list). The claim that the canonical form costs repairs on
`pos`/rec is N4's assertion, not a measurement; no record shows a repair turn
spent on either shape.

**The cost of the dialect (why not):** a second wire surface is a new parser
— a total pure lowering over a looser grammar multiplies the surface generated
text fuzzes (N2's lesson), the refusals the repair loop teaches name canonical
coordinates so every one needs remapping across the dialect boundary (the
kintsugi signal is diluted), and the dialect's benefit could not be measured
without a paid live run, which the scorecard rule forbids as evidence. The
demo does not need it.

**The alternative, and the reopening condition:** if a future scorecard run is
*archived here* with per-prompt repairs concentrated on the unnatural parts
(any prompt failing on them, or repairs ≥1 on `pos`/rec across a run), the
sketch dialect reopens on that measurement. To make a run able to decide, its
output belongs pasted into this file — the distribution is print-only today,
which is exactly why this decision could not be taken from data.

Task 14 is ticked in tasks.md with this text inline.

## 2026-08-01 — the live relay, first real generation

Objective: a real ask through a real provider key, accepted by the grammar,
across the act-zero corpus (small business sites). Target: >50% accepted.

| Ask | before | after |
|---|---|---|
| ramen restaurant landing page | refused | OK 0 repair |
| comic shop homepage | refused | OK 1 repair |
| todo list | refused | OK 0 repair |
| pricing page, three tiers | refused | OK 0 repair |
| photographer portfolio grid | refused | OK 0 repair |
| bookstore staff picks | refused | OK 1 repair |
| contact form | refused | OK 0 repair |
| dashboard counter + reset | refused | OK 0 repair |
| **accepted** | **1 / 8** | **8 / 8** |

Gates: `kernel/verify_golem.sh` exit 0 · `sync/verify_ship.sh` exit 0 (36 PASS
/ 0 FAIL). Both re-run after the change, not before.

### What was actually wrong

1. **The system prompt never named the grammar.** It was one sentence —
   "Answer with one JSON document and no prose." The provider answered in the
   vocabulary it was trained on: a full HTML page, refused at gate 1 for
   `missing key "cells"`. The fix is `Golem.HOW`: the closed lexicon (node
   kinds, fn words, act words, gap ranks) plus one accepted counter document as
   a one-shot. This is the whole difference between 1/8 and 8/8.
2. **A provider fault was invisible.** `Golem.create` collapses a fault to
   empty bytes, and empty bytes read as a grammar refusal at gate 1 — so six
   asks reported `$: unexpected end of input` and looked like model truncation.
   They were **HTTP 429**, rate limiting. `LiveGolem` now drives `spawn` and
   prints the fault, so the instrument names which boundary gave way. The code
   comment at `Golem.spawn` had predicted this exact misreading.
3. **Reasoning budget ate the answer.** `gpt-oss-120b` spends `cap` on
   reasoning before its first output byte. `Provider.think` (`reasoning_effort`)
   is now a per-provider field, `low` on Cerebras; empty means the field is not
   sent, so a provider without the knob carries the body it carried before.
   `wait` raised 30s → 90s.

### Negative results

- **The rate limit is the real ceiling on stress testing, not the grammar.**
  Cerebras 429s after ~1 call in quick succession; the suite needs 25s spacing.
  Any future corpus sweep must pace or it will measure the quota, not the model.
- **A refusal message is misleading and cost a repair round.** `colsOf` answers
  an int `cols` with `column count 3 is not a member; grids take 2, 3, 4, 6` —
  3 *is* a member; the defect is that `cols` must be the string `"3"`. The text
  names the wrong cause. NOT FIXED in this unit (outside its write set), filed
  here for the kernel owner.
- Three of the eight failures were **my prompt teaching a wrong shape**, not the
  model: `act.path` as an array (it is an object), `cols` as an int, and `set`'s
  `to` shown only with a str so an int cell got `"0"`. Each was found by reading
  the gate's own refusal path, which is the loop working as designed.

NOT PROVEN: the relay through a served page under `valoricd` (`POST /v0/golem`
with `GOLEM_KEY`) — this unit exercised the kernel wire directly via
`kernel/golem/run.sh`. Q-golem-2 stays open.
