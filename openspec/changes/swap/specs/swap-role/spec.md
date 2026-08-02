# Spec: swap-role — what a node is, as a parameter

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`),
> `emit`, `golem`. Touches `kernel/ir/Ir.hx`, `kernel/ir/Parse.hx`,
> `kernel/ir/Ser.hx`, `kernel/emit/Target.hx`, `kernel/emit/targets/*.hx`,
> `kernel/golem/Golem.hx`, `kernel/corpus/*.json`.

A node says where it sits and how it looks, and nothing about what it is. That
absence is why every text emits `<span>` and every stack emits `<div>`, why
there is no class name to write a stylesheet against, and why a layer list reads
`text` eleven times. `role` closes it as one parameter, under the Parametric Law
— a name from the closed lexicon, a declared domain, a value — and not as a
constructor.

The domain is closed and small. Widening it is a decision (D53: a word enters
the lexicon by registry, never per feature).

```
role ::= head | sub | body | note | nav | item | media | val | none
```

Nine words, each naming a part a page actually has, each already spoken by the
corpus. `none` is the default and the value every existing document takes, which
is what makes this change additive: a document that names no role emits exactly
the bytes it emits today.

Three words were cut from the first draft of this domain, and the reasons are the
domain's own rules:

- **`act` is refused by D53's grep test.** `act` is already the serialized key of
  `NButton(label, act: ActionData)` and returns 53 hits across `kernel/`. A bare
  `act` would return the action payload of every button *and* a role, which is
  two concepts under one word — the exact collision the sgrep test exists to
  catch. It also earns nothing: a node of kind `NButton` already emits
  `<button>`, so the role would name what the kind already says.
- **`price` is one vertical wearing a lexicon word.** A comic shop and a
  restaurant have prices; a portfolio has opening hours and a gallery has a
  count. `val` is the same `<data>` element for all of them, and keeps an
  archetype from smuggling its subject into the primitive set (D109).
- **`role` cannot live on `Node` alone.** `Node` and `ChildEntry` are two
  structs, both carrying `style` (`kernel/ir/Ir.hx:114`, `:152`), and every kid
  of a stack is a `ChildEntry`. The comic shop's four titles are kids, so a role
  reachable only on `Node` would make this change's own scenario unreachable.

## ADDED Requirements

### Requirement: Role is a node parameter with a closed domain
`Ir` SHALL carry `role: Role` beside `style` on **both** `Node` and
`ChildEntry`, defaulting to `none`, where `Role` is an enum of exactly the nine
words above. `copyNode` and `copyEntry` SHALL carry it. `Parse` SHALL refuse an unknown role
with a refusal naming the word and the node id, through the same gate that
refuses an unknown node kind — there SHALL be no free-text role. `Ser` SHALL
omit `role` when it is `none`, so every document on disk today serializes
byte-identically after the change.

#### Scenario: An unknown role is refused, not defaulted
- **GIVEN** a document whose node `head` carries `"role":"headline"`
- **WHEN** it is parsed through `Ir.parse`
- **THEN** the result is a refusal naming `headline` and `head`, and no `App` is produced

#### Scenario: Absent role round-trips byte-identically
- **GIVEN** every file in `kernel/corpus/` as it stands before this change
- **WHEN** each is parsed and serialized through `Ser.serializeApp`
- **THEN** the output is byte-identical to the file, on both the C++ and JS targets

### Requirement: A target maps role to its own semantics
`Target` SHALL take `role: Role` at every node seat that renders an element
(`text`, `stack`, `grid`, `each`, `img`, `button`, `input`). A target SHALL
answer a semantic element for every role it is handed and SHALL NOT answer
`<span>` or a bare `<div>` for any role other than `none`. The mapping for the
HTML-family frames is fixed, so five targets cannot disagree about what a
heading is:

| role | element | role | element |
|---|---|---|---|
| head | `h1` | item | `li` inside `ul` |
| sub | `h2` | media | `figure` |
| body | `p` | val | `data` |
| note | `small` | none | `span` / `div` |
| nav | `nav` | | |

`Emit.node` SHALL pass the role through with no branch of its own: the walk
holds no element name, which is the property that keeps a sixth frame from
editing this file.

#### Scenario: A studio page emits headings, not spans
- **GIVEN** `kernel/corpus/cargo.json` with `title` at role `head` and the three project cards at role `media`
- **WHEN** it is emitted
- **THEN** the unit contains one `<h1>` and three `<figure>`, and contains no `<span>`

The first draft of this scenario named `kernel/golem/tape/003-a-comic-book-shop.json`.
A tape record is a recording: its `app` is derived from the `wire` bytes the
provider actually returned, and `tests.TestTape` replays those bytes and asserts
the two agree. Writing a role into a record by hand falsifies the recording and
reds the replay — measured, `alive 7 → 6, FAIL 1`. Roles reach the tape by
re-recording, which is the requirement below.

#### Scenario: No list item is emitted outside a list
- **GIVEN** every document in `kernel/corpus/` after roles are named
- **WHEN** each is emitted to the `html` frame
- **THEN** no page contains `<li` unless it also contains `<ul`

#### Scenario: Adding a role breaks every target at compile time
- **GIVEN** a tenth constructor added to `Role`
- **WHEN** `kernel/` is compiled
- **THEN** every target fails to compile on a non-exhaustive match, with no default branch anywhere in `kernel/emit/`

### Requirement: The proposer names roles from the lexicon
`Golem` SHALL state the nine words in the grammar it teaches, and a proposal
SHALL be refused when it names a role outside them — by the parse gate, not by a
prompt instruction. The recorded shots SHALL carry roles, so the smallest
example the model has ever seen is a document that names what its parts are.

#### Scenario: A generated page carries roles
- **GIVEN** the ask `a bookstore page with a staff picks section of five books and opening hours`
- **WHEN** the sweep records the accepted document
- **THEN** at least one node carries role `head`, at least one carries `item`, and no node carries a word outside the domain

### Requirement: The layer list reads roles
The Shell's node rows SHALL show a node's role where it has one, so a list of
eleven text nodes reads `head`, `item`, `item`, `val` rather than `text`
eleven times. Where the role is `none` the row SHALL show the kind, unchanged.

#### Scenario: A row names the part
- **GIVEN** a document whose node `t1` carries role `item`
- **WHEN** the layer list is rendered
- **THEN** the row for `t1` reads `item`
