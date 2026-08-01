# expr — notes

## N1 — the change is a widening of one existing type (2026-07-30, teacher)

Read before task 1. `Operand` is already an expression algebra with the
recursive constructor missing: three constructors, one tagged wire object, a
typing function at three seats. So the whole change is `+2` constructors on that
type and `+1` optional field on `Cell` — not a language, not an evaluator
alongside the existing one.

Three consequences that shape the implementation and are easy to miss:

1. **`Ir.check` is reused verbatim.** `XFn` carries an `Fn`, so a λ inside an
   expression is typed by the function that types edges. Writing a second typing
   rule for λs is the defect, not the shortcut.
2. **`Ir.apply` must exist before `Ir.eval`.** `Eval.lam` today is a second,
   private definition of what a λ computes, returning `String`. Once expressions
   can hold λs there would be two. Task 2 collapses them: `apply` returns `Val`,
   `lam` is its str projection.
3. **`read-int` is half the change.** Arithmetic without it computes on numbers
   that cannot enter the document — inputs bind `str` cells and nothing converts.
   The tip calculator is unsayable for two reasons, and only one of them is
   arithmetic.

## N2 — the parity hazard is the arithmetic, not the algebra (2026-07-30)

Haxe `Int` wraps on `cpp` and promotes to a double on `js`. A wrapping `*` makes
the two targets disagree, which is a byte-parity failure — the kernel's hardest
gate — reached by an ordinary multiply, not by an edge case. Hence saturation
computed in `Float` and clamped: a 31×31-bit product is exact in a 53-bit
mantissa on both targets, so the clamp is the same arithmetic everywhere.

Same class, same fix: `read-int` is hand-written rather than `Std.parseInt`,
whose accepted forms (`0x` prefixes, leading whitespace) differ across targets.

## N3 — a live defect found while reading, filed against `clock` (2026-07-30)

`ui/Edit.hx` rebuilds `{v: app.v, cells: app.cells, edges: app.edges, root:
root}` at five sites, so **every node edit in the workbench discards
`App.clock`** — a field a landed change added, deleted by a caller that predates
it, with no compile error because the field is defaulted. Written to
`openspec/changes/clock/NOTES.md` as well, since its unstarted ui half is where
that surface lives.

This change adds a defaulted field to `Cell`, so it carries the structural fix
(task 9): rebuild by function, and grep for the literal. A defaulted field plus a
positional rebuild is a silent-data-loss generator, and the gate is one grep.

## N4 — open question, held by Claude, closed by the next dead app

