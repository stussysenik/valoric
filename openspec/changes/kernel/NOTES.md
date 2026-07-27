# kernel — implementation notes

Spec readings taken where the normative surface is language-dependent or
elided. Each is a projection of the same law into Haxe, not a relaxation.

## N1 · `Val` is a payload enum, `ty` is derived

Spec surface: `@:structInit class Val { public var ty: Ty; public function
new(ty, ?i, ?s, ?b) { ... } }` — body elided. A class with three optional
payloads makes `ty`/payload mismatch *representable* and demands a runtime
guard; canon law 1 says illegal states are unrepresentable and law 3 forbids
sentinels (`?i`/`?s`/`?b` are nulls).

Implemented: `enum Val { VInt(i:Int); VStr(s:String); VBool(b:Bool); }` with
`Ir.tyOf(v): Ty` replacing the `.ty` field. The spec's own scenario permits
"runtime type-check **or** compile-time" — this is the compile-time reading:
`VStr(0)` and `VInt(1.5)` fail to compile (`kernel/tests/neg/`).

## N2 · `ActionData` is a payload enum; `Edge` collapses into `EdgeData`

Spec lists `ActKind { ASet; AToggle; AIncr; }` plus `ActionSet`/`ActionToggle`/
`ActionIncr` payload typedefs — the language-independent spelling of one tagged
union. Haxe spells that union as `enum ActionData { ASet(cell, to); AToggle(cell);
AIncr(cell); }`: the `ActKind` names survive as the constructors, the typedefs
survive as their argument shapes, and no unused type is emitted (surgical
minimalism). Same for the duplicated `Edge` typedef vs `EdgeData` class —
`EdgeData` is what `App` holds, so `Edge` would be dead code.

## N3 · Deep copy is explicit, because Haxe has no value assignment

Spec: "`Node` is a value object: assignment copies deep" — true in Nim (the
spec's originating language), impossible in Haxe where classes are references.
The law kept is *no aliasing in the public API*: `Ir.copyApp/copyNode/copyCell/
copyEdge` deep-copy, and every API boundary (parse output, `init`, `pulse`)
hands out a copy, so no caller can reach kernel-internal state. Verified by
`TestIr.deepCopy` (structure) and `TestSer` (byte-unchanged original).

## N4 · Names the spec leaves open

- `Dir` wire values: `"h"` / `"v"` (naming law: shortest without losing meaning).
- Golden counter ids: cell `count`, stack `col`, text `cnt`, button `inc`.
  The spec's press-refusal example shows `…: "label" is a text node; only
  buttons press` with an elided path; the invariant implemented is the message
  shape with the actual id interpolated — `"cnt" is a text node; only buttons
  press` — because repo naming law forbids `label` as a text node's id
  (`cnt`, not `count-label`).
- `Rt` / `Stepped` live in `kernel/eval/` (the spec's module layout assigns the
  evaluator its own package) though task 1 lists them among core types.

## N5 · Runtime refusals reuse gate 2

`Gate` is closed at `G1Shape | G2Graph`, and `pulse`/`press`/`edit` refusals are
meaning failures (unknown cell, type-mismatched write, wrong node kind), so they
carry `G2Graph`. Their paths: the node's own tree path for wrong-kind refusals
(`root.kids[0]`), `writes[i].cell` / `writes[i].val` for pulse, and `press.id` /
`edit.id` when the id names nothing at all.

## N6 · The perf shape is arithmetically impossible as written — FLAG

Spec: "256 cells, 1024 nodes in stacks nested ≤8 deep, 2048 edges". A node owns
at most one slot (`sText`→`nText`, `sLabel`→`nButton`) and a slot admits at most
one writer, so **1024 nodes admit at most 1024 edges**. 2048 edges and 1024
nodes cannot both hold.

Resolved as a superset so no stated bound is *lowered*: the committed synthetic
app is 256 cells, **2048 edges**, **2341 nodes**, depth 4 (≤8). Node count is
raised above the spec's 1024; edge count is exactly the spec's 2048; the load is
therefore at least as heavy as specified on every axis. The gate prints the real
shape every run. **User's call**: accept the superset, or respec the numbers.

Measured (Haxe C++ `-D release`, 1000 pulses × 32 writes): p50 0.15ms,
p99 0.41ms against the 5ms bound. The bound is live: a build with 6ms injected
into the timed region exits non-zero, and the gate asserts that failure.

## N7 · Reference parity is not byte parity — FLAG

`reference/ir-experiment` is pinned (submodule, `b42e915`, M9). Its IR is
`irVersion 0.1`: `meta`, `theme` (hex colours, float scale, CSS transition
strings), `screens`, `intents` with params, derived state, navigate actions.
The kernel's v0 IR is a deliberately smaller closed algebra: 4 node kinds,
4 λs, 2 slots, integers only, gaps as `SpaceRank` tokens. The two schemas
share no fixture, so "byte parity vs the reference" has no meaning — this
change is a **re-derivation, not a port** (VALORIC.mdx §4: "continue the proof,
re-derive the code").

What *is* comparable is refusal-category parity. The reference's
`fixtures/invalid/` corpus maps onto this kernel as:

| reference fixture | kernel refusal | covered |
|---|---|---|
| `unknown-field` | `root.kids[1].colour: unknown key "colour"` | yes |
| `unknown-node-type` | `root.kids[0].k: unknown kind "table"` | yes |
| `unknown-action` | `root.kids[1].act.a: unknown action "reset"` | yes |
| `dangling-source` | `edges[0].src: no cell named "missing"` | yes |
| `dangling-bind` | `root.kids[6].cell: no cell named "zz"` | yes |
| `bad-param-type` | `root.kids[3].act.to: cell "s" is str, to holds int` | yes |
| `bad-irversion` | `v: schema version must be 0, found 1` | yes |
| `write-to-derived`, `write-to-params`, `params-outside-intent`, `undeclared-param`, `derived-from-nonarray`, `input-bind-derived`, `dangling-entry`, `dangling-navigate`, `bad-intent-id`, `bad-meta-id`, `unknown-op` | no v0 analogue — intents, params, derived state and navigation are not in this algebra | n/a |

A real parity gate would need its own change (run the Nim reference, compare
refusal *categories* on translated fixtures). Until then the gate prints
`NOT PROVEN` with this reason instead of the stale "reference not pinned".

## N8 · The diamond is realized across two sinks

Spec scenario: "one cell feeding two edges into two slots of one node". A node
owns exactly one slot, so two slots of one node is unrepresentable. The
implemented diamond is the representable one — one cell, two edges, two sink
nodes — with `Eval.evals` counting evaluations: one pulse, exactly two.

## N9 · The 6ms injection lives in the harness, not the kernel

The perf gate's "can fail" scenario injects 6ms per pulse. That sleep is inside
the harness's timed region under `-D slowpulse`, never inside `Eval.pulse`, so
no wall-clock read or IO exists in the kernel on any build.

## N10 · Test layout

Tests are `package tests;` under `kernel/tests/`, run with
`--class-path kernel --main tests.X`. Negative-compile probes live in
`kernel/tests/neg/` and are never reachable from a test `main`, so a normal
build never sees them; the gate compiles each and requires a non-zero exit.
