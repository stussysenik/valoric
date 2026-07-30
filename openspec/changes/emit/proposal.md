# Proposal: emit

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `kernel` (`Ir`,
> `Eval`, `Ser`).
> Origin: user direction 2026-07-30 — "choose any compilation target as in
> frontend technology"; "you can choose what will be the techstack, build it
> around that, anything"; demo deadline 2026-08-05.

## Why

D79 named the outbound seam and D88 closed its set at four — React + Next,
then Svelte and Vue, then Flutter. Both are recorded in `DOCS/VALORIC.mdx` and
neither has a change directory, so the capability the product is sold on is
prose and not a wave. `ui/Backend.hx:101` reads `enum BackendKind {
BkCanvas2d; }` — one member — and the three things in the tree that emit
anything emit design tokens (`ds/Emit.hx`), static HTML (`tasks/Pub.hx` through
`kernel/eval/Site.hx`), and a JS evaluator (`kernel/eval/Web.hx`). A stack
picker cannot be drawn against that without violating D44.

The claim is not "we generate React". Every incumbent generates React. The
claim is that **one typed document is the source and the stack is a choice made
after the app exists** — the same creation renders as React, as Svelte, as Vue,
because none of them is where the app lives. That is only true if adding a
target costs a registry entry rather than a fork, which is D55 applied to the
outbound seam.

Three targets, not one. One target is a claim, two is a coincidence, three is
an architecture — and the marginal cost is small because `NodeKind` has seven
constructors and `ActionData` has seven, so the walk is finite and only the
string templates differ.

## What changes

- **`kernel/emit/Target.hx`** — the registry and the target interface. A target
  states its name, its file extension, and the seven-plus-seven renderings it
  owns. The registry is a map from name to target; a fifth target is one entry.
- **`kernel/emit/Emit.hx`** — one walk over an `App`, parameterised by target.
  Cells become the target's state primitive, edges become its reactive read,
  actions become its handlers, nodes become its elements. This is the only
  place the IR is traversed for emission.
- **`kernel/emit/targets/`** — `React.hx`, `Svelte.hx`, `Vue.hx`.
- **`kernel/eval/Site.hx`** folds onto the registry as the `html` target once
  the three text targets are green, so the tree holds one walk and not two
  (Distillation: a second copy is the most expensive line in a diff).

## What does not change

- The IR. No node kind, action, or type is added for emission. An emitter that
  needs a new constructor is an emitter that has misread the grammar.
- `ui/Backend.hx`. A *backend* draws the artboard inside Valoric; a *target*
  emits a project that runs elsewhere. Two seams, two registries, and merging
  them is the mistake this line exists to prevent.
- Ingestion. D79's inbound half stays out — this is outbound only.

## How it is proven

Behavioural parity with a browser-run React app is not reachable by Wednesday
and is not claimed. The proof that is reachable is stronger than a screenshot
and costs no new language:

1. **Exhaustiveness is the gate.** `Emit` matches `NodeKind` and `ActionData`
   without a default branch, so a target that fails to render a constructor is
   a compile error, not a silently dropped feature. This is the property a
   template-based code generator cannot have.
2. **Golden bytes.** Each target emits byte-stable output for the golden
   documents; the emitter is deterministic, like `Ser`.
3. **Round-trip of meaning.** The emitted state shape is derived from the same
   `Cell` list the evaluator folds, asserted cell-for-cell.

Open and named, not hidden: *the emitted app has not been run in a browser
under gate.* That is the owner's visual review (D44 review gate), and it is the
line the demo must not overclaim past.

## Risk

- **Flutter is excluded.** It is a retained widget tree with explicit paint —
  a different class from a text emitter, and D88 already sequences it last.
  Including it would put the demo's deadline at risk for the target that proves
  the least about the architecture.
- **Next.js is a project layout, not a second emitter.** React emits
  components; Next is those components plus a directory shape and a config.
  It is scheduled as a thin task on top of React, never as a separate walk.
- **The demo's generation leg needs a key.** `golem` reaches Cerebras over
  `haxe.Http`; no key is present in the environment. If it is absent on the
  day, the demo opens on an existing creation and the picker carries it.
