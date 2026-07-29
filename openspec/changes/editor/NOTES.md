
## 2026-07-27 — 1.1–1.5 closed: the fractional index algebra

1.1/1.3/1.4/1.5 were already in the tree (`ChildEntry` in `Ir.hx`, `Ser`
sorts kids by pos, `Parse.child` reads id/pos/k, fixtures carry pos) and are
proven by `tests.TestSer` (pos byte-asserted in golden output), `tests.TestParse`
(round-trip), and the green `verify_ircore.sh`. 1.2 adds `Ir.mid`/`Ir.spread`
with `tests.TestIr.fractional` (red first: `Class<Ir> has no field mid`).

Three readings the spec's scenarios force, chosen and recorded:

1. **Arithmetic is base 62, not base 64.** The canonical kid sort is byte
   order (`Reflect.compare` in `Ser`, and every consumer). Bytes and the
   spec's digit set `[0-9A-Za-z$_]` agree on `[0-9A-Za-z]` but not on `$`
   (0x24, sorts before `0`) or `_` (0x5F, sorts before `a`). Emitting them
   breaks `a < mid(a,b) < b` under byte sort — observed in the first spread
   implementation. `$` and `_` stay in the charset, are never emitted, and
   the algebra runs base 62 so the two orders never disagree.
2. **Same-width midpoint, no digit extension between occupied positions.**
   The rebalance scenario (`"a"`,`"b"` → rebalance) only holds if `mid` does
   not extend length when digits are adjacent — `mid("a","b")` is the floor
   average `"a"`, an endpoint, the caller's signal to `spread`. Length grows
   only at the edges (append `+"5"`, prepend halve).
3. **Prepend is numeric floor of b/2** at b's width (`mid("","aG") == "I8"`),
   the spec's primary clause; the "(first digit halved)" gloss matches it
   whenever the remaining digits are zero.

`spread(n)` yields n evenly spaced two-digit positions (space 3844); tested
for ascent, room between neighbours, and room at both edges up to n=40.
Limit: rebalance is the caller's move — no IR mutation helper exists yet;
the N-Set-patch scenario lands with the edit loop (task 6.1).

## 2026-07-27 — 5.2/5.3 closed: the value path, not the structural path

`ui/Hist.hx` is the seam between the running document and the ledger.
`Doc.snap`/`Doc.restore` move cell values across it; `Doc.step` records one
`Op` and one `Version` per runtime move; `Doc.undo` applies `Ops.invert` and
moves the head to its parent; `Doc.redo` walks back down the branch the undo
left. `Shell.into` is the only place `rt` advances, and the gate greps for a
second one.

Three limits, named so they are not mistaken for done:

1. **Cell values only.** The ledger records what the document *holds*, never
   what it *is*. Editing structure — the App JSON through `Ops.applyOp` — is
   task 6.1 and is untouched. Undo after a structural edit does not exist
   because structural edits do not exist.
2. **No coalescing.** Every runtime move is its own version, so a second of
   Play writes ~60. The coalescing law (same writer, same path, gap <12ms)
   folds these, and it runs over the *event* stream, which task 5.1 wires.
   Until then history is honest and noisy, not wrong.
3. **Linear ledger reads.** `version()` and `op()` scan; undo is O(versions).
   Right-sized for the documents that exist. If the harness (10.1) measures a
   cost here, that is the constraint that licenses an index — not before.

## 5.1 closed 2026-07-29 — a drag commits, and what a drop can mean

The live-review defect ("the visual builder is really hard to drag") was two
defects, and the second was not the one the task text predicted.

1. **A drag committed nothing.** `onpointerup` set `dragNode = null` and
   refilled; `px/py` were read only by `Project.overlay`, a preview. The node
   returned to where it started every time — a live D44 violation.
2. **A drag needed two gestures.** `onpointerdown` began a drag only when
   `st.sel == id`, so the first press only selected.

**The wall was the ledger, not the pointer.** `Doc.snap` recorded *cell values
only* — by its own comment. The history seam was a runtime-value ledger, so a
structural edit had nothing to patch: no op could exist for a move no matter
how the pointer behaved. `snap` now carries the document as its canonical
bytes beside the cells, `diff` emits one `app` Set patch before the value
patches, and `restore` parses the document back before writing values into it.

