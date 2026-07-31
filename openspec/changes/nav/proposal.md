# Proposal: nav — screens, routes, and back, without a second state channel

> **Language: Haxe 4.3.x — D1 agreed. Depends on: kernel (built, gate-green),
> ledger (built, gate-green), data 5.1 `NEach` (built).** Source material:
> `reference/ir-experiment` (Nim) already implements screens and `navigate`; the
> mechanism is a port, the representation is not. Evidence:
> `DOCS/2026-07-30-audit.md` ("the one gap nothing owns"), `kernel/corpus/menu.json`.

## Why

An app with one screen is a page. Every application in the corpus that is *not*
representable today fails on the same missing organ: `data/proposal.md:39` records
`feed.json` as "representable as data; needs `nav` + `ffi` to be an application", and
`kernel/corpus/menu.json` is the defect in the open — its three records each carry a
`url` field (`/file`, `/edit`, `/view`) that nothing reads, because nothing in the
grammar can go anywhere. A menu whose items lead nowhere is a rendered claim with no
act behind it, which is what D44 forbids.

The demo depends on it directly. Clip 2 is a second prompt reshaping a board app while
typed state survives; a board with a card detail, or a feed with an item view, is two
screens. `morph` needs something worth reshaping, and one screen is not it.

## What Changes

**A screen is a block, not a schema field.** The Nim reference put screens in a
top-level `"screens": [{id, root}]` array beside state. Valoric does not, for two
reasons that are load-bearing rather than stylistic:

- `App` is `{v, cells, edges, root}` with a closed key set (`kernel/ir/Parse.hx:51`).
  Adding a top-level array breaks every fixture, every golden, and every stored
  ledger, and buys nothing — a screen has a node's shape and wants a node's
  machinery.
- D40: everything is a block. A screen expressed as a node gets the editor's existing
  machinery for free — fractional ordering (screen order *is* tab order), stable
  identity, drag, the inspector, `Site.hx`'s recursion — none of which a new top-level
  array would inherit.

So `nav` adds exactly one `NodeKind`:

```
NScreen(at: CellId, kids: Array<ChildEntry>)
```

Its kids are the screens. A screen's route name is its `ChildEntry.id` — ids already
exist, are already unique per parent, and already satisfy the naming law. The `at` cell
holds the id of the screen currently shown.

**Navigation is the `set` action that already exists.** No new `ActionData` variant, no
`navigate` verb. A link is `NButton(label, ASet(at, VStr("detail")))`. This is the
essentialist choice and it also buys three properties outright:

- **The current screen is state, so it folds through the ledger.** `state = fold(ledger)`
  (D32) already carries it; sync, push, and clone need no new field. The Nim spec
  learned this the hard way and recorded it as a rule — its snapshot had to carry
  `screen` beside `state` or a navigate-only intent became "a capability that compiles,
  installs, is offered by the OS, and does nothing" (`reference/ir-experiment/SPEC.md`
  lines 191, 353). Here it is not a rule to remember; there is no second channel that
  could be forgotten.
- **Back is ⌘Z, already built.** A nav is one ledger op, so `Hist.walk` steps back
  through it with no code. Undo of a navigation *is* going back.
- **Navigating nowhere cannot be represented.** `ASet` carries a literal `Val`, so
  gate 2 can decide statically that every set into a router's `at` cell names a screen
  that exists. A dead link is a refusal at generation time, not a silent no-op at
  runtime.

**Index every screen, render one.** Edges into offscreen nodes stay legal and land when
the screen is shown; only the shown child is laid out and painted. D45's zero-cost
inactive subtree applies to the frame, not to the static graph.

**The served site gets real pages.** `Site.hx` emits one HTML page per screen with `at`
initialized to that screen, and a cross-screen link becomes an anchor — so a generated
multi-screen site navigates with no JS, and `menu.json`'s dead `url` fields become the
thing they always looked like.

## Named limits, recorded rather than patched around

- **No history stack.** A Back button inside a generated app is an explicit `ASet` to a
  named screen. "Back to wherever I came from" needs a history cell the grammar does not
  have. ⌘Z covers it in the workbench; in a served page it does not.
- **No nested routers.** A router inside a router, and a router inside `NEach`, are both
  refused by gate 2. Neither is needed by any corpus app, and both multiply the render
  rule. Reachable by decision later, not by improvisation.

## Open question

Does an overlay (modal, sheet) belong to `nav` or to its own change? It is the same
filter with the previous screen still drawn, so it is nearly free here — but it is a
face decision (D68 space conservation) before it is a grammar one. Holder: user.
Recorded rather than silently picked.
