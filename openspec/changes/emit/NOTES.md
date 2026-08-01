# NOTES: emit

## Task 1 — the interface and the registry (CLOSED 2026-07-30, kernel seat)

`kernel/emit/Target.hx` (95 lines) holds `interface Target` and the registry as
module-level statics. `kernel/tests/Stub.hx` is the case-logging stub target,
`kernel/tests/TestTarget.hx` the registry's test (5/0), `kernel/tests/neg/NegTarget.hx`
the compile refusal.

Proof this session, both run bare — `kernel/verify_emit.sh` does not exist until
task 4:

    haxe --class-path kernel --main tests.TestTarget --interp   # 5 passed, 0 failed
    haxe --class-path kernel --main tests.neg.NegTarget --interp
    # kernel/tests/neg/NegTarget.hx:10: Field each needed by kernel.emit.Target is missing

The neg fixture is `Stub` minus `each` and nothing else, so the compiler names
the one missing constructor rather than a list.

### Registry is an ordered array, not a Map

The task line says `Map<String, Target>` with insertion order preserved. Haxe's
`StringMap` states no iteration order, so that shape needs a second array of
names to hold the picker's order — one fact with two homes. The registry is
`Array<Target>`; `find` is a linear scan over at most six entries, and
`registry()` hands back a copy so a caller cannot reorder it. The array literal
is the one line a fifth target adds.

### Module statics are qualified from outside the package

`Target.hx` uses Haxe 4.2 module-level statics (measured on 4.3.7, not assumed).
Inside `kernel.emit` the bare `Target.registry()` resolves. Outside it does not:
`import kernel.emit.Target` binds the interface type, and the statics are then
reachable only as `kernel.emit.Target.registry()` — which is what `TestTarget`
uses and what the picker (task 7) must write.

### Where expression syntax lives

The interface carries three expression seats — `lit`, `read`, `field` — because
that is where React, Svelte and Vue actually differ (`count` / `$count` /
`count.value`). `XBin` and `XFn` compose in the walk (task 2) as shared JS. That
holds only while every registered target is a JS framework; Flutter is excluded
from this change by name. A non-JS target moves `bin`/`fn` onto the interface,
and the day it is proposed the walk's shared composition is a compile-visible
decision, not a silent divergence.

### What the walk owes the target (contract for task 2)

- Children arrive **already rendered**, bottom-up: a target never recurses and
  never sees an `App`, a `Cell`, or an `Expr`.
- `bound: Null<String>` on `text` and `button` is the edge's reactive read for
  that slot, null when no edge feeds it; the authored content is the fallback.
  This is `Site.text`/`Site.buttonLabel` precedence minus the language pack.
- `Style` reaches every node method, so emitted output carries the document's
  paint. `Scale.cssOf` (used at `kernel/eval/Site.hx:273`) is the reference.
- `append` takes `Array<Built>` — field names with their `from` expression
  already rendered.
- `on` is the name of the handler the walk emitted for that button's action.

### Assumption for the owner (not a gate result)

The emitted app has no language pack. `Site` renders a served page through a
`Lang`; emission renders the document's authored strings. An i18n story for
emitted projects is not in this change and no artifact here claims one.

## Task 2 — the walk (CLOSED 2026-07-30, kernel seat)

`kernel/emit/Emit.hx` (188 lines), `kernel/tests/TestEmit.hx` (20/0). Both
switches are exhaustive with no default branch; `kernel/verify_ircore.sh` stayed
ALL GATES PASSED.

    haxe --class-path kernel --main tests.TestEmit --interp    # 20 passed, 0 failed

The trace is the assertion. `Stub` records every call, so `counter.json` is
checked by string equality against the whole expected sequence
(`state:count, read:count, text, incr:count, handler:on_inc, button, stack, file`)
— "visited exactly once" without counting. `kitchen.json` is checked by counts
(4 texts, 2 stacks, 3 buttons, 1 input, 1 file). `TestEmit.wide()` is a **built**
document, not a parsed one, because `NEach`, `NImg`, `NGrid` and four of the
seven actions have no wire spelling yet and no golden can hold them.

### Derived order is computed here, not borrowed from Eval

`Rt.derivedOrder` is seeded from a `Map`'s keys. Map iteration states no order,
and byte-identical output across processes and targets is a hard requirement of
this spec, so `Emit.derivedOrder` runs its own pass: scan the cell list in
document order, take whatever is ready, repeat. Stable by construction, and a
round that takes nothing throws — gate 2 already refuses cycles. Not a second
home for one fact: the two answer different questions (evaluation order vs
declaration order in emitted source).

### Collection λs throw rather than render

`FCount`, `FProject`, `FSort`, `FFilter` carry payloads, have no wire spelling,
and gate 2 refuses every edge that could reach one — no parsed document holds
one. `Emit.lam` throws for them, naming the λ, exactly as `Ir.apply` does one
layer down (`kernel/ir/Ir.hx:250`). Rendering them today would be output no test
can produce. They land with the repeater (data 5), and the throw is where.

### The rest of the walk's decisions

- Handler name is `on_` + the node id with `-` → `_`; node ids are unique per
  document, so no two handlers collide.
- The edge index is keyed `<node>/text|label`, the way `Eval` keys its seats.
- Children sort by `pos` with `Reflect.compare` — the same read as `Site.ordered`.
- Int division emits `/` at the operator. React (task 3) owns the truncation and
  the zero-divisor answer that `Ir.bin` states; the walk states the operator only.
- `FReadInt` emits `(/^-?[0-9]+$/.test(x) ? parseInt(x, 10) : 0)` rather than a
  bare `parseInt`, whose accepted forms are wider than `Ir.readInt`'s.

## Task 3 — the first target (CLOSED 2026-07-31, kernel seat)

`kernel/emit/targets/React.hx` (325 lines), `kernel/tests/TestReact.hx` (33/0),
one line added to the registry array in `Target.hx`.

    haxe --class-path kernel --main tests.TestReact --interp   # 33 passed, 0 failed
    haxe --class-path kernel --main tests.TestEmit  --interp   # 21 passed, 0 failed
    haxe --class-path kernel --main tests.TestTarget --interp  #  7 passed, 0 failed
    haxe --class-path kernel --main tests.neg.NegTarget --interp
    # kernel/tests/neg/NegTarget.hx:10: Field each needed by kernel.emit.Target is missing
    ./kernel/verify_ircore.sh                                  # ALL GATES PASSED

`kernel/corpus/todos.json` emits a working component: `useState` per cell, a
`{todos.map((item) => …)}` repeater keyed by the kernel's own row key, row
presses as `onClick={() => on_mark(item)}`, and an append that writes the whole
record and empties the field it read. Read it with
`haxe -cp kernel --run tests.TestReact show <golden>`.

### The contract took two revisions, both because a target cannot see a document

Task 1 locked the interface before a real target existed, and two methods were
asking a target to answer a question only the walk can:

1. **`append` now takes the whole row and the resets.**
   `append(list, seq, row: Array<Built>, resets: Array<Built>)`. `row` is the
   element type's declared field order, carrying the authored fields, the
   kernel's `"i" + seq` key, and `Ir.zero` for every field the press does not
   name; `resets` are the cells the press consumed with their type's zero. Eval
   reads the type table for exactly this (`kernel/eval/Eval.hx:326`); a target
   holds none. The walk now threads a `Map<CellId, Ty>` built from `a.cells`.
2. **`handler` and `button` now take `row: Bool`.** Without it the emitted app
   could not hold a repeater at all: an emitted handler is a function of the
   component, so a row-scoped path (`PRow`) and a field read had nothing to
   read from. `NEach` sets the flag for everything below it; React renders
   `function on_mark(item)` and `onClick={() => on_mark(item)}`, and `PRow`
   becomes the key step read off `item.key` — `Ir.bindRow`'s substitution, done
   at press time instead of at emit time. This was found by emitting
   `corpus/todos.json`, which threw; the demo document is the test that a
   golden could not be.

`Built` is now "a name bound to a rendered value", not only a record field.
`Stub`, `NegTarget` and the neg fixture's one-missing-case property all moved
with it.

### Int division was wrong in the walk, and tip.json showed it

`Emit.bin` returned the bare operator while its own comment claimed a guard, so
`tip.json` emitted `(bill * rate) / 100` — 7.5 where the kernel says 7. The walk
now renders `Math.trunc`, and `(r === 0 ? 0 : …)` where the divisor is not a
literal; a literal divisor folds, so the common case stays readable. Spelling
the divisor twice is free: an `Expr` is pure by construction.

**Named divergence:** `Ir.clamp` saturates at the int bounds, JS carries
doubles, so a sum past 2^31 differs. Closing it costs a wrapper on every
operator and makes the emitted source unreadable for a case no document reaches.
It is a decision, not an oversight — reopen it if a target ever needs a prelude.

### "react" collides with "reactive" — the neutrality gate is a substring grep

`TestEmit.neutral` asserts `Emit.hx` names no registered target, by substring,
and task 4's gate runs the same read as a shell grep. Registering `react` made
the walk's own word "reactive" a hit. Under D53 a name is legal only if a bare
query returns exactly the concept, so the prose moved: an edge is now a **live
read**. The target name is the framework's and is not negotiable.

### What React owns, and what it cannot say yet

- Paint is `Scale.cssOf` camelised into a JSX object, values left as `var()`
  token references — the same string the served page writes. The token sheet is
  a **tree** concern: a component alone cannot carry it, so an emitted project
  needs the stylesheet beside it. That is task 6 (`Next.hx`, project layout),
  and until then an emitted component renders unstyled outside Valoric.
- `Site.style`'s `margin-inline:auto` rule for a measure is written here a
  second time. Task 8 folds the served page onto this registry and the two
  collapse; it is one line, named, not left to be discovered.
- A grid's column count is inline, so an emitted grid does not narrow. The
  served page carries media queries on a class, which again needs a stylesheet
  — same task 6 seam.
- A repeater binds one name, `item`. A nested repeater would shadow it; a list
  of lists has no wire spelling, and the day it parses the walk hands the target
  a depth.

## Task 4 — the gate (CLOSED 2026-07-31, kernel seat)

`kernel/verify_emit.sh` (109 lines), `kernel/tests/Emitted.hx` (63 lines), five
committed units under `kernel/tests/golden/emit/`. `emit` is now a verb in the
root `v` script's `sub()` and a section of root `verify.sh`.

    ./kernel/verify_emit.sh    # ALL GATES PASSED
    ./v test emit              # the same run through the front door

