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
