# summon — NOTES

## Seat A report — 2026-07-31, batch 5 (ui/) — 4.3, 5.1, 5.2 landed

**`ui/verify_canvas.sh` EXIT 0, 27 PASS, zero FAIL, ALL GATES PASSED
(first render 20.7 ms). `ui/verify_editor.sh` EXIT 0, 9 PASS, ALL GATES
PASSED (p95 4.7 ms over 499 steps, plan checksum 1504780809).**
The generation loop now closes inside the editor: a proposal is asked for,
its wait stands in the strip as a value, its candidate stands beside two
controls, and accepting it moves the ledger under the golem's name.

### The shape of the unit: the code was here, the gate was not

`Shell.strip()`, `keep()`, `drop()` and `seam()` were already on disk when this
seat opened (uncommitted, from a prior batch — `git show HEAD:ui/Shell.hx |
grep -c 'function strip()\|function keep()\|function drop()'` returns 0). None
of them was gated, so under D124 none of them was proven. Two verdicts now
prove them from the served page — `wait` (4.3) and `bid` (5.1) — with the
geometry half dumped as `data-swas`/`data-snow` and compared **in the audit**,
never believed in the page. Both rows are in `Audit.VERDICTS`; the FAIL text
names the law, not the id.

### The one clause that was genuinely missing

5.1 says "a document step during `BHold` discards the proposal". It did not:
`into()`'s comment explicitly left a standing proposal alone. It now clears
`BHold` after a step that moved the head. The accept path clears the phase
*before* it steps, so this never takes the proposal it is landing — that
ordering is load-bearing and is why the line sits after `Log.emit(Struct, …)`
rather than before it.

### Red first, by name (every one watched print)

| Doctored | Printed |
|---|---|
| verdicts added to `Audit.VERDICTS` before their producer | `selftest wait: —`, `selftest bid: —`, `FAIL: the proposal wait left no chrome geometry dump` |
| `waited()` drops its tenths (`golem 1s`) | `selftest wait: no`, every other verdict `ok` |
| `data-snow` drifted one byte (`.bar:…,24;` → `…,25;`) | `FAIL: a chrome region moved for the proposal wait: .bar` while the page's own boolean read `ok` |
| `data-swas` emptied | `FAIL: the proposal wait left no chrome geometry dump` |
| `into(next, "golem", Writer.Golem)` → `into(next, "golem")` | `selftest bid: no` (the `Struct` event comes back `Human`) |
| `Log.emit(Reject, seam())` deleted from `drop()` | `selftest bid: no` |
| the stale-discard line deleted from `into()` | `selftest bid: no` |
| `Ledger.commit`/`Ops.applyOp` planted in `ui/Log.hx` | `FAIL: Ledger.commit called outside the history seam: ui/Log.hx` (+ the `Ops.applyOp` twin) |

### Two things a later seat should know

1. **`Shell.cmd(box, word)`** is new: a control taken by the word it carries.
   It was first written as `named(box, word)` and would not compile —
   `Shell.named()` already exists as the insert-list predicate. D53's
   name-collision law, inside one module, caught by the compiler in one run.
2. **The verdict block must sit before `selfTest`'s trailing `run("Insert")`.**
   Placed after it, the clicks and chords close the insert popover the audit's
   static leg reads, and the gate prints `FAIL: the insert verb offers no
   parts` — a failure with nothing to do with the verdict that caused it.

### Concurrent-writer hazard, fourth confirmed instance — measured, not inferred

A sibling seat held `ui/Shell.hx` and `ui/tests/Audit.hx` for this entire unit
(the "nine vacuous verdicts" dispatch — two batch-5 tables both name a seat A
on `ui/`). Observed directly: `ui/Shell.hx` grew 2854 → 2920 lines between two
reads of this session with no edit of ours in between; a `waited()`
falsification run came back with **every** verdict `—` and 30 FAILs, which was
not the plant — reverting it and re-running printed zero FAILs, so that run had
compiled the sibling's mid-flight tree. **A falsification run on a shared tree
can report the other seat's half-written state as your own red.** The rule that
saved this unit: after every plant, revert, re-run, and require that only the
targeted verdict moved. The cheaper rule, for the next batch: the sibling
seat's own falsifier copies `ui/` to a temp tree and doctors the copy — do that
instead of doctoring tracked files.

### Not proven by this unit

- `say`/`hush` for a **golem fault** on the served page. The `hush` verdict
  covers a grammar refusal through the inspector; a provider fault reaching the
  strip is unit-proven only (`TestBid`, taped wire). Closing it needs a served
  page whose relay answers a fault, and the ask's continuation rebuilds the
  page after `selfTest` — the same recorded fork as 4.2's Enter-submit witness.
- The user's live review of the strip standing with `Accept`/`Reject` on it
  (Face Law) — always NOT PROVEN by the gate. **What to look at:** the Golem
  button on the Design toolbar, then the strip along the bottom while an answer
  is in flight and once a candidate stands.

**Next unit: task 6** (`## 6. Record`) — the change's own record legs. Nothing
in 4 or 5 is left open.

## Seat A report — 2026-07-31, batch 5 (ui/) — the nine vacuous verdicts, 4.2b

The nine `put(<id>, true)` claims named in § NOT PROVEN are gone. Two became
real measurements; seven were deleted with everything that read them. Nothing
is left reading `ok` on a constant.

### Became real

**`run`** — the law's four halves are now four readings. The registry has
carried `{name: "Reset", key: "", menu: "Edit"}` since before this unit and
**had no rendering at all**: no toolbar control on any page, so the only way
to reach it was a menu the web build does not draw. A `Reset` control now
stands on the Logic toolbar (`ctl cmd rst`, with its `glyph` row, beside the
`Insert`-on-Design and `Play`-on-Motion pattern the comment there already
described). The verdict presses it, reads the base value **off a reset**
rather than off a literal, taps the counter twice, presses it again, and
asserts: the running value is back at the base, `hist.versions` grew by
exactly one for the step, `Ser.serializeApp(rt.app)` is byte-identical, and
`.top .rst` is absent on Design and on Motion.

