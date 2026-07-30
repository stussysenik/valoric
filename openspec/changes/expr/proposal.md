# Proposal: expr (the IR learns to compute)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`, built,
> gate-green). Blocks nothing; unblocks `clock`'s stated unit claim and `golem`'s
> honest offer. Proposal + spec + tasks; implementation is the next unit.

## Why

`golem` measured the ceiling and D73 recorded it: **nothing in the algebra
derives a value from another value.**

- `Fn` is five scalar λs plus three payload-carrying collection λs with no wire
  form. Every one takes exactly one input.
- `EdgeData.src` is one `Source` — one cell, or one field of the enclosing row.
- `ActionData` tops out at `AIncr` (+1) and `ASet` with a literal.

So the proposer, asked for a tip calculator, emitted
`{"a":"set","cell":"tip","to":"15%"}` — a literal faking a computation — and
both gates passed it, because gate 1 judges shape and gate 2 judges the graph
and neither judges whether the document computes. At least four of golem's ten
green passes are semantically dead **by deduction from the algebra**, not by
inspection. A perfect proposer scores 10/10 on this grammar and still cannot
build a tip calculator.

There is a second half to the gap, and it is why the tip calculator is
unsayable rather than merely awkward: **an input binds a `str` cell** (gate 2:
`inputs need str`) and nothing converts a `str` to an `int`. `show-int` runs
int→str; the inverse does not exist. Even with arithmetic, no typed number can
enter the algebra through the one control a user types into.

`clock` already assumes the missing capability in writing — proposal Q2: "A
document wanting seconds derives them with the arithmetic it already has." It
does not have it. This change makes that sentence true.

## The finding: this is one type, not a language

Checked in the code before proposing. `Operand` — `OLit | OCell | OField`,
already parsed, already serialized as one tagged object, already typed by gate 2
at three seats (`Pred.to`, `AField.from`, `ADrop.key`) — **is an expression
algebra with the recursive constructor missing.** Adding it is a widening of one
existing type, so:

- Every seat that admits an operand today admits arithmetic the moment the
  constructor exists. No new seat, no new key at those seats.
- The three existing wire shapes (`{"lit":…}`, `{"cell":"x"}`, `{"field":"n"}`)
  are unchanged, so every committed fixture stays byte-identical.
- `Ir.check(f, inn)` already types every λ against every input type and never
  throws, so a λ inside an expression needs **no new typing code** — the
  constructor carries an `Fn` and calls the function that exists.

What genuinely does not exist yet is a place for a computed value to *live*.
Today a value's only home is a cell, and a cell's only value is its `init` plus
whatever an action writes. So a cell gains one optional field: `from`, an
expression. That is the whole change.

## What Changes

- **`Operand` becomes `Expr`**, gaining `XBin(op, l, r)` and `XFn(f, of)`.
  Constructors rename `O*` → `X*`; the wire form of the three existing shapes
  does not move.
- **`Bin { BAdd; BSub; BMul; BDiv; BMod; }`**, wire `+ - * / %`. Typed
  int,int→int; `+` additionally str,str→str, so `"Total: " + show-int(tip)` is
  sayable and a text node can finally hold a label beside a value.
- **`Fn` gains `FReadInt`** (wire `read-int`, `TStr → TInt`): the integer a str
  names, `0` when it names none. This is the input boundary, and without it the
  arithmetic has no numbers to work on.
- **`Cell.from: Null<Expr>`** — the derived cell. A cell states `init` *or*
  `from`, never both and never neither. Nothing may write a derived cell: no
  action, no input binding, no runtime pulse.
- **A cycle check appears for the first time.** `Eval`'s own comment records
  why there was none: "sources are cells, sinks are node slots and no edge
  targets a cell — the dependency graph is bipartite, hence acyclic." A derived
  cell reads cells, so that stops being true. Gate 2 refuses a cycle; `Eval`
  computes derived cells in one topological order fixed at `init`.
