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