Six checks: the three unit suites (`TestTarget` 7/0, `TestEmit` 21/0,
`TestReact` 33/0), exhaustiveness, the goldens, byte stability, and the walk's
neutrality. The three suites ran bare until this unit; the gate is what binds
them.

### The neutrality check fired on the clean tree

`Emit.hx:16` read "React, Svelte and Vue agree on JS operator syntax" — prose,
not a branch, and `TestEmit.neutral` missed it because `indexOf` is
case-sensitive while the shell read is `grep -i`. Under D53 a bare query must
return exactly the concept, so a capitalised framework name in a comment is the
same collision that moved "reactive" to "live read" in task 3. The comment now
names the concept ("every registered target is a JS framework") and
`neutral()` lowercases both sides, so the unit test and the gate read the same
law. Two renderings of one check that disagreed is the defect; the prose was
only where it showed.

### The fixture writes, the gate compares

`tests.Emitted <dir>` writes one file per (document, target) pair, named
`<doc>.<target><ext>`; `tests.Emitted names` prints the registry in order. The
target list is `Target.registry()` and never a literal, so task 5's two targets
grow the golden tree and the neutrality loop without editing the gate or the
fixture. Emitted units are readable source, not a concatenated blob, because
`diff -r` then reports drift by filename and the owner can open
`todos.react.jsx` and read it.

Byte stability is two directories from two `haxe --run` processes. It cannot be
asserted inside the process that produced the bytes — the failure it exists for
is Map-iteration order, which is stable within a run.

### All four checks falsified by name

| Mutation | What the gate printed |
|---|---|
| a line appended to `golden/emit/tip.react.jsx` | `FAIL: an emitted unit drifts` + `17d16` |
| `golden/emit/counter.react.jsx` deleted | `FAIL: an emitted unit drifts` + `Only in bin/emit/a: counter.react.jsx` |
| `each` restored to `tests.neg.NegTarget` | `FAIL: a target missing one rendering compiled` |
| `App` → `App2` in `React.hx` between the two emissions | `FAIL: emission is not stable across processes` + the diff |

The stability falsification is honest about what it is: the second directory
was produced from a mutated tree, which proves the comparison reports by name.
No mutation available on this tree manufactures genuine cross-process
nondeterminism — that is the failure the check waits for, not one it can be
shown catching today.

### Not mine, found in passing

`tasks/verify_layout.sh` prints `FAIL script name off convention: sync/deploy.sh`
on the clean tree. Committed in `3f0a493` and owned by `ship`, not by this
change; recorded rather than fixed, because work outside the requested update is
the defect.

## Task 5 — a target is an entry (CLOSED 2026-07-31, kernel seat)

`kernel/emit/targets/Svelte.hx` (162 lines), `Vue.hx` (180), `Web.hx` (213),
`kernel/tests/TestSvelte.hx` (21/0), `TestVue.hx` (28/0), ten new golden units,
three lines in the registry array and two `run_test` lines in the gate.

    ./kernel/verify_emit.sh    # ALL GATES PASSED — 15 units, 3 targets

`Emit.hx` and `React.hx` are byte-unchanged: nothing wrote to them this session,
and the react goldens re-emitted identical. The change is still untracked, so
`git diff` has no baseline to compare against — the standing check arrives with
the commit. The bytes as of this unit:

    7718551077f92836e883628b461bc583b7dc56c378421a72421a0f4179219f3b  kernel/emit/Emit.hx
    8483d723bbe1fecb8d332ddb4c42355a94b96c63e4ca4c07dbfe56dee114a2e7  kernel/emit/targets/React.hx

### Vue cannot use a ref, and the contract is the reason

The walk renders a cell read **once** and the same string lands in the script
and in the template. A Vue ref reads `count.value` in the script and `count` in
the template — the template unwraps it — so either position would be wrong. A
field of one `reactive` record reads the same in both, so that is the state
shape: `const state = reactive({count: 0})`, read `state.count` everywhere.
Derived cells are `computed` fields of the same record, unwrapped on read (Vue's
documented ref-unwrapping in reactive objects) and readonly, which is the
evaluator's write refusal arriving at runtime. `TestVue.uniform` asserts the
property on both halves of the file and that `.value` appears nowhere, so the
day someone "simplifies" this to refs the gate says why it was not.

### Svelte 5 runes, and what that does to the interface's own example

Task 1's comment gave the read seat as `count` / `$count` / `count.value` —
`$count` is a store read, which is Svelte 4. Runes are the current major and
emitted source is source someone owns, so a cell is `let count = $state(0)` and
the read is the bare identifier: **identical to React's**. The three seats still
earn their place, but Vue is now the only target that moves `read`, and the seat
that actually separates Svelte from React is the write — an assignment the
compiler tracks, against a setter call. `$derived` is declared with `let`, not
`const`: the rune's declaration form is `let`, and reassignment is the runtime's
refusal rather than a missing name.

### The row box is written by all three, though Svelte does not need one

React needs a per-row element to hang `key` on. `{#each}` keys the block, so
Svelte could repeat the kids directly — and then a repeater inside a flex row
would lay out differently from the same document emitted into React. Same box
tree beats idiom: all three emit `<outer><row-box>kids</row-box></outer>`, so a
document is the same page in any stack. Vue puts `v-for` on the row box itself,
which is both idiomatic and the same tree.

### Web.hx — the pack, not a base class

Svelte and Vue answer identically for identifiers, JS literal syntax, the CSS
declaration block, and every action statement; they differ at two seats, how a
cell is **read** and how one is **written**. `Web` takes those two as closures
and holds the rest, so each target file still spells all 21 interface methods
(the one-missing-case compile refusal is untouched) with the shared ones one
call long. Not inheritance: a target that needs a different `append` writes it,
and nothing silently inherits a semantic.

React predates the pack and still holds its own copy of `put`/`at`/`insert` and
`lit`. Folding it is the two closures — `read` is `ident`, `write` is
`set${Up}($v);` — and it belongs with task 8's other collapse (`Site.style`'s
`margin-inline` rule, now written in `Web.css` as well as in `React.paint` and
`Site`). Three copies of the measure rule is the count to bring to that task.

### Registry order is the picker's order

`[React, Svelte, Vue]`. Task 7's stack picker reads it and writes no list, so
this array is where a target's rank on the surface is decided.

## Task 6 — a target answers a project (CLOSED 2026-07-31, kernel seat)

`kernel/emit/targets/Next.hx` (127 lines), `kernel/tests/TestNext.hx` (81/0), one
method on the interface, one line in the registry, and the golden tree
restructured from 15 files into 20 projects holding 30 files.

    ./kernel/verify_emit.sh    # ALL GATES PASSED — 20 projects, 30 files, 4 targets

Both blockers the task inherited were cleared first: `derivedOrder`'s loop
variable is now `wait`, so `grep -ic next kernel/emit/Emit.hx` is **0** before
`next` was ever registered; and the fixture question was answered by giving the
interface the seat rather than the fixture a special case.

### The interface grew one method, and it is the only seat Next overrides

`tree(unit: String): Array<Unit>` — where the assembled unit lives, and what the
framework requires beside it. `file` says how a component is written; `tree` says
what project it is written into. React, Svelte and Vue each answer
`[{path: "App" + ext(), body: unit}]`, so `ext()` stays the one home of the
extension and the path derives from it. Next answers three units.

The alternative was a second fixture for tree-shaped targets, which puts the
knowledge of what a project is in the test rather than in the target — and task 7
(the picker) and task 8 (the served page, whose project is a page and its sheet)
would both have needed it too.

### Delegation, not `extends React`

Inheritance would hand Next the twenty-one renderings for free and take the
compile refusal with them: a constructor added to the grammar would be answered
here by a parent that never saw it. Next spells every seat as a one-line forward
to a held `React`, so it stays in the set of files that break when the grammar
grows. That is also what makes the task's own test true by construction — the
gate greps `Next.hx` for `<div`, `<span`, `<button`, `<input`, `<img`,
`useState`, `onClick` and `.map(`, and none can appear.

### What the project holds, and what it deliberately does not

`app/page.jsx` (the route: the directive, a blank line, then React's unit byte
for byte), `app/layout.jsx` (the root layout the build requires — `html`, `body`,
`{children}`, no title, because a name for the creation would be a string the
target invented), `package.json` (without it the project does not install).

- **No `next.config`** — optional, and an empty one states nothing.
- **The directive is unconditional.** A stateless document could be a server
  component, but deciding that means scanning React's output for the hook that
  makes it one — a target reading another target's strings. Client is always
  correct; the narrower case is an optimisation this target cannot see.
- **The version pin is the one underived fact in the file**: `next ^16`,
  `react`/`react-dom` ^19. An emitted project must install on the day it is
  emitted, so a major is named; the day the framework majors, that line moves.

### The stylesheet did not land here, and the pointers that said it would are fixed

Task 3's note and the gate's NOT PROVEN line both named task 6 as the tree where
the token sheet arrives. It cannot: `Site.css` is the one derivation and it needs
the token pack, which no target is handed. Threading tokens through `Target` for
one target is a contract widening task 8 undoes when the served page joins the
registry — so the sheet is task 8's, and both pointers now say so
(`React.hx` grid comment, `verify_emit.sh` NOT PROVEN). An emitted project still
renders unstyled outside Valoric; that is unchanged and now correctly attributed.

### The duplication check fired on the clean tree — the third D53 prose collision

The check went red naming `useState` in a **comment of mine** explaining why the
directive is unconditional. Same class as task 3 (`reactive` → live read) and
task 4 (`React` capitalised in a comment): the check is right and the prose
moves, never the check. Worth naming as a pattern — a substring law over a file
binds its comments, so a comment that quotes another target's output is a
collision waiting for the day that word is registered.

### The 15 existing units moved and did not change

Proven before the golden tree was replaced: every old flat file `cmp`-equal to
its new home, **15 identical, 0 drifted**. `React.hx` did change this task
(the `tree` one-liner and the corrected pointer), and the react goldens re-emit
identical, which is the property that mattered.

### Two recorded unit counts were stale, not regressed

`TestTarget` reads 13 and `TestEmit` 24, against 7 and 21 in the task-4 record.
Both loop over `Target.registry()`, so their counts track the registry: task 5's
two entries added two asserts each and the record carried the old number
forward. Nothing regressed — but a count that moves with the registry should not
be quoted in a gate record as if it were a fixed size.

### All five new checks falsified by name

