# Spec: justify

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: nothing. Self-contained:
> implementable by a model that never saw the originating conversation.

A stack distributes the space its children do not fill. Today it cannot: a stack
packs at the start, forever, and there is no parameter that says otherwise. This
change adds two parameters and one override, all on `Style`, all closed-domain,
all in D127's shape — a name, a type, a domain, a value.

**Module layout.**

| file | what changes |
|---|---|
| `kernel/scale/Scale.hx` | `Justify` enum · three `Style` fields · three `rows` entries · three emissions in `paint` |
| `kernel/ir/Parse.hx` | read the three keys, gate-2 refusals |
| `kernel/ir/Ser.hx` | write the three keys |
| `kernel/ir/Lisp.hx` | the three lisp forms |
| `kernel/ir/Ir.hx` | the `Style` copy at `:1098` |
| `kernel/tests/Gen.hx` | the three fields in random generation |
| `kernel/tests/TestEmit.hx` | the `Style` copy at `:180` |
| `kernel/corpus/sect/nav.json` | **new** — the archetype that proves it |
| `kernel/verify_ircore.sh` | the gate |

**The seam that makes this small.** `Scale.rows` (`kernel/scale/Scale.hx:~460`)
is one registry of style rows, each `{name, opts, get, set}`. The inspector, the
serializer's vocabulary, and the palette all read that one list. Three entries
added there yield three inspector rows with no UI code written — this is D111
(one registry, four fields) doing the work, and it is why no file under `ui/`
appears in the table above.

**The four targets that paint.** `React.hx`, `Svelte.hx`, `Html.hx` and `Vue.hx`
call `Skin.paint`; `Next.hx` renders through React's path and `Web.hx` through
HTML's. A parameter emitted inside `paint` therefore reaches all six targets from
one edit, and `Emit`'s exhaustive match with no default branch (D108) is the
detector if that ever stops being true.

## ADDED Requirements

### Requirement: A stack distributes the space its children do not fill

`Style` SHALL carry `justify: Option<Justify>` where

```haxe
enum Justify { JuStart; JuCenter; JuEnd; JuBetween; }
```

and `Skin.paint` SHALL emit, when it is `Some`:

```
justify-content: flex-start | center | flex-end | space-between
```

The enum is closed at four members. `space-around` and `space-evenly` are
deliberately absent: no archetype needs them, and widening a closed domain later
is additive and byte-compatible. `JuBetween` is the member a navigation requires
and is the reason the requirement exists.

`justify` SHALL be legal on `NStack` and `NEach` only. Gate 2 SHALL refuse it on
`NText`, `NButton`, `NInput`, `NImg`, `NGrid` and `NScreen`, with the refusal
naming the path and the reason, in the manner `Parse.hx:247` already refuses `fg`
on a grid. The message for a grid SHALL be: *"a grid's columns are equal; justify
belongs to stacks"*.

The lexicon word is `justify`. `grep -rIw justify kernel ui --include='*.hx'`
returns **0** before this change, so the D53 sgrep test passes on arrival: one
bare-word query returns the concept and every use of it.

#### Scenario: A navigation puts its mark and its links at opposite ends
- **GIVEN** a horizontal `NStack` with two children and `justify: between`
- **WHEN** the document is emitted to HTML
- **THEN** the stack's inline style contains `justify-content:space-between`

