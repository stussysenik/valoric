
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

## 2026-07-30 — 8.x + 9.x closed: golem seam and editor gate (agent D)

**Two extensions to the repair seam, no new modules.** `Repair.hx` grew
`tryProposal` and `readModel` — the golem entry and read paths. Both are
typed against the existing Serial/Parse interface, tested through
`TestRepair.hx` (24/0, was 17/0), and compile-gated against direct `Ledger`
calls.

- **8.1** — single-mutation-path compile test in `ui/verify_canvas.sh`:
  `Ledger.commit`, `Ledger.state`, `Ops.applyOp` all sealed in `ui/Hist.hx`.
- **8.2** — `Repair.tryProposal(bytes, propose)`: bounded parse-with-repair
  loop with 2-attempt budget, refusal trail. `golemRefused` test: off-scale
  bytes → 3 refusals, 2 proposer calls, `Ledger.state` unchanged.
- **8.3** — `Repair.readModel(app)`: canonical JSON snapshot. `snapshotRead`
  test: bytes equal serialized app, mutation of returned bytes leaves app
  unchanged.
- **9.1/9.2/9.3** — `verify_editor.sh` already existed (wired into verify.sh).
  Added NOT PROVEN lines for multi-touch, text-projection, non-scripted input,
  non-Chromium engines. 7 NOT PROVEN lines total.

Gate output (`bash openspec/changes/editor/verify_editor.sh`):
```
--- golem seam: single write path ---
PASS: Ledger.commit is sealed in Hist.hx (the history seam)
PASS: Ledger.state is sealed in Hist.hx
PASS: Ops.applyOp is sealed in Hist.hx

=== NOT PROVEN gates ===
NOT PROVEN: a live golem provider (Cerebras, network IO) — Repair.hx
            tryProposal and readModel are typed and tested (kernel gate
            24/0), but no provider module exists (golem proposal, OQ1).
NOT PROVEN: latency harness (<100ms p95) — the 500-step thesis-bearing
            falsifier is task 10.x.
NOT PROVEN: multi-touch gestures — the pointer model is single-touch;
            two-finger pan/zoom is not implemented.
NOT PROVEN: text-projection round-trip — the document has no text view;
            typed input on the stage is exercised by the Edit field path
            only, not by canvas text entry.
NOT PROVEN: non-scripted input — the served verdicts drive the page
            through scripted pointer dispatch, not through real OS
            events or accessibility actions.
NOT PROVEN: non-Chromium engines — the served page is validated in
            Chromium (DevTools protocol); Safari and Firefox layout and
            font metrics are not measured.
NOT PROVEN: visual quality of the editor surface — the served page is
            the user's instrument.

ALL GATES PASSED
```

Kernel gate: `24 passed, 0 failed` (repair). Canvas gate: ALL GATES PASSED
(single-mutation-path: PASS, eval matches golden: PASS).

Next: editor 10.x — the falsifier gate. The thesis-bearing wall.

## 2026-07-30 — 7.x closed: the refusal surface (agent C)

The two open items were named rather than smuggled by the session before this
one; both are now closed, and neither needed a face judgement to do it.

- **7.1** — `#note.bad` takes `--semantic-refusal-soft` as background. The
  strip keeps its padding in both states, so telling a refusal costs its
  neighbours no pixels (D68 rule 1). The served verdict `hush` reads the
  paint back with `getComputedStyle` and compares it to `Tok.color(CRefuseSoft)`
  — the token file, so a literal fails. `Shell.hush()` takes the sentence away
  when the next step lands, and nothing else does.
- **7.2** — the drop path discarded a refused document in silence: `fill()`,
  `return`, no sentence and no record. A hand reads that as a landed gesture.
  It now says `nothing here can hold it` through the one `say` seam, so the
  refusal is corpus data like every other. `TestEdit.rests` holds the whole
  invariant across both refusals the document model can express: bytes,
  version count, op count, and the box every part is drawn at.

**The spec's scenario is not representable.** 7.2 names *resize below
minimum*; no node in the IR carries a coordinate, so there is nothing to
resize and a coordinate gate could not be made to go red. The two refusals
substituted for it — a drop no stack receives, and a value off a closed scale
— are the whole of what the document model can decline today. Recorded here
rather than patched around in code.

