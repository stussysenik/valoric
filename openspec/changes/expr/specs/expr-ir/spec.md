# Spec: expr-ir

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`).
> Self-contained: implementable by a model that never saw the originating
> conversation.

A value is derived from other values by one closed, recursive type, and it lives
in a cell. Nothing else changes: the λ ladder that types edges types
expressions, the pulse that re-derives slots re-derives cells, and the three
operand shapes keep the bytes they have.

Module layout: `kernel/ir/Ir.hx` (the type, `Bin`, `FReadInt`, `apply`,
`MAX_EXPR`, the rebuild functions), `kernel/ir/Parse.hx` (the wire shape, the
`from` seat, the cycle check, the write refusals), `kernel/ir/Ser.hx` (two
emissions), `kernel/eval/Eval.hx` (the derived pass), `kernel/tests/`,
`golem/Golem.hx` (the grammar rows).

## ADDED Requirements

### Requirement: An expression is one closed recursive type
`Operand` SHALL be renamed `Expr` and SHALL gain exactly two constructors:
`XBin(op: Bin, l: Expr, r: Expr)` and `XFn(f: Fn, of: Expr)`. Its existing three
constructors SHALL be renamed `XLit(v: Val)`, `XCell(c: CellId)`,
`XField(name: String)` with their payloads unchanged. No second expression type,
no operand type beside it, and no seat that takes an `Operand` today may take
anything else — `Pred.to`, `AField.from` and `ADrop.key` SHALL admit any `Expr`,
so arithmetic rides exactly where an operand already rode.

The wire form SHALL be one object with exactly one recognised tag key:
`{"lit": <val>}`, `{"cell": "<id>"}`, `{"field": "<name>"}` unchanged, plus
`{"op": "<+|-|*|/|%>", "l": <expr>, "r": <expr>}` and
`{"fn": "<λ name>", "of": <expr>}`. Sub-expression paths SHALL extend the
parent's path by the key traversed (`cells[2].from.l.cell`), so every refusal
names the seat that failed.

`Bin` SHALL be `{ BAdd; BSub; BMul; BDiv; BMod; }` with `Ir.binName` and
`Ir.readBin` round-tripping `+ - * / %`, and `Ir.bins` listing all five, in that
order. An unrecognised spelling SHALL be refused by gate 1 at the `op` key
reading `unknown operator "<found>"`.

Gate 1 SHALL refuse an expression nesting past `Ir.MAX_EXPR = 8` composite
constructors on a root-to-leaf path, counting `XBin` and `XFn` only, reading
`an expression nests past MAX_EXPR=8` at the expression's own path.
`MAX_DEPTH` continues to bound a `Val` inside an `XLit`, independently.

#### Scenario: The three existing shapes are byte-identical
- **GIVEN** `counter.json`, `kitchen.json`, `todos.json` and the parity golden
- **WHEN** each is parsed and re-serialized after this change
- **THEN** the bytes equal the committed fixtures, on `--interp`, `--js` and `--cpp`

#### Scenario: An unknown operator is refused
- **GIVEN** a document holding `{"op": "^", "l": {"lit": 1}, "r": {"lit": 2}}`
- **THEN** gate 1 refuses at the `op` key naming the spelling it found

#### Scenario: The bound is enforced, not documented
- **GIVEN** an expression of nine nested `XBin`
- **THEN** gate 1 refuses naming `MAX_EXPR=8`, and eight nested `XBin` parse

#### Scenario: Arithmetic reaches every operand seat
- **GIVEN** a document whose `append` field, `drop` key and `filter` predicate each read an `XBin`
- **THEN** all three parse, type, and evaluate, with no key added at those seats

### Requirement: Arithmetic is integer, total, and identical on every target
Every `Bin` SHALL be typed int,int→int. `BAdd` SHALL additionally be typed
str,str→str (concatenation, left then right); no other operator admits a str.
No operator admits a bool, a list or a record. Gate 2 SHALL refuse a mistyped
`XBin` at the expression's own path, naming both sides:
`+ wants two ints or two strs, the left holds bool and the right holds int` and
`* wants two ints, the left holds str and the right holds int`.

Evaluation SHALL be total: no expression may throw, refuse, or produce a value
outside its type. `BDiv` SHALL truncate toward zero; `BMod` SHALL take the sign
of its left operand; `x / 0` and `x % 0` SHALL both be `0`, stated as law rather
than left to a target's trap. Every arithmetic result SHALL saturate at
`2147483647` and `-2147483648` rather than wrap.

Saturation SHALL be computed in `Float` and then clamped and cast to `Int`,
because Haxe `Int` wraps on `cpp` and promotes to a double on `js`: a 31×31-bit
product is exact in a 53-bit mantissa on both, so the clamp is the same
arithmetic everywhere. A wrapping or trapping implementation is a byte-parity
defect, not a style choice.

#### Scenario: Overflow saturates identically on both targets
- **GIVEN** `2000000000 + 2000000000`, `2000000000 * 3`, `-2000000000 - 2000000000`, and `-2147483648 / -1`
- **THEN** each yields the saturated bound, and the `js` and `cpp` results are byte-identical

#### Scenario: Division by zero is a value, not an event
- **GIVEN** a derived cell reading `bill / rate` with `rate` holding `0`
- **THEN** the cell holds `0`, the document renders, and no refusal is produced

#### Scenario: A mistyped operator is refused with both sides named
- **GIVEN** a derived cell reading `count * name` where `name` is a str cell
- **THEN** gate 2 refuses at the expression's path naming the operator, the left type and the right type

#### Scenario: Concatenation is only `+`
- **GIVEN** two str operands under `-`
- **THEN** gate 2 refuses; under `+` the same operands yield their concatenation

### Requirement: A λ inside an expression reuses the λ ladder
`XFn(f, of)` SHALL be typed by `Ir.check(f, inn)` — the function that already
types edges — and SHALL introduce no second typing rule. Only λs with a wire
form SHALL be nameable: `Ir.readFn` already refuses the payload-carrying
collection λs, so a parsed document cannot hold one, and the switch over them
SHALL throw the `gate 2 admitted …` message the kernel already uses for
unreachable combinations.

`Ir.apply(f: Fn, v: Val): Val` SHALL be the single definition of what a λ
computes, total over every wire-form λ. `Eval.lam` SHALL become its str
projection — one derivation, two renderings — so a λ cannot compute one thing
on an edge and another inside an expression.

`Fn` SHALL gain `FReadInt`, wire name `read-int`, typed `TStr → TInt`, listed in
`Ir.fns`. Its value SHALL be the integer the str names: an optional single
leading `-` followed by one or more ASCII digits and nothing else, saturating at
the 32-bit bounds; every other str, including `""`, `" 7"`, `"+7"`, `"0x10"`,
`"7a"` and `"1.5"`, SHALL yield `0`. It SHALL be implemented by hand rather than
through `Std.parseInt`, whose accepted forms differ across targets.

#### Scenario: read-int is the input boundary
- **GIVEN** an input bound to str cell `bill` and a derived int cell reading `read-int(bill) * 15 / 100`
- **WHEN** the input is edited to `"200"`
- **THEN** the derived cell holds `30` and the slot reading it shows `30`

#### Scenario: read-int is total
- **GIVEN** the strs `""`, `" 7"`, `"+7"`, `"0x10"`, `"7a"`, `"1.5"`, `"-0"`, `"007"`, `"99999999999"`
- **THEN** the results are `0, 0, 0, 0, 0, 0, 0, 7, 2147483647` on every target

#### Scenario: read-int cannot reach a slot
- **GIVEN** an edge whose `fn` is `read-int` into a text slot
- **THEN** gate 2 refuses, because the λ yields int and a slot wants str — the existing rule, no new check

#### Scenario: One λ, one meaning
- **GIVEN** any wire-form λ and any value of its input type
- **THEN** `Eval.lam` equals `Ir.apply` projected to str, asserted over every λ and every generated value

### Requirement: A cell states init or from, and a derived cell is read-only
`Cell` SHALL gain `from: Null<Expr>`, defaulted null. A cell SHALL state exactly
one of `init` and `from`; gate 1 SHALL refuse both together and neither at all,
at the cell's own path, reading `a cell states "init" or "from", never both` and
`a cell states "init" or "from", it states neither`. Serialization SHALL emit
`from` iff present and `init` iff present, so every cell carrying `init` keeps
its bytes.

Gate 2 SHALL refuse a `from` whose type is not the cell's declared type, at
`cells[i].from`, reading `cell "tip" is int, from yields str`. It SHALL refuse an
`XField` anywhere inside a `from` — a cell has no enclosing repeater — reusing
the edge's rendering: `field source ".rate" has no enclosing NEach`.

Nothing SHALL write a derived cell. Gate 2 SHALL refuse an action targeting one
at the action's cell seat, reading
`cell "tip" is derived, only its sources can be written`; an input binding one at
the node's `cell` seat, reading
`input binds cell "tip" which is derived, inputs need a written cell`; and
`Eval.pulse` SHALL refuse a write to one at `writes[i].cell` with the action's
message and gate `G2Graph`. A derived cell SHALL remain legal as an `each`
source, an edge source, and an operand — reading is not writing.

#### Scenario: A cell with both seats is refused
- **GIVEN** a cell carrying `init` and `from`
- **THEN** gate 1 refuses at the cell's path, and a cell carrying neither is refused the same way

#### Scenario: A derived cell of the wrong type is refused
- **GIVEN** an int cell whose `from` concatenates two strs
- **THEN** gate 2 refuses at `cells[i].from` naming the declared type and the yielded type

#### Scenario: Every writer refuses
- **GIVEN** a derived cell `tip`
- **THEN** `set`, `incr`, `toggle`, `patch`, `append`, `drop` and `move` naming it are each refused by gate 2; an input binding it is refused; and a direct `Eval.pulse` write to it is refused
- **AND** an edge sourcing it, an `each` over it, and an operand reading it all parse and evaluate

#### Scenario: The ledger never sees a derived value
- **GIVEN** any document with derived cells and a recorded event sequence
- **WHEN** the ledger is folded from genesis
- **THEN** no event names a derived cell, and the folded state's derived cells equal the runtime's, byte-identically

### Requirement: The cell graph is acyclic and gate 2 proves it
Gate 2 SHALL refuse a cycle among derived cells. The refusal SHALL be reported
at the `from` of the first participating cell in document order, naming the way
round: `cell "a" derives from itself` for a direct self-reference and
`cell "a" derives from itself through "b", "c"` for a longer cycle, the names
listed in discovery order so the rendering is deterministic.

`Eval`'s comment recording that no cycle check exists — "sources are cells,
sinks are node slots and no edge targets a cell — the dependency graph is
bipartite, hence acyclic" — SHALL be corrected in the same commit, because a
stale comment asserting an invariant the code no longer holds is a defect of the
same class as a wrong gate.

#### Scenario: A self-reference is refused
- **GIVEN** a derived cell whose `from` reads itself
- **THEN** gate 2 refuses at that cell's `from` naming it once

#### Scenario: A three-cell cycle is refused deterministically
- **GIVEN** `a` from `b`, `b` from `c`, `c` from `a`
- **THEN** gate 2 refuses at `a`'s `from` naming `"b", "c"`, and the same document parsed twice yields byte-identical refusal text

#### Scenario: A diamond is not a cycle
- **GIVEN** `d` from `b + c`, both `b` and `c` from `a`
- **THEN** the document parses and every cell holds its computed value

### Requirement: Derived cells are computed in one fixed order, once per pulse
`Eval.init` SHALL compute a topological order over derived cells once, store it
on `Rt`, seed every `init`-bearing cell, evaluate the derived cells in that
order, and only then run the genesis pulse — so no slot is ever seeded from an
uncomputed cell.

`Eval.pulse` SHALL, after its writes are validated and landed, re-evaluate every
derived cell in that stored order, then fire the edges fed by the written cells
together with the edges fed by any derived cell whose value changed under
`Ir.eqVal`. Every touched edge SHALL fire exactly once, so glitch-freedom holds
as measured by the existing `Eval.evals` counter. Re-evaluating all derived
cells in a fixed order SHALL be preferred to walking a dependency frontier: the
cost is one pass over a bounded array with no per-pulse work-set allocation, and
the order is already proven acyclic.

Snapshots SHALL stay independent: an old `Rt` keeps its own computed values.

#### Scenario: A computed value is consistent at t0
- **GIVEN** the tip fixture, whose derived cell depends on two `init`-bearing cells
- **WHEN** the runtime is initialized and nothing is pressed
- **THEN** the slot reading the derived cell already shows the computed value

#### Scenario: One pulse, one evaluation per edge
- **GIVEN** a diamond of derived cells feeding one edge
- **WHEN** one write lands at the root of the diamond
- **THEN** `Eval.evals` advances by exactly the number of edges fed, and never by more

#### Scenario: An unchanged derived value fires nothing
- **GIVEN** a derived cell whose value is unchanged by a write (`bill * 0`)
- **WHEN** the write lands
- **THEN** the edges fed by that derived cell do not fire

#### Scenario: Replay is byte-identical
- **GIVEN** the tip fixture and a recorded sequence of edits and presses
- **WHEN** the sequence is replayed twice from the same initial runtime
- **THEN** the canonical serialized states are byte-identical, on `--interp`, `--js` and `--cpp`

### Requirement: A computing document is the fixture, and the web target renders it
`kernel/tests/golden/tip.json` SHALL be committed: an input bound to a str cell,
an int cell holding the rate, a derived int cell computing the tip with
`read-int`, `*` and `/`, a derived str cell composing a label with `+` and
`show-int`, and text nodes sourced from both. It SHALL be the fixture the
scenarios above run against, and it SHALL be a document that *computes* rather
than one that parses.

`Site` SHALL need no expression code: it reads `Rt`, so the computed values
reach the page through the evaluator that produced them. The site gate SHALL
assert the tip fixture renders with its computed values present and identical to
the workbench's view for the same runtime.

#### Scenario: The tip calculator works
- **GIVEN** `tip.json` with the rate at `15`
- **WHEN** the input is edited to `"200"`
- **THEN** the tip slot shows `30` and the label slot shows the composed line containing `30`

#### Scenario: The same document computes on the web target
- **GIVEN** `tip.json` and any edit sequence
- **THEN** the rendered page's values equal the workbench view's values, byte-identically

### Requirement: The grammar teaches the new vocabulary
`golem`'s prompt SHALL teach `read-int`, the five operators, and the derived
cell, and its coverage gate SHALL derive those names from `Ir.fnName` and
`Ir.bins` rather than from a list kept in the prompt — `tests/TestGolem.hx`
already asserts that the grammar teaches every `Ir.fns` λ, so this change fails
the golem gate until the table teaches `read-int`. Coverage SHALL be asserted
against the rendered table, never against the whole prompt, so a prose mention
cannot satisfy it.

No prompt tuning beyond the vocabulary rows SHALL be done in this change, and
the scorecard SHALL NOT be re-run to claim a number: what the scorecard measures
is unchanged by this change, and D73's `NOT PROVEN` on semantic usefulness
stands until `golem` earns a check that judges computation.

#### Scenario: The gate fails when a row is deleted
- **GIVEN** the grammar table with the `read-int` row deleted mid-gate
- **THEN** the golem gate exits non-zero naming the missing λ

### Requirement: App and Cell are rebuilt by function, never by field enumeration
`Ir` SHALL expose the rebuild functions a caller needs — at minimum
`Ir.withRoot(app, root)` — and no module outside `kernel/ir/` SHALL construct an
`App` or a `Cell` by enumerating its fields. The gate SHALL grep for an `App`
literal outside `kernel/ir/` and fail on a hit.

The defect this closes is live and named: `ui/Edit.hx` rebuilds
`{v: app.v, cells: app.cells, edges: app.edges, root: root}` at five sites and
therefore **discards `App.clock` on every node edit**, because a defaulted field
raises no compile error in a structInit literal. `Cell` gains a defaulted field
here, so the same silent-drop is one careless rebuild away.

#### Scenario: An edit preserves every field
- **GIVEN** a document naming a clock and holding a derived cell
- **WHEN** any node edit runs through `ui/Edit.hx`
- **THEN** the re-serialized document still names the clock and still holds the derived cell

#### Scenario: The rule is enforced by grep, not by review
- **GIVEN** a module outside `kernel/ir/` constructing an `App` literal
- **THEN** the gate exits non-zero naming the file and line

## Bounds

`NOT PROVEN:` that a document which parses *computes what was asked for*. This
change makes computation sayable and typed; it does not make usefulness
mechanically checkable. A derived cell reading `bill * 0` is indistinguishable
from an intended one without intent. D73's finding stands, narrowed: the algebra
is no longer the reason a tip calculator is dead.

Out of scope by the proposal, and a gate failure if any appears: comparison
operators, boolean logic, conditionals, `ASet`/`APatch` with an expression, a
textual formula parser, an expression editor in the workbench, floats, and
collection λs inside expressions.