#### Scenario: A grid refuses to justify
- **GIVEN** a document whose `NGrid` node carries `style.justify`
- **WHEN** it is parsed
- **THEN** gate 2 refuses, the refusal names the node's path, and the message reads `a grid's columns are equal; justify belongs to stacks`

#### Scenario: An absent justify changes nothing
- **GIVEN** any document in `kernel/corpus/` unmodified by this change
- **WHEN** it is emitted to all six targets
- **THEN** the bytes are identical to the committed goldens, and `parity.txt` grows only by the lines this change adds

### Requirement: A child can take the remaining space

`Style` SHALL carry `grow: Bool`, defaulting to `false`, and `Skin.paint` SHALL
emit, when it is `true`:

```
flex-grow:1;min-width:0;min-height:0
```

Both minimum-axis zeroes are emitted because `Skin.paint` receives the node's own
style and not its parent's direction. A growing flex child without `min-width:0`
in a row — or `min-height:0` in a column — refuses to shrink below its content
size and overflows its container; it is the most common defect in production
flexbox. Emitting both is inert on the axis that does not apply, so the parameter
stays a pure function of the node alone and the defect cannot occur in any target.

`grow` SHALL be legal on every node kind. It has effect only inside a stack and
is inert elsewhere, and that is **not** an error: a partial state is a valid
state (D105), and refusing an inert parameter would make a legal edit sequence
pass through an illegal document.

`grow` is a `Bool` rather than an integer weight. Recorded as a deliberate
narrowing: no archetype splits a remainder unevenly, an integer weight is a
second unbounded number in the document, and widening to a closed weight enum
later is additive.

`Ser` SHALL omit the key when `grow` is `false`, so a document written before
this change and a document written after it are byte-identical when neither grows.

#### Scenario: A body holds the footer down
- **GIVEN** a vertical `NStack` of header, body and footer, where the body carries `grow: true`
- **WHEN** the document is emitted to HTML
- **THEN** the body's inline style contains `flex-grow:1`, `min-width:0` and `min-height:0`, and neither sibling carries any of them

#### Scenario: A false grow leaves no trace
- **GIVEN** a document in which no node sets `grow`
- **WHEN** it is serialized
- **THEN** the key `grow` appears nowhere in the bytes, and the bytes equal the same document serialized before this change

#### Scenario: Grow outside a stack is legal and inert
- **GIVEN** a `NText` node with `grow: true` that is the sole child of an `NGrid`
- **WHEN** it is parsed
- **THEN** it is accepted, no refusal is produced, and the node emits `flex-grow:1`

### Requirement: Text alignment is nameable without moving the box

`Style` SHALL carry `text: Option<Align>`, reusing the existing
`Align = AlStart | AlCenter | AlEnd` rather than introducing a second
three-member enum. When it is `Some`, `Skin.paint` SHALL emit
`text-align: start | center | end` **after** the emission produced by `align`, so
that cascade order makes it win.

`align` SHALL keep emitting `align-items` *and* `text-align` exactly as it does
today (`kernel/scale/Scale.hx:547–551`). Nothing about the existing coupling is
removed. This is the reason the change is byte-additive: every committed golden
and every corpus document emits the bytes it emits now, and `parity.txt` never
loses a line.

The coupling is nonetheless the defect this repairs from the outside. A row
centred on its cross axis (`align: center`) currently forces `text-align:center`
on every descendant that inherits it, so a navigation cannot be vertically
centred while its wordmark stays left-aligned. With `text`, it can — the
composition becomes expressible without any existing document changing.

#### Scenario: A centred row keeps its wordmark left
- **GIVEN** a horizontal `NStack` with `align: center` containing a text node with `text: start`
- **WHEN** the document is emitted to HTML
- **THEN** the stack emits `align-items:center` and `text-align:center`, and the text node emits `text-align:start` after it

#### Scenario: The override is absent by default
- **GIVEN** any corpus document unmodified by this change
- **WHEN** it is emitted to all six targets
- **THEN** no `text` key is read, no additional `text-align` is written, and the output equals the committed golden byte for byte

### Requirement: The three parameters round-trip and cross targets identically

Each of `justify`, `grow` and `text` SHALL survive `Parse → Ser → Parse` with
byte-identical output, SHALL appear in `Lisp` in both directions, and SHALL be
copied by every `Style` copy site — `kernel/ir/Ir.hx:1098` and
`kernel/tests/TestEmit.hx:180` are the two that exist today and a third must not
be created.

`kernel/tests/Gen.hx` SHALL set each of the three in random generation at the
same frequency it already sets `align`, so the seeded-sequence gate exercises
them without a new test being written for that purpose.

Every target SHALL produce byte-identical output under `--interp`, `--js` and
`--cpp` for a document exercising all three parameters. `js == cpp` is the
existing law and this change SHALL NOT be the first thing to break it.

#### Scenario: Round trip is byte-stable
- **GIVEN** a document setting `justify: between`, `grow: true` and `text: end` on three different nodes
- **WHEN** it is serialized, re-parsed and serialized again
- **THEN** the two serializations are byte-identical

#### Scenario: The backends agree
- **GIVEN** that same document
- **WHEN** it is emitted to all six targets under `--js` and under `--cpp`
- **THEN** every pair of outputs is byte-identical

### Requirement: One archetype proves a navigation can be built

`kernel/corpus/sect/nav.json` SHALL exist: a horizontal `NStack` carrying
`justify: between` and `align: center`, holding a wordmark text node with
`text: start` and a nested horizontal stack of link nodes. Its provenance line
SHALL name observable public convention (D109) — never a competitor's corpus.

This archetype is the requirement's own falsifier. Before this change it cannot
be expressed; after it, it emits to six targets and renders. A change that lands
`justify` without an archetype that needs it has added a parameter nobody can
demonstrate, which is D44 inverted — a capability that exists but is not shown.

`kernel/corpus/sect/foot.json` SHALL be amended so its body child carries
`grow: true`, which is the second parameter's demonstration and the reason a
short page stops floating its footer upward.

#### Scenario: The navigation archetype emits
- **GIVEN** `kernel/corpus/sect/nav.json`
- **WHEN** it is parsed and emitted to all six targets
- **THEN** it is accepted with no refusal, and each target's output contains the wordmark's text and every link's text

#### Scenario: The navigation reads as a navigation
- **GIVEN** the HTML emission of `kernel/corpus/sect/nav.json`
- **WHEN** the root stack's inline style is read
- **THEN** it contains `justify-content:space-between` and `align-items:center`

### Requirement: The three parameters appear as inspector rows without UI code

Three entries SHALL be added to `Scale.rows`, in the shape the existing entries
use — `{name, opts, get, set}` with `withNone(...)` options and a `set` that
returns `null` on an unreadable word so the kernel's own reader refuses rather
than the document accepting a value the IR cannot name:

| row | opts | reads |
|---|---|---|
| `Justify` | none · start · center · end · between | `s.justify` |
| `Grow` | none · on | `s.grow` |
| `Text` | none · start · center · end | `s.text` |

No file under `ui/` SHALL be edited to make these rows appear. If a row does not
appear in the inspector after the registry entry is added, the registry has a
second reader somewhere and **that** is the defect to fix — not a hand-written
row in `ui/Edit.hx`.

The `Justify` row SHALL be absent for a selection whose kind cannot carry it,
by the same mechanism the inspector already uses to hide a row that does not
apply to the selected kind.

#### Scenario: Selecting a row shows the parameter
- **GIVEN** a horizontal `NStack` selected on the Design page
- **WHEN** the inspector is read
- **THEN** rows named `Justify`, `Grow` and `Text` are present, and `Justify` offers exactly `none`, `start`, `center`, `end`, `between`

#### Scenario: Setting the row writes the document
- **GIVEN** that stack selected with `Justify` reading `none`
- **WHEN** `between` is chosen
- **THEN** one op is appended, one undo step reverses it, and the emitted HTML gains `justify-content:space-between`

#### Scenario: An unreadable word refuses
- **GIVEN** the `Justify` row
- **WHEN** a value outside the closed domain reaches `set`
- **THEN** `set` returns `null`, the document is unchanged, and no partial style is written