Red/green, three legs:
- dropping `classList.add("bad")` → served verdict `hush: no`
- dropping `hush()` from `into` → served verdict `hush: no`
- dropping the sentence from the drop guard → gate FAIL naming the line:
  `ui/Shell.hx:621: refused document discarded without a sentence`

Gates: `ui/verify_canvas.sh` ALL GATES PASSED (edit 156/0 was 150/0, first
render 87.8ms, 18 verdicts including the new `hush`), and
`openspec/changes/editor/verify_editor.sh` ALL GATES PASSED with four new
assertions (no modal, no sentence carrying "error", every refused edit reaches
the strip, one writer for the reject record) and one new NOT PROVEN line.

Next: editor 10.x — the falsifier gate. The thesis-bearing wall.

## 2026-07-30 — 10.x closed: THE FALSIFIER GATE did not trigger (agent A)

**The wall held with a 23× margin.** Falsifier #5 asked whether hand-editing
the IR can reach confirmed feedback under 100ms at p95. Measured p95 is
**4.3ms** over 499 steps on a 53-node canvas.

Machine note: Apple Silicon macOS 25.3.0, Google Chrome headless (new
headless), release JS build (`-D editharness`, no `-debug`), no CPU or network
throttling, `--window-size=1440,900`, desktop preset (1440x900 scene), fresh
user-data-dir per run.

Harness output, verbatim:

```
{"kinds":{"drag":4.5,"prop":3,"refusal":1.9,"resize":2.8},"max":16,"missed":1,"n":499,"nodes":53,"p50":2.7,"p95":4.3,"plan":1504780809,"stalls":0}
PASS: input→feedback p95=4.3ms < 100ms over 499 steps
PASS: the falsifier did not trigger — the workbench thesis stands
```

### What the number is a measurement of

`L_i` is the input that COMMITS the edit to the frame that submitted the
result: `Shell.painted` fires last inside the drawing frame, so the clock stops
on feedback rather than on the call that asked for it. Picking a part, opening a
panel and moving the pointer are the hand's other acts and stand outside the
window — a drag is timed from its release, which is the leg carrying
`Edit.drop` + `Doc.morph` + `Eval.init` + the ledger step + a full re-project
+ submit. That is the worst leg of the gesture, chosen deliberately.

### Three findings that changed the instrument's design

- **`--virtual-time-budget` is wrong for this gate, and right for every other
  one.** Measured empirically: virtual time does not compress executing work
  (300ms of busy-wait reads as 300ms), but it DOES skip the idle gap before the
  next frame — which is part of what a hand waits for. So this leg runs on a
  real clock. Every other gate's flag stays as it was.
- **The real clock costs the run its driver.** `--dump-dom` prints at the load
  event and exits, which is long before step 500 (proven: an async rAF page
  dumps `notdone`). Console capture is unavailable in this Chrome build
  (`--enable-logging=stderr --v=1` yields no CONSOLE lines). So the harness
  reports by requesting a URL and the server's own access log is the
  transcript; `ui/tests/Falsifier.hx` reads that line back and owns the exit
  code. No CDP, no driver, no third language.
- **A synthetic pointer CAN take capture — the prior NOT PROVEN line was
  wrong.** `new PointerEvent(..., {pointerId: 1})` captures cleanly; a
  `MouseEvent` dispatched as `pointerdown` throws `NotFoundError` because its
  `pointerId` is undefined. The selftest's existing `clear()` uses a MouseEvent
  and only survives because a miss never reaches the capture call. That line is
  corrected in `verify_editor.sh`: the drop refusal is still NOT PROVEN, but
  because the harness's own drops are legal ones, not because capture is
  impossible.

### Named rather than smuggled

- **`resize` is a word on the closed size scale, not a corner drag.** No node in
  the IR carries a coordinate — the same gap editor 7.2 names — so the 150
  resize steps commit `Measure`/`Size` through the inspector. Stated in the
  harness source and here; the mix and the count are otherwise exactly the
  falsifier's.
- **`missed: 1`.** One of the 500 steps found no target and was counted rather
  than retried (a drag whose part and target stack shared a centre). It is
  reported in the JSON, so `n=499` is visible in the number itself.
- **The `?steps=` knob** shortens the session for proving the plumbing. It
  cannot launder a gate run: `n` is always reported, and the gate never passes
  it.
- **Determinism is a claim until it is compared**, so the report carries
  `plan` — a checksum of the seeded 500-step script. The same number on another
  machine is the same session.
