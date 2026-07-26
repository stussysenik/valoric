# Spec: ir-core

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are language-independent.**
> Executing provisionally per D12 (agreed); a D1 veto re-targets the bindings
> below — every law in this spec survives the veto.

Module layout: `kernel/ir.nim` (types, serialization, parser, repair seam),
`kernel/eval.nim` (reactive evaluator), `kernel/tests/`,
`kernel/verify_ircore.sh`. Headless: zero DOM, zero renderer knowledge, zero
wall-clock reads inside parse/serialize/eval paths (the perf harness times
from outside). All bytes flow through `kernel/canonical.nim`
(m10-event-ledger); integers only — floats are unrepresentable.

## Public surface (normative)

```nim
type
  NodeId* = distinct string   # [a-z][a-z0-9-]{0,63}; unique per tree
  CellId* = distinct string   # same charset; separate namespace; unique per app

  Dir* = enum dH = "h", dV = "v"
  SpaceRank* = enum           # names ARE the ds tokens.json space ranks
    srMicro = "micro", srInline = "inline", srWithin = "within-group",
    srGroupPad = "group-pad", srBetween = "between-groups",
    srSections = "between-sections", srPage = "page"

  Ty* = enum tInt = "int", tStr = "str", tBool = "bool"
  Val* = object
    case ty*: Ty
    of tInt:  i*: int64
    of tStr:  s*: string
    of tBool: b*: bool
  Cell* = object
    id*: CellId; ty*: Ty; init*: Val        # init.ty == ty by construction

  Fn* = enum fIdStr = "id-str", fUpper = "upper",
             fShowInt = "show-int", fShowBool = "show-bool"
  Slot* = enum sText = "text", sLabel = "label"
  Edge* = object
    src*: CellId; fn*: Fn; dst*: NodeId; slot*: Slot

  ActKind* = enum aSet = "set", aToggle = "toggle", aIncr = "incr"
  Action* = object
    cell*: CellId
    case a*: ActKind
    of aSet: to*: Val
    else: discard

  NodeKind* = enum nStack = "stack", nText = "text",
                   nButton = "button", nInput = "input"
  Node* = object              # value object: copy deep by law (canon 5)
    id*: NodeId
    case k*: NodeKind
    of nStack:  dir*: Dir; gap*: SpaceRank; kids*: seq[Node]
    of nText:   content*: string
    of nButton: label*: string; act*: Action
    of nInput:  cell*: CellId; placeholder*: string

  App* = object
    v*: int                   # schema version; exactly 0 in this change
    cells*: seq[Cell]; edges*: seq[Edge]; root*: Node

  Gate* = enum g1Shape = "shape", g2Graph = "graph"
  Refusal* = object
    gate*: Gate; path*: string; msg*: string   # rendered "<path>: <msg>"
  Parsed* = object
    case ok*: bool
    of true:  app*: App
    of false: refusal*: Refusal

  Proposer* = proc (bytes: string; refusal: Refusal): string {.noSideEffect.}
  Repaired* = object
    case ok*: bool
    of true:  app*: App; attempts*: range[0..2]
    of false: trail*: seq[Refusal]             # every refusal met, in order

  Rt* = object                # opaque immutable runtime snapshot
  Stepped* = object
    case ok*: bool
    of true:  rt*: Rt
    of false: refusal*: Refusal

func sig*(f: Fn): tuple[inn, outt: Ty]  # total: id-str str→str · upper str→str
                                        # show-int int→str · show-bool bool→str
func slotTy*(s: Slot): Ty               # text→str · label→str (both str in v0)
func serializeApp*(a: App): string
func parseApp*(bytes: string): Parsed
func parseWithRepair*(bytes: string; propose: Proposer): Repaired
func init*(a: App): Rt                  # includes the genesis pulse
func cellVal*(rt: Rt; c: CellId): Option[Val]
func slotVal*(rt: Rt; n: NodeId; s: Slot): Option[string]
func pulse*(rt: Rt; writes: openArray[(CellId, Val)]): Stepped
func press*(rt: Rt; id: NodeId): Stepped
func edit*(rt: Rt; id: NodeId; text: string): Stepped
func renderView*(rt: Rt): string        # canonical bytes of the resolved tree
```

## ADDED Requirements

### Requirement: The IR is a closed algebra
The public surface above SHALL be implemented exactly: every enum closed,
every union an object variant, ids branded (`distinct`), results as variants
or `Option` — never `nil`, never empty-string or `-1` sentinels. `Node` is a
value object: assignment copies deep; aliasing does not exist in the public
API. `case` statements over kernel enums SHALL be exhaustive with no `else`
branch. `sig` and `slotTy` SHALL be total functions over their enums.

#### Scenario: Illegal states do not compile
- **GIVEN** test code constructing `Edge(src: someNodeId, ...)`, a `Val` whose
  payload field mismatches its `ty` branch, or a float literal in any IR field
- **THEN** compilation fails (asserted via `not compiles(...)` in tests)

#### Scenario: Deep copy by law
- **GIVEN** an `App` value copied by assignment
- **WHEN** a stack kid is appended inside the copy
- **THEN** the original's canonical serialization is byte-unchanged

