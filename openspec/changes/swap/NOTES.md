# NOTES: swap

## Objective (2026-08-01, teacher session)

The emitted code reads as div-and-span soup, there are two GUIs and the wrong
one is the front door, and deployment has nowhere to live. Target: a creation
opens **in the live builder**, emits **semantic HTML**, and its frame, styling
system and host are **three rows a person picks**, by 2026-08-08.

## What this session produced

Spec only — zero implementation code (teacher role). Four specs under
`specs/`, sixteen tasks under `tasks.md`, in dependency order.

## The one finding that shaped it

The four complaints are one cause, and it is a **missing parameter, not a
missing feature**. `NText(content)` carries bytes and says nothing about what
they are, so:

- `kernel/emit/targets/Svelte.hx:112` can only answer `<span>` — the emitter is
  not being lazy, the information is not in the tree;
- there is no class name to write, so `style="…"` is the only seat a
  declaration has, so "which styling convention" has never had an answer;
- a layer row can only read `text`, eleven times.

`role` as a parameter (Parametric Law) costs the grammar one closed word list
and zero new `NodeKind` constructors — which is why it is task 1 and everything
else depends on it.

## Negative results, recorded

- **`Target.tree()` already exists** (`kernel/emit/Target.hx:70`) and every
  implementation returns a single `App` file. The multi-file seam was built and
  never used; `swap-ship` does not add it, it fills it.
- **`Shell.mount(d: App, …)` already takes any document** (`ui/Shell.hx:903`).
  The builder was never limited to two documents by its architecture — only by
  the two hardcoded resources at `:2621` and `:3008`. Task 4.3 is a deletion
  plus a list, not a subsystem.
- **`run/` was never the product.** It is Q-emit-1, a gate, and it grew a
  thirty-seven-button picker because nothing else could show a generated
  document. It shrinks back to a stage in task 4.5 rather than being improved.

## Inherited questions

- **Q-swap-1 (user):** does `util` earn its row in the first cut, or do `inline`
  + `sheet` prove the registry and `util` land after? Two rows already prove
  orthogonality; three is the demo. Filed, not assumed — task 2.3 is written
  either way and can be deferred without touching 2.1/2.2.
- **Q-swap-2 (user, DECIDE):** Angular was named in direction. A sixth `frame`
  row is a registry decision. Explicitly **not** opened by this change.

## Unit 1.2 — the wire word (2026-08-01)

| leg | before → after |
|---|---|
| `tests.TestParse` | 128/9 red → **135/0** |
| `parity.txt` | 120 → **123 lines, additive only** (one serialize line, two refusals) |
| `kernel/verify_ircore.sh` | exit **0** (cpp == golden, js == cpp) |
| `tests.TestCorpus` | 21/21 byte-identical, unmoved |
| ablation | dropping `n.role = roleOf(...)` from `Parse.node` → FAIL "an unknown role on the root" |

- One line covers all sixteen node/kid seats: `keys()` already auto-allowed
  `style` when `k` is required, so `role` joins it there rather than in sixteen
  whitelists.
- The role is read **after** the kind switch, so a node with both an unknown
  kind and an unknown role still refuses on the kind — refusal order is
  unchanged and no existing golden moved.
- **Decided here, not in the spec:** `"role":"none"` spelled out is refused as
  non-canonical (`an absent role is the canonical form`), mirroring
  `"style":{}`. Accepting it would have made `parse∘ser` non-injective — a
  document that parses to bytes it did not equal.
- The refusal's domain list is derived from `Ir.roles`, so a tenth word reaches
  the message without a second list to drift.

## Unit 1.3 — the element (2026-08-01)

| leg | before → after |
|---|---|
| `kernel/verify_emit.sh` | exit **0**, 21 legs, one new (`a tenth role`) |
| `tests.TestEmit` | 89 → **118/0** (29 new assertions, 5 targets × the same claims) |
| emit goldens | **125 projects / 175 files byte-identical**, not additive — every corpus and golden document is roleless, so the parameter cost them nothing |
| tape | 14 of 16 recordings emit through all 5 targets, unmoved |
| `ui.tests.TestShell` | **14004/0**, not regressed |
| ablation (role) | passing `RNone` instead of `role` at the text seat → **89/29 red**, "vue emitted 0 li, not 4" |
| ablation (tenth) | a doctored `Ir` adding `RTenth` → every target fails, `kernel/emit/El.hx:21 Unmatched patterns: RTenth` |