**What a drop can mean is fixed by the IR, not by taste.** No node carries a
coordinate — children hang off a stack in fractional-index order — so a
free-form drag to arbitrary pixels is *unsayable*, the same class of finding as
the unsayable live count recorded against `data`. The only thing a release can
say is which stack holds the part now and where among its siblings. One rule
covers both readings: the innermost stack under the pointer receives it, which
is a reorder when that stack is the old parent and a reparent when it is not.
`ui/Edit.hx` is that rule, pure and DOM-free; the position comes from `Ir.mid`,
and exhaustion falls back to `Ir.spread` — the case `mid` already hands its
caller.

**Press moved to release.** With a drag starting on first press, a press had to
be read on release: a pointer that never moved is a press, one that moved is a
move. Selftests call `tap()` directly, so no verdict changed.

**Morph law (6.3), partly.** `Doc.morph` re-inits the edited document and
writes back every cell it still declares at the same type, so a counter at
seven stays at seven across a move. Falsified: nulling the type lookup fails
`the cell still stands at seven after the move`. 6.3 stays **open** — it also
requires a property edit, and 4.x is not built.

Red/green, all three mechanisms falsified by name and restored:
- app patch removed → `a drag is one op` / `one version` / `can be taken back`
  / `redo puts the move back` (4 fails — the pre-existing defect exactly: a
  drag records zero ops)
- `rank(sibs, 0)` → `the part stands where it was let go` / `the order actually
  changed`
- type lookup nulled → `the cell still stands at seven after the move`

Gate: `ui/verify_canvas.sh` ALL GATES PASSED — tokens 85/0, projection 303/0,
workspace 2018/0, history 33/0, **edit 22/0** (new), first render 37.6 ms.

### Open, named rather than smuggled

- **A cell removed by a structural edit loses its runtime value on undo.**
  `diff` patches only cells present in the *after* snapshot, so a vanished
  cell's value is not in the inverse. Unreachable today — no gesture adds or
  removes a cell — and it becomes reachable the moment 4.x property edits or
  Insert-as-command land. Fix belongs with whichever lands first.
- **The document is patched whole**, one `Set` of its canonical bytes, not
  per-path. Correct and reversible; O(document) per structural step. The
  falsifier harness (10.1) is what would license a finer patch, not taste.
- **Drag has no threshold.** One lattice unit of movement makes a press a move.
  A real pointer with hand tremor may move a part when a press was meant; that
  is a live-review judgement, not a unit-test one.

## 4.1 + 4.3 — the inspector's fields commit (2026-07-29, student)

**The defect was already on screen.** `inspect()` rendered a `<select>` for
every enum row and an `<input>` for every string row, and neither carried a
handler — a visible control that does nothing, which D44 forbids. The gates had
already been relaxed to tolerate the controls (`audit.py` reads `<span|input|
select class="pv">`, `shows()` reads a select's value), so nothing was failing.
The rendering half of 4.1 existed; the acting half did not.

**One vocabulary, not two that resemble each other.** `Say.rows` names the rows
and `Edit.prop` answers those names, and `fields()` drives the test from
`Say.rows` itself: every row Say offers as a field must be settable, every row
it shows as a value must refuse, and a field told exactly what it already holds
must leave the bytes alone. That last assert is what proves the two agree on
*values*, not just on names — and it went red on the first run: `Say` marked an
edge-fed Label's Text read-only while `Edit` accepted it. `Edit.fed` closes it:
a slot an edge writes is not the node's to be told, because the next pulse
would put the cell's value back over anything committed.

**Two derivations collapsed.** The Gap row's option list was a hand-written
array of the seven rank words; it now reads `Ir.ranks` through `Ir.rankName`.

**Clipping was a live defect.** An editable row carried `clip(...)`, so a value
past the 32-character chrome ceiling would have committed its own ellipsis. An
editable Text row now carries the authored string whole; the ceiling is a law
about chrome, and a field holds the creation's content.

**The write path is the one every move uses:** `Edit.prop` (pure) → `Doc.morph`
(runtime state carried over the new document) → `into` (one op, one version).
A refused value writes nothing and `fill()` puts the field back to what the
document still says.

**Drag threshold (the live-review judgement handed back by 5.1).** A press
became a move on one lattice unit of drift. `Edit.moved` is that rule, measured
from the press point rather than from the last frame, so a hand that crosses a
boundary and back is still a press; the ghost is withheld until it is crossed.
Below one unit the drop lands where the part already stands, so reading it as a
press loses nothing the document could have said.

Red/green, every mechanism falsified by name and restored:
- `deep` returning the kind it was given → `the part wears the whole word it
  was told`
- an editable Text row clipped → `the part wears the whole word it was told`
- the `fed` guard removed → `a value is not a field: Label Text`
- the threshold set to one pixel → `a tremor across is a press` / `a tremor up`
- the `onchange` handler removed → served verdict `told: no`, gate exits 1

Gate: `ui/verify_canvas.sh` ALL GATES PASSED — tokens 85/0, projection 303/0,
workspace 2018/0, history 33/0, **edit 54/0** (was 22/0), first render 50.7 ms,
all selftest verdicts ok including the new `told`.

### Open, named rather than smuggled

- **4.2's event stream is not built.** The *op* law it asserts is proven (one
  op per commit, inverse restores byte-identically) because the commit fires on
  `change` — Enter or blur — and keystrokes never touch the ledger. The
  per-keystroke `key`/`mark`/`struct` events and the `reject` event of 4.3 need
  the event path, which is 6.1 and 7.3. The task stays open with that written
  on it rather than ticked on the strength of the half that is done.