| Mutation | What it printed |
|---|---|
| `Next.text` returns `"<span>"…` instead of forwarding | `FAIL: kernel/emit/targets/Next.hx writes React's '<span'` |
| the directive appended after the unit | `FAIL: counter: the route file opens with import { useState } from "react";` |
| `package.json` dropped from `tree` | `FAIL: counter: the project holds 2 files` + `no manifest` |
| `React.tree` path changed to `../App.jsx` | `FAIL: react: ../App.jsx climbs out of the project` |
| a line appended to `golden/emit/counter.next/app/layout.jsx` | `FAIL: an emitted unit drifts` + `< // drift` |

### Not mine, found in passing

`ui/Shell.hx:1311` holds `"Click an element to select it, or Insert (⌘I) to add a
new part"` — second person, instruction, past the 32-character ceiling. A Face
Law defect in the `ui/` seat (Agent A), recorded rather than fixed.
`tasks/verify_layout.sh` still prints `FAIL script name off convention:
sync/deploy.sh`, owned by `ship`, unchanged from task 4.

## Task 7 — the stack picker, derived (CLOSED 2026-07-31, ui seat)

`ui/Shell.hx` (+68 lines), `ui/tests/TestStack.hx` (44/0), two gate blocks. The
surface writes no target name: `Shell.stacks()` is `Target.registry()` read for
its names, and the chrome list, the command table, the session default and the
Publish sheet's options are four renderings of that one read.

    ./kernel/verify_emit.sh    # ALL GATES PASSED — stack picker 44/0, the mutation check green
    ./ui/verify_canvas.sh      # stack 44/0 — the gate is red on a defect that predates this unit (below)

### The picker is proven by mutating the registry, not by reading the surface

The task's test is "removing an entry removes the option with the surface file
byte-unchanged", which no in-process assertion can make: a test that reads the
registry and the surface in one run agrees with itself whatever either says. So
the gate drops the registry's **last** entry on the tree, re-runs the surface's
own printed option list, restores the file, and then reports — with a `trap` so
a failure anywhere inside still leaves the registry whole. The entry it drops is
derived from `tests.Emitted names | tail -1`, so the check does not name a
target either.

`ui/Shell.hx` is hashed before and after and compared. That the hash matches is
the weak half of the claim; that the option list came back **shorter** is the
strong half, and the two only mean something together.

### The one grep this task does NOT run

`Emit.hx`'s neutrality is a grep for each target name in the file. The same grep
over `ui/Shell.hx` cannot exist: the surface holds `case SOk(next)` and
`into(next, "insert")` — `next` is ordinary English in a shell that sequences
things, and `next` is also a registered target. Task 6 paid this once by
renaming `derivedOrder`'s loop variable to `wait`; paying it again would mean
renaming shell locals to protect a check the mutation already makes better. The
mutation check subsumes it — a surface holding a written list fails it.

### The chrome list is concatenated, not extended

`Shell.chrome` is the closed vocabulary the string asserts read. A stack name
must be in it and must not be typed into it, so it ends
`.concat([for (s in stacks()) cap(s)])`. This is a cross-module static
initialiser — `Shell.chrome` reads `kernel.emit.Target`'s module-level `reg` at
load — and it resolves correctly under both `--interp` and `--js`. Worth naming
because it is the one ordering hazard in the change; if a target's constructor
ever does work at registration, that hazard becomes real.

### Picking a stack does not rebuild the page

Every other command in `act()` ends in `buildPage()`. This one cannot: the picker
stands **inside** the Publish popover, and a rebuild destroys the popover the
choice was just made in. The act sets the value and calls `syncStack()`, the same
shape `syncHalf`/`syncRail` already use for a value whose only rendering is one
element. The select carries its own displayed value; the file count beside it
does not, which is the only thing sync has to move.

### The row shows what the pick produces

`Stack | [React ▾] | 1 file | Copy`. The count is `t.tree(Emit.app(...)).length`
computed live, so choosing Next moves it to `3 files` on screen — the pick's
effect is visible before the copy, which is what makes the control obey D44
rather than merely render. Copy writes the whole project as one text, each body
under a `// path` line, because a project is a tree and a clipboard is a string.

### Four stack commands, and why they are on the table

`React`/`Next`/`Svelte`/`Vue` are pushed into the File menu from the same
`stacks()` read, so the option, the menu item and the command are one list. This
is the device preset's exact shape (`devs()` → View menu + toolbar select) and
the reason the option can dispatch by name through `run()` instead of holding a
handler of its own.

### All three new checks falsified by name

| Mutation | What it printed |
|---|---|
| `stacks()` returns a written `["react","next","svelte","vue"]`, registry short one | `FAIL: the picker offers 4 stacks against 3 registered` |
| the `for (s in stacks())` push dropped from `table()` | `FAIL: React stands 0 times on the command table` (×4, plus the menu assert ×4) |
| `chrome`'s `.concat` removed | `FAIL: "React" is not in the chrome string set` (×4) |

The gate's own mutation block was exercised by the same F1 run: with a written
list in `stacks()`, dropping `vue` from the registry leaves the option standing,
which is the `FAIL: the picker still offers 'vue'` branch.

### The ui gate is red, and it was red before this unit

`ui/verify_canvas.sh` fails on `FAIL: chrome strings over the 32-character
ceiling: Insert a part inside this container` — `ui/Shell.hx:1416`, a Face Law
defect in the `ui/` seat (Agent A). Proven pre-existing rather than asserted:
the same gate run with `git show HEAD:ui/Shell.hx` swapped in prints the
identical failure and the identical `controls: 21, unreachable: 0`. This unit's
own line in that gate reads `stack 44/0`. Second string of this class in the
seat — task 6 recorded `ui/Shell.hx:1311` for the same reason.

## Next unit

**Task 8** — fold `kernel/eval/Site.hx` onto the registry as the `html` target,
so the tree holds one walk and not two. `Site.hx` currently carries its own node
traversal; the task is done only when `site 37/0` is unchanged and
`kernel/verify_ircore.sh` is green — a regression there is a worse outcome than
two walks, so this task **reverts rather than negotiates**.

Two debts land in it, both already pointed at task 8 on disk:

- **The stylesheet.** `Site.css` is the one derivation and it needs the token
  pack, which no target is handed. Threading tokens through `Target` for one
  target is the widening this task makes unnecessary — the served page joining
  the registry is what hands the pack over. The `NOT PROVEN` line in
  `kernel/verify_emit.sh` and the grid comment in `React.hx` both say task 8.
- **The picker gains a fifth option for free.** `html` on the registry is
  offered by the Publish sheet with no line changing in `ui/Shell.hx` — the
  mutation check in `verify_emit.sh` is the assertion that this is true, and
  task 8 is its first real exercise rather than a mutation.

Registry order is the picker's order, so where `html` is written in `Target.hx`'s
array is a face decision, not a mechanical one: it is the stack the user already
has served, so first is defensible.

Inherited question: **Q-emit-1** (holder: user, unchanged) in `tasks.md` — running
an emitted app under a browser is not a gate in this tree, so "the emitted app
runs" stays an owner review verdict over four stacks.

Inherited defect, not this change's: `ui/verify_canvas.sh` is red on
`ui/Shell.hx:1416` (`Insert a part inside this container`, 34 chars over a
32-character ceiling) and `ui/Shell.hx:1311`, both Face Law voice defects in
Agent A's seat, both proven to predate this change.

## Task 8a — the id widening (2026-07-31, PM/QA seat, attended, main)

`Target`'s eight NodeKind methods now lead with `id: NodeId`. Recorded as D125.

The reason is task 8b and nothing else: the served page writes `id="$eid"` on
every element, `TestSite` asserts on those ids six times (`id="wordmark"`, the
uniqueness check, and the `line(html, id)` helper every style assertion goes
through), and the walk was holding the id and dropping it at the interface. No
arrangement of the document recovers an identity the walk declined to pass.

Behaviour-free, and proven so rather than asserted: `verify_emit.sh` compares 20
golden projects / 30 files and all were byte-unchanged, because React, Svelte,
Vue and Next ignore the parameter. `tests.neg.NegTarget` was widened with them,
so it still fails naming `Field each` / `Field screen` — had it been left alone
it would have failed on arity and the exhaustiveness gate would have passed for
the wrong reason.

Gates this session: `kernel/verify_emit.sh` ALL GATES PASSED,
`kernel/verify_ircore.sh` ALL GATES PASSED, `TestSite 38/0` (unmoved).

## Task 8b, derived — do not re-derive this

Four mechanisms were derived while proving 8a was necessary. They are the whole
design; 8b is typing them in.

**1. The two walks consume different inputs, and that is the real gap.**
`Emit.app(a: App, t: Target)` walks a *document* and emits *source*.
`Site.html(rt: Rt, ...)` walks an *evaluated runtime* and emits a *page with
current values in it* — resolved slot text, expanded repeater rows, the shown
screen, the language pack's substitutions. A target under the Emit walk can only
produce the template. Handing `Target` the runtime is the widening that would
make `emit` a second evaluator, so the seam goes the other way:

**2. Fold the runtime back into a document first.** `Eval.fold(rt, txt): App` —
one IR→IR morphism, ~60 lines, in the evaluator because the evaluator is what
holds the state (`state = fold(ledger)`, applied one turn further). It answers a
document with no edges and no cells:

- `NText(content)` → `NText(resolved)` — `fieldSlot` → `lang.txt` → `rt.slots`,
  the exact precedence `Site.text` already holds.
- `NButton(label, act)` → `NButton(resolved, act)`, same precedence via `SLabel`.
- `NEach(src, kids)` → `NStack(DV, Within, rows)` with `Ir.scopeId` per row.
  This is an exact match, not an approximation: `Site.node`'s `NEach` arm already
  emits `flex(DV, Within)`.
- `NScreen(at, kids)` → `NStack(DV, Within, [shownKid])`, likewise exact.
- `NImg(src, alt)` → alt through the language pack.
- edges `[]`, cells `[]` — so the html target's `state`/`derive` return `""`.

**3. A link needs no interface change.** A static page renders a nav button as
`<a href="screen.html">` and needs the screen name inside `button()`, which only
receives the handler name. `Emit.node` calls `t.handler(on, action(...), row)`
*before* `t.button(..., on, ...)` — always, and for that node. So the html target
holds `Map<handlerName, screenName>`, written in `handler()` (its `set(cell, to)`
returns the screen name) and read in `button()`. Every read is preceded by its
own write in the same emission, so a registry singleton carrying the map across
documents is still byte-deterministic; stale entries are overwritten, never read.
Non-nav buttons never reach it — `Site.check` refuses them upstream.