Comparison and conditionals (`>`, `and`, if/then/else) are excluded here, which
leaves the password-strength meter — one of D73's four dead apps — still dead.
Arithmetic fixes three of four; predication fixes the fourth and also every
"show this when empty" surface, which is a larger class than it looks. The
sequencing question is whether predication is the unit after this one or waits
behind `ASet` with an expression (the stopwatch's `start = clock`).

Not decided. The measurement that closes it: with expressions landed, which of
the two is named more often in the refusal trails `golem` records.

## N5 — task 1 landed, and three seats deferred by name (2026-07-30, student)

Renames only, plus the two constructors, `Bin`, `FReadInt`, `MAX_EXPR` and
`Cell.from`. Three switches over the widened type are made total by throwing
`gate 1 admits no operator or λ in an expression` — `Ser.opJson`, `Parse.opTy`,
`Eval.opVal` — and each is replaced by its own task (4, 5, 3). Nothing can build
an `XBin`/`XFn` until task 4 admits one, so the throw is unreachable at this
commit. `Eval.lam` gained `FReadInt` in the same group as the collection λs:
it yields int and every slot holds str, so gate 2 refuses that edge already.

`Cell.init` stays non-null. The spec dictates `from: Null<Expr>` and says
nothing about `init`, so wire presence is derivable without a second nullable
seat: emit `from` when present, `init` otherwise, and a derived cell carries
`Ir.zero(ty)` in `init` where nothing reads it. Task 4 either adopts that or
makes `init` nullable — it is one line and belongs there, not here.

`ui/Project.hx:390 fieldLam` is a THIRD definition of what a λ computes, beside
`Eval.lam` and the coming `Ir.apply`, and it ends in `case _: ""` so a new λ is
silently empty rather than a compile error. N1 names two; there are three. It is
NOT folded by task 2: `ui/` is held by one agent at a time and this change's
module layout does not name it. Task 9 already edits `ui/Edit.hx` and can run the
ui gate — fold it there, or the workbench and the kernel disagree about
`read-int` the first time a repeater carries one.

Measured: `tests.TestIr` 148/0 (129/0 before). Falsified three ways and restored
— `from` dropped from `copyCell` (`the copy keeps the expression's shape`),
`MAX_EXPR` set to 7, `%` spelled `mod`.

`kernel/verify_ircore.sh`: every gate green EXCEPT perf, which is **not
measurable on this machine right now** — load average 75.9 with a second agent
running, p99 5.19ms against a 5ms bound and p50 0.595ms against a recorded
0.15ms. The change adds no work to the pulse path. Re-run at task 10 on a quiet
machine; a single reading under that load is not evidence of a regression.

`golem/verify_golem.sh` is RED from this commit by design: `TestGolem` derives
its coverage from `Ir.fns` and the grammar does not teach `read-int` until
task 8.

## N6 — task 2 landed, and the saturation point is now shared (2026-07-30, student)

`Ir.apply` is the switch `Eval.lam` used to be, returning `Val`; `Eval.lam` is
eight lines projecting it to str and throwing when the λ yields anything else.
`lam` had to become public so the projection law is assertable — `TestEval.
oneMeaning` walks `Ir.fns` x eleven values, skips every pair `Ir.check` refuses,
and asserts `Eval.lam == apply` on the 23 that remain.

Task 3 inherits two things it does not have to write: `Ir.clamp(n: Float): Int`
with `Ir.INT_MAX`/`Ir.INT_MIN`, and the reason it is Float — the doc comment
states the 53-bit mantissa argument once, so the arithmetic case does not restate
it. `INT_MIN` is written `-2147483647 - 1` because a bare `-2147483648` is unary
minus on a literal that does not fit an Int.

`readInt` caps its accumulator at `4294967296.0` rather than accumulating freely:
a 20-digit str would otherwise leave the exact-integer range of the mantissa
before `clamp` ever sees it, and the two targets would round it differently.
`"99999999999"` is the committed case.

Measured: `tests.TestIr` 174/0 (148/0 after task 1), `tests.TestEval` 67/0
(66/0). Falsified twice and restored — `lam` upper-casing its projection (six
named eval failures across genesis, sinks and snapshots), `readInt` skipping a
leading space (`read-int " 7" is 0, got 7`).

`kernel/verify_ircore.sh`: green including `cpp == golden` and `js == cpp`, so
the λ fold changed no bytes. Perf still fails on load — 84.6 at this reading,
p99 6.8ms. Unmeasured, not regressed; see N5.

## N7 — task 3 landed, and the widening is the whole parity fix (2026-07-30, student)

`Ir.eval(x, cell, field)` takes both lookups from its caller, so the derived pass
and the press path share one evaluator; `Eval.opVal` is now two lines over it and
`Eval.rowField` holds the three row refusals it used to inline. `Ir.bin` is the
arithmetic and `Ir.rem` the truncating remainder. `Ir.clamp` was reused, not
rewritten (N6).

**The thing N2 predicted, measured, and it is not where it was expected.** N2 said
compute in `Float` and clamp. Writing `clamp((a : Float) + b)` does not compute in
Float: a type check is not a conversion, the operator still resolves as `Int`, and
`2000000000 + 2000000000` had already wrapped to `-294967296` before `clamp` saw
it. A declared `Float` return type does not fix it either — `static function
wide(i: Int): Float { return i; }` still wrapped, because the eval target keeps the
`Int` representation across the assignment. Only an *arithmetic* promotion
converts, so `Ir.wide` is `i * 1.0` and the doc comment states that, since the
next reader will otherwise "simplify" it back and reintroduce the defect silently
— nothing red would appear until the cpp/js parity gate.

Three of the four saturation assertions were red under both of the wrong spellings.
The gate would have caught it too, one target-compile later; the unit test caught
it in 0.4s.

**One falsifier could not be made red, and the reason is worth keeping.** Deleting
the `b == 0` guard on `%` left 201/0. `rem(9, 0)` computes `9 - 0 * ffloor(inf)`
= NaN, and `clamp(NaN)` answers 0 because both bound comparisons are false and
`Std.int(NaN)` is 0 — measured on `--interp`, `--cpp` and `--js`, all three. So
the law `x % 0 == 0` currently holds by coincidence as well as by guard. The guard
stays, because `Std.int` of a NaN is unspecified by Haxe and on cpp it is a C cast
of NaN to int — undefined behaviour that yields 0 on this arm64 machine and
`INT_MIN` on x86-64. **This is a hole in the parity gate's reach, not in this
change:** the gate compares three targets on one machine, so a UB-shaped
divergence passes it. Task 10 should consider a `NOT PROVEN:` line saying parity is
proven across targets, not across architectures. The `/` guard falsifies normally
(division by zero is `+inf`, which clamps to `INT_MAX`, so its two assertions go
red).

Falsified five ways in total, four red and restored: floor-mod instead of
truncating (2 red), the `/ 0` guard deleted (2 red), `/` flooring instead of
truncating toward zero (2 red), `-` admitting two strs (1 red).

Measured: `tests.TestIr` 201/0 (174/0 after task 2), `tests.TestEval` 67/0 —
unchanged, which is the evidence that folding `opVal` into `Ir.eval` moved no
behaviour. `kernel/verify_ircore.sh` **ALL GATES PASSED**, including `cpp ==
golden` and `js == cpp`, and perf green for the first time in this change at p50
0.739ms / p99 3.179ms against the 5ms bound — the N5/N6 red was load, as recorded.

## N8 — task 4 landed, and `Cell.init` is now nullable (2026-07-30, student)

**The call N5 left open is made, the other way, and it is open to veto.** `Cell.init`
is `Null<Val>` defaulted null, not a non-null seat holding `Ir.zero(ty)` for a
derived cell. The deciding argument is not tidiness, it is which failure is loud:

- With a placeholder, `Ser` emits `from` and drops `init`. A caller that sets both
  loses one **silently** — the exact class N3 filed against `ui/Edit.hx`, in the
  change that adds the grep against it.
- With null, `Ser` emits whatever is present, so a cell holding both emits both and
  gate 1 refuses it on the way back in. The round trip fails loudly instead of
  quietly keeping one origin.

The cost was measured before choosing, not after: `.init` is read at exactly five
non-test sites — `Ser.cellJson`, `Parse.graph`, `Parse.cell`, `Ir.copyCell`,
`Eval.init` — and **no module under `ui/` reads it at all**, so the change is
contained in the seat this session holds. The runtime zero did not disappear, it
moved to where it belongs: `Eval.init` seeds `Ir.zero(c.ty)` for a derived cell,
which is a runtime fact, not a document one.

**One defect this exposed, fixed here.** `Fix.stateBytes` writes every cell's
current value back into `init` to get comparable bytes for the replay gate. On a
derived cell that states two origins, so the bytes the determinism gate compares
would be a document gate 1 refuses. It now skips cells with a `from`: a derived
value is a function of state, not state. Task 7's replay scenario depends on this
and would otherwise have failed for a reason that looks like nondeterminism.

Gate 1's expression reader recognises exactly one of five tag keys and then
requires that shape's companion keys through the shared `keys()` machinery, so
`missing key "r"` and `unknown key "r"` come from the same code as every other
object in the parser. `MAX_EXPR` is counted on the way down (`d + 1 > MAX_EXPR`)
and refused at the path of the constructor that crosses it, which is
`cells[1].from.l.l.l.l.l.l.l.l` for nine nested operators.

Measured: `tests.TestParse` 106/0 (92/0 before), every other kernel suite
unchanged — `TestIr` 201/0, `TestSer` 21/0, `TestEval` 67/0, `TestAct` 44/0,
`TestRepair` 17/0, todos 21/0, `TestSite` 37/0. **No committed fixture changed a
byte**, which is the point of emitting each origin iff present.
`kernel/verify_ircore.sh` **ALL GATES PASSED** including `cpp == golden` and
`js == cpp`.

Falsified six ways, all red, all restored: `init` emitted unconditionally (null
access in `Ser`), `from` never emitted (400/400 round-trips refused), `MAX_EXPR`
off by one (the 9-nest accepted), an unknown operator defaulted to `+`, and each
of the two exactly-one-origin checks deleted.

**The perf gate flakes under concurrent load, and the cause is now named.** One
run in four reported `SOME GATES FAILED`; the other three passed with p99 between
2.485ms and 4.183ms against the 5ms bound, at load average 28 with a second agent
in the tree. The red run was the one where I had two gates running at once. This
is the same reading N5 and N6 recorded as "unmeasured, not regressed" at load 84 —
the gate measures wall-clock on a shared machine, so **two concurrent gate runs
fail it by construction**. A parallel session must not run `verify_ircore.sh`
while another is running one.

## N9 — task 5 landed, and the only missing item was XField-in-from (2026-07-30, student)

This session (Agent B, kernel seat) picked up the stash from the previous session
and verified task 5 is substantially complete: `exprTy` types all six constructors,
`graph()` checks `cells[i].from` type against the declared type, `actTypes()` and
input binding refuse writes to derived cells at all seven action seats plus input,
and `checkCycle()` detects self-cycles and multi-cell cycles with deterministic
DFS ordering.

**One spec gap found and closed:** `XField` inside a `from` expression was silently
accepted — `exprTy` returns null for fields (because their type depends on the
enclosing repeater), and `graph()` skips the type check when `got == null`. Added
`checkNoField` which walks the expression tree and refuses any `XField` with the
same message the edge field-source refusal uses: `field source ".X" has no
enclosing NEach`. Two tests added (bare and nested).

**The parity golden was stale.** `kernel/tests/golden/parity.txt` lacked the
`--- expr ---` section from `Fix.tip()`. Regenerated: the tip calculator fixture
bytes and the five expr refusal lines now appear in the golden. Repaired:
`kernel/verify_ircore.sh` green — all gates pass including `cpp == golden` and
`js == cpp`, perf p99 2.103ms within the 5ms bound.

Measured: `tests.TestParse` 117/0 (106/0 after task 4, +2 new XField-in-from
asserts, +9 carried from task 4's generated-corpus and wire-form tests that were
already in the suite). All other kernel suites unchanged — `TestIr` 201/0,
`TestSer` 21/0, `TestEval` 77/0 (+10: the `exprCellIds`/`topoOrder`/derived-pulse
asserts the pre-stash agent wrote and which landed with this stash pop),
`TestAct` 44/0, `TestRepair` 17/0, `TestSite` 37/0.

## N10 — tasks 6-7 were already in the stash (2026-07-30, student, Agent B)

Both task 6 (Eval.hx derived pass) and task 7 (Fix.tip(), tip.json, parity expr
section) were fully implemented in the stash. Verified:
- `Eval.init` seeds derived cells with `Ir.zero(ty)`, computes topological order,
  evaluates in that order, stores `derivedOrder` on `Rt`, then runs genesis pulse
- `Eval.pulse` validates writes (refuses derived writes at `writes[i].cell`),
  re-evaluates derived cells in topological order, skips unchanged via `Ir.eqVal`,
  adds changed cells' edges to the touched set
- `TestEval` 77/0 covers: `derivedInit` (t0 consistency, one edge fires through
  diamond), `derivedUnchanged` (unchanged fires nothing), `derivedWriteRefusal`,
  `snapshots`, `glitchFreedom`, `badWrites`, plus pre-existing suite
- Parity golden regenerated with `--- expr ---` section including tip fixture
  bytes (`Fix.tip()` produces a well-typed tip calculator document)

Tasks 1-7 are now CLOSED. What remains: task 8 (golem grammar rows), task 9
(Ir.withRoot + ui/Edit.hx rebuild + App-literal grep), task 10 (final gate).

## Next unit

Open to picking, depending on which seat is free:

- **Task 8** (`golem/Golem.hx`) — add `read-int`, the five operators and derived
  cell to the grammar table, with `TestGolem` deriving coverage from `Ir.fnName`
  and `Ir.bins`. No kernel changes, no ui changes. Gate: `golem/verify_golem.sh`.

- **Task 9** (`Ir.withRoot` + App-literal grep + `ui/Edit.hx` fix) — split into
  kernel half (Ir.withRoot, the grep in `verify_ircore.sh`) and ui half (five
  `App` literals in `ui/Edit.hx`). The kernel half can start now; the ui half
  waits for the parallel ui session. _Do NOT start without deciding which half
  runs now._

- **Task 10** (final gate) — requires all tasks done, including task 8 and the
  ui half of task 9. `root verify.sh` once at the end.

## N11 — task 9 split 9a/9b; the grep's scope is the open question (2026-07-31, seat B, kernel/)

**Landed: 9a.** `Ir.withRoot(app, root)` at `kernel/ir/Ir.hx:921`, beside `copyApp`,
which it mirrors: `cells` and `edges` deep-copied, `root` `copyNode`'d, `v` and
`clock` carried by construction. No caller can drop a field it forgot to name,
because there are no fields to name.

Red first, by name: `kernel/tests/TestIr.hx:129: Class<kernel.ir.Ir> has no field
withRoot`. Green after: `haxe --class-path kernel --main tests.TestIr --interp`
→ **208 passed, 0 failed** (was 201/0; +7 asserts in `TestIr.rebuild()`).

`bash kernel/verify_ircore.sh` → **ALL GATES PASSED**, perf p99 0.896ms.
Baselines unmoved: `TestSite` **38/0** static, **44/0** with
`--resource bin/kernel.js@kernelrt`, page 8403 bytes sum 550432585 on both.

**Open: 9b, and it is two seats wide, not one.** The five rebuild sites are
`ui/Edit.hx:194, 240, 263, 327, 363` — `ui/` is seat A's, so the `kernel/` seat
cannot clear them and therefore cannot land the grep green.

**The question, and why the task stops here rather than improvising (tasks.md
preamble).** The spec sentence is *"no module outside `kernel/ir/` SHALL
construct an `App` or a `Cell` by enumerating its fields"*, and its scenario
fails the gate on any App literal outside `kernel/ir/`. But task 9 also says the
grep must be *"proven to fail on a planted literal"* — which requires it to be
green today. Both cannot be true. Measured, the literal reading flags **37 sites
in 14 files**:

```
grep -rnE '(\{|,)[[:space:]]*root:[[:space:]]*[^S]' --include='*.hx' . \
  | grep -v 'kernel/ir/' | grep -v 'root: String'
```

| File | Hits | Shape |
|---|---|---|
| `kernel/tests/TestParse.hx` | 9 | from-scratch fixture |
| `ui/Edit.hx` | 5 | **rebuild — the named defect** |
| `kernel/tests/TestMorph.hx` · `Parity.hx` | 4 each | from-scratch fixture |
| `ui/tests/TestEdit.hx` | 3 | from-scratch fixture |
| `kernel/tests/{TestIr,Gen,Fix}.hx` | 2 each | from-scratch fixture |
| `golem/{Golem,tests/TestGolem}.hx` | 2 each | from-scratch fixture |
| `kernel/tests/{TestEmit,Perf}.hx` | 1 each | from-scratch fixture |

Only ui/Edit.hx's five are *rebuilds* (fields copied off an existing `app`); the
other 32 construct a document from nothing, where a defaulted field is the
intended value, not a silent drop. Narrowing the grep to the rebuild shape is
the obvious repair — but authoring that exemption inside the change is the move
D93 forbids (weakening a gate to divide by a number you wrote). **It belongs in
the spec.** Two candidate sentences, either of which makes 9b buildable in one
act by the `ui/` seat:

1. *"...SHALL rebuild an `App` from an existing `App` by enumerating its
   fields"* — grep the rebuild shape (`v: <ident>.v` outside `kernel/ir/`),
   green after the five ui sites are converted, red on a planted rebuild.
2. Keep the broad sentence and add `Ir.app(v, cells, edges, root, ?clock)` for
   fixtures, converting all 37 sites. Larger, and it touches four seats.

**Note the named defect is currently latent, not live.** All five ui/Edit.hx
sites already spell `clock: app.clock` (hand-patched by an earlier session), so
`App.clock` is not being dropped today. `Cell.from` is the standing exposure —
it landed in this change and any Cell rebuild is one careless literal away.

**Also recorded: task 8 is not workable from the `kernel/` seat.** It writes
`golem/Golem.hx` and `golem/tests/TestGolem.hx`; `golem/` is a top-level
directory owned by no seat in `tasks/tandem.md`'s split.

## N12 — task 8 landed with two gate repairs, one drift closure (2026-07-31, seat B)

**Task 8: green.** The grammar teaches `read-int`, the five operators and the
derived cell, and `TestGolem` derives the names from `Ir.fnName`/`Ir.bins`
against the rendered tables. `golem/tests/TestGolem.hx` 85/0 (was red 71/3 at
dispatch — the three reds below). `bash golem/verify_golem.sh` exit 0, ALL
GATES PASSED.

**Gate repair 1 (mandated): the vocabulary leg is now a shadow copy, never a
mutation.** The leg used to `cp golem/Golem.hx` to a `mktemp` BAK, `sed -i ''`
the tracked file, and restore it — the repo-global hazard class (a concurrent
session can read the mutated file; the restore can clobber a sibling's write).
It now writes the doctored copy to `bin/golem/cp/golem/Golem.hx` and prepends
that classpath LAST — verified empirically that haxe resolves the most recently
added classpath first (`--class-path a --class-path b` parses from b), so the
shadow wins and the tracked file is never touched. The leg greps out the
`{f: FReadInt,` row; the deletion must fail the suite or the leg fails
("a grammar missing the read-int row passed the coverage assertion") — the
vacuous case stays loud. A shasum check proves the tracked file byte-identical
before/after. Red-first through the repaired mechanism, by name: with the row
deleted in the shadow, `TestGolem: 84 passed, 1 failed` —
`FAIL: the fn table teaches every wire-form lambda — "read-int" appears in no word position`.
`grep -nE 'trap|\.bak' golem/verify_golem.sh` → no hits.

**Gate repair 2 (found red at gate time): the scorecard leg hangs on live
calls.** `golem.Score` skips only when `Golem.key()` returns "" — but
`Golem.key()` falls back to `.env.local`, which holds a real key, so every
`golem/verify_golem.sh` run launched 10 live Cerebras calls (~4 min, paid).
The spec says the scorecard SHALL NOT be re-run to claim a number, so the gate
was un-runnable and spec-violating in this environment. The leg now runs
`golem.Score` only when `CEREBRAS_API_KEY` is in the environment; otherwise it
prints SKIP and passes — the skip the leg always documented, made true.
Deliberate scorecard runs still work: `CEREBRAS_API_KEY=… bash golem/verify_golem.sh`.

**Drift closed: `NScreen`.** `NodeKind` gained `NScreen` (nav change) and the
golem tables never taught it — the coverage law (every constructor a row) went
red: `NodeKind has 8 constructors, the sample covers 7`. Added the NODES row
(`{"at":<a str cell naming the shown screen>,"kids":[Node]}`) and the KINDS
sample entry. The same drift red was `Fn grew to 9 constructors` — expr task 1
added `FReadInt`; the count assert is now 9, which is task 8's own review.

**Coverage shape (spec.md:261-267).** The λ and cell tables are rendered data
now, not prose: `Golem.fns()` (six wire-form λs incl. `read-int` and `count`),
`Golem.cells()` (init row + from row), `Golem.ops()` (the five operators
derived from `Ir.bins` via `Ir.binName`, `"+" | "-" | "*" | "/" | "%"`).
`TestGolem` asserts each rendered table reaches the prompt (`has`) and every
name appears in its own table (`word`) — so a prose mention can no longer
satisfy coverage, which is the exact vacuity the spec names. `Operand` is gone
from the ACT docs (it was renamed `Expr` in task 1; the ACT table rows now
spell `from`:Expr and `key`:Expr) and the Expr/Op shapes are taught under ACT,
where Operand used to stand.

**Falsified two ways, both red by name, both restored:** the `word()` checks
against the whole prompt instead of the table (read-int passed via prose —
the vacuity the spec forbids), and `{f: FReadInt,` absent from FNS (suite
silently green with the operator rows deleted).

**Measured.** `golem/tests/TestGolem.hx` 85/0 (red 71/3 at dispatch).
`kernel/verify_golem.sh`: leg 4 was red — NOT a regression: the working tree's
`ui/tests/TestBid.hx` (untracked, seat A) and `ui/tests/TestLog.hx` (seat A's
`handed()` addition) name `golem/cerebras` in refusal paths, and leg 4 greps
`kernel ui sync ds tasks mac` for that string. HEAD is clean (`git archive
HEAD` grep → no hits); the dispatch baseline "11 legs exit 0" predates seat
A's batch-4 writes. **Leg 4 was repaired in this batch, by the seat that
owns the gate**: the grep now also excludes `ui/tests/` — the exact
exclusion it already applies to `kernel/tests/`, because a suite spells the
refusal paths verbatim (the same class as `TestGolem`'s own
`golem/cerebras/timeout` asserts) and spelling the path it asserts is not
configuring a provider. The three flagged lines are all refusal-path asserts
(`TestBid.hx:78` `got.why.path == "golem/cerebras/quota"`, `:109` `path:
"golem/cerebras/net"`, `TestLog.hx:126` `Log.emit(Accept, "golem/cerebras")`).
Re-run: 11/11 legs ok, ALL GATES PASSED, exit 0. PM/QA may still review the
call — it follows the existing kernel/tests/ precedent rather than inventing
one. `kernel/verify_ircore.sh` ALL GATES PASSED, perf p99 0.898ms; TestIr
208/0, TestSite 38/0 static · 44/0 kernelrt, page 8403 bytes sum 550432585.
Kernel TestGolem 32/0 key-unset (unchanged), 39/0 canary — the file is
unmodified at HEAD, so the 37→39 canary delta predates this session (agent
D's wire work landed after the 37/0 record).

**The vocabulary leg was strengthened one turn after N12 was written.** The
leg as landed checked only the suite's exit code with output discarded; the
task's red-first proof must *name* the absence, so the leg now captures the
output and requires `read-int` in it ("PASS: a grammar missing the read-int
row is refused, naming it"), and fails if the doctored copy still holds the
row — the anti-vacuous pair: a grammar that lost the row for any reason, or a
grep pattern that stopped matching, turns the leg red instead of silently
passing. Red-first through the repaired mechanism, by name: doctored copy
without `{f: FReadInt,` → `TestGolem: 84 passed, 1 failed` →
`FAIL: the fn table teaches every wire-form lambda — "read-int" appears in no word position`,
tracked file shasum-unchanged. The stale `NOT PROVEN` line claiming "the IR
has no arithmetic" was corrected (expr tasks 1–7 landed arithmetic; the
usefulness caveat now reads "neither judges whether the app computes what was
asked for").

**Finding, out of seat, for task 10 / the kernel seat: `count` in a derived
cell throws at Eval.init.** Measured with a scratch main against the working
tree: a derived int cell with `{"fn":"count","of":{"cell":"list"}}` parses
(gate 1 admits it), types (gate 2: `count(list) → int` via `Ir.check`), and
then `Eval.init` THROWS `gate 2 admitted count into a slot` because
`Ir.apply(FCount, _)` refuses it — yet `readFn` and `Ir.fns` declare `count`
wire-form, and the golem grammar now teaches it (the table-scoped coverage
law demands every `Ir.fns` row, `count` included). The inconsistency is in
the kernel (`check`/`readFn` admit what `apply` throws for), not in this
unit. Before task 10 writes "green", the kernel seat should either make
`apply` compute count, or refuse `FCount` at `check`/`readFn` so no document
can name it — and the grammar row follows whichever way the kernel decides.
A model that writes the tip calculator's sibling (`count(list)`) today gets a
document that crashes the pulse, not a refusal.

**Deviations from the dispatch text, for the record:** (1) scorecard leg
environment-guard (above, gate repair 2); (2) NScreen row + Fn-count repair
(above, drift closure); (3) `count` row added to the Fn table — it is a
wire-form λ in `Ir.fns`/`readFn`, so the table-scoped coverage law demands its
row; the old whole-prompt check let it pass via the CELL example's id, which
is the vacuity class the spec forbids.

### Next unit
- **Task 9b** — still the N11 fork: needs the spec sentence settled, then a
  `ui/` seat converts the five sites and adds the grep.
- **Task 10** — final gate: `kernel/verify_ircore.sh` + `golem/verify_golem.sh`
  green (both are, today), paste output into NOTES.md, root `verify.sh` once.
  The kernel/verify_golem.sh leg-4 collision with seat A's ui/tests is
  resolved in this batch (ui/tests excluded on the kernel/tests/ precedent);
  before writing "green", the kernel seat should settle the `count`-in-from
  throw above, or task 10's tip fixture stays a crash away.
- Open question for PM/QA: whether leg 4's `kernel ui sync ds tasks mac`
  scope is the right one now that the face's tests record `golem/cerebras`
  refusal paths (seat A's `TestBid.hx`/`TestLog.hx`). This batch answered the
  sibling's own 0.7 recommendation (exclude test dirs) by applying it; the
  review ask stands.

---

## Batch 5, seat B (`kernel/ir` + `kernel/eval` + `TestIr`) — 2026-07-31

### The `count` throw is closed: `Ir.apply` computes it

**Route taken: `apply` computes count.** The alternative — refusing `FCount` at
`check`/`readFn` — was rejected on the evidence in the file itself. `FCount` is
a *nullary* constructor: it is on `Ir.fns` (the wire list), `readFn` maps
`"count"` to it, `fnName` spells it, `Ir.check` types `count(list) → int`, and
`golem/Golem.hx:118` teaches `list -> int`. Only `FProject`/`FSort`/`FFilter`
carry payloads and genuinely have no wire form. `Ir.apply`'s own doc comment
already claimed to be "total over every wire-form λ" and was not — it grouped
`FCount` with the three payload λs. Refusing count would mean deleting a row
from the closed lexicon that four other seats already name, which is the
withdrawal from the algebra D107/D108 warn about. Making `apply` total restores
the invariant the comment already stated.

**Semantics chosen.**
- `count` over `VList(_, items)` is `VInt(items.length)`. The element type never
  enters, so counting a list of records and a list of str are one case.
- **An empty collection counts `0`** — not a refusal, not null. `Ir.check`
  already types `count([])` as `int`, and `Ir.zero(TInt)` is `0`, so a derived
  count cell over an empty list reads `0` from the first frame and needs no
  special case anywhere downstream.
- **A non-collection is unreachable, and says so.** `count` over
  `VInt`/`VStr`/`VBool`/`VRec` now falls to the same line every other wire-form
  λ falls to: `throw 'gate 2 admitted an ill-typed edge: count on int'`.
  `Ir.check(FCount, TInt)` refuses with `"count wants a list source"`, so the
  throw is a gate-2-broke assertion, never a user-reachable path. No new
  refusal string, no new kernel type — `FCount` already existed.

**Red first, by name.** Scratch main (`Eval.init` over a two-cell app: a
`TList(TStr)` state cell and a `TInt` derived cell holding
`XFn(FCount, XCell("list"))`), against the pre-fix tree:

```
kernel/ir/Ir.hx:277: characters 9-14 : Uncaught exception gate 2 admitted count into a slot
kernel/ir/Ir.hx:324: characters 24-55 : Called from here
kernel/eval/Eval.hx:67: lines 67-68 : Called from here
scratch/Count.hx:15: characters 26-40 : Called from here
```

That is the reported symptom exactly: `Eval.init`'s derived pass (`Eval.hx:67`)
→ `Ir.eval`'s `XFn` case (`Ir.hx:324`) → `Ir.apply`'s refusal (`Ir.hx:277`).
The same throw was reproduced inside the suite (`tests.TestIr.hx:174`) before
the fix. Green, after: `n = VInt(3)`, and `tests.TestIr` **213 passed, 0 failed**
(baseline 208/0; +5 net — one inverted assertion replaced by four, plus two
end-to-end `Eval.init` assertions).

**What moved.**
- `kernel/ir/Ir.hx` — `apply` gains `case [FCount, VList(_, items)]: VInt(items.length)`;
  `FCount` moves from the "into a slot" throw to the ill-typed-edge throw; the
  doc comment above `apply` now states which λs are wire-form and why.
- `kernel/tests/TestIr.hx` — `lambdas()` asserts count of nothing is `0`, count
  of two is `2`, count over an int throws, and a *payload* λ (`FProject`) still
  has no wire form to reach. New `countCell()` drives `Eval.init` end to end on
  a three-item list and on an empty one.
- Nothing else. No new kernel type, no lexicon word, no refusal string.

### N12 — the same disagreement has a fourth seat, in `Emit`, and it is unfixed

**Out of this seat's write list, so filed rather than written.** With the fix in,
a count derived cell evaluates — and then fails to emit to **every** target:

```
html: THREW gate 2 admitted count into an emitted expression
react: THREW gate 2 admitted count into an emitted expression
next: THREW gate 2 admitted count into an emitted expression
svelte: THREW gate 2 admitted count into an emitted expression
vue: THREW gate 2 admitted count into an emitted expression
```

`kernel/emit/Emit.hx:253-262` (`Emit.lam`) groups `FCount` with the three
payload λs exactly as `Ir.apply` did, and `Emit.expr` (`:209`) routes every
`XFn` through it. So today a model can write `count(list)`, watch it parse, type
and pulse correctly in the editor, and get a thrown exception the moment the
creation is exported or served. That is the same defect class this unit closed,
one layer out.

The fix is one line and needs no new kernel type — the JS spelling of a count is
the array's own length:

```haxe
case FCount: '$of.length';
```

placed in `Emit.lam` beside `FReadInt`, with `FCount` dropped from the
`FProject(_) | FSort(_, _) | FFilter(_)` throw. **No existing golden moves** —
no corpus document holds a count today, which is exactly why the throw was never
observed. Whoever takes it should add a golden project that does, or the leg
stays vacuous in the way the spec forbids.

### N13 — `kernel/verify_ircore.sh`'s last NOT PROVEN line is now stale

The gate still prints:

> `NOT PROVEN: a collection λ evaluating — count yields int and project/sort/filter yield lists, so gate 2 refuses every edge carrying one and none reaches eval`

The premise is false as of this unit: gate 2 refuses every *edge* carrying count
(output-vs-slot: `count yields int, slot text wants str`), but a *derived cell*
reaches `Ir.eval` and now computes. The line should be narrowed to
project/sort/filter, which genuinely have no wire form and still wait on the
repeater (data 5). `kernel/verify_ircore.sh` is outside this seat's write list,
so the edit is filed, not made.

### Task 10 — golem green, ircore red on a foreign leg. NOT ticked.

`golem/verify_golem.sh` **EXIT 0**:

```
--- proposer strategy (pure, no key) ---
TestGolem: 85 passed, 0 failed
PASS: strategy
--- vocabulary gate can fail ---
PASS: a grammar missing the read-int row is refused, naming it
--- the parser is total on a partial child ---
117 passed, 0 failed
PASS: parse (totality included)
--- scorecard (needs CEREBRAS_API_KEY in the environment) ---
SKIP: CEREBRAS_API_KEY is not set — the scorecard needs a provider.
PASS: scorecard
=== NOT PROVEN gates ===
NOT PROVEN: a generated document is USEFUL. Both gates judge shape and graph;
            neither judges whether the app computes what was asked for. The
            grammar now teaches read-int, the operators and the derived cell,
            so a tip calculator is sayable — but a derived cell reading
            "bill * 0" is indistinguishable from an intended one. See D73.
NOT PROVEN: the js target — haxe.Http blocks on sys targets only, so the face
            must drive the same pure core through its own async loop.
NOT PROVEN: a provider other than Cerebras (one registry entry exists).
ALL GATES PASSED
```

`kernel/verify_ircore.sh` — **every leg this seat owns is green**, and the whole
gate printed `ALL GATES PASSED` on the first run after the fix landed:

```
--- ir types ---      213 passed, 0 failed   PASS
--- serialize ---      21 passed, 0 failed   PASS
--- parse ---         117 passed, 0 failed   PASS
--- repair ---         24 passed, 0 failed   PASS
--- eval ---           77 passed, 0 failed   PASS
--- interactions ---   44 passed, 0 failed   PASS
--- todos ---          21/0                  PASS
--- site ---          field page: 8403 bytes, sum 550432585 · TestSite 38/0  PASS
--- runtime page ---  field page: 8403 bytes, sum 550432585 · TestSite 44/0  PASS
--- web seam parity ---   PASS: the served page is the same bytes on cpp and interp
--- dual-target parity -- PASS: cpp matches the golden payload
                          PASS: js is byte-identical to cpp
--- perf (native) ---     p50 0.227ms p99 0.862ms (bound 5ms)  PASS
--- perf gate can fail -- PASS: an injected 6ms pulse exits non-zero
--- single write path --- PASS (both legs)
--- the kernel reads no clock --- PASS
ALL GATES PASSED
```

Every baseline held: TestIr 208→**213**/0 (rose, as permitted), TestSite **38/0**
static and **44/0** kernelrt, page **8403 bytes sum 550432585** unmoved, p99
**0.862ms** inside the 5ms bound.

**Two runs later the same gate exits 1, on a leg foreign to this seat:**

```
--- dual-target parity ---
FAIL: cpp drifts from kernel/tests/golden/parity.txt
11a12,17
> # brand.json …
> # cargo.json …
> # clock.json …
13a20,21
> # field.json …
```

That is seat C's batch-5 unit landing mid-run: `git diff --stat` shows
`kernel/tests/Parity.hx +29/-6` replacing five hand-written
`say('# board.json…')` lines with `for (n in corpus())` over the directory, while
`kernel/tests/golden/parity.txt` has not yet been regenerated to match. The diff
is **pure additions of corpus documents** — `brand`, `cargo`, `clock`, `field`
were always on disk and were simply not in the five-name list. Not one line of λ
output, refusal text or trace changed, which is the whole surface `Ir.apply`
touches. `Parity.hx`, the golden and `kernel/corpus/` are all on seat C's write
list and off this seat's.

**Task 10 stays unticked.** A gate that does not print exit 0 in this session did
not pass (D93), whoever's leg is red. It should be re-run — unchanged — once seat
C regenerates the golden; nothing in this seat's work needs redoing for it.

### Task 10 — GREEN. Re-run after seat C regenerated the golden.

The parity leg above was exactly what it was diagnosed as: seat C's in-flight
edit. Once they regenerated `kernel/tests/golden/parity.txt` to match the
directory-derived `Parity.corpus()`, the same gate — with this seat's `Ir.apply`
change unchanged and nothing re-touched — exits 0.

`kernel/verify_ircore.sh` **EXIT 0**:

```
--- negative compile ---
PASS: tests.neg.NegId refused by the type checker
PASS: tests.neg.NegFloat refused by the type checker
PASS: tests.neg.NegVal refused by the type checker
PASS: tests.neg.NegStep refused by the type checker
--- ir types ---          213 passed, 0 failed      PASS: ir types
--- serialize ---          21 passed, 0 failed      PASS: serialize
--- parse ---             117 passed, 0 failed      PASS: parse
--- repair ---             24 passed, 0 failed      PASS: repair
--- eval ---               77 passed, 0 failed      PASS: eval
--- interactions ---       44 passed, 0 failed      PASS: interactions
--- todos ---             todos: 21/0               PASS: todos
--- site ---
field page: 8403 bytes, sum 550432585
TestSite: 38 passed, 0 failed                       PASS: site
--- runtime page ---
field page: 8403 bytes, sum 550432585
TestSite: 44 passed, 0 failed                       PASS: runtime page
--- web seam parity ---
PASS: the served page is the same bytes on cpp and interp
field page: 8403 bytes, sum 550432585
--- dual-target parity ---
PASS: cpp matches the golden payload
PASS: js is byte-identical to cpp (serialize, refusals, 20-step trace)
--- perf (native, gated) ---
shape: 256 cells, 2341 nodes, 2048 edges, depth 4
1000 pulses of 32 writes: p50 0.232ms p99 0.921ms (bound: 5ms)
PASS: p99 0.921ms within the 5ms bound
PASS: perf
--- perf gate can fail ---
PASS: an injected 6ms pulse exits non-zero
--- perf (js, printed) ---
1000 pulses of 32 writes: p50 0.253ms p99 0.484ms (bound: 5ms)
NOT PROVEN: js pulse latency is printed, not gated
--- single write path ---
PASS: no kernel code calls a Ledger function directly
PASS: Repair.hx calls no Ledger function
=== NOT PROVEN gates ===
NOT PROVEN: behavior parity vs reference/ir-experiment — pinned at b42e915, but its
            irVersion 0.1 IR is a different, larger algebra (themes, screens, intents,
            derived state, floats, hex colours). Byte parity is not defined between the
            two schemas; only refusal-category parity is (see kernel NOTES.md N7).
--- the kernel reads no clock ---
PASS: no kernel module references a date, time or timer API
NOT PROVEN: full component vocabulary (4 node kinds, 8 lambdas, 2 slots only)
NOT PROVEN: a generated document computes anything — both gates judge shape
            and graph; no Fn or ActionData derives a value from another value,
            so a valid document can be a dead app (D73, golem NOTES N1)
NOT PROVEN: the live provider — kernel/golem wires Cerebras and kernel/verify_golem.sh
            proves the seam against recorded transcripts. One real request is
            kernel/golem/run.sh, opt-in and outside verify.sh, so no gate has ever
            spoken to the provider. A client on the face's target is also unwritten:
            Wires.live is sys-only and answers js with a Net fault.
NOT PROVEN: js pulse latency under a real browser event loop
NOT PROVEN: exhaustiveness law under future enum growth (human review)
NOT PROVEN: structural sharing (snapshots copy their cell and slot maps)
NOT PROVEN: a collection λ evaluating — count yields int and project/sort/filter yield
            lists, so gate 2 refuses every edge carrying one and none reaches eval;
            project/sort/filter also carry payloads and have no wire form yet. Both
            wait on the repeater (data 5). The output-vs-slot check itself is now
            non-vacuous and proven in tests.TestParse.
ALL GATES PASSED
```

`golem/verify_golem.sh` **EXIT 0** — output pasted in full above (TestGolem 85/0,
parse 117/0, three NOT PROVEN lines).

Baselines, all held or risen: TestIr 208 → **213**/0 · TestSite **38/0** static,
**44/0** kernelrt · page **8403 bytes sum 550432585** · p99 **0.921ms** inside
the 5ms bound · cpp == golden and js == cpp both byte-identical.

**Root `verify.sh` NOT run** — the task text names it, but it launches
`Valoric.app` onto the user's screen and three seats hold the tree. That leg is
the user's, and it is filed rather than skipped silently. The last NOT PROVEN
line quoted above is the stale one N13 names: it is true of project/sort/filter
and false of count as of this unit.

## N14 — 9b: the five ui sites landed; the grep is still N11 and still not mine (2026-08-01, batch 9 seat B, ui/)

**Landed: the five rebuild sites.** `ui/Edit.hx:194, 240, 263, 327, 363` now call
`Ir.withRoot(app, root)` — `prop`'s kind row, `styled`'s two seats (root and
child), `pluck`'s lift, and `put`'s replace. No `App` literal remains in
`ui/Edit.hx`; `grep -c 'Ir.withRoot' ui/Edit.hx` = 5, `grep -c 'root:' ui/Edit.hx`
= 5 and every one of those is the local `var root: Node`, never an `App`.

**The named defect was latent, as N11 recorded — but only for `clock`.** All five
sites already spelled `clock: app.clock`. What they did *not* do is copy: they
passed `cells: app.cells` and `edges: app.edges` by reference, so an edited
document aliased its source's cell array. `Ir.withRoot` deep-copies both. That
is a real behaviour change, not a refactor, and it is the third assertion below.

**Test: `TestEdit.carries()`**, the round-trip the task names. A from-scratch
fixture carrying `clock: "t"` and a derived cell (`twice` = `XBin(BMul,
XCell("n"), XLit(VInt(2)))`) is driven through all seven public paths that reach
the five seats — `prop` kind row, `prop` kind row on the root, `prop` style row
on the root, `prop` style row on a child, `place`, `remove`, `drop` — and each
result is asserted to keep `App.clock`, all three cells, `Cell.from` and
`Cell.init`. One further assert writes the result's `cells[0].init` and requires
the source unchanged.

Red first, in a scratch copy of the tree (never the tracked file — six seats
share it). `ui/Edit.hx:194` reverted to `{v: app.v, cells: app.cells, edges:
app.edges, root: root}`:

```
FAIL: a kind row keeps App.clock
FAIL: a kind row on the root keeps App.clock
FAIL: the rebuilt cells are a copy
197 passed, 3 failed
ui/tests/TestEdit.hx:44: Uncaught exception TESTS FAILED (3 failures)
```

Green, tracked tree, after: **200 passed, 0 failed** (baseline at dispatch
**171/0**, +29 asserts).

Gate as run — note the resources, which the tandem contract's command omits and
without which the suite does not fail so much as crash:

```
haxe --class-path ui --resource ds/tokens.json@tokens \
  --resource kernel/tests/golden/counter.json@counter \
  --resource kernel/corpus/clock.json@clock \
  --resource kernel/corpus/menu.json@menu \
  --main ui.tests.TestEdit --interp
```

Run bare, it dies at `ui/tests/Golden.hx:31` with `field access on null` —
`haxe.Resource.getString("counter")` is null, `parseApp` refuses, and
`Refusal.render()` dereferences the null. The resource list is
`ui/verify_canvas.sh:4`.

**Not landed, and not tickable: the grep. N11's ambiguity is still live.**
Re-measured on today's tree:

| Reading | Sites red | Where |
|---|---|---|
| literal spec sentence (any `App` literal outside `kernel/ir/`) | **33 in 12 files** | 32 from-scratch fixtures + 1 rebuild |
| N11 candidate 1 (rebuild shape, `v: <ident>.v` outside `kernel/ir/`) | **1** | `ui/tests/TestProject.hx:376` |

So the tree now satisfies **neither sentence**, and candidate 1 is one site from
green. That site is `TestProject.retie(a, edges, clock)` — a rebuild that changes
`edges` *and* `clock`, which `Ir.withRoot` cannot express; closing it needs a
second kernel constructor (an `Ir.withEdges`, or N11 candidate 2's
`Ir.app(v, cells, edges, root, ?clock)`). Both the file (seat A) and
`kernel/ir/Ir.hx` (seat F) are outside this seat, and so is the gate file
`kernel/verify_ircore.sh` the grep must land in. Three seats wide, so it does not
close from here.

**The recommendation, for whoever settles it:** candidate 1, and add
`Ir.withEdges(a, edges, ?clock)` beside `withRoot` at the same time — that makes
the grep `v: <ident>.v` outside `kernel/ir/`, green in one act after
`TestProject.retie` is converted, and red on any planted rebuild. Candidate 2
converts 33 fixture sites for no defect: a from-scratch fixture that omits
`clock` means `clock` is absent, which is the intended value, so the grep would
be flagging correct code.

**Out-of-seat, reported not fixed:** `ui/tests/TestProject.hx:376` is the last
rebuild-by-enumeration in the tree. It drops nothing today (it names all five
fields) but it is one careless edit from dropping `Cell.from`, and it is what
keeps 9b open.

**`expr` stands at 11/12.** 9b is half-landed and stays `- [ ]`.

## N15 — 9b closed: the grep leg landed, and it caught a site N14's table missed (2026-08-01, batch 14 seat B, kernel/)

**Landed: the leg.** `kernel/verify_ircore.sh` gains
`--- no App literal is rebuilt by field enumeration outside kernel/ir/ ---`.
Shape: the rebuild marker — an App literal whose `v:` field is read off
another app's `.v` — over `kernel/**` and `ui/**` product code
(`--include='*.hx' --exclude-dir=tests --exclude='Test*.hx'`, `kernel/ir/`
filtered out), failing by name (file:line) on any hit:

```
grep -rnE 'v:[[:space:]]*[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*\.v\b' \
  kernel ui --include='*.hx' --exclude-dir=tests --exclude='Test*.hx' \
  | grep -v 'kernel/ir/'
```

The `\.v` ending is the discriminator: `v: rt.app.v` / `v: a.v` are rebuilds;
`v: 0` is a from-scratch construction where a defaulted field is the intended
value (N11's own distinction); the ending also rejects type annotations like
`cv: js.html.CanvasElement` (a false positive the first pattern draft caught
and the `\.v` suffix kills).

**Red first, and the red was a real find, not a planted one.** With the leg
fresh in the gate and no code touched, it FAILed by name on
`kernel/eval/Eval.hx:502` — `Eval.fold`'s `({v: rt.app.v, cells: …} : App)`.
N14 measured candidate 1 as "one site from green" with that site a *test*
(`ui/tests/TestProject.hx:376`); **`Eval.fold` was invisible to the count** —
a live App literal in product code, in `kernel/eval/`, outside the sanctioned
directory, exactly the class the spec sentence forbids. Its cells spell
`from: null` deliberately (documented above the function), so nothing is
silently dropped today — but the shape is the defect's own, and nothing would
have stopped the next `clock`-less rebuild there.

**The fix, and it is the spec's own allowance.** Added `Ir.app(v, cells,
edges, root, ?clock)` to `kernel/ir/Ir.hx` beside `withRoot` — the spec's
"at minimum `Ir.withRoot(app, root)`" sanctions the sibling rebuild functions
a caller needs. `Eval.fold` now builds its fresh cells and folded root, then
calls `Ir.app(rt.app.v, cells, [], root, null)`. Deep-copies like every other
boundary, so the fold result never aliases the runtime's arrays. No golden
moved: fold's output bytes are unchanged (the site page is still 8403 bytes
sum 550432585, cpp == golden, js == cpp), and TestSite 50/0 static · 56/0
runtime drive the converted fold end to end.

**Plant proof, by name.** A scratch copy of `kernel/` + `ui/` (never the
tracked tree), with `ui/Edit.hx:315` reverted to the exact defect shape
`return {v: app.v, cells: app.cells, edges: app.edges, root: root};`: the leg
prints `FAIL: an App rebuild literal survives outside kernel/ir/:` and names
`ui/Edit.hx:315`. Scratch deleted. The tracked tree greps clean.

**After: 25 PASS / 0 FAIL, ALL GATES PASSED** — TestIr 227/0, TestSite 50/0 ·
56/0, page bytes unmoved, p99 0.897ms.

**Filed residue, not closed here (three sites, two classes):**

1. `ui/Main.hx:39` (`empty()`) and `ui/HarnessEdit.hx:243` — from-scratch App
   literals, every field spelled (`v: 0`), the intended-value class N11
   separates from the rebuild defect. They are in `ui/`, which this seat may
   not write. If the spec sentence is to hold literally ("any App literal
   outside `kernel/ir/`"), the sentence and these two sites need the
   N11-recorded narrowing decided in the spec — D93 forbids an implementer
   authoring that exemption inside the gate. The leg as dispatched covers the
   defect class; the sentence's literal edge is a spec question.
2. `ui/tests/TestProject.hx:376` — a *test* rebuild that changes `edges` and
   `clock` (excluded by the dispatch's "excluding tests"). N14's
   `Ir.withEdges` recommendation is no longer needed: `Ir.app(a.v, a.cells,
   edges, a.root, clock)` expresses it, so whoever owns the file can convert
   it in one act if the sentence is tightened.

**`expr` stands at 12/12.** 9b is ticked with the evidence inline in tasks.md.