- **No integer property exists**, so 4.1's stepper renders nowhere. `gap` is a
  closed enum, not an integer; the spec's "out-of-range integer" scenario is
  covered by the enum's off-scale refusal. Building a stepper for no property
  would be chrome for a future.
- **6.3 is closer but still open**: the counter survives a property edit
  (`the cell still stands at seven after the relabel`), but its survival across
  undo/redo of that edit is not asserted.

## 6.1 + 4.2 + 7.3 — the event path (2026-07-29, student, attended)

**What was missing was the corpus, not the loop.** Every other link in the
chain 6.1 names already ran — pointer → `Edit`/`Eval` → `Hist.Doc.step` → op →
version → dirty → rAF → project → submit. What no surface did was record the
*acts*: a keystroke that never committed, the press that opened a gesture, and
above all a refusal, which by construction leaves no version and so left no
trace anywhere. Three tasks were held open by that one absence.

`ui/Log.hx` is the corpus. In memory, because `kernel.events.Events` writes a
file and the browser has no hand for one; the array is exposed whole so the
project store persists it later as it stands. The clock is injected — the
kernel groups acts by a 12 ms window, so a test that cannot say when a
keystroke landed cannot prove anything about a run of them.

Five seams in `Shell.hx`, one per kind:
- `Pointer` in `tap` — the hand landed, whether or not the document moved.
- `Mark` at canvas pointer-down — the press that opens a gesture closes the
  coalescing group before it.
- `Key` on the field's `oninput`, carrying the value on either side of the
  keystroke, so the run reads back as the one patch it was.
- `Struct` in `into`, **only when the head advanced**, at the path the op
  patched — the acts and the ledger name the same place.
- `Reject` in `say`, which now takes the `Refusal` rather than its rendering:
  the strip gets the sentence, the corpus gets the path the sentence only says.

**The strict grep stayed strict.** `Log.ops()` returned `Array<Op>` and tripped
`a history collection exists outside the ledger` — correctly, as written. The
fix was to delete the method, not widen the gate: coalescing is the kernel's
derivation and is called there (`Ops.coalesce(Log.all())`), so no op collection
exists in `ui/` at all.

**The check found a real defect in itself.** `keys` first read `at=7` against
`vs=5` — one version too many. Re-selecting the part to read the field back
clicks a layers row, and a layers row is a `tap`, and a tap on a pressable part
*presses it*. The panel is now read where it stands (`inked`), and the refusal
half measures its own version delta. A check that drives the surface has to
know which of its own moves are acts.

Red/green: dropping the before-value from `emit` → `the inverse carries the
value the first keystroke found`; the `onchange`-only path (no `oninput`) →
served verdict `keys: no`.

Gate: `ui/verify_canvas.sh` ALL GATES PASSED — new `corpus` test 17/0, new
served verdict `keys: ok`, first render inside the bound.

### Open, named rather than smuggled

- **7.1 is not ticked.** The strip carries the refusal sentence in the refusal
  crayon as *text colour*; the spec says `bg-refusal` background. That is a
  face judgement, so it waits on a live review rather than on a gate.
- **7.2 is not ticked.** Its scenario is *resize below minimum*, and no node in
  the IR carries a coordinate — there is nothing to resize. The half the
  document model can express (an off-scale property refuses, no version
  advances, a reject is recorded) is now proven by `keys`.
- **The 12 ms window is a real constraint, stated rather than hidden.** A
  person types slower than that, so a run of keystrokes coalesces into several
  ops, not one. This costs nothing today because keystrokes never reach the
  ledger — the commit does, on Enter or blur, as one step. `TestLog.paused`
  asserts the window rather than pretending it is wider.