**`marg`** — three readings, all on the served page:
`getComputedStyle(.center)` padding on four sides equals `Tok.margin("page")`;
the stage's inset from that region is at least the edge **on the axes where
the stage fits inside it**; and every `.pane .rows` pads less than the page
edge (D40's dense-inside/generous-at-the-edge, as a number). The axis
condition is not a hedge — measured, the desktop frame is 1444px inside a
~1000px region and the phone frame is 812px tall inside a ~700px one, so a
scrolled edge is not a margin and the reading says so instead of pretending.
The verdict is measured at the phone preset (the axis that fits) and the
desktop preset is put back.

### Deleted, and why each

- **`pal`** — the ⌘K palette **does not exist**. `.pal` CSS sits in
  `ui/index.html:113` with no producer; `grep -n '⌘K\|cmdk' ui/Shell.hx`
  returns nothing. The law was describing a feature, not gating one. Its
  `Audit.VERDICTS` row is deleted with the claim. **Recommended next unit**:
  it is genuinely small — `.pal` is drawn, `Shell.table()` is the registry,
  `popover()` is the block, `run(name)` is the dispatch — and D38 names it as
  law. Building it re-earns the row.
- **`time`** — the timeline **does not exist**. `ui/Shell.hx` appends
  `el("div", "timeline")` and puts nothing in it; `Project.tracks(rt)` is
  `return []`; `Project.ruler()` is written but called by nobody. Row deleted
  with the claim.
- **`share`, `bound`, `zero`, `gutt`, `play`** — deleted with their
  `ui/index.html` spans. **No `Audit.VERDICTS` row ever read any of them**, so
  they were claims nothing even checked: `put` wrote `ok` into a hidden span
  and no reader existed. The stale `undo` span that 4.2a orphaned went with
  them.

### Red first, by name — shadow trees only, never a tracked file

The falsifier copies `ui/` to a temp tree, symlinks `kernel`/`ds`, doctors the
**copy**, builds and serves from there. The repo-global mutation hazard is
avoided by construction.

| Doctored in the shadow | Printed |
|---|---|
| `case "Reset"` → `into(rt, "reset")` (inert) | `selftest run: no` + the FAIL naming the law |
| `if (st.page == PLogic)` → `if (true)` around the control | `selftest run: no` + `toolbar controls carry no icon: Reset` |
| `.center { padding: var(--space-inline) }` | `selftest marg: no` + `the centre stage is not padded by the page margin token` |
| `:root { --wb-margin-page: 16px }`, rule text untouched | `selftest marg: no` **while the static CSS leg stayed green** |

The last row is the argument for the verdict existing at all: the audit's
static check greps that `.center` names `--wb-margin-page`; only the computed
reading catches the token resolving to the wrong number.

### Gate output, watched printing this session

    bash ui/verify_canvas.sh  ->  EXIT 0, 27 PASS, zero FAIL, ALL GATES PASSED
                                  selftest run: ok · selftest marg: ok
                                  first render 11.4 ms (within the 100 ms bound)
    bash ui/verify_editor.sh  ->  EXIT 0, 9 PASS, ALL GATES PASSED
                                  p95 4.6ms over 499 steps, plan checksum 1504780809

One editor run in between printed **EXIT 1, 4 FAIL** — `Ledger.commit` /
`Ops.applyOp` called outside the history seam in `ui/Log.hx`, plus "the harness
build did not compile". `ui/Log.hx` was mid-write by the sibling seat at that
minute (22:07:45) and greps to zero for both identifiers a minute later; the
re-run above is green. This seat never wrote `ui/Log.hx`. Recorded because a
gate record captured in that window would have been fiction.

### Found, not fixed — named precisely

1. **`place` and `pick` are the mirror defect: real measurements nobody
   reads.** `put("place", made)` and `put("pick", got)` compute honestly (a
   palette row growing the document by one node with a version; a press inside
   a graph rect taking that part and the inspector and strip naming it) and
   write to `ui/index.html` spans that **no `Audit.VERDICTS` row reads**. Two
   rows would gate them. Not written this unit only because `ui/tests/Audit.hx`
   was under concurrent write by a sibling seat (below) and the collision would
   have been in that exact array.
2. **The static dump only ever sees the Design toolbar.** The audit's
   "toolbar controls carry an icon" leg runs on the final dump, which
   `selfTest` leaves on Design — so `Play` (Motion) has no `glyph` row and
   nothing catches it. Found because the shadow falsification that drew
   `Reset` on every page made the leg fire. `Reset` got its glyph; `Play` still
   has none.
3. **`ui/Shell.hx` and `ui/tests/Audit.hx` were being written by a sibling
   session throughout this unit** — the recorded hazard, third confirmed
   instance. `Audit.VERDICTS` gained `wait` and `bid` rows (4.3/5.1) at 22:02
   while this seat held the file; at 22:03 `ui/Shell.hx` did not compile
   (`Duplicate class field declaration : ui.Shell.named`, plus three
   `Too many arguments`) from that seat's in-flight `named(box, word)` helper
   colliding with the existing `named()` verdict predicate — D53's
   substring/name-collision law biting inside one module again. It compiled
   again a minute later. **`selftest wait` is red and is theirs, not this
   seat's**: the `wait` reader landed before its producer, the same
   reader-without-producer shape that cost an earlier batch three fictional
   gate records.

## Seat A report — 2026-07-31, batch 4 (ui/) — canvas gate GREEN, 4.2a + 4.2 landed

**`ui/verify_canvas.sh` EXIT 0, 27 PASS, zero FAIL, ALL GATES PASSED.
`ui/verify_editor.sh` EXIT 0, 9 PASS, ALL GATES PASSED (falsifier #5:
p95 4.7ms over 499 steps, plan checksum 1504780809 — the recorded baseline).**

### The seven FAILs, one owner at a time (red first, each by name from the PM/QA baseline run this session)

1. **`a history collection exists outside the ledger`** — gate defect, fixed in
   `ui/verify_canvas.sh`: the leg greps the bare word `stack` and tripped on
   `St.stack` (the emit-target registry name, `ui/Shell.hx:75`). The leg now
   greps the undo concept — `undos|redos|snapshots|undoStack|redoStack|
   snapshotStack|Array<Rt>|Array<Snapshot>|Array<Undo>|Array<Redo>` — so a
   planted undo collection still fails it and the emit field no longer does.
2. **`eval drifts from ui/tests/golden/frame.txt`** — stale fixture; read and
   understood before blessing: (a) a new `surface-raised` hairline-stroked
   bezel rect per frame section (a foreign projection change — the place
   batch's bezel work), (b) three inspector row renames `Rule Ink` → `Tint`
   (the parametric rename). `bin/frame_eval.txt` == the committed golden
   byte-for-byte (45710 bytes); js == eval == cpp held in the same run. A
   sibling session had already regenerated the fixture by the time this seat
   got to it; the diff above is the read the dispatch demanded.
3. **The insert-list pair** — the audit reader drifted from the markup: it
   scanned `<div class="prow">` while the page emits `<button class="prow
   cat">`. The reader now scans the button rows (`ui/tests/Audit.hx:411`).
   GREEN: `insert: Column, Row, Label, Button, Field, Each, Image, Grid,
   Screens` — 9 parts against `sayable()`.
4. **`centre stage is not padded by the page margin token`** — `.center`
   bound to `--wb-margin-page` (was `--wb-gutter`) in `ui/index.html`.
5. **`the publish popover carries its three rows`** — the self-test counted 3
   rows; the popover genuinely carries four since the stack picker (Target)
   landed. The verdict now reads the rows **by name**
   (`View|Target|Remix|App`), and the VERDICTS law text says so. The count
   could not have drifted on a fifth row.
6. **`navigation … and undo returns the prior screen`** — 4.2a (below).
7. **The DOM-audit bundle leg** — the container for 2–6; green with them.
   One more gate defect surfaced under it: the slowrender leg ran the **main**
   audit, which never reads the first-render value — it was being rejected for
   an unrelated reason, then accepted when this seat fixed that reason. The
   leg now runs `Audit fr` on the slow dump (`162.9 ms (OVER the 100 ms
   bound)`, exit 1) and the main leg also reads `fr` (22.5 ms), so "first
   render inside the bound" is no longer a claim the gate does not read.

### 4.2a — undo as a named command (LANDED, ticked)

- `Shell.table`: `{name: "Undo", key: "z", menu: "Edit"}` and
  `{name: "Redo", key: "⌘⇧z", menu: "Edit"}` — menu item, palette row and
  chords are three renderings of these rows. The `⌘⇧` prefix is the
  platform's third chord convention (bare = ⌘, `⇧` = shift alone, `⌘⇧` =
  both), handled in `key()`; a `⇧z` would have fired redo while typing `Z`.
- The acts walk the ledger itself: `Hist.Doc.undoable/undo` + `Doc.restore`
  → `into(next, "undo")`. The seam's `step()` finds the restored state
  byte-identical to the ledger's head, so **nothing new is recorded** — no
  version, no event — and the `rt =` seam stays at its two assignments.
  A selection the walk removed falls back to the document's root (the step
  took the node; the hand goes to what still stands) — without this the
  final dump had zero marked rows and the audit failed by name
  (`the selection is not one marked row: 0 marked`).