- **Arithmetic saturates at the 32-bit bounds.** Not taste: Haxe `Int` wraps on
  `cpp` and promotes to a double on `js`, so a wrapping `*` would make the two
  targets disagree and break the byte-parity law. Saturation is the semantics
  that is total *and* target-identical.
- **`App` is rebuilt by function, never by field enumeration.** Evidence it is
  needed: `ui/Edit.hx` rebuilds `{v:…, cells:…, edges:…, root:…}` at five sites
  and therefore **silently drops `App.clock`** on every node edit today — a
  field added by a landed change, deleted by a caller that predates it, with no
  compile error because the field has a default. `Cell` gains a defaulted field
  here, so the same class of defect is one careless rebuild away.

## What This Change Does Not Do

Each is refused rather than approximated:

- **Comparison, boolean logic, and conditionals** (`>`, `and`, if/then/else).
  Predication is a different capability from arithmetic and it is what the
  password-strength meter needs; naming it here keeps this unit landable. The
  three other dead apps (tip calculator, stopwatch, score keeper) need only
  what is above.
- **`ASet` / `APatch` with an expression.** Their payload stays a literal
  `Val`. Expressions ride exactly where operands already rode, so no seat
  changes meaning. Capturing a live value into a cell on press — a stopwatch's
  `start = clock` — is the follow-on unit.
- **A user-facing formula language.** There is no parser for `bill * 15 / 100`
  and no expression editor. The document's wire form is the only surface;
  authoring it in the workbench is `editor`'s.
- **Collection λs inside expressions.** `project`, `sort` and `filter` carry
  payloads and have no wire form, so `readFn` refuses them and a parsed
  document cannot name one — unchanged here.
- **Floats.** Integers only, unchanged, gated. A tip is computed in whole units
  by scaling, exactly as money is.
- **A "does it compute" scorecard check.** That measurement belongs to `golem`,
  after this lands. Until then the honest statement is D73's.

## Capabilities

- `expr-ir` — the expression type, the derived cell, and their gates
  (delta spec in `specs/expr-ir/`).

## Dependencies and blast radius

- **kernel** — `Ir.hx` (the type, the λ, the bound, `apply`), `Parse.hx` (one
  wire shape, the `from` seat, cycle and write refusals), `Ser.hx` (two
  emissions), `Eval.hx` (the derived pass and the topological order),
  `tests/` (a fixture per new refusal, a computing fixture, parity). Additive:
  the three existing operand shapes and every cell carrying `init` serialize to
  the bytes they serialize to now, so `counter.json`, `kitchen.json`,
  `todos.json` and the parity golden are byte-identical after the change. D64's
  additive-only law holds.
- **golem** — forced, not optional: `tests/TestGolem.hx:83` asserts the grammar
  teaches every `Ir.fns` λ, so adding `read-int` fails the golem gate until the
  grammar table teaches it. The prompt's node and action tables are untouched.
- **ui** — the inspector must not offer an editable field for a derived cell
  (D44: a control that renders must act). One read-only rendering, and the
  `App`-rebuild law above.
- **ledger** — nothing. A derived cell is never written, so it never enters an
  event; `state = fold(ledger)` recomputes it from the sources it already
  folded. This is the reason derived state costs the ledger zero.

## Open questions for the user

1. **Saturate or refuse on overflow.** Saturation keeps evaluation total and
   the two targets byte-identical; a refusal would make one big multiply
   unrender a whole document. Recommend saturate. (0.85)
2. **`x / 0`.** Total answers only, so it is `0` — the alternative is a runtime
   refusal fired by a user emptying an input mid-type, which is unusable.
   Recommend `0`, stated as law rather than left to the target's trap. (0.9)
3. **`+` overloaded on str.** One wire word, two typed behaviours, decided by
   the operand types. The alternative is a second word (`cat`) that no one who
   has used a spreadsheet would type first. Recommend the overload. (0.8)