**4. Indentation composes bottom-up.** `Site.node` indents by tree depth; the
Emit walk renders children first and hands the parent rendered strings. A
container method re-indents each child line by two spaces, which is equivalent
and exact. This is where a byte diff will land first if 8b goes red.

**What stays in `Site.hx`**: the document envelope (`html()` keeps doctype, the
`lang`/`dir`/`creation` attributes, `<title>`, `<style>`), `css`/`pack`/`themed`/
`frame`/`runtimeCss`, `refused`, `esc`, `live`/`kernelJs`/`bootstrapJs`,
`readLang`, and `check`/`routers`/`routes`. The last three are *gate* traversals
over the document, not renderings — leaving them is not a second walk. What
leaves: `node`, `firstText`, `flex`, `grid`, `style`, `scoped`, `items`,
`ordered`, `text`, `label`. `title()` becomes `Ir.firstText(folded.root.k)`, a
pure document read that belongs beside `Ir`'s other document reads.

**The envelope answers the token debt.** `file()` is handed no token pack and
must not be; the envelope keeps `css(look)` where it already is, so the `NOT
PROVEN` line about a target writing the stylesheet is answered by the served
page's own envelope, not by threading tokens through `Target`.

**Known divergence to watch.** `title()` today walks `NEach` template kids with
`item == null` and gets authored content; over a folded document it gets the
first row's resolved field text. `field` and `brand` both open with a heading
above any repeater, so the gate should not move — if it does, this is why.

**Registry order is a face call, not a mechanical one**, and it is the second
half of 8b: registering `html` gives every golden a fifth emission and the ui
picker a fifth option. Land the fold green against `TestSite 38/0` *first*, then
register and regenerate — two compiles, not one.

## Next unit

**Task 8b**, `openspec/changes/emit/tasks.md`, mechanism above. Files:
`kernel/eval/Eval.hx` (add `fold`), `kernel/emit/targets/Html.hx` (new),
`kernel/eval/Site.hx` (strip the traversal, keep the envelope), `kernel/ir/Ir.hx`
(add `firstText`), then `kernel/emit/Target.hx` (the registry line) last.
Gates: `TestSite 38/0` → `kernel/verify_ircore.sh` → `kernel/verify_emit.sh`.

Inherited unchanged: **Q-emit-1** (holder user) and the `ui/verify_canvas.sh` red
on `ui/Shell.hx:1416` / `:1311`, both Face Law voice defects in Agent A's seat and
both proven to predate this change.

## Task 8b — one walk (CLOSED 2026-07-31, kernel seat)

`kernel/eval/Eval.hx` (+`fold`, 108 lines), `kernel/emit/targets/Html.hx` (new,
183 lines), `kernel/eval/Site.hx` (−208 lines: the traversal is gone, the
envelope stands), `kernel/ir/Ir.hx` (+`firstText`), one registry line, one gate
block, five new golden projects.

    haxe --class-path kernel --main tests.TestSite --interp
    # field page: 8403 bytes, sum 550432585 — TestSite: 38 passed, 0 failed
    bash kernel/verify_ircore.sh    # ALL GATES PASSED
    bash kernel/verify_emit.sh      # ALL GATES PASSED — 25 projects, 35 files, 5 targets

`8403 bytes, sum 550432585` is the number that matters: it is byte-identical to
the pre-change run. The served page passes through `Emit.app` now and emits the
same document it emitted when it held its own walk.

The mechanism is the one derived in § "Task 8b, derived" and was implemented
without revision. Four things it did not say:

### The router is kept, not flattened

The derivation folds `NScreen(at, kids)` to `NStack(DV, Within, [shown])`. That
is exact for the shown case and wrong for the empty one: a cell naming no screen
made `Site.node` answer `""`, and a stack with no kids answers `<div></div>`.
The fold keeps `NScreen(at, [])`, and `Html.screen` answers `""` on an empty kid
list — the same page, and `check()`'s comment ("a screen with no opened kid is
refused before html() is reached") stays a statement about the gate rather than
a load-bearing assumption of the renderer.

### `runtime` is instance data, not an interface seat

A served page draws controls when the build embedded the evaluator and drops
them when it did not, which is a property of the *serving*, not of the document.
`Html` takes it (with the input values the live page starts at) in its
constructor; `Target.registry()` holds `new Html()`, so the picker's html is
always the static page and no method grew a parameter. `Site.html` constructs
its own. Two instances, one class, no flag on the walk.

### `pos` is re-issued, because rows have no fractional index

A repeater's template kids carry one `pos` each and a fold writes them once per
row, so eight rows of two kids would carry two distinct sort keys sixteen times
and the string sort would interleave them. `foldKid` re-issues `pos` as the
zero-padded index the fold placed the child at. The folded document is read,
never edited, so an ordinal is the right shape there — and it makes `Emit`'s own
`ordered()` a no-op rather than a second opinion.

### The measure rule is down to two copies, not one

Task 5 counted three (`Site.style`, `Web.css`, `React.paint`). `Site.style` is
gone — `Html.sty` calls `Web.css` — so the served page and the two script
targets that use the pack now share one line. `React.paint` still holds its own;
folding React onto `Web` is task 5's other named debt and is not this task's.
Both comments that pointed here now point there.

### Named divergence: a string-set button emits a link

`Site.navTo` asked two questions — is this a set of a string, and is the cell one
a router reads. `Target.set` is handed the cell and the value and cannot ask the
second, so `Html.set` answers the screen name for **any** `ASet(cell, VStr)`.
`kitchen.json` shows it: `<a id="put" href="x.html">` where the served page drew
nothing. Unreachable on the serving path — `Site.check` refuses that document
before `html()` — and reachable only through the picker emitting an unchecked
document. Closing it means handing the target the router set, which is a
document read on an interface that holds none; recorded rather than widened.