### Requirement: Gaps are token ranks, never numbers
Stack gaps SHALL be `SpaceRank` names only; no pixel or numeric spacing value
is representable anywhere in the IR. The rank name set SHALL equal the key
set of `ds/tokens.json`'s `space` object minus `unit`.

#### Scenario: Cross-check against the ds lattice
- **GIVEN** `ds/tokens.json` exists in the repo
- **WHEN** the gate runs
- **THEN** it asserts set equality between `SpaceRank` string values and the
  tokens' space keys minus `unit`; when the file is absent it prints
  `NOT PROVEN: space-rank names vs ds/tokens.json (file not present)`

### Requirement: Data edges are typed at construction; DAG by construction
Every `Edge` SHALL satisfy, at parse/construction time:
`cellTy(src) == sig(fn).inn`, `sig(fn).outt == slotTy(slot)`, and `dst` names
a node whose kind owns `slot` (`sText` → `nText`, `sLabel` → `nButton`).
Violations are gate-2 refusals. Cycles SHALL be unrepresentable by the shape
of the edge type: sources are cells, sinks are node slots, and no edge form
targets a cell — the dependency graph is bipartite, hence acyclic, with no
runtime cycle check existing anywhere.

#### Scenario: Ill-typed edge refused with path
- **GIVEN** an app whose edge applies `show-int` to a `str` cell
- **WHEN** it is parsed
- **THEN** the result is a gate-2 refusal rendered
  `edges[0].fn: show-int wants an int source, cell "name" holds str`

#### Scenario: At most one writer per slot
- **GIVEN** two edges sharing the same `(dst, slot)` pair
- **WHEN** parsed
- **THEN** a gate-2 refusal names the second edge's path — a slot has at most
  one incoming edge, so pulse results cannot depend on edge order

### Requirement: Canonical serialization round-trips byte-stably
`serializeApp` SHALL emit canonical JSON via `kernel/canonical.nim` (sorted
keys, no insignificant whitespace, UTF-8, integers only) with exactly these
shapes — keys shown pre-sorted:
- App `{"cells":[…],"edges":[…],"root":…,"v":0}`
- Cell `{"id":…,"init":…,"ty":"int"|"str"|"bool"}`; `init` encodes as JSON
  int / string / bool per `ty`
- Edge `{"dst":…,"fn":…,"slot":…,"src":…}`
- Node stack `{"dir":…,"gap":…,"id":…,"k":"stack","kids":[…]}` ·
  text `{"content":…,"id":…,"k":"text"}` ·
  button `{"act":…,"id":…,"k":"button","label":…}` ·
  input `{"cell":…,"id":…,"k":"input","placeholder":…}`
- Action set `{"a":"set","cell":…,"to":…}` · toggle/incr `{"a":…,"cell":…}`

`parseApp(serializeApp(a))` SHALL return `a` and
`serializeApp(parseApp(b).app)` SHALL return `b` for every valid `b`.

#### Scenario: Round-trip byte identity
- **GIVEN** generated valid apps (property-based, ≥1000 cases: nested stacks,
  all node kinds, all λs, all actions)
- **WHEN** each is serialized, parsed, and re-serialized
- **THEN** the two byte sequences are identical

### Requirement: Parsing is strict, two-gated, path-qualified
`parseApp` SHALL refuse — never coerce, never default — on: malformed JSON,
unknown keys, missing keys, wrong JSON types, floats, unknown enum strings,
bad id charset (gate 1); duplicate node/cell ids, dangling `CellId`/`NodeId`
references, `init` mismatching `ty`, ill-typed or duplicate-slot edges,
`input.cell` not referencing a `str` cell, `aToggle`/`aIncr` actions on
non-`bool`/non-`int` cells, `v != 0` (gate 2). Every refusal SHALL carry the
gate, a dotted/indexed path from the root (`root.kids[2].gap`), and a
plain-language message; the first refusal in document order is returned.

#### Scenario: Unknown key refused at its path
- **GIVEN** input whose second kid carries `"colour":"red"`
- **THEN** parse returns a gate-1 refusal at path `root.kids[1].colour` with
  msg `unknown key "colour"`

#### Scenario: Float refused, never coerced
- **GIVEN** a cell `{"id":"n","init":1.5,"ty":"int"}`
- **THEN** parse returns a gate-1 refusal at `cells[0].init` naming the float
  as unrepresentable

#### Scenario: Dangling reference refused at gate 2
- **GIVEN** a valid-shaped app whose edge `src` names no cell
- **THEN** parse returns a gate-2 refusal at `edges[0].src` naming the
  missing cell id

### Requirement: The repair seam is a typed signature, bounded at two attempts
`parseWithRepair` SHALL: parse; on refusal invoke `propose(bytes, refusal)`
and re-parse the returned bytes; at most **2** proposer invocations total;
stop early if the proposer returns bytes identical to its input. Success
carries `attempts` (0..2); failure carries the full refusal `trail` in order
(length 1..3). No LLM exists in this change — the seam is exercised only by
deterministic stub proposers in tests. This is the golem's future socket:
unrepresentable ⇒ unbillable is enforced here, before any LLM exists.