`kernel/emit/El.hx` is the new module: the role-to-element table, 40 lines, one
exhaustive switch. `Emit.node` gained one parameter and named no element; the
walk-names-no-target legs are unchanged.

**Four decisions made here rather than deferred.**

- **One table, not five copies.** The spec's gate says a tenth role must fail
  compilation *in all five targets*; the spec's prose says five targets must not
  disagree about what a heading is. Five copies satisfy the first and break the
  second — a copy can be repaired five different ways. One `El` reached by all
  five satisfies both: compiling any target compiles the table, so the tenth-role
  leg fails in all five and names one line.
- **`none` is each target's own element, not `span`/`div`.** The spec table's
  `none` row reads `span / div`, but `Html.text` has always written `<p>`.
  Rewriting it to `<span>` would have moved 175 golden files to satisfy a table
  cell, against 1.1/1.2's own premise that a roleless document emits the bytes it
  emitted before. `El.tag(role, none)` takes the target's element for `RNone`;
  the spec table's `none` row is the defect, not the goldens.
- **A control keeps the element that makes it a control.** `button`, `input` and
  `img` wrap in the role's element rather than becoming it — a press on an `<h1>`
  is not a press, and `<img>` is void. `El.tag(role, "")` answers the empty tag
  for `RNone`, which is no wrapper at all.
- **`ul` is inferred from the kids, never named.** `list` is not a word in the
  domain and adding one is a D53 registry decision. `El.box` answers `ul` when a
  container names no role and holds nothing but items; a container that does name
  a role keeps it, so an authored `nav` outranks the inference.

**Negative result, filed for 1.4.** The inference reaches a stack and a grid,
where the kids are literal siblings. It does **not** reach `NEach`: the repeater
draws one row wrapper per row, so an item template would put `<li>` inside a
`<div>` inside a `<ul>`. The comic shop's four titles are grid kids, so 1.4's
scenario is reachable — but a list built from a repeater is not yet expressible,
and that is a shape a generated page will want. Q-swap-3.

## Inherited questions (added)

- **Q-swap-3 (agent, 1.4 or later):** a repeater whose template is an item —
  `<ul>` wants the `v-for`/`{#each}` key on the `<li>` itself, which a target
  cannot inject into a pre-rendered kid string. Either `each` learns to skip its
  row wrapper when every template kid is an item, or the row wrapper becomes the
  item. Not opened by 1.3; no document in the corpus or the tape needs it yet.

## Unit 1.4 — roles onto the corpus (2026-08-01, attended, `main`)

**Objective.** Every archetype in `kernel/corpus/` says what its parts are, so
the emitted page is a document rather than a tree of nameless boxes — by
2026-08-02, the SPC deadline (D132).

**Change.** 131 `role` values written onto 21 documents by hand-authored map
(head / sub / body / note / nav / item / media / val). `Q-swap-3` turned out to
be wrong: `El.box` *does* reach `NEach`, because the repeater hands its template
kids to the same call, so a single item template makes the repeater the `<ul>`
and the row the `<li>`. 16 of the 21 documents now emit a real list.

| gate | before | after |
|---|---|---|
| `tests.TestCorpus` round-trip | 21/21 | 21/21, byte-identical |
| `kernel/verify_emit.sh` legs | 21 | **22** |
| emit goldens | 125 projects / 175 files | same count, 105 files rewritten (+802/−802) |
| `parity.txt` | — | 22 corpus lines rewritten **in place**, `js == cpp` |
| `tests.TestEmit` | 118/0 | 118/0 |
| `tests.TestIr` | 243/0 | 243/0 |
| `ui.tests.TestShell` | 14004/0 | 14004/0 |
| `cargo` elements | 0 `h1`, 0 `figure`, n `span` | **1 `h1`, 3 `figure`, 0 `span`** |

`kernel/verify_corpus.sh` 0 · `kernel/verify_emit.sh` 0 ·
`kernel/verify_ircore.sh` 0 · `kernel/verify_golem.sh` 0.

**Ablations.** Three, each watched red and reverted:

1. Drop `cargo`'s `title` role → `FAIL: a role did not reach the element:
   cargo:h1=0`.
2. Force `El.box` past its inference (`if (true) return tag(r, none)`) →
   `li-outside-ul` on 16 pages.
3. Write `"role":"head"` into `tape/003`'s `app` → `tests.TestTape`
   `alive 7 → 6, FAIL 1`.

**Negative result — the tape half of 1.4 does not exist and must not.** The task
said "roles onto the corpus **and the recorded tape documents**". A tape record
is a recording: `TestTape.replay` re-parses the record's own `wire` bytes and
`TestTape:64` asserts the result equals `r.app`. Hand-writing a role into a
record therefore falsifies the recording *and* reds the gate — ablation 3 is that
measurement. Roles reach the tape by **re-recording through a prompt that teaches
the nine words**, which is task 1.5 and was already 1.5's gate. The clause was a
duplicate wearing a falsification. Fixed in the task and in the spec scenario,
which now names `kernel/corpus/cargo.json`.

**Negative result — `Q-swap-3` was over-cautious.** 1.3 filed it believing a
repeater could not produce `<ul><li>`. It can, for the shape the corpus needs: a
template of exactly one item kid. The question survives only for a template of
*several* kids, where the wrapper is still needed and would sit inside the `ul`.
Narrowed in place rather than closed.

**Second-order note.** `El.box`'s `ul` inference is now load-bearing for 16
documents, which is why the new gate leg asserts the tree property (`<li` implies
`<ul` on every emitted page) rather than a per-node table lookup: the role table
can be right per node and wrong per tree, and only the tree assertion sees it.

## 1.5 — the prompt teaches the nine words (2026-08-01)

**Objective.** A golem's answer is a document, not a tree of boxes — by
2026-08-02, so the tape re-records into roled documents.

| | before | after |
|---|---|---|
| `tests.TestGolem` | 49/0 | **60/0** |
| roles named in the prompt | 0 | **9** |
| `NodeKind` constructors named | 6 | 6 (2 named untaught, with the reason) |
| `kernel/verify_golem.sh` | 0 | 0 |
| `tests.TestTape` | alive 7 FAIL 0 | alive 7 FAIL 0 |
| `kernel/verify_ircore.sh` | 0 | 0 |

**The change.** `Golem.HOW` gains the nine-word role table, one roled example
node, and a roled counter; the sections paragraph now names `head` and `body`.
`TestGolem.lexicon` reads both word lists off `Ir` — `Ir.roles`/`Ir.roleName`
and a constructed `NodeKind` of each shape through `Ir.kindName` — so the prompt
cannot fall behind the algebra without the gate saying which word went missing.
`Sweep` counts `"role":` occurrences per accepted document, prints the count per
line, and **exits 1** if any accepted document names none.

**Ablations.** Three, each watched red and reverted:

1. Delete the `media` line from `HOW` → `FAIL: the prompt never names the role
   media`.
2. Teach `each` in `HOW` → `FAIL: the prompt names each but it is listed
   untaught` — the untaught list is a two-way assert, not a skip.
3. Point `Sweep.roles` at `"roles":` → `FAIL: the comic shop names 0 parts,
   not 13`.

**Negative result — a comment claimed a gate that did not exist.** `Golem.hx`
said "TestGolem.lexicon asserts this string names every NodeKind constructor".
There was no `lexicon` leg in `TestGolem` and the claim was false twice over:
the prompt names six of eight kinds. `each` needs a list cell and `screen` a
route cell, and the prompt teaches `int str bool` only — so neither can be
taught without teaching its cell type first, which is a unit and not this one.
The hole is now `TestGolem.untaught`, asserted in both directions: teaching one
of the two reds the gate and forces the list to move.

**Negative result — the re-record cannot be done by an agent.** `sweep.sh`
refuses without `GOLEM_KEY`, and neither `CEREBRAS_API_KEY` nor `GROQ_API_KEY`
is in the environment; every ask is a paid call. The half of 1.5 that ships is
the teaching and its gate. The sweep is filed as a **DEVICE** sitting with the
exact command, and it is self-judging — it exits non-zero if the nine words did
not land, so the sitting cannot be reported green by anyone's say-so (D93).

## 2.1 — the skin interface and the inline row (2026-08-02, attended, main)

**Objective.** Make *where a declaration lives* a registry row rather than a
line welded into five frames, with the emitted bytes unmoved — so 2.2's `sheet`
is a file and a registry line and no frame edit.

| | before | after |
|---|---|---|
| `tests.TestEmit` | 117/0 | 118/0 |
| `kernel/verify_emit.sh` legs | 22 | 23 |
| goldens (projects / files) | 125 / 175 | 125 / 175 byte-identical |
| `parity.txt` | golden | byte-identical, `js == cpp` |
| skin rows registered | 0 | 1 (`inline`) |
| copies of the declaration composition | 2 (`Web.css`, `React.paint`) | 1 (`skins/Inline.hx`) |
| `ui.tests.TestShell` | 14004/0 | 14004/0 |
| `tests.TestTape` | alive 7 FAIL 0 | alive 7 FAIL 0 |

**Shape.** `Skin` answers a `Coat` — `{css, cls}` — for one node, plus the
stylesheet `Unit`s the project needs. The frame spells the coat as attributes,
because JSX takes an object where a template takes a string; the skin never
spells an attribute and the walk never names a skin. The skin reaches a frame
through **one** new `Target.skin(k)` seat, handed over by `Emit.app` before the
first node, rather than through fourteen widened seats: a frame computes its own
container declarations (`display:flex…`) inside the seat, and a skin that hoists
declarations into a sheet must see those too.

**Ablations watched red.** `Inline.paint` answering a class name → three legs
red including `an emitted unit drifts from kernel/tests/golden/emit`. The frame's
lead written *after* the node's own declarations → the same golden leg red, which
is what proves later-wins is load-bearing and not decoration. `"inline"` written
into `Emit.hx` → the new neutrality leg red naming the line.

**Negative result — the spec's neutrality scenario is unimplementable as
written.** It asks that `grep -c "inline\|sheet\|util" kernel/emit/Emit.hx` be
0. `inline` is a Haxe keyword and the walk carries two `static inline function`s,
so that count is 2 in a walk that names no skin at all — the gate would have
passed or failed on a compiler modifier. The leg reads the row as a value
(`"inline"`) and the package a skin is constructed from (`skins.`). The spec text
is corrected in `tasks.md` rather than the walk being edited to suit a grep.

**Negative result — `Paint` was already taken.** `Scale.Paint` is a colour, and
D53 admits one word for one concept, so what a skin answers is a `Coat`. Caught
by the compiler, not by review.

**Carried, not closed.** A skin row in `Registry` is a singleton, and `inline` is
stateless so it does not matter yet. `sheet` accumulates classes across a walk;
2.2 must either construct a fresh row per emit or reset in `skin()`. Named here
so it is a decision in 2.2 and not a bug found by two documents sharing a sheet.

## 2.2 — the sheet row (2026-08-02)

| | before | after |
|---|---|---|
| `verify_emit.sh` legs | 23 | 26 (28 PASS) |
| goldens | 125 projects / 175 files | byte-identical |
| sheet output | — | 125 projects / 300 files |
| `parity.txt` | — | byte-identical, `js == cpp` |
| skin rows | 1 | 2 |
| frames changed | — | 0 |
| `TestEmit` · `TestShell` · `TestTape` · `TestGen` | | 118/0 · 14004/0 · alive 7 FAIL 0 · 14 live 28/38 FAIL 0 |

`Sheet` writes one rule per distinct `(role, declarations)` into an `app.css`
`Unit` and nothing onto the element. The class name is the role word plus its
ordinal — `head-1`, `item-5` — read off the document, so equal documents name
equal classes and a person reading the sheet reads the page's parts. What the
declarations *are* moved to `Skin.decls`, shared by every row: where they are
written is the skin's, what they are is not, and two rows differing there would
be two appearances rather than two renderings.

The carried singleton question is answered by construction: `Registry` holds
skin **constructors**, so every read hands back a fresh row and `tests.Emitted`
asks per project, writing `t.tree(body).concat(k.units())`. No frame changed,
which is the property 2.1's seam was built for.

Three ablations watched red: `Sheet.paint` answering the block as well as the
class → *the sheet skin left declarations on an element*; a shared registry row
→ *brand's sheet and its component disagree about classes*, 4 defined and never
used; the sheet written from the keyed lookup instead of the collected list →
*a sheet is not written in walk order*, all 125.

**Negative result.** Cross-process byte comparison cannot see a shuffled sheet:
two processes of one runtime key a `Map` alike, so the Map ablation *passed* the
stability leg. The ordinal on every rule is what makes walk order gateable, and
the third leg above exists because of that — the comment claiming the Array was
load-bearing *for stability* was the defect and is corrected in `Sheet.hx`.

**Carried — the ordering in `tasks.md` is wrong.** Nothing links `app.css`: an
emitted `index.html` carries classes and no `<link>`, so 2.4's computed-style
dumps cannot match. Loading a project's units is `ship`'s job (3.1), so **2.4
cannot pass before 3.1**. Run 2.3 → 3.1 → 2.4.

## 2.3 — util (2026-08-02, attended, main)

| | before | after |
|---|---|---|
| `verify_emit.sh` | +2 headings, +4 PASS | **22 headings / 33 PASS**, exit 0 |
| `tests.TestEmit` | 118/0 | **122/0** |
| `util.css` | — | **244 rules, one checksum over 125 projects** |
| goldens | 125 projects / 175 files | byte-identical |
| `parity.txt` | | byte-identical, `js == cpp` |
| `TestShell` · `TestTape` · `TestGen` | | 14004/0 · alive 7 FAIL 0 · 14 live 28/38 FAIL 0 |

Where `sheet` names the document's parts, `util` names the scale's ranks. One
class per **set property** — `pad-m`, `fg-ink-70`, `step-3` — from a table that
is a function of `Scale` and not of the document, so every project is handed the
same bytes and a host serves one copy. `Util.split` is the single spelling:
`paint` reads class names off it, `units` renders the declarations of the same
singletons.

Two orders are load-bearing and neither is alphabetical. Rule order is `cssOf`'s
field order, because `step` writes the `font` shorthand and a shorthand resets
family and weight — inline the later declaration wins, in a sheet the later rule
does. And `border` is one class over the pair, not two over the halves: both
halves write the same shorthand, so `rule-hair` beside `tint-blue-40` would lose
whichever the sheet wrote first.

The frame's own declarations stay on the element. No rank names `display`, `gap`
or `grid-template-columns`, so no class can carry them, and they contest no
property the table writes — which is what keeps specificity out of the question.

Four ablations watched red: a `track` class carrying no declaration → *util
classes rejoin to a different block on 8192 of 16384 styles*; family and weight
rules moved before step → *the step rules do not stand before family and
weight*; the table pruned of its `pad` rules → *a page wears a class the table
does not define*, 60 projects; the html frame writing its own class attribute →
the new two-class-attributes leg, 5 pages.

**Second finding, fixed here.** `Html.grid` wrote `class="g2"` *beside* the
skin's answer, so a grid node under `sheet` emitted two `class` attributes on 6
corpus pages. A parser keeps the first: the skin's classes are dropped and the
node renders unstyled, while every 2.2 leg stays green. The column class now
goes through `sty`, and the new leg reads both skinned trees. Goldens are
byte-identical — the identity row answers no class, so the attribute text does
not move.

**Negative result.** The used-vs-defined leg cannot be red-ablated by a
misspelling. `split` spells the class for both sides, so that drift is
structurally impossible; the leg's real subject is a pruned table, and it is
recorded as that rather than as the stronger proof it looks like.

**Spec text corrected.** *One utility class per declaration* is unimplementable
at the `border` shorthand, and *no stylesheet of its own* would leave every page
wearing classes nothing defines — the used-but-undefined failure the `sheet` gate
already names. The grain is the property; the law is that the table is not
derived from the document.

**Carried.** Declaration-level equality with `inline` is proven over every
subset of the thirteen properties, both measure ranks — 16,384 styles — compared
as sets, since a rule and an element block need not agree on declaration order
and no two properties write the same declaration. 2.4 still cannot pass before
3.1: nothing links a sheet.

## Next unit

Task **3.1** — `kernel/emit/Ship.hx` interface + `static` row answering an
`index.html` that loads the units. `Emit.app` takes `(t, k, s)`.
File: `kernel/emit/Ship.hx` (new), `ships/` beside `skins/`, one row in
`kernel/emit/Registry.hx`, and the `(t, k)` call sites in `kernel/tests/
Emitted.hx` and `kernel/emit/Emit.hx`.
Why it is next: both `sheet` and `util` now emit a `.css` unit no page links, so
3.1 is the only thing standing between the two rows and 2.4's computed-style
equality. 2.4 runs after it.
Gate: `tests.Emitted` 0 · the served directory renders with no 404 · the new
legs generalise — a project's `<link>` set is exactly the `.css` units its skin
answered.
Inherits: Q-swap-1, Q-swap-2 (the user's), Q-swap-3.
Also open: the **DEVICE** sitting re-records the tape whenever the key is in
hand; independent of section 2 and does not block it.