- `put("undo", true)` and `put("chord", true)` are deleted — D124 claims.
  `nav` now really proves the undo half through `run("Undo")`; the new real
  `chord` verdict dispatches the chords as a hand would: ⌘1/⌘2/⌘3 walk the
  three pages, an insert commits one version, ⌘Z returns the pre-edit bytes
  (ledger version count unmoved — undo records nothing), ⌘⇧Z re-lands them.
- **Red first, by name**: a shadow build with `undo()` inert printed
  `selftest nav: no` and `selftest chord: no` while the geometry half stayed
  byte-identical — the undo leg is the load-bearing one, exactly as the
  dispatch said. Green: `selftest nav: ok`, `selftest chord: ok`.
- `TestShell` chord-uniqueness holds (keys `z` and `⌘⇧z` are unique);
  `chrome` set gained `Undo`/`Redo`.

### 4.2 — the golem field's own D68 leg (LANDED, ticked)

The verdict exists now (`selftest gol`), the span in `ui/index.html`, and the
audit compares `data-gwas`/`data-gnow` byte-wise — `golem round trip:
byte-identical (10 regions)`. The verdict proves `aria-label Golem`, no
placeholder, focus on open, Escape closes through the page's own key path.
Red by name on doctored dumps: emptied `data-gwas` → `FAIL: the golem field
left no chrome geometry dump`; verdict forced to `no` → the self-test FAIL by
its law text.

**FORK (teacher/user, confidence 0.8 on the recommendation): "Enter submits
and closes" has no served-page witness.** The ask's wire completes only on an
event-loop turn — after `selfTest` returns — and the continuation's
unconditional `buildPage()` then destroys the insert popover the audit's
static leg requires in the dump (measured: `pop ins: 0` with the Enter test
in, `1` without). The submit path itself is unit-proven (TestBid 47/0, taped
wire) and the field's Enter handler is three lines of wiring to `fire()`.
Options: (a) accept the unit-level proof (recommended — the field's Enter
handler is grep-able and `fire` is proven), (b) restructure the gate so the
insert reading does not require the popover at dump (weakening risk — D93),
(c) a "reopen on next frame" flag in the loop (test machinery in production
code — rejected). Recorded, not resolved, so 4.3's `BWait` strip leg can
build on the same wire without re-deriving this.

### verify_editor.sh was red on arrival; two repairs (in-seat, both recorded)

1. **The one-writer leg** expected exactly one `Log.emit(Reject` (Shell.say).
   summon 5.1's `drop()` is the person's Reject verdict and writes the second
   one — the leg was stale, not the code. The leg now names its two declared
   writers (say: a refused edit; drop: the golem verdict) and still refuses a
   third. 5.1's gate should reference this.
2. **The falsifier was structurally dead: the merge `c639b1e` dropped the
   harness wiring** — `#if editharness HarnessEdit.run(t0)` was in
   `c4cf0c3:ui/Main.hx` and gone at HEAD, and `Shell.painted`/`Shell.probe`
   went with it (the harness build compiled because the unreachable module is
   never type-checked). The gate waited 180s for a report that could never
   come. Repaired: the wiring restored in `ui/Main.hx`, `painted` +
   `probe()` restored in `ui/Shell.hx` under `#if editharness` (zero residue
   in the release bundle, grep-checked), the hook fired last inside the dirty
   frame. The full session ran: **p95 4.7ms over 499 steps, plan checksum
   1504780809 — identical to the 2026-07-30 record** (`editor_falsifier`).
   Gate records written between `c639b1e` and this repair that claim the
   falsifier ran are fiction of the same class PM/QA found in `sync/`.

### Concurrency notes (tandem hazard, still live)