#### Scenario: One repair suffices
- **GIVEN** bytes with a single unknown key and a stub proposer that deletes
  the refused path
- **THEN** result is ok with `attempts == 1` and the app round-trips

#### Scenario: Budget exhausts honestly
- **GIVEN** bytes failing gate 2 and a stub proposer returning its input
  wrapped in a fresh gate-1 error each time
- **THEN** result is refused with a trail of exactly 3 refusals in encounter
  order, and no third proposer call was made

### Requirement: Evaluation is topological, glitch-free, and pure
`init` SHALL compute a fixed evaluation order (cells before their dependent
slots) once, and run the genesis pulse so every slot is consistent with
initial cell values from t0. `pulse` SHALL apply the writes, then evaluate
each affected edge **exactly once**, in topological order, so no observer can
see a stale-mixed state; it refuses (variant, path-qualified) on unknown
cells or type-mismatched writes. `pulse`, `press`, `edit` are pure: they
return a new `Rt` and the old snapshot still answers with pre-pulse values.
A pulse never triggers another pulse — edges cannot fire actions.

#### Scenario: Diamond is glitch-free
- **GIVEN** one cell feeding two edges into two slots of one node, with an
  instrumented λ counter
- **WHEN** one pulse writes that cell
- **THEN** each edge evaluated exactly once and both slots show the new value

#### Scenario: Snapshots are independent
- **GIVEN** `rt2 = pulse(rt1, ...)` succeeded
- **THEN** `slotVal(rt1, ...)` still returns the pre-pulse string and
  `slotVal(rt2, ...)` the post-pulse string

### Requirement: Interactions are data, not closures
`press(rt, id)` SHALL apply the button's `Action` (`set` writes `to`;
`toggle` negates a bool cell; `incr` adds 1 to an int cell) and pulse.
`edit(rt, id, text)` SHALL write `text` into the input's bound `str` cell and
pulse. Unknown ids or wrong node kinds refuse with a path-qualified,
plain-language refusal — never a crash, never a no-op.

#### Scenario: Counter increments through the algebra
- **GIVEN** the golden counter app (int cell `count` init 0 → `show-int` →
  text slot; button `incr count`)
- **WHEN** press runs three times
- **THEN** the text slot reads `3` and pressing the text node's id refuses
  with `…: "label" is a text node; only buttons press`

### Requirement: renderView is canonical and deterministic
`renderView` SHALL emit the root tree in the node JSON shapes above with
`content`/`label` carrying resolved slot values and input nodes carrying an
added `"value"` key holding the bound cell's current string — canonical
bytes, same `Rt` ⇒ identical bytes on every call and every target.

#### Scenario: Render is a pure projection
- **WHEN** `renderView` runs twice on one `Rt` and once on a structural copy
- **THEN** all three byte sequences are identical

### Requirement: ≤5ms per pulse, measured
On the committed synthetic app — 256 cells, 1024 nodes in stacks nested ≤8
deep, 2048 edges — 1000 pulses each writing 32 cells SHALL show p99 latency
**≤5ms** under `nim c -d:release` (canon 8). The gate prints the measured
p50/p99. The same harness runs under `nim js` (node) and prints its numbers
without gating them.

#### Scenario: The gate can fail
- **GIVEN** an artificial 6ms sleep injected into pulse in a test build
- **THEN** the perf gate exits non-zero

### Requirement: Headless, dual-target, byte parity
`kernel/ir.nim` and `kernel/eval.nim` SHALL import no DOM, renderer, IO, or
OS module (pure `func` throughout; file IO lives only in tests/harness).
Under `nim c` and `nim js`, the committed golden fixtures SHALL produce
byte-identical output for: `serializeApp`, every refusal rendering, and the
`renderView` trace of a scripted press/edit/pulse sequence.

#### Scenario: Parity on the golden trace
- **GIVEN** the golden counter app and its scripted 20-step interaction
- **WHEN** the trace runs on both targets
- **THEN** the concatenated canonical outputs are byte-identical

### Requirement: Gates print what they did not prove
`kernel/verify_ircore.sh` (invoked by root `verify.sh`) SHALL run: compile
both targets, negative-compile tests, round-trip property, all refusal
scenarios, repair-seam scenarios, glitch-freedom, purity, interaction
scenarios, render determinism, dual-target parity, the ds rank cross-check,
and the perf gate — and SHALL print explicit `NOT PROVEN:` lines for:
behavior parity vs `reference/ir-experiment` (reference not pinned on this
machine); full component vocabulary (4 node kinds, 4 λs, 2 slots only);
golem integration (repair seam exercised by stubs only); js pulse latency
under a real browser event loop; exhaustiveness law under future enum growth
(human review).

#### Scenario: Green run still names its blind spots
- **WHEN** `kernel/verify_ircore.sh` exits zero on a clean clone
- **THEN** every listed check has executed and each unproven area above appears as an explicit `NOT PROVEN:` line in the output
