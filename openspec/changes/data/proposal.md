# Proposal: data — collections in the algebra

> **Language: Haxe 4.3.x — D1 agreed. Depends on: kernel (built, gate-green),
> ledger (built, gate-green).** Proposal only; no spec, no code until the user
> approves. Implementation belongs to a fresh student session.

## Why

The v0 IR expresses a counter. `Ty` is `TInt | TStr | TBool`, `NodeKind` is
four scalar kinds, and there is no ordered aggregate anywhere in the algebra —
so a list of anything is unrepresentable. Every application class the project
is aimed at is a list application: todos is a list of items, Trello is lists of
lists, a feed is a list of posts, a menu is a list of dishes. Nothing else in
the algebra blocks todos; this one absence blocks all of them.

The absence is also the cheapest one to close. The substrate that is expensive
to get right — canonical byte-stable serialization, the append-only ledger, the
two-gate parser with path-qualified refusals, the ≤2-attempt repair loop, the
glitch-free topological evaluator, the pure projection with cross-target byte
parity — is built and green across waves 1–3. Collections are additive
constructors on closed enums that already exist. No existing byte, refusal, or
gate changes meaning; every addition is a new branch in a `switch` that the
compiler will demand be handled everywhere it matters.

Falsifier #2 (VALORIC.mdx §11) says the closed algebra dies if it needs
space-reopening escape hatches to express real apps. That falsifier is
untestable while the algebra cannot hold a list. This change makes it testable,
and installs the instrument that keeps it testable.

## The corpus gate (the instrument this change installs)

Representability stops being an opinion and becomes a printed number. Five
reference documents live at `kernel/corpus/`, each a plain IR document:

| document | exercises | expected after this change |
|---|---|---|
| `todos.json` | list of records, repeater, add/remove/toggle, count, filter by cell | **representable** |
| `board.json` | nested lists, cross-list move | representable as data; unusable as a face until `layout` + `gesture` |
| `feed.json` | list of records with derived text | representable as data; needs `nav` + `ffi` to be an application |
| `gallery.json` | list of media records | **refused** — no media kind; refusal names the missing constructor |
| `menu.json` | list of priced records, cart as a second list | representable as data; needs `flow` + `ffi` for the order lifecycle |

Every corpus document must parse, fold from genesis, evaluate one pulse, render
through the canvas projection, and round-trip byte-identically — or be refused
with a path-qualified message naming the constructor the algebra lacks. A
refusal is a passing outcome; a crash, a silent truncation, or a parse that
succeeds while the document is meaningless are failures. The gate prints
`corpus: N/5 representable` and enumerates the missing constructor behind every
refusal. That line moves once per change and is the project's honest measure of
distance to the target class.

## What Changes

**Types.** `Ty` gains `TList(of: Ty)` and `TRec(fields)`; the composite depth is
bounded by a stated constant so parse, serialize, copy and type-check remain
structurally terminating. Record fields are named and canonically key-sorted;
list order is meaning and is preserved.

**Values.** `Val` gains `VList` and `VRec`. An empty list still has a type, so
`VList` carries its element type — `tyOf` stays total, and no sentinel or
runtime "unknown element type" state is representable.

**Item identity is a key, never an index.** A record used as a list element
carries a reserved `key` field; gate 2 refuses a list of keyless records and
refuses duplicate keys. Index-addressed mutation is what makes reorder,
undo, and replication disagree — the algebra removes the possibility rather
than handling it. Addressing into a collection is a closed path of key and
field steps; there is no index step.

**Repeater.** `NodeKind` gains `NEach(src, kids)` — the one collection view
constructor. Child node ids are scoped by item key, so the rendered tree has
unique ids by construction rather than by convention. Edge sources widen from
"a cell" to "a cell or a field of the enclosing repeater's item", which is
canon 7 (`source → λ → view`) extended to the only shape it did not cover.

**Actions.** `ActionData` gains append, drop-by-key, patch-at-path, and
move-by-key including **move across two lists as one action** — Trello's core
gesture must be a single ledger op, because two ops admit an intermediate state
where the card exists in neither list.

**λs become typing rules, not fixed signatures.** `Fn` gains count, filter,
sort, and field projection. Filter carries a closed predicate whose operand may
be a literal *or a cell*, which widens an edge's dependency set beyond its
source; the topological order must consume the full set or the glitch-free law
breaks. `sig(f)` is therefore replaced by a total `check(f, inn): Ty or refusal`
— the same law, expressed where the output type depends on the input.

**Gates.** The perf shape is restated for a collection load and must hold the
existing ≤5ms/pulse bound; the byte-golden round-trip corpus grows; refusal
messages for every new constructor are exact-matched; cpp/js/eval parity extends
over the new bytes. Gates print what they did not prove.

## Capabilities

- `data-collections` — the collection algebra (delta spec in
  `specs/data-collections/`).

## Dependencies

- **kernel** (`ir-core`) — normative for node schema, the two gates, the path
  grammar, deep-copy law, and the evaluator. This change adds constructors; it
  redefines nothing.
- **ledger** — normative for canonical serialization and op invertibility. The
  new actions must be invertible, which constrains their payloads: drop and
  cross-list move must carry enough to restore position.
- **face** — `SpaceRank` and the token space are unchanged.

## Non-goals

Each belongs to a named later change, and this change must refuse rather than
approximate them:

- **`flow`** — conditionals, derived cells, format λs. Consequence: todos is
  fully usable after this change, but "hide the footer when the list is empty"
  waits for `flow`.
- **`layout`** — grid, scroll, overlay, sizing algebra. Consequence: a board is
  representable as data and unusable as a face.
- **`gesture`** — drag, drop targets, swipe. Consequence: cross-list move exists
  as an action with no gesture to invoke it; a button invokes it in the corpus.
- **`nav`** — screens, routes, back.
- **`media`** — image and video kinds, content-addressed assets.
- **`ffi`** — remote data, async as typed states.
- **`ident`** — accounts, multi-user.

Also out: no style layer (that is `scale`), no new tokens, no chrome, no golem,
no sync.

## Open questions for the user

1. **Composite depth bound.** A bound is required for termination; the value is
   a taste call. Recommendation: 4 (board → list → card → field). (0.8)
2. **Corpus scope.** These five documents become standing acceptance
   instruments for every later wave. Recommendation: adopt. (0.85)