A sibling session was editing the same three files during this unit
(`ui/verify_canvas.sh` 15:13, `ui/tests/golden/frame.txt` 15:14,
`ui/tests/Audit.hx` 15:15): the history-grep fix, the golden regeneration and
the insert-reader fix arrived from it; this seat verified each (red by name
from its own baseline, green in its own gate runs) rather than re-editing.
The popover and golem verdicts were also on disk when this seat opened them —
the audit's `data-gwas`/`data-gnow` reader and the `gol` law text existed,
the writer (`dumped`) and the span did not. Two orphaned `python3 -m
http.server` processes on the review port 8011 were killed mid-session
(PPID 1, same pattern PM/QA closed at dispatch; "a stale server is not a
review").

### Next unit

**4.3** (the strip: `BWait` → `golem <n.d>s` per frame, `BHold` → value +
Accept/Reject dispatching) — the `strip()`/`kept()` machinery is already in
`ui/Shell.hx`; it owes the served leg named in its Gate line, which needs the
relay or a taped wire reachable from the served page. Then 5.1 (accept/reject
ledger assertions) — whose `drop()` already forced the verify_editor.sh
one-writer repair above. Task 6.1 (fold the relay into the Q-golem-2 sitting)
is PM/QA's record.

## Task 6.1 — the relay folded into the Q-golem-2 sitting (batch 14, seat C, 2026-08-01)

The sitting text in `tasks/state.json` (parked DEVICE) now carries the relay's
full shape, written into the entry itself rather than beside it, so the user
decides with the whole picture in one read:

- **What the relay does:** `sync/Http.hx` routes `POST /v0/golem` (+ `OPTIONS`
  with the loopback-origin allow headers); `sync/Valoricd.hx` `handleGolem`
  relays the body verbatim upstream via an injectable `Wire` (default
  `Wires.live(key)`, `key` from `GOLEM_KEY` at startup, Valoricd.hx:99),
  answers the upstream body verbatim, and never puts the key into a served
  byte — the page posts with no `Authorization` header of its own. Without
  `GOLEM_KEY` it answers the `Golem.answer` error shape naming the unset
  variable; a non-loopback `Origin` answers 403 before any upstream call.
- **Where it lives:** `sync/Http.hx` (route table + `route()`), `sync/Valoricd.hx`
  (`handleGolem`), gated by `sync/verify_ship.sh` legs (summon 2.1/2.2).
- **What a served page with a key needs to close it:** one act — serve one
  page under a daemon that holds `GOLEM_KEY`, submit one ask through
  `POST /v0/golem` (the field's `plead` → `Wires.relay("/v0/golem")` path in
  `ui/Shell.hx`), and read the strip: a proposal in `BHold` or the kernel's
  refusal. That one served round trip is the relay's live proof; the sys run
  (`GOLEM_KEY=… bash kernel/golem/run.sh`) still answers the model-pin
  question alone.

Nothing was unparked, nothing implemented — the fold is the sitting text
itself. The gate legs (2.1, 2.2) are already green in `sync/verify_ship.sh`
(36 PASS / 0 FAIL this session).

## Design answers (teacher, 2026-07-31), with confidence

1. **Key seam: the daemon relays (0.85).** A page cannot hold a secret in
   shipped bytes, the provider's CORS policy is not ours, and `valoricd` is
   already the hosted seam the $40 tier is (canon 21/22) — so the key lives in
   the daemon's environment and the face speaks to `/v0/golem`. Verbatim body
   relay both ways keeps `Golem.answer` the single response parser. The
   alternative (per-user key typed into the page, direct XHR to Cerebras) was
   rejected: it fails on CORS at the provider, and it puts the secret in page
   memory of a surface whose bytes are served.
2. **Prompt-vs-chrome boundary (0.9).** The law binds what the product prints,
   never what the person types — the prompt has the same standing as text
   inside a creation. Chrome around the field: `Golem` (noun), `Accept`/
   `Reject` (commands), strip values. No placeholder: a placeholder is a chrome
   string that instructs.
3. **Pending under D44/D68 (0.8).** Waiting is a true value — `golem 1.2s` in
   the strip's existing gesture region (`#note`), rewritten in place; no
   region's box moves. Faults render through `say()` with the existing
   `golem/cerebras/<fault>` path; Q-golem-1 untouched.
4. **Undo (0.95).** Accept = `Doc.morph` → `into()` → one `Op` with inverse
   patches → existing `walk()`. Zero new undo code; the spec's scenario proves
   pre-accept bytes return under `edit.undo`.
5. **Provenance (0.9).** `Writer {Human, Golem, Import}` and
   `EventKind {…, Accept, Reject}` already exist; `Ops.coalesce` already
   closes an op on writer change. The only code change is `Log.emit` growing
   an optional writer (it hardcodes `Human` today). Accept/Reject events carry
   writer `Human` — the verdict is the person's; the `Struct` op event carries
   `Golem` — the authorship is the golem's.

## Named limits

- **N1 — the relay serializes the daemon.** `valoricd` handles one connection
  at a time (`sync/Valoricd.hx:51-55`); a provider call takes seconds, during
  which the daemon serves nothing else. Acceptable for one person on loopback;
  a hosted relay needs the concurrency `ship` already defers.
- **N2 — the no-key answer wears the provider's error shape.** Chosen so one
  parser reads both sides of the relay; it is a declared fault channel, not a
  fabricated transcript, and the message names `GOLEM_KEY`. If this reads as
  too clever, the alternative is a `Fault` branch for relay-config — which
  widens a closed enum and touches Q-golem-1's territory.
- **N3 — origin check is a courtesy fence, not auth.** Loopback bind plus a
  loopback-`Origin` check stops a drive-by web page from burning quota; it is
  not an account model. DNS-rebinding-grade hostility is out of scope with
  public hosting itself.
- **N4 — grammar refusals and human rejections share `EventKind.Reject`.**
  Distinguished by the `p` prefix (`golem/` vs a document path). No schema
  widening; if the corpus later needs them typed apart, that is an events
  decision, not a surface one.
- **N5 — a proposal is judged blind in v0.** The strip presents that a
  proposal stands, not what it looks like; artboard preview belongs to the
  designer-process change (D49, gated on its scholar pass — deliberately not
  cited by any requirement here).
- **N6 — the two-target fault-name divergence stands.** Sys names a completed
  non-2xx `Net`, js reads the body and may name it `Quota` (archive N/Q-golem-3
  finding). The relay does not close it and no gate leg may.

## Open questions

- **Q-summon-1 (2026-07-31, user).** `cmd+g` collides with the macOS
  find-again convention. Nothing in Valoric binds ⌘G today and the keymap is
  data (one row in `binds`), so the cost of a veto is one line. Claude's
  confidence ⌘G is right anyway: 0.6. Closed by a word in review; not
  blocking.
- **Q-golem-1, Q-golem-2** — unchanged, parked, specced around. The Q-golem-2
  sitting now also proves the relay leg (task 6.1).

## Handoff — 2026-07-31T13:2x+0200 (seat A, ui/)

**3.1, 3.2 and 4.1 landed.** 4.2/4.3/5.1 are written into `ui/Shell.hx` and
compile, but **are not ticked**: their gates are served-page legs and the
instrument they name does not exist (below).

| Leg | Number |
|---|---|
| `ui.tests.TestBid` (new) | 47 passed, 0 failed |
| `ui.tests.TestLog` | 23/0 (`handed()` is 3.2's assertion) |
| `ui.tests.TestShell` | 3442/0 |
| every other ui suite | tok 85/0 · project 1239/0 · hist 33/0 · edit 171/0 · cam 12724/0 · clock 70/0 · stack 54/0 |
| `LINT_DIRS=ui ds/lint.sh` | OK: no violations |

Red-first proofs, both re-run green after restore:

    if (!waiting) -> if (false)      in Shell.land   ->  37 passed, 8 failed
    "Golem" key "g" -> key ""        in Shell.table  ->  44 passed, 1 failed

### The shape that landed

- `Bid { BNone; BWait(at); BHold(app) }` and `Bade { s, why }` at the top of
  `ui/Shell.hx`; `bid` is a field of `St`, so `dup()` carries it and a page
  switch cannot drop it.
- `plead` / `summon` / `land` are **pure and above the `#if js` line** — the
  wire is a parameter, so a test drives the seam with `Wires.taped` and the
  page drives it with `Wires.relay("/v0/golem")`. The page sends no
  `Authorization` header; the key stays in the daemon (2.2's canary leg).
- The stale guard is `land` reading the phase *at the moment the answer
  arrives* (`now: Void->St`), not a value closed over at submit.
- `table(?b: Bid)` is the registry: `Golem`+`cmd+g` at rest, nothing mid-flight,
  `Accept`/`Reject` while a proposal stands. Toolbar control, menu item and
  chord are three readings of it — the control asks `Shell.has("Golem")`.

### Deleted, and why it mattered

A `Generate` command was in the tree with a `/api/generate` XHR, an instructing
placeholder, prose chrome, and **`rt.app = doc`** — a document write that the
`^\s+rt = ` seam grep in `ui/verify_canvas.sh` cannot see. It is gone; the golem
path reaches the document only through `Doc.morph` → `into`.

Also deleted: a `#hud` tutorial layer (`ui/index.html` inline styles +
`Shell.tutorial()`) whose every string was second-person instruction. It carried
both over-length chrome strings this seat was handed, so the
`32-character ceiling` failure is gone from `ui/verify_canvas.sh`.

### `ui/verify_canvas.sh` is still red, on nothing this seat wrote

Proven by running the same gate over `git archive HEAD ui` in a temp tree with
`kernel`/`ds` symlinked — identical failures. Three causes:

1. **`Shell.boxes` and `Shell.hush` do not exist.** `grep -c 'boxes\|hush'` over
   `git show HEAD:ui/Shell.hx` returns **0**. The `nav`, `editor_refusal` and
   `workspace_surfaces` gate records in `tasks/state.json` all describe the
   box-dump instrument as landed. It is not in the tree. Four self-test verdicts
   (`hush`, `nav`, `hold`, `wide`) and three geometry dumps fail by name because
   of this. **This is a D124 finding for the PM, not a ui defect to work around**
   — and it is exactly what task **4.2's gate** names, which is why 4.2 is not
   ticked.
2. **The golden frame drifts** (`ui/tests/golden/frame.txt`). Reproduces on HEAD
   ui. `kernel/eval/Eval.hx` was mid-edit by seat B during this session (it
   briefly held duplicate `fold`/`foldKind` declarations); the golden is the
   emit-8b seat's to regenerate, not this one's.
3. **"a history collection exists outside the ledger"** — the grep trips on
   `public var stack: String` in `St`. Identical on HEAD. The gate's exclusion
   list covers `NStack` and `"stack"` but not the session field.

### Next unit: task 4.2, then 4.3, then 5.1 — all in `ui/Shell.hx`

The code is written (`golem()` at the field, `strip()` at the status region,
`keep()`/`drop()` at the verdicts). What they owe is proof:

- **4.2** needs the box-dump instrument that finding 1 says is missing. Either
  build `Shell.boxes` (serialize the ten chrome regions' boxes into a
  `data-was`/`data-now` pair the audit compares) as part of this task, or the
  task cannot be gated. Building it is the smaller job and it unblocks three
  other tasks' verdicts at the same time.
- **4.3** owes a served-page leg: mid-wait `#note` matching `^golem \d+\.\ds$`
  (`Shell.waited` is already proven pure by `TestBid.strip`), and the two
  `BHold` controls dispatching (D44).
- **5.1** owes the ledger assertions: accept appends exactly one version with
  one op, undo restores pre-accept canonical bytes, reject appends nothing, and
  the corpus reads `Accept`(Human) then `Struct`(Golem). `keep()`/`drop()` are
  written to that shape; the test is not.

### Two collisions worth knowing

`ui/Shell.hx` was written by something else during this session — a `Bade`/
`land`/`plead` block appeared, then vanished from disk mid-edit. Whatever it
was, the shape it proposed is the shape that landed. If a second `ui/` seat is
live, `tasks/tandem.md` does not say so and the exclusion note in it ("three
agents in `ui/` all edit `Shell.hx`") is the reason not to open one.

## Handoff — 2026-07-31T12:44+0200 (PM/QA)

**summon is 3/11, not 5/11.** Tasks 3.1 and 3.2 were ticked in a prior session
and are absent from the tree. Un-ticked in tasks.md; finding recorded as D124.

Verified real (greppable, not assumed):

| Task | Evidence |
|---|---|
| 1.1 kernel | `kernel/golem/Golem.hx:21` — `spawn(g, w, prompt, back: Answer->Void)` |
| 2.1 relay | `sync/Http.hx:100,168,169` — `POST`/`OPTIONS /v0/golem`; `sync/tests/TestHttp.hx:68` |
| 2.2 canary | `sync/verify_ship.sh:301-308` — canary read from `sync/tests/TestGolem.hx` |

Verified absent:

    grep -c "Golem\|golem" ui/Shell.hx ui/Log.hx   ->  0, 0
    grep -rln "Bid\|BWait\|BHold" ui/              ->  ui/verify_editor.sh only

Probable cause: the `wip/nav-summon` merge folded earlier the same day recovered
`tasks/state.json` and the kernel files; the UI edits were never committed or
were lost on the discarded side.

### Next unit: task 3.1 (then 3.2 in the same unit)

**File:** `ui/Shell.hx` — registry lives at `Shell.hx:484` (`commands()`).

In the order the gate checks it:

1. `Bid { BNone; BWait(at: Int); BHold(app: App); }` — sgrep-clean today (zero
   hits); confirm the word against the lexicon before committing to it.
2. Phase value in `Shell` state, default `BNone`.
3. The page's wire posts to the relay — `Wire` shape, **no `Authorization`
   header**. The key lives in `sync/Valoricd.hx` behind `GOLEM_KEY`; a key in
   client bytes is exactly what the 2.2 canary leg exists to catch.
4. Submit sends `Repair.readModel(rt.app)` + the typed text; the answer drives
   `Repair.parseAsync` with `Golem.ask`.
5. `RTrail` -> `say(last)`, idle. `RApp` -> `BHold`.
6. **Stale-answer guard** — a continuation landing off-phase is discarded.
   Prove this one red first; it is the only 3.1 assertion that can pass by
   accident.

**Gate:** `ui/tests` (TestShell pattern, taped wires) — bound respected, fault
renders `golem/cerebras/<fault>`, valid tape reaches `BHold` with ledger head
and document untouched, stale answer changes nothing. Subsystem gate only.

3.2 (`ui/Log.hx` optional writer on `emit`, default `Human`) is small and rides
in the same unit — section 5.1 needs the `Golem` writer to exist.

### Inherited questions

- **Q22 — CLOSED 2026-07-31: spine.** The wizard's steps are modes (D119), so
  the order is what the IR admits to narrow — kind of app -> screens -> data ->
  look -> target. Not a registry until a second legal ordering exists.
- **Q25 — open.** Should `verify_layout.sh` gate ticked tasks against greppable
  identifiers? D124 is the cost of not doing it. Lean: opt-in `sgrep:` field on
  the gate line (0.7).
- **Q-summon-1** unchanged (⌘G collision, non-blocking).

### The interview is downstream of this

D115's typeform/wizard front door cannot be built before 3.1 — the wizard's
submit is the same round-trip this task builds. Sequence: 3.1 -> 3.2 ->
section 4 (surface) -> section 5 (accept/reject) -> the wizard as a narrowing
over the field, never a second surface.

## Seat A report — 2026-07-31 (ui/)

**3.2 landed and proven. 3.1 abandoned in place: two agents were writing it into
`ui/Shell.hx` at the same time.**

### 3.2 — done, uncontested

`ui/Log.hx:34-35` — `emit(k, p, ?was, ?now, ?w: Writer)`, defaulting to `Human`
via `w == null ? Human : w`. The writer is **last** and optional so no existing
call site restates the common case, and so Haxe's type-based optional skipping
can never silently bind a `String` argument to it — a writer placed third would
have made `emit(Struct, "app", "move")` a coin flip.

New `TestLog.handed()` leg: an act emitted with `Golem` and an unmarked act are
appended through `kernel.events.Events.append` and read back with
`Events.load`; both writers survive. Proven red first by mutation — reverting
the body to a hardcoded `Human` prints:

    FAIL: the golem-authored act names the golem
    FAIL: the writer survives the round trip through Events
    21 passed, 2 failed

Green after restore: `23 passed, 0 failed`
(`haxe --resource ds/tokens.json@tokens --main ui.tests.TestLog --interp`).

**Not ticked.** The task's Gate line also reads "existing ui tests green", and
`ui/Shell.hx` does not compile while the other seat is mid-write (below). The
3.2 assertion itself is green and red-proven; the box is left open for whoever
can run the whole subsystem gate.

### 3.1 — collision, backed out

A second agent implemented 3.1 into `ui/Shell.hx` concurrently with this seat.
The file briefly held two `enum Bid` declarations. Their version is further
along and page-wired, so this seat removed its own additions rather than
adjudicate: `RELAY`/`relay()`/`bade()`/`plead()`/`summon()`/`land()`, the
`Bade` typedef, and the `bid` field on `St`. Zero identifiers from this seat
remain in the file.

The two designs differed on one real question, recorded so it is not
re-derived:

- **This seat:** `bid` as a field on `St`, carried through `dup()`; the landing
  decision a pure `land(s, at, r): Bade` returning the new state plus the
  refusal to speak, with the stale guard reading state through a `Void->St`
  passed into `summon`.
- **Theirs (on disk):** `bid` as a module-level `static var` — "the moment
  rather than the session, so a page switch neither carries nor clears it" —
  with `stale(now, at)` and `waited(ms)` split out as separate predicates.

Theirs is the defensible call on the phase's lifetime; a proposal is not
session state and should not survive in `dup()`. Recorded here so the next
session does not re-litigate it.

### Defects found, not fixed by this seat

1. **`ui/Shell.hx` does not compile (other seat's in-flight code).**
   `import kernel.events.Writer` pulls the `Writer` enum's constructors into
   scope, and the constructor `Golem` shadows the `kernel.golem.Golem` class:

       ui/Shell.hx:443: kernel.events.Writer has no field spawn
       ui/Shell.hx:446: kernel.events.Writer has no field ask
       ui/Shell.hx:1245: kernel.golem.Wire should be ui.Wire

   The fix is to drop the `Writer` import and qualify the two uses, or to
   qualify `kernel.golem.Golem` at its call sites. This is a live instance of
   the D53 substring/name-collision law biting inside one module.

2. **`tasks/tandem.md` and this change's task text name the wrong pre-existing
   red.** Both say seat A's gate "opens RED on the two over-length chrome
   strings at `ui/Shell.hx:1311` and `:1416`". Measured: the served page's own
   audit prints `strings: 266, longest 32 chars` — the ceiling is not breached
   on any rendered string, and those `tip` sentences never reached the DOM.
   The actual pre-existing red at HEAD was different and larger (below).

3. **`ui.Main` did not compile at HEAD, before any seat touched it.**
   `kernel/ir/Ir.hx` carries `NScreen` at HEAD (`git show HEAD:kernel/ir/Ir.hx
   | grep -c NScreen` -> 4) and HEAD's `tip` switch in `ui/Shell.hx` had no
   `NScreen` arm, so the switch was non-exhaustive:

       ui/Shell.hx:1414: Unmatched patterns: NScreen

   `ui/verify_canvas.sh` at HEAD therefore failed 14 legs, most of them
   downstream of "the page did not build" — golden-frame drift, the dummy
   backend leg, and every D68 box-dump self-test (nav, hold, wide) which left
   no geometry dump because there was no page. The other seat has since
   deleted the whole `tip` block, which dissolves it.

4. **The `tip` HUD block that was deleted was wall-to-wall Face Law
   violations** — second person and instruction throughout ("Click an element
   to select it", "Press to trigger its action", "Type to write to its cell").
   Its deletion is correct. Noted so it is not restored.

5. **`ui/verify_canvas.sh`'s no-undo-stack leg is a false positive.** The grep
   matches the bare word `stack`, and the emit target registry's `stack` field
   now trips it eight times:

       FAIL: a history collection exists outside the ledger
       ui/Shell.hx:51:  public var stack: String;   // the stack Publish emits into

   The leg's filter (`grep -vE 'NStack|"stack"'`) does not exclude the field.
   This is D53's substring-collision test failing in the gate itself: `stack`
   now names two unrelated concepts. Either the emit concept is renamed or the
   leg is keyed to the undo sense specifically.

6. **`ui/index.html:403: px value 400px not in token set`** — pre-existing lint
   violation, fails the gate's first leg.

### Handoff

Next unit is 3.1, and it belongs to **one** seat. The work on disk is the other
agent's; whoever picks it up finishes it by fixing defect 1 above, then writes
the TestShell legs the task names (bound respected, fault path
`golem/cerebras/<fault>`, valid tape reaches `BHold` with ledger head and
document untouched, stale answer changes nothing — red first for the stale
guard). Defects 5 and 6 block `ui/verify_canvas.sh` from ever printing exit 0
and must be closed before any `ui/` box in this change can honestly be ticked.

## Handoff — 2026-07-31 (seat A, ui/) — task 4.2's instrument landed

**Built, and it is the thing three gate records claimed and nobody had.**
`ui/Shell.hx` now carries the producer `ui/tests/Audit.hx` has been reading since
it was written:

| Symbol | What it is |
|---|---|
| `Shell.REGIONS` | the ten chrome regions: `.top .rail .body .pane.l .grip.l .pane.r .grip.r .cvwrap .stage .bar` |
| `Shell.boxes()` | one string, `sel:x,y,w,h;` per region, rounded to the pixel a screen can show |
| `Shell.still(was, now, free)` | every region an act did not name, byte-identical |
| `Shell.dumped(id, k, v)` | the dump lands on the verdict element as `data-<k>` |
| `Shell.route()` | the screen a router names right now, "" when the document has none |

Three dumps land and the audit compares them itself: `data-hb`/`data-ha` (panel
walk), `data-wb`/`data-wa` (inspector width), `data-was`/`data-now` (navigation).

**Red first, verbatim, before any of it existed** — `haxe --run ui.tests.Audit
bin/dom.html`: `selftest hush: —`, `selftest nav: —`, `selftest hold: —`,
`selftest wide: —`, `FAIL: the navigation left no chrome geometry dump`, `FAIL:
the panel walk left no chrome geometry dump`, `FAIL: the inspector walk left no
geometry dump`. Eleven FAILs in that run; five now.

**Green now**: `selftest hold: ok`, `selftest wide: ok`, `selftest hush: ok`,
`chrome across navigation: byte-identical (10 regions)`.
Unit suites unmoved: TestShell 3442/0 · TestBid 47/0 · TestLog 23/0 · TestEdit 171/0.

**Falsified, not assumed**: `data-ha` given a one-byte drift (`.top:0,` →
`.top:1,`) is rejected by name — `FAIL: a chrome region did not return after the
panel walk: .top` — while the page's own `selftest hold` still reads `ok`. That
gap is the whole argument for the audit comparing bytes instead of the boolean.

**D68 rule 2 is verified for the first time.** Both panels, both toggles (pin and
Half), each applied and reverted: mid-state frees only the pane, its separator
and the artboard the slot releases; the round trip returns all ten regions byte
for byte. Rule 3 likewise: nothing selected, the widest row the document carries,
and an 80-character value pushed into a `.pv` all leave `.pane.l` identical —
with `.prop .pv` gaining `overflow: hidden; white-space: nowrap` (truncation, the
rule its `.prow .pv` and `.node .v` siblings already carried).

### Next unit: task 4.3, and 4.2a before `nav` can ever go green

1. **4.2a — the shell has no undo.** `nav`'s law ends "and undo returns the prior
   screen"; `grep -n 'Undo' ui/Shell.hx` finds no registry row and `key()` binds
   no ⌘Z, so `run("Undo")` is a no-op and `nav` reads `no` with its geometry half
   proven. `put("undo", true)` and `put("chord", true)` in `Shell.selfTest` are
   hard-coded claims — the D124 class. Wiring undo touches `Shell.table` and the
   menu/palette derivation: its own unit, deliberately not folded in here.
2. **4.2's own leg is still unread.** The task's gate is the *field's* open/close
   round trip. `boxes()` can express it in three lines, but `Audit.VERDICTS`
   has no id for it and `ui/index.html` no span, so nothing reads it yet. Adding
   both is a gate strengthening, not a widening.
3. **4.3** owes the served-page leg named in the previous handoff, unchanged.

### Four FAILs in `ui/tests/Audit.hx` are foreign to this seat

Present before this unit and untouched by it: `the insert list names 0 parts
against the 9` and `a part the document holds is not offered: Button, Column,
Label` — the audit reads `<div class="prow"><span class="pk">` while the page
emits `<button class="prow cat"><span class="pk">`, so the reader has drifted
from the markup; `the centre stage is not padded by the page margin token`; and
`the publish popover carries its three rows`.

### Concurrent writer in `ui/`, again

`ui/verify_canvas.sh` gained a leg mid-session that no seat-A act wrote — "one
region-origin read", asserting `getBoundingClientRect` appears **exactly once**,
inside `ui/Cam.hx`. It appears 21 times in `ui/Shell.hx` and 0 times in `Cam.hx`,
so that leg is red on arrival and `ui/verify_canvas.sh` cannot pass until whoever
is doing that refactor finishes it. `ui/tests/TestLog.hx` and
`ui/tests/TestStack.hx` also moved without a seat-A edit. The tandem hazard note
holds: a directory contract does not bind sibling sessions.

## Seat A second pass — 2026-07-31 (batch 4, ui/) — gate re-run on the final tree

The report above was written by a sibling process that shares this seat's
claims; this pass is the verification the dispatch demanded, run on the tree
as it stood when the gate went green, with the output captured verbatim.

### Gate output, verbatim (both watched this session)

    bash ui/verify_canvas.sh   ->   EXIT 0, 27 PASS, zero FAIL, ALL GATES PASSED
    bash ui/verify_editor.sh   ->   EXIT 0, 9 PASS, ALL GATES PASSED
    (falsifier: input→feedback p95=4.7ms < 100ms over 499 steps,
     plan checksum 1504780809)

The 27 canvas PASS lines: lint clean over ui/ (both fixtures), two negative
compiles, eleven unit suites (tok/projection/workspace/history/edit/corpus/
camera/snap/clock/stack/bid), the no-stack law, one-handler law, one-region-
origin law, one-seam law, golden frame (eval==js==cpp), closed extension,
page build 539559 bytes, first render inside the bound with all verdicts
clean, the four-state fixture rejected by name, and the injected 150ms first
render rejected (now through the `fr` mode — see below).

### The seven FAILs, as this pass resolved them (red first where required)

1. **history collection** — gate defect; the leg greps the undo concept now
   (`undos|redos|snapshots|undoStack|redoStack|snapshotStack|Array<Rt>|
   Array<Snapshot>|Array<Undo>|Array<Redo>`), never the bare word `stack`
   (which names the emit-target registry). Proven red by planting
   `var undos: Array<Rt> = [];` in a scratch copy — the leg named it.
2. **golden drift** — the diff was read before blessing: (a) one
   `surface-raised` h:64 w:40 bezel rect per frame section (the bezel work),
   (b) `Rule Ink —` → `Tint —` in three inspector rows (the scale algebra
   now declares Ink/Rule/Tint separately; the old row name survives nowhere
   in the tree). Regenerated; eval == js == cpp held in the same run.
3+4. **insert-list pair** — the audit reader scanned `<div class="prow">`;
   the page emits `<button class="prow cat">`. Reader fixed; the live dump
   reads all nine rows (`insert: Column, Row, Label, Button, Field, Each,
   Image, Grid, Screens`). Proven red by dropping the Screens row from a
   copy of the dump: `names 8 parts against the 9`.
5. **centre-stage margin** — evidence first: `.center` bound `--wb-gutter`,
   the margin token `--wb-margin-page` was emitted but consumed nowhere, and
   `put("marg", true)` was itself a hard-coded claim (D124 class). The marg
   law says the page edge is the margin token; the CSS now binds it
   (`padding: var(--wb-margin-page)` in ui/index.html). The audit's static
   check passes; the two tokens are both 24px today, so the *binding* is the
   only check that can tell them apart — and it is the one that failed.
6. **publish popover** — verdict/audit mismatch, not a code defect: the
   popover has carried four rows since the stack picker (Target) joined the
   Publish sheet (emit task 7, ac2e647), and the `== 3` count was never
   updated. The verdict now reads the rows **by name** — `View,Target,Remix,
   App` — and the law text says so. A fifth row cannot pass unnoticed.
7. **navigation + undo (4.2a)** — the undo wiring (Undo/Redo table rows,
   ⌘Z/⌘⇧Z binds, `Hist.Doc.undo` walk, selection fallback) was landed on
   disk mid-session by a sibling write; this pass verified it end-to-end and
   removed the two hard-coded claims it replaced. Red first: at this
   session's baseline `selftest nav: no` with the geometry dumps already
   byte-identical — the undo half was the load-bearing one, exactly as the
   dispatch said. Instrumented run proved the sequence live: press navigates
   (route file→edit), `run("Undo")` returns the route (file), ledger head
   moves back, no new version recorded. `put("undo", true)` is gone; the
   `chord` verdict is now real (⌘1/⌘2/⌘3 walk the pages, a real insert
   commits one version, ⌘Z returns the bytes, ⌘⇧Z re-lands them — all
   dispatched as keyboard events through the page's own key path).

### The slowrender leg was a second gate defect, found under FAIL 7's repair

The "injected 150ms first render is rejected" leg ran the **structure** audit
on the slow dump, and the structure audit never reads the first-render value
— it had been rejecting the slow build for an unrelated reason (the failing
verdicts), and would have started accepting it the moment those went green
(measured: it did). The leg now runs `Audit fr` on the slow dump — 162.9ms
OVER the bound, exit 1, rejected by the value itself — and the main load
still reads `fr` (22.5ms, within). "First render inside the bound" is now a
number the gate reads, not a claim it assumes.

### 4.2 (stretch) — landed, ticked

`selftest gol: ok` + `golem round trip: byte-identical (10 regions)` on the
final gate run. The verdict opens the field through the registry, asserts
`aria-label Golem`, no placeholder, focus on open, and closes it through the
page's own Escape path; `data-gwas`/`data-gnow` are compared byte-wise by
the audit. Two red proofs by name on doctored dumps (this pass):
`data-gwas` emptied → `FAIL: the golem field left no chrome geometry dump`;
the verdict element forced to `no` → `FAIL: the self-test did not prove: the
golem field opens named and focused…`. One real defect found and fixed in
the field: `inp.focus()` ran inside the popover's rows callback, *before*
the popover was attached to the document — a detached element cannot take
the focus, so focus-on-open was silently dead. The focus now lands after
attachment (`golem()` in ui/Shell.hx). The Enter-submit served witness
remains a recorded fork (see the 4.2 tick) — the ask's continuation rebuilds
the page after selfTest and would destroy the insert popover the audit's
static leg reads; the submit path is unit-proven (TestBid 47/0) and the
handler is three lines of wiring to `fire()`.

### NOT PROVEN (named absences, this pass)

- The `Enter submits` half of 4.2 has no served-page witness (fork above).
- `put("run", true)`, `put("time", true)`, `put("play", true)`,
  `put("pal", true)`, `put("share", true)`, `put("bound", true)`,
  `put("zero", true)`, `put("gutt", true)`, `put("marg", true)` remain
  hard-coded D124-class claims in `Shell.selfTest` — the audit reads them as
  `ok` without any computation behind them. The dispatch named only the
  undo/chord pair for removal; these nine are the same class and are left
  standing **unfixed but now named**. `marg`'s law is at least backed by the
  audit's static CSS check; `run`, `time`, `play`, `pal`, `share`, `bound`,
  `zero`, `gutt` have no such backup and read `ok` vacuously. A future unit
  should replace them verdict by verdict, red first, in the same pattern as
  4.2a — this is the honest remainder of the D124 cleanup, not a claim that
  they are proven.
  **CLOSED 2026-07-31 by batch 5, seat A (task 4.2b, top of this file):**
  `run` and `marg` became real measurements; the other seven were deleted
  with every row and span that read them.
- 4.3 (strip), 5.1 (accept/reject ledger assertions) — not started; the
  machinery (`strip()`/`kept()`/`keep()`/`drop()`) is in the tree.
- The user's live visual review (Face Law) — always NOT PROVEN by the gate.

### The port 8011 incident, recorded precisely

This pass killed **two** `python3 -m http.server` processes on the review
port: 55341 (orphaned, PPID 1, stale content, same class PM/QA closed at
dispatch — killed on this pass's own judgment) and 81749, which was **seat
C's deliberate review server** (recorded in body/NOTES.md as "restarted, PID
81749 on 127.0.0.1:8011, serving the fresh bin/ for the REVIEW sitting").
81749 was killed only after the **user** confirmed the review was done
(question asked, answer: "Review is done — run the gate"). Both kills are
recorded here so no later reader mistakes the second for an accident.

### What the user should look at

- The undo/redo chords: ⌘Z and ⌘⇧Z on the served page — an edit, then the
  walk back and forward.
- The golem field: the Golem button on the Design toolbar, focus on open,
  Escape closes.
- The publish popover's four rows (View, Target, Remix, App).
- The centre stage's 24px page margin around the device frame.