Same class, same cause: an **unfolded** document emitted as html renders authored
text where an edge would have written a value (`todos.html` has `<p id="task">`
empty, because the row's field read has no row). The html target is honest about
being a static page; the fold is what makes it the *current* page.

### The gate the task's own claim needed

"`Site.hx` no longer contains its own node traversal" is not provable by the
suite — both halves would agree with themselves. `verify_emit.sh` greps the
envelope for the three things a traversal cannot do without: the layout
declaration it writes (`flex-direction`), the paint it reads (`cssOf`), and the
id it scopes a row by (`scopeId`). Falsified by name: a `// flex-direction`
comment appended to `Site.hx` printed
`FAIL: kernel/eval/Site.hx walks nodes itself — it writes 'flex-direction'`.

Two more falsifications, both red-first against the clean tree:

| Mutation | What it printed |
|---|---|
| `<p id=` → `<span id=` in `Html.hx` | `field page: 8451 bytes, sum -241972791` — the served page is this target's output |
| the language-pack branch dropped from `Eval.said` | `TestSite: 36 passed, 2 failed` — `an authored string survived translation` |

The first one is worth reading twice: the bytes moved and `TestSite` still said
38/0. The suite pins the *page* by checksum and the pack by assertion, but it
never asserts the element a text node becomes. Not repaired here — it is a hole
in `TestSite`, named for whoever widens it.

### The picker's fifth option, for free

Task 8's prediction held with no line changing in `ui/Shell.hx`: the mutation
check now prints `dropping 'vue' leaves (stacks: html react next svelte) with
ui/Shell.hx byte-unchanged`. `html` is written first in the registry array —
the face call task 7 left open, decided as the stack the creation already runs
on. `TestTarget` 13→15, `TestEmit` 24→25, `TestNext` 81→85 are registry-length
reads, not new behaviour.

### The cells survive the fold, and § "Task 8b, derived" was wrong to empty them

The derivation says `edges [], cells []`. Edges must go — every slot one fed is
already a string, and a `bound` argument reaching `Html.text` would overwrite the
resolved text with an expression. Cells must **not**: `Emit.row` reads the element
type of an appended list out of the `tys` map `Emit.app` builds from `a.cells`,
and an empty list makes `tys.get(list)` null, which reaches
`throw 'gate 2 admitted append on ${Ir.tyName(ty)}'` with a null `Ty`. The runtime
`todos` page is exactly that document, so the derivation as written throws on the
one page D86 exists for.

`fold` therefore keeps every cell with its current value as `init` and `from`
nulled. It costs no bytes — `Html.state` and `Html.derive` both answer `""` — and
it is the honest shape anyway: the folded document is a document, and a document
that appends states the type it appends into.

### Byte identity, measured over the corpus rather than over one page

`TestSite`'s `8403 bytes, sum 550432585` pins one document. The whole corpus was
compared instead, against a `git worktree` of `HEAD`: all eleven `kernel/corpus`
documents × {base, dusk, violet, press} × {4 language packs} — **88 pages,
byte-identical**, run twice, once on a build without the evaluator and once with
`--resource bin/kernel.js@kernelrt`. On the runtime build the comparison is taken
up to the first `<script>`, which is the whole document body; **0 of 88 differ**.

### The runtime page grew 45,793 bytes, and it is not the fold's output

The one thing that did move. `Site` now references `Emit` and `Html`, so the
`kernel.eval.Web` js build reaches `kernel.emit.Target`, whose module-level `reg`
is `[new Html(), new React(), new Next(), new Svelte(), new Vue()]` — and the js
build runs at the default `-dce std`, which does not drop user code. Every served
runtime page therefore ships four emitters it can never call:

    bin/kernel.js   299,338 → 345,131 bytes   (+45,793, +15%)
    todos.run.html  307,350 → 353,145 bytes

Measured, not inferred: `grep -c kernel_emit_targets_React bin/kernel.js` returns
83, and line 11389 is the registry array constructed at load.

**Not repaired in this unit, deliberately.** The two fixes are `-dce full` on the
`kernel.eval.Web` build line in `kernel/verify_ircore.sh`, or moving `reg` out of
`Target.hx` into its own module. The first can silently break `Reflect`-driven
code in `Canonical`/`Ser`, and the only instrument that would catch it is a
browser — which is `Q-emit-1`'s excluded gate, so it is precisely the change that
must not be landed on an unprovable claim. The second breaks `verify_emit.sh`'s
mutation leg, which edits the array in `kernel/emit/Target.hx` by name. Both are a
unit with their own gate; this is the measurement that unit starts from.

### Not mine, found in passing

Two seats worked this task at once. `kernel/eval/Eval.hx`, `kernel/ir/Ir.hx`,
`kernel/emit/Target.hx` and `kernel/emit/targets/Html.hx` were each written by a
second process mid-session: `Eval.fold` appeared, vanished under a concurrent
write, and was re-applied; `Ir.firstText` was called by `Site.hx` before it
existed; and `kernel/emit/Target.hx` was found on disk **missing its `Vue()` row**,
left there by a `verify_emit.sh` mutation leg whose `trap` restore lost the race.
It was restored from `bin/emit/Target.bak`. Two `verify_emit.sh` runs failed on
that race alone (`FAIL: with 'vue' dropped the picker printed no option list`,
then `FAIL: emission is not stable across processes`) and were shown to be the
race and not a defect: two back-to-back emissions from a quiet tree diff clean and
match the goldens. The green runs recorded above are from an uncontended tree.

**The lesson for `tasks/tandem.md`, and it is a contract bug, not an accident.**
The split is by directory, and both seats were inside `kernel/`. A gate that
*mutates a tracked source file* and restores it under a `trap` is not safe to run
concurrently with anything, however the seats are partitioned — the mutation
window is a repo-global write, the same class as `git stash`. Either the mutation
leg copies the tree it mutates, or only one seat may hold `kernel/` at a time.

## Next unit

**Task 9**, `openspec/changes/emit/tasks.md` — `golem/Golem.hx`, a second provider
row beside Cerebras so the demo's generation leg does not rest on one key.
Registry at `Golem.hx:17`; the task adds entries and a fallback order and changes
no call path.

**Stopped before opening it: this is a fork, not a task.** `tasks/session.log`
(2026-07-31T14:30) records two golems on disk and calls their reconciliation filed
but unresolved. Measured this session rather than recalled:

    golem/         Gen.hx  Golem.hx  Score.hx  tests/  verify_golem.sh
    kernel/golem/  Golem.hx  Provider.hx  Wire.hx  run.sh

`kernel/golem/Provider.hx` is the gated registry — a **closed enum**, one branch
per provider, 11 legs in `kernel/verify_golem.sh` (gates `golem_seam` and
`golem_wire`). The task line names `golem/Golem.hx:17`, which is the other tree.

So the fork is real and both arms waste the work: writing the row where the task
says puts a second provider in the half no gate proves, and writing it where the
gate is contradicts the task line and widens a closed enum — which D108 says may
not happen beside the thing that wanted it. One reconciliation decision settles
it and it is a teacher's call, not an implementer's. Until then task 9 is not
workable, and this change is otherwise complete at 9/10.

Gate once it is settled: `bash kernel/verify_golem.sh`.

There is no task 10 in this change; 9 is the last open box.

Inherited unchanged: **Q-emit-1** (holder user), and `ui/verify_canvas.sh` red on
`ui/Shell.hx:1311` / `:1416` Face Law voice defects in Agent A's seat.

---

## Handoff 2026-07-31 (seat B, kernel/) — task 8c landed, change is 10/11

Task **8c** is written and ticked in `tasks.md` with its numbers inline. Two
things landed together because the second is what made the first safe to attempt.

**1. `kernel/verify_emit.sh` stopped mutating a tracked file.** Its mutation leg
wrote `kernel/emit/Target.hx` and restored it under a `trap`; the trap lost a race
against a concurrent session and left the file on disk missing its `Vue()` row.
The leg now writes a doctored copy of the registry module to `bin/emit/cp/` and
prepends that directory to the classpath, so Haxe resolves the cut registry from
the shadow and the tracked tree is never written. Two new variables at the top of
the script name it: `REG` (the module holding the registry array) and `SHADOW`.
`BAK` and the `trap` are gone. **`kernel/verify_emit.sh` is no longer
single-runner** — the note in `tasks/tandem.md` § "A mutating gate is repo-global"
can be closed by PM/QA.

**2. The 8b regression is repaired, structurally.** `kernel/emit/Registry.hx` is
new and holds `reg` / `registry()` / `find()`; `kernel/emit/Target.hx` declares
the interface and its three typedefs and nothing else. The mechanism the defect
rested on: a module-level array is a static initializer, so any build that loads
`kernel.emit.Target` constructs every entry, and `Site.hx` loads it to render
through the `html` entry. `-dce std` strips only the standard library, so the
served page shipped React, Next, Svelte and Vue. Split, a build pays for a target
exactly when it names one.

    bin/kernel.js   345,162 -> 318,230 bytes   (-26,932, -7.8%)
    grep -c React        83 -> 0    Svelte 18 -> 0    Vue 25 -> 0
    grep -c Emit         44 -> 44   Html   19 -> 18   (load-bearing: the walk
                                                       and the target it renders)

`-dce full` was measured, not argued, and is the wrong fix: against the pre-split
arrangement it produces a **545-byte** `kernel.js`, because `Web.init`, `Web.press`
and `Web.edit` are named only inside the `js.Syntax.code` string that assigns
`window.V`, which dead-code elimination cannot read. It deletes the runtime, and
no gate in this tree opens a browser to notice.

**Call sites moved with the module** — `kernel.emit.Target.registry|find` is now
`kernel.emit.Registry.registry|find`. Seven files in `kernel/`, and **two lines in
`ui/`** (`ui/Shell.hx:289`, `:1193`, plus `ui/tests/TestStack.hx:37`). That is a
cross-seat write and it is declared here rather than hidden: the accessor could
not move without its callers, and the alternative — renaming the `Target`
interface across eight kernel files instead — was the larger and worse diff. The
edit is an identifier repoint with no semantics; if seat A's concurrent work
clobbers it, `ui.tests.TestStack` fails loudly at compile rather than silently.

**Baseline correction, per D124.** `tasks.md` 8b and `state.json`'s `site` key both
say `site 38/0`. TestSite prints **44 passed, 0 failed** — and prints the same 44
against a shadow of the pre-split tree, so 8c did not move it and the recorded 38
was already stale when 8c opened. `kernel/tests/TestSite.hx` is unmodified against
HEAD. The served page is byte-identical across the split: `field page: 8403 bytes,
sum 550432585` on both arrangements.

**Gate watched print, exit 0**: `bash kernel/verify_emit.sh` — TestTarget 15/0,
TestEmit 25/0, TestReact 33/0, TestNext 85/0, TestSvelte 21/0, TestVue 28/0,
TestStack 54/0, 25 golden projects / 35 files byte-stable, exhaustiveness refused
by the type checker, `PASS: the envelope holds no node traversal`, and the
repaired mutation leg `PASS: dropping 'vue' leaves (stacks: html react next
svelte) with ui/Shell.hx byte-unchanged`.

**Next unit: task 9**, and it is still the fork recorded directly above this
section — `golem/Golem.hx:17` versus the gated closed enum at
`kernel/golem/Provider.hx`. Unchanged by this session and not closable by an
agent: it is a DECIDE for the teacher/user. `emit` is otherwise complete at 10/11.

Not touched, by seat rule: `tasks/state.json`, `tasks/tandem.md`, anything in
`ui/` beyond the two-line accessor repoint above, anything in `sync/`. Nothing
staged or committed.

### Correction 2026-07-31 (seat B, re-verification pass) — `site` is 38/0, not 44

The handoff above says TestSite prints 44 and calls the recorded 38 stale. That is
wrong and is retracted here. `kernel/verify_ircore.sh` runs the suite **twice**:
the `--- site ---` leg prints `TestSite: 38 passed, 0 failed`, and the
`--- runtime page ---` leg rebuilds it with `--resource bin/kernel.js@kernelrt`
and prints `TestSite: 44 passed, 0 failed` — six asserts that only exist when the
evaluator is embedded. The 44 was the second leg read as the first.

**`site` is 38/0 and has not moved across 8a, 8b or 8c**, which is exactly what
task 8b's revert-rather-than-negotiate clause binds. `tasks.md` 8c is corrected in
place; `tasks/state.json`'s `site` key is PM/QA's to reconcile, not this seat's.

Both gates watched print on a quiet tree this session, exit 0:
`kernel/verify_emit.sh` (TestTarget 15/0, TestEmit 25/0, TestReact 33/0, TestNext
85/0, TestSvelte 21/0, TestVue 28/0, TestStack 54/0, 25 projects / 35 files) and
`kernel/verify_ircore.sh` (site 38/0, runtime page 44/0). No kernel source was
written this pass — 8b was already on disk and its identifiers grep true
(`Eval.fold` 4, `Ir.firstText` 2, `Html()` in `Registry.hx` 1, and
`flex-direction|cssOf|scopeId` in `Site.hx` **0**, which is the no-second-walk
property holding).

## N-corpus5 — five archetypes, and three findings the IR could not absorb

Recorded 2026-07-31 by PM/QA from seat B's report; seat B hit its budget ceiling
and spent the remainder on gates rather than prose, which was the correct trade.
Code is green on disk; this is the record it could not write.

**Landed.** `kernel/corpus/` carries five archetypes — `board`, `feed`,
`gallery`, `menu`, `todos` — each with a provenance row in the new
`kernel/corpus/PROVENANCE.md` (49 lines), gated by a new leg in
`kernel/verify_corpus.sh` (+18) that was falsified red first: a throwaway
`zzprobe.json` printed `FAIL: no provenance row ... for: zzprobe`, then removed.
No entry cites a company, product, or template marketplace.

**Finding 1 — `board` and `todos` were the same archetype.** Blanking every
string value left byte-identical skeletons at 1107 bytes; they differed only in
ids and copy. Two archetypes that differ only in copy are one archetype, so the
gate's `5/5 representable` was really 4 structures. `board` was rebuilt as a
2-column grid over two separate list cells (1229 → 2061 bytes), which also closed
a grammar hole: `grid` had **zero** corpus coverage before this. Now `distinct
structures: 5 of 5`, verified programmatically rather than asserted.

**Finding 2 — four of five archetypes emitted to nothing.** `Emitted.DOCS` held
only `todos`; `board`, `feed`, `gallery`, `menu` were never emitted to any
target, so the byte-stability gate was false for 4 of 5 documents while reading
as though it covered the corpus. Fixed: 25 → 45 golden projects, 30 → 63 files,
all byte-stable.

**Finding 3 — the archetype list lives in three places with nothing binding
them.** `TestCorpus.docs`, `Emitted.DOCS`, and `Parity.hx:40-44` are three
renderings of one list. A sixth archetype added to two of the three makes the
gates disagree with each other. This is the "one derivation, many renderings"
law broken inside the gate layer itself, and it is a defect, not a note — the
next corpus unit should collapse the three to one derived list before adding a
sixth document.

**A gate went red mid-unit and was right to.** `verify_ircore.sh` failed on
`kernel/tests/golden/parity.txt` because `Parity.hx:40` serializes `board.json`
straight into that golden, so rebuilding the document legitimately moved it. cpp
and js still agreed byte-for-byte with each other — only the committed golden was
stale. Regenerated from the cpp binary (78 lines), then green.

**Gates, all exit 0, watched print this session.** `kernel/verify_emit.sh`
(TestTarget 15/0, TestEmit 25/0, TestReact 33/0, TestNext 85/0, TestSvelte 21/0,
TestVue 28/0, TestStack 54/0, 45 projects / 63 files byte-stable);
`kernel/verify_corpus.sh` (corpus 5/5 representable, TestNav 43/0, p99 0.001ms
within the 5ms bound, 11 documents each with a provenance row);
`kernel/verify_ircore.sh` (site 38/0 unmoved, runtime page 44/0, field page 8403
bytes sum 550432585, js byte-identical to cpp).

### Two grammar gaps this unit reached from a new direction

Neither was acted on. Both are grammar changes, so neither belongs to a corpus
seat, and widening the algebra beside the thing that wanted it is the forbidden
move.

- **A per-lane filtered board is not expressible.** A real kanban filters one
  collection by status per column, which needs `FFilter`; the corpus gate's own
  NOT PROVEN line already records that gate 2 refuses those edges because every
  slot accepts `TStr`. Two separate list cells were used instead. Same blocker as
  recorded before, reached from a new direction — which is evidence it is load
  bearing rather than incidental.
- **`AMove` cannot name a clicked row.** It takes `key: String`, a literal, while
  `ADrop` takes an `Expr` that can read the row. So a board can drop a card but
  cannot move one between lanes — dragging has no wire spelling. Closing it means
  `AMove`'s key becoming an `Expr`. Filed as a DECIDE in `tasks/state.json`.

**The IR has no provenance field and must not grow one.** That is why the
register is a sidecar with a gate leg rather than a document field: a kernel type
carrying paperwork about a creation is exactly the type shipping beside the thing
that wanted it.

---

## Task 10 / 10a (2026-07-31, seat C, batch 5) — Finding 3 closed, and a sixth archetype

**The one derived list is `tests.Parity.corpus()`** (`kernel/tests/Parity.hx`). It
reads `kernel/corpus/`, keeps `*.json`, and sorts by an explicit string
comparison — directory order is the filesystem's and differs across targets, and
cpp/js byte parity is a hard requirement, so the order is stated rather than
inherited. Four readers now render that one read:

| Reader | Was | Now |
|---|---|---|
| `tests.TestCorpus` | `["board","feed","menu","todos","gallery"]` | `Parity.corpus()` |
| `tests.Emitted` | `DOCS`, 4 goldens + 5 corpus paths | `GOLDEN.concat(Parity.corpus())` |
| `tests.Parity` | five `say('# board.json…')` lines | one loop over `corpus()` |
| `kernel/verify_corpus.sh` | already `for f in kernel/corpus/*.json` | unchanged — this was the precedent |

**Why `Parity.hx` holds the read and not `Emitted.hx`.** `Parity` is the only one
of the three that is built for JS (`verify_ircore.sh` runs it under node), and
`sys.FileSystem` does not exist on that target. `Emitted` and `TestCorpus` are
`sys`-only and cannot be referenced from a JS build at all, so the shared home had
to be the JS-safe file. The read is `#if js require('fs').readdirSync #else
sys.FileSystem.readDirectory`, the same shape `readFile` already had two lines
below it.

**A fourth hand-written constant was the thing to avoid, so the set widened
instead.** There is no disk-level way to say "these five of the eleven are
archetypes" without writing the five down again, so every `*.json` in
`kernel/corpus/` is now a corpus document and all four readers cover all of them.
That also permanently closes Finding 2 (four of five archetypes emitted to
nothing): `brand`, `cargo`, `clock`, `field`, `studio` and `tracker` had never
been emitted to any target and now carry golden projects on all five.

**The probe proof, run on the landed tree.** `cp kernel/corpus/clock.json
kernel/corpus/zzprobe.json`, then with **no source edit anywhere**:

    tests.TestCorpus     corpus: 13/13 representable — 13 passed, 0 failed
    tests.Parity         # zzprobe.json  (in the corpus-docs payload)
    tests.Emitted        zzprobe.html/index.html  zzprobe.react/App.jsx
                         zzprobe.next/app/page.jsx  (+ svelte, vue)
    verify_corpus.sh     FAIL: no provenance row in kernel/corpus/PROVENANCE.md
                         for: zzprobe

Removed after; `git status kernel/corpus/` is clean of it. The fourth line is the
D109 leg refusing an undocumented document, which is the correct answer to a probe
and the reason a real sixth archetype takes exactly two edits, both mandatory: the
document and its provenance row.

**One honest caveat on "no second edit".** `TestCorpus.want()` still carries a
per-name page count, and `stock` needed `case "stock": 2`. That is a *claim about
a document* (how many pages it renders), not a rendering of the list — a
one-screen document needs nothing, which is what the probe demonstrated. Left as
a claim deliberately: a router document whose page count nobody states would pass
by default.

### `stock` — the sixth archetype

A collection **written on one screen and read on another**. Router of two
(`at`: `list` | `add`); the `add` screen holds a draft input and an append; the
`list` screen holds the repeater over the same collection. Proven by hand before
it shipped, threading the returned `Rt`:

    press go → at=VStr(add);  edit new "Pens";  press put;  press back
    → at=VStr(list), items = [Ink/qty 4/key i0, Pens/qty 0/key i1]

Two structural claims no existing document makes: **a router and an append in the
same document** (`feed`/`menu` have the router, `todos` has the append, none has
both — so nothing proved that a press on one route changes what a different route
shows), and **a numeric field beside a string one in a repeated row** (`feed`
repeats two strings; this repeats `.name` through `id-str` and `.qty` through
`show-int`). `seq` is seeded at 1, not 0: the seeded row's key is `i0` and the
first append would otherwise mint a duplicate key, which a repeater keyed by row
key cannot survive.

Provenance: observable public convention — a stock listing with a separate intake
page. Authored here; no competitor corpus, no template marketplace, no private
data.

### `clock.json` was rewritten to canonical bytes

The widened round-trip check caught it immediately: `clock.json` parsed fine but
`Ser.serializeApp` wrote different bytes (`"v"` first and the edge keys in author
order, against the canonical sort). Same 364 bytes, same `App`, so the resource
`exe.sh`, `ui/serve.sh`, `mac/run.sh` and both `ui/` gates embed is unchanged in
meaning. This is the class of defect the three-list arrangement hid: the file was
never in any gate that reads bytes.

### Baselines moved, and by how much

| Baseline | Was | Now |
|---|---|---|
| `verify_corpus.sh` | `corpus: 5/5 representable`, 11 documents | `corpus: 12/12 representable`, 12 documents |
| `verify_emit.sh` goldens | 45 projects / 63 files | **80 projects / 112 files** |
| `kernel/tests/golden/parity.txt` | 78 lines, 5 corpus docs | 92 lines, 12 corpus docs |
| `site` | 38/0, field page 8403 bytes sum 550432585 | **unmoved** |

The emit goldens were regenerated only after reading the diff: `diff -rq` against
the previous tree reported **zero changed or removed files** and 35 additions
(7 new documents × 5 targets). `parity.txt` likewise — `diff` reported `^<` zero
times, four pure insertions. cpp and js agree byte-for-byte on the new payload.

### Gates watched print this session, exit 0

    bash kernel/verify_corpus.sh   ALL GATES PASSED
      corpus: 12/12 representable — 12 passed, 0 failed
      todos: 21/0 · TestNav: 43 passed, 0 failed
      PASS: 12 documents, each with a row in kernel/corpus/PROVENANCE.md
      PASS: p99 0.001ms within the 5ms bound

    bash kernel/verify_emit.sh     ALL GATES PASSED
      TestTarget/TestEmit/TestReact/TestNext/TestSvelte/TestVue/stack picker PASS
      PASS: every document emits the bytes kernel/tests/golden/emit holds
            (80 projects, 112 files)
      PASS: a second process emits the same bytes
      PASS: dropping 'vue' leaves (stacks: html react next svelte) with
            ui/Shell.hx byte-unchanged

    bash kernel/verify_ircore.sh   ALL GATES PASSED   (run because this unit
      moved parity.txt, which is that gate's golden and not this seat's usual
      surface: site 38/0, runtime page 44/0, field page 8403 bytes sum 550432585,
      js byte-identical to cpp, p99 0.843ms)

### Found and not fixed, named

- **One transient red.** The first `verify_emit.sh` run after the goldens landed
  printed `FAIL: an emitted unit drifts` and `FAIL: emission is not stable across
  processes`; three consecutive runs since are green and `diff -rq` is empty.
  Seat B was writing `kernel/ir/` and `kernel/eval/` at the time, which both
  emissions compile against. Recorded rather than explained away — it is the
  concurrency hazard `tandem.md` already names, not a property of the output.
- **`parity.txt` is a cross-seat surface.** This seat regenerated it because
  widening the corpus list necessarily moved it, but it is `verify_ircore.sh`'s
  golden and seat B was live in the two directories that feed it. If B's `FCount`
  work changes `Ir.apply`, the refusal/trace sections may move again and the
  golden is theirs to regenerate — the corpus section will not.
- **Not touched, by seat rule:** `kernel/ir/Ir.hx`, `kernel/eval/`,
  `kernel/tests/TestIr.hx`, `tasks/*`, `ui/*`. Task 9 was not opened — it is the
  recorded fork. Nothing staged or committed.

### Next unit

`emit` is now 12 boxes with **task 9** the only open one, and it is still the
recorded user fork (`golem/Golem.hx:17` versus the closed enum at
`kernel/golem/Provider.hx`) that no agent may close.

The corpus's own next move, if a seat wants one: a **distinctness gate**. Finding
1 (`board` and `todos` were byte-identical skeletons) was caught by hand, blanking
string values and comparing; nothing in the tree asserts it, so two archetypes can
still drift into one. Derived and cheap — blank every JSON string *value* in each
document's canonical bytes and refuse a collision — and it needs no list, so it
fits this unit's shape exactly. Not opened here: it is a new gate leg, and this
unit's budget went to the collapse and the sixth document.

## Tasks 10b + 10c (CLOSED 2026-07-31, seat D)

Two defects that survived the corpus collapse. Both were red first, by name.

### 10b — `count` compiled to a throw on every target

`Emit.lam` grouped `FCount` with the three payload λs. `Ir.apply` computes it,
`Ir.fns`/`readFn`/`fnName` all carry the wire word, and the golem grammar teaches
it — so the editor pulsed a `count` correctly and the same document crashed the
moment it was served or exported. `Emit.expr` routes every `XFn` through `lam`, so
this was all five targets, not one.

The vacuity was the real defect: **no corpus document held a `count`**, so nothing
in the tree ever walked that branch. `stock.json` gained the derived cell
`{"from":{"fn":"count","of":{"cell":"items"}},"id":"n","ty":"int"}` and a `tally`
text at `pos a8` fed by `{"dst":"tally","fn":"show-int","slot":"text","src":"n"}` —
an item tally beside a listing, which is what the archetype is for. Now the
goldens carry it and the five targets are actually proven.

RED, watched:

    haxe -cp kernel --run tests.Emitted bin/red1
    kernel/emit/Emit.hx:260: Uncaught exception gate 2 admitted count into an emitted expression
    kernel/emit/Emit.hx:209: Called from here
    kernel/emit/Emit.hx:30:  Called from here

Fix is one case beside `FReadInt` — `case FCount: '$of.length';` — plus the
comment above `lam`, which asserted no parsed document can hold one and had been
false since `Ir.apply(FCount, VList(_, items))` landed.

What it compiles to, per target (from the regenerated goldens):

| target | emitted |
|---|---|
| react | `const n = items.length;` |
| next | `const n = items.length;` |
| svelte | `let n = $derived(items.length);` |
| vue | `n: computed(() => state.items.length),` + `computed` joins the import |
| html | no expression — the served page emits authored markup (`<p id="tally"></p>`) and the embedded kernel runtime evaluates the cell through `Ir.apply`. Consistent with `name`/`qty` in the same document, which are also edge-fed and also emit empty. |

`tests.TestReact.tally` names the claim so the next reader does not have to read a
golden diff to find it: `const n = items.length;` and `{String(n)}` present.

Goldens moved, and the shape was read before regenerating: **pure additions on
four of five** (one `const`/`let`/computed line and one `<span>` line each; html
gains only the `<p id="tally">` row), plus **one changed line** —
`stock.vue/App.vue:2` `import { reactive }` → `import { computed, reactive }`.
`kernel/tests/golden/parity.txt` moved by exactly one line, the `stock.json`
serialization. Baselines held: 80 projects / 112 files, `corpus: 12/12
representable`, 12 provenance rows, page 8403 bytes sum 550432585, `TestIr` 213/0.

### 10c — the fourth rendering of the corpus list

`TestMorph.corpusGolden` hand-wrote ten names and was therefore already wrong
(the directory holds twelve: `clock` and `stock` were silently unmorphed), and
line 222's `if (!sys.FileSystem.exists(path)) continue;` made that drift silent
**by construction** — the same class of defect the collapse was written to end,
sitting one file outside it.

RED, watched, stated as the defect itself:

    FAIL: every corpus document is morphed, got 10 of 12
    FAIL: the corpus survival records match the golden
    27 passed, 2 failed

It now walks `Parity.corpus()`, has no exists-guard, and a `PRefusal` asserts by
name instead of `continue`-ing — a corpus document that cannot be morphed turns
the gate red.

The morph golden moved from 90 pairs (10×9) to 132 (12×11): 42 new rows for
`clock` and `stock`, plus **18 changed rows, all `board` pairs** — `gone` and
`added` 3→4. That half was **already red before this seat opened**: `board.json`
was restructured out of seat (cells `cards` → `open`,`done`, 3→4) and nobody
regenerated `morph.txt`. The second `FAIL` in the red text above is that
pre-existing drift, not the repoint.

### Found and not fixed, named

- **`kernel/verify_morph.sh` fails one leg, in `ui/`, at HEAD**:
  `FAIL: ui/Hist.hx morph carries a body of its own again`. `Hist.morph`
  (`ui/Hist.hx:90`) calls `Eval.init` and re-walks the cells instead of
  delegating to `Morph.remount`, which the gate at `verify_morph.sh:30` refuses.
  `git diff ui/Hist.hx` is empty, so this is committed, not a working-tree edit.
  `ui/` is seat A's — untouched here. Every other leg of that gate is green,
  `TestMorph` 29/0 included.
- **`TestSite` reads 40/0 static and 46/0 runtime**, not the 38/44 this seat was
  handed as a baseline. Neither number is this seat's: `TestSite` names its
  documents one by one and reaches no corpus document this unit touched. It moved
  under the seat working `kernel/eval/Site.hx`.
- **Not touched, by seat rule:** `ui/*`, `kernel/ir/Ir.hx`, `kernel/eval/`,
  `kernel/tests/TestIr.hx`, `tasks/*`. Task 9 stays the recorded fork. Nothing
  staged or committed.

### Next unit

`emit` is 14 boxes with **task 9** still the only open one, still the user fork.
The distinctness gate named in the previous section is still unopened and still
the cheapest corpus work. `ui/Hist.hx`'s morph regression belongs to whoever holds
`ui/` next and is a one-line delegation.

## N-corpus16 — act-zero breadth, batch 7 seat C (2026-07-31)

**The derivation ran first, and it changed what was authored.** At 14 documents,
**every one of the eight `NodeKind` constructors and every one of the seven
`ActionData` constructors already appeared at least once** — the check batch 6
used (`move` and `patch` at zero) now returns an empty set at that grain. So the
same mechanical question was asked one level down, over the payload space the
constructors carry: operators, λs, column counts, space ranks, path steps,
expression shapes. That is where the holes were.

**Uncovered before this unit (zero of 14 documents):**

| Constructor | What had never been proven against bytes on disk |
|---|---|
| `XLit` (`"lit"`) | a literal inside a derived cell — every `from` in the corpus was a cell read or a λ |
| `XBin` × `BAdd BSub BMul BDiv BMod` (`"op"`) | **all five operators.** The IR's whole arithmetic surface was uncovered |
| `FReadInt` | the only λ in `Ir.fns` at zero — the one path from a typed str into arithmetic |
| `Cols.C4`, `Cols.C6` | half the closed column set |
| `SpaceRank.GroupPad`, `SpaceRank.Page` | two of seven ranks |
| `Step.PKey` | a write addressed to a *named* item. Only `PRow`+`PField` were covered, so every corpus write resolved from the pressed row and no target's key-addressed patch had ever emitted |

**Two documents cover the whole set, and nothing is left at zero.**

- **`cart`** — the order line. Quantity typed as text (`typed`) is read into a
  number (`read-int`), multiplied by a unit price (`*`), offset against a
  free-shipping threshold (`-` with a literal) and a flat charge (`+` with a
  literal); a fixed option set is toggled by written key (`PKey`) rather than by
  pressed row. Carries `cols:4` and `gap:page`. Provenance: observable convention
  — the invoice/order line-item structure. Authored here.
- **`split`** — one amount divided across a party, with the part that will not
  divide named rather than hidden: `share = amount / heads` and
  `odd = amount % heads` derived from the same two cells, a six-up preset row
  that rewrites the amount, a control that changes the divisor. Carries `cols:6`
  and `gap:group-pad`. Provenance: observable convention — the even split and its
  remainder rule. Authored here.

Neither is a fill-in-the-blanks template: `cart`'s parts are a typed quantity, a
derived chain and a named-key option set; `split`'s are two cells and the two
halves of one division. The values are the user's; the parts are the claim.

**Gate output watched print (not claimed):**

```
kernel/verify_corpus.sh   EXIT=0   corpus: 16/16 representable, 16 passed 0 failed
                                   PASS: 16 documents, each with a row in PROVENANCE.md
kernel/verify_emit.sh     EXIT=0   100 projects / 140 files (was 90 / 126), byte-stable
kernel/verify_morph.sh    EXIT=0   golden/morph.txt 182 -> 240 rows
kernel/verify_ircore.sh   EXIT=0   cpp matches golden, js byte-identical to cpp
```

**Red first, and it was a pure addition.** `kernel/verify_emit.sh` opened
**exit 1** with `Only in bin/emit/a:` for the ten new project directories and
**nothing else** — no existing emitted unit drifted. Same shape on the other two:
`golden/parity.txt` diffed `15a16,17` and `29a32,33`, two insertions and zero
changed lines; the 182 pre-existing `morph.txt` rows are byte-identical after
regeneration (`diff` of the non-`cart`/`split` rows against the old file is
empty). A new document therefore costs the goldens exactly its own rows, which is
the property that makes growing the corpus cheap.

**Three goldens move when one document lands, and only one gate says so.** The
contract named `verify_emit.sh`; `verify_ircore.sh` (`golden/parity.txt`) and
`verify_morph.sh` (`golden/morph.txt`) also pin corpus bytes and both opened red.
All three regenerate through their own script paths — `tests.Emitted` into the
golden dir, the compiled `Parity` binary's own output, and `TestMorph`'s
write-then-re-run. Nothing was hand-edited. A seat adding a corpus document
should expect all three, not one.

`kernel/tests/Parity.hx` needed **no edit**: `Parity.corpus()` reads the
directory, so two files dropped in reached the round trip, the emitter, the
morph matrix and the parity payload with no list touched anywhere. That is the
"one derivation, many renderings" collapse landed at batch 5 paying out.

**`site` untouched.** `field page: 8403 bytes, sum 550432585` before and after —
seat B's `TestSite` pin did not move and no `site*` golden needed regenerating.

**Left open, not patched:** `Ir.tys` names only the scalar types and the corpus
still has no document whose *edge* carries a collection λ (`FProject`, `FSort`,
`FFilter` have no wire form and gate 2 refuses them into a slot) — that is the
`data` 7.4/7.5 type-ladder decision, unchanged by this unit and not improvised
around here.

## Task 10d — the Q27 residue, three collection λs (CLOSED 2026-08-01, seat C)

**Objective.** A document whose derived cell carries a filter, a sort or a
projection serves and evaluates on every entry in `Registry.registry()`, by
2026-08-01. Before this unit it threw on all five.

| | before | after |
|---|---|---|
| `tests.TestEmit` | 25/0 | **33/0** |
| `tests.TestReact` | 35/0 | **41/0** |
| `tests.TestNext` | 85/0 | 85/0 |
| `tests.TestSvelte` | 21/0 | 21/0 |
| `tests.TestVue` | 28/0 | 28/0 |
| `tests.TestTarget` | 15/0 | 15/0 |
| `verify_emit.sh` legs | 14 | **15** |
| `verify_emit.sh` PASS lines | 18 | **19** |
| emitted goldens | 120 projects, 168 files | 120 projects, 168 files |
| `verify_emit.sh` | exit 0 | exit 0 |
| `verify_ircore.sh` | ALL GATES PASSED | ALL GATES PASSED |

**No target needed work.** Four of the five targets are not touched by this unit
and the fifth is not either: the three renderings compose from the seats the
interface already carries (`lit`/`read`/`field`), which is what the seats were
put there for. `Target.hx` is byte-unchanged, `targets/` is byte-unchanged. The
served page's entry emits no expression at all — it embeds the evaluator — so it
inherits the fix by not needing it.

**No new kernel type.** D108 held: `NodeKind`, `ActionData` and `Fn` are
untouched, `Ir.hx` is byte-unchanged, and nothing was added because a target
wanted it. The unit is one branch in `expr`, one branch in `reads`, two
renderings in `lam`, and two functions.

### The three renderings

- **project** — `<of>.map(function (_v) { return _v["<field>"]; })`. One output
  per input, source order kept.
- **sort** — `Ir.sortItems` projected into JS: the list is mapped to
  `[index, item]` seats, sorted by a comparator that ranks by constructor first
  (absent 0, bool 1, int 2, str 3, list 4, record 5 — `Ir.valRank`, read off the
  erased JS value with `typeof`/`Array.isArray`), then by value inside the rank,
  then by the authored index, and mapped back. No two seats ever compare 0, so
  the permutation is a function of the data and not of the host's `Array.sort`
  stability — the property Q27 stopped on, now held on the emit side as well as
  the eval side. `map` before `sort` also means the source array is never sorted
  in place, which matters where the source is a reactive proxy.
- **filter** — `Ir.keepItems`: the operand is evaluated once and passed as an
  argument, an absent field never matches, and equality is `Ir.eqVal`'s
  structural one. `===` alone would be reference identity on a record and would
  answer an empty list for every composite field — a creation that looks built
  and is silently wrong, which is worse than the throw it replaced.

### A filter is rendered by `expr`, not by `lam`

`Ir.eval` special-cases `XFn(FFilter(p), src)` because a predicate is the one λ
payload that is itself an expression; `Ir.apply`, which sees only a value, throws
for it. The walk now mirrors that division exactly: `expr` renders the filter in
the caller's environment, and `lam`'s `FFilter` branch keeps a throw carrying
`Ir.apply`'s own wording (`into a slot`). That branch is reachable only from
`slots()` — the edge path — where a list cannot stand, so it stays dead by the
grammar rather than by an accident of spelling.

### `Emit.reads` was missing the predicate's cells

Found while building the falsifier, not from the task text. `Ir.exprCells`
includes `p.to`'s cells because a predicate reads cells too; `Emit.reads` did
not, so the topological pass that orders derived cells could emit a filter above
the declaration of the value its predicate reads. The falsifier document puts
`hot` above `pick` in the cell list for exactly this reason.

### Ablations — six mutations, six reds, each naming its own law

Run on a shadow classpath (`--class-path <copy> --class-path kernel`), so the
tracked file was never written:

| mutation | result |
|---|---|
| `reads` drops the predicate's cells | `FAIL: a filter was declared above the value its predicate reads` (TestEmit 32/1) |
| `dir` ignored, always ascending | `FAIL: up and down emitted the same comparator` (TestReact 40/1) |
| tie-break `_x[0] - _y[0]` → `0` | `FAIL: the sort breaks no tie by authored index` (TestReact 40/1) |
| field written as `.name` not `["name"]` | `FAIL: a field name that is no identifier was written as a member` (TestReact 40/1) |
| `expr`'s filter branch removed | uncaught throw, TestEmit does not finish |
| `lam`'s project rendering → throw | uncaught throw, TestEmit does not finish |

The last two are the pre-change state and are the red-first proof: before the
unit, `Emit.app` threw `gate 2 admitted filter into an emitted expression` at
`Emit.hx:266`, reached from `app`'s derive loop at line 30. The fifth mutation is
now a permanent leg of `verify_emit.sh` — `a collection cell reaches no throw` —
in the same shadow-classpath shape the registry leg already uses.

### Negative results

- **`kernel/verify_ircore.sh` now prints a NOT PROVEN paragraph that is false.**
  It states `Emit.lam throws for FProject, FSort and FFilter` and calls it the
  Q27 residue. That is exactly what this unit closed. The file is outside this
  seat's write set and was deliberately not edited; it is a record reporting
  fiction (D69: a derived number is a claim, and so is a gate string) and it
  should be cut by whoever owns that gate. `DOCS/DECISIONS.md` Q27's final
  sentence — "Needs an `emit` unit" — is closed by this task and also outside the
  write set.
- **The projection cannot answer a field type's zero.** `Ir.apply` falls back to
  `zero(t)` when a record omits the projected field; the walk does not carry the
  operand's type at `lam`, so the emitted access is a bare subscript. It is total
  in practice — an appended row is written whole in the element type's field
  order and a literal record writes every key, so an emitted record never omits a
  declared field — but it is a divergence from `Ir.apply` and not a proof.
  Threading types through `expr` is the act that would close it, and it is a
  larger change than this unit.
- **The emitted collection JS has still never been executed.** Q-emit-1 stands
  unchanged: no toolchain in the tree runs emitted output, so every claim here is
  a claim about the source text. The comparator and the deep equality are the two
  places that would most benefit from a run, and they are the two that a text
  assertion covers least.
- **A leg that could not be made to go red.** None: every assertion added has a
  mutation above it. The `projection reordered its source` assertion is the
  weakest — it is a `.sort(` absence check and would survive a wrong `map`.

---

## Seat C, 2026-08-01 — the emit golden namespace is flat while the corpus read is two-level

**Objective (dated).** Filed 2026-08-01 by PM/QA (README item 7, `tasks/state.json`):
`kernel/tests/Emitted.hx`'s `stem()` took the **basename**, so
`kernel/corpus/sect/hero.json` wrote `kernel/tests/golden/emit/hero.react` with
the `sect/` prefix dropped. No collision existed today, but a future top-level
`hero.json` would make two documents write one project directory — the second
overwriting the first with nothing thrown — and `diff -r` would then compare a
tree that is silently one document short. A gate passing on output that was
never produced. Closed before the 2026-08-02 demo, because a fifth section
(`sect/hours`) landed the same session and widened the surface.

**The change.** `stem()` only, in `kernel/tests/Emitted.hx`:

```haxe
static function stem(path: String): String {
  var dot = path.lastIndexOf(".");
  return StringTools.replace(path.substring(0, dot), "/", "_");
}
```

The whole path, extension dropped, `/` → `_`. A path is injective, so the stem
made from it is — no rule, no exception, and it stays true of a corpus level
nobody has added yet. **No document was renamed** and no corpus file was touched
by this unit. Rejected alternatives: prefixing only documents in a subdirectory
(reintroduces the hazard between the two source roots — a corpus `counter.json`
would still collide with `kernel/tests/golden/counter.json`), and last-two-path-
segments (true today, not total).

### Deltas

| Measure | Before | After |
|---|---|---|
| `kernel/tests/golden/emit` project names | `board.react`, `hero.react`, … | `kernel_corpus_board.react`, `kernel_corpus_sect_hero.react`, … |
| `kernel/tests/golden/emit` projects | 125 | 125 (all renamed, none added or lost) |
| `kernel/tests/golden/emit` files | 175 | 175 |
| `kernel/tests/Emitted.hx` `stem()` lines | 3 | 2 |

Content is byte-identical throughout; only directory names changed. No other
file in the tree references an individual golden directory name (grepped:
`golden/emit` appears only in `kernel/verify_emit.sh` as the tree root, plus
prose in `README.md`, `tasks/state.json` and NOTES).

### Ablation (red-first, and the red was watched)

Two documents, distinct content, colliding basenames —
`bin/emit/redcorpus/hero.json` and `bin/emit/redcorpus/sect/hero.json` — fed to a
scratch copy of the fixture (`tests.EmittedRed`, built by `sed` from the tracked
file into a scratchpad classpath; the tracked file was never doctored on disk,
and no corpus file was written).

| `stem()` | Documents in | Projects out | `diff -r` of two runs |
|---|---|---|---|
| basename (old) | 2 | **5** — one document silently overwritten, nothing thrown | **passes** — the silent pass, reproduced |
| full path (new) | 2 | **10** — `bin_emit_redcorpus_hero.*` and `bin_emit_redcorpus_sect_hero.*` | n/a, no collision |

Scratch corpus, scratch fixture and scratch output directories all deleted.

### Gate results

| Gate | Exit | Note |
|---|---|---|
| `kernel/verify_emit.sh` | 0 | `every document emits the bytes kernel/tests/golden/emit holds (125 projects, 175 files)`; `a second process emits the same bytes` |
| `kernel/verify_corpus.sh` | 0 | |
| `kernel/verify_ircore.sh` | 0 | `js is byte-identical to cpp` |

Root `verify.sh` was **not** run.

### Negative result

- **The obvious red-proof route did not work and was abandoned rather than
  forced.** The first attempt shadowed `tests.Parity` on a classpath searched
  before `kernel/` (the pattern `kernel/verify_emit.sh`'s registry leg uses) to
  redirect `Parity.DIR` at a scratch corpus. The shadow compiled and the doctored
  constant was present in the shadow file, but the run still read the real
  `kernel/corpus` — 125 projects, not the expected 30. Same-module-name shadowing
  of `tests.Parity` from `tests.Emitted` does not resolve to the shadow the way
  the registry leg's does; the cause was not chased. The proof was rebuilt around
  a **differently named** class (`tests.EmittedRed`), which has no resolution
  ambiguity. Anyone extending the registry-leg shadowing trick to `tests.Parity`
  should expect it to fail silently.

### Downstream, reported and NOT edited

`golem/Golem.hx:263` derives its shot list from `tests.Parity.corpus()`, so
`sect/hours` becomes a fifth shot with no edit to `golem/`. `golem/` is owned by
nobody this batch and was not touched.

- `Golem.sectPaths()`: **4 → 5** paths.
- `golem/tests/TestGolem.hx` `sections()` has two `for (p in paths)` loops (one
  round-trip assert, one "the request carries the shot verbatim"), so the suite
  gains **2** assertions: **128 → 130 passed / 0 failed** expected. Derived from
  the source, **not run** — `golem/` gates were deliberately left alone.
- `golem/verify_golem.sh` leg count is unchanged (its section legs are greps for
  a hand-written path literal, not counts).
