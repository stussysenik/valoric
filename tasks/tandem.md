# Tandem — batch 15, dispatched 2026-08-01 (PM/QA, attended, main)

**Direction (user, 2026-08-01):** generative end-to-end — *one text input, and
the application is tested on that input*. And the Redux-DevTools instrument,
re-derived in Haxe over the ledger, so **every distance is proven by math**.
Fortran is named as a possible later formalization host; it is a decision to
record, not a thing to build. Nothing in this batch writes Fortran.

**Ground truth at open, verified not assumed.** `kernel/golem/tape/` holds 16
recorded asks: **14 accepted, 2 refused** — 005 (photographer) and 011 (band),
both with the same parser message `root.kids: expected "," or "]"`.
`kernel/tests/TestTape.hx` replays them offline with no key and no socket and
asserts verdict + serialized-document identity. That is the entire current
proof: *a document that parses*. Nothing pulses it, renders a frame from it,
emits it to a target, or checks it against the words the customer typed. The
ledger organs both exist — `ui/Hist.hx` (versions, ops, head, undo/redo) and
`ui/Log.hx` (the event corpus, refusals included) — and neither has an
instrument over it.

| Seat | Writes (exclusive) | Unit | Gate |
|---|---|---|---|
| **A** | `kernel/tests/Sweep.hx`, `kernel/tests/TestTape.hx`, new `kernel/tests/TestGen.hx`, `kernel/golem/asks.txt`, `kernel/golem/tape/**` | **the tape proves the app RUNS, not that it parsed.** Grow the record and the offline replay past `accepted`: pulse the accepted app, render its frame, emit it, and assert the ask's own nouns reach the output. One text input in, a tested application out | `haxe --class-path kernel --run tests.TestTape` 0 · new `TestGen` 0 · every new leg watched red-first |
| **B** | `ui/Dev.hx` (new), `ui/tests/TestDev.hx` (new), `ui/Shell.hx` (**mount seam only**: one registry row + one panel placement, nothing else) | **the devtool over the ledger.** `state = fold(ledger)` already holds; the instrument does not. Event list, version DAG, select any version and read its state back, and a **distance** between two versions that is a proven number, not a rendering | `haxe -cp ui -cp kernel --main ui.tests.TestDev --interp` 0 · `TestShell` ≥13920/0, not regressed |
| **C** | `kernel/golem/Golem.hx`, `kernel/ir/Repair.hx`, `kernel/ir/Parse.hx` | **the two refusals.** 005 and 011 die on one message. Read the recorded `doc` bytes, find the shape the model actually emitted, and say which of three it is: a prompt defect, a repair-round defect, or a correct grammar refusal. A correct refusal is a result — report it, do not weaken the parser to make it green | `kernel/verify_ircore.sh` 0 · `parity.txt` **additive only** · `js == cpp` |

**Contract status: locked before any seat opened a file.**

**Cross-seat hazards, named at dispatch:**

1. **C's fix can flip A's records, and that failure is the evidence.** If 005/011
   start parsing, the taped verdict `refused` becomes wrong and `TestTape` goes
   red *by design*. Neither seat edits the other's file to resolve it: **C
   reports the flip, A owns the record.** Re-recording needs `GOLEM_KEY` and a
   live socket; if no key is at hand, A moves the expectation with the reason
   written inline.
2. **`ui/Shell.hx` is B's alone.** Three clobber-class events are recorded in
   this file, two of them two-seats-on-Shell. B's seam there is one registry row
   and one placement — anything larger is filed, not made.
3. **`ui/verify_canvas.sh` is not B's gate.** It owes four runs, holds eight
   standing red selftests, and its port is the owner's review. B proves its unit
   in interp and stops at that boundary.
4. Nobody runs root `verify.sh` — it throws `Valoric.app` onto the user's screen.
5. Attended session: **nothing committed, nothing staged.**
6. A tick is a claim — `grep -c` the identifier a **Gate:** line names before
   building on any `- [x]`.

## Results — batch 15, seat A landed 2026-08-01 (numbers re-run by PM/QA, not taken on report)

**The floor was fiction and A measured it first.** `tests.TestTape` at open:
**16 FAIL, exit 1**, every record `replays shapeless`. C's relay was exact. The
offline-replay claim — the thing that made the tape a corpus rather than a log —
had never once been true on this tree.

| Gate | Before | After | Re-run by PM/QA |
|---|---|---|---|
| `tests.TestTape` | **16 FAIL, exit 1** | `alive 7 · refused 0 · short 9 · FAIL 0` | **confirmed, exit 0** |
| `tests.TestGen` | did not exist | `14 apps live · claims 28/38 (floor 28)` | **confirmed, exit 0** |
| `tests.Sweep` | compiles | compiles, `GOLEM_KEY unset` exit 1 | money guard held, never run |

**The unit: one text input, a tested application out.** `kernel/tests/TestGen.hx`
(300 new) runs two tiers over every recorded document — tier 1 liveness (the app
pulses, projects a non-empty view, presses without refusing, emits) and tier 2
**claims derived from the ask string itself**: a count word ("six photos") is
checked as a count, money/phone/time/subject as detectors over the rendered
output. No hand-written per-record expectation list — that would have been the
second source of truth D107 refuses.

`TestTape` now counts envelope draws, so exhaustion is a **fact rather than a
guess**, and splits `refused` into syntax vs grammar **re-derived from the
recorded bytes** — no new record field, so nothing has to be trusted. This is
the "two failures wearing one word" gap C named, closed without growing the
record. `Sweep.hx` records `rounds` on **both** arms, closing the
`tries: 0`-means-nothing hole.

Nine ablations watched red. The load-bearing ones: **A9** — blinding the
`TestGen.live` call inside TestTape reds `FAIL 7: accepted, but the app is not
alive`, which is the seam between "parses" and "runs"; **A1** — a sentinel in
the shown copy reds ×14, proving the emit leg reads the real target output;
**A4–A7** — blinding each detector drops the claim count under the floor.

### Negative results — several worth more than the unit

1. **9 of 16 records are permanently unreplayable, and no agent can fix it.**
   Records 004–007, 009–011, 014, 015 spent repair rounds whose envelopes were
   never written to disk. Migration cannot invent bytes. They report `short` —
   a stated finding, neither a pass nor a failure. Replay coverage is **7/16**;
   app coverage stays **14/14** through TestGen, which reads the recorded
   document directly. → **`parked`, DEVICE sitting: one paid re-sweep with
   `GOLEM_KEY` is the only act that closes it.**
2. **Both refused records are among the short 9** — so this batch's own contract
   line ("the 2 refusals replay") was itself unverified when written. Under
   ablation they replay to `refused` with the **syntax** classifier firing on
   both: an independent confirmation of C's diagnosis, reached from the other
   end of the tree.
3. **Record 006 is a dead-control page and only one claim sees it.** The coffee
   shop's two buttons `set` a `page` cell, but the root is a plain `stack`, not
   a `screen` — nothing reads the cell. Both press without refusing and change
   nothing on screen. **Every gate that stops at "press does not refuse" calls
   this accepted.** D44 at the grain of generated output.
4. **Records 014 and 015 are hollow.** Six plant cards reading `0` where the ask
   said prices; a tattoo deposit reading `0`. Structurally perfect, semantically
   empty — the exact failure a parse-only gate cannot see.
5. **`subject` misses 6 of 14** — generated pages rarely name their own subject.
   The counter never says "counter"; the plant shop never says "plant".
6. **A false trigger caught before it shipped:** "cof**fee**" matched the money
   stem, scoring the coffee shop against a price it never asked for. Fixed with
   whole-word matching. Same class is why the weekday list is full names — "money"
   would otherwise answer a question about Monday.
7. **One leg could not be made red honestly and is stated, not claimed:** the
   genesis-pulse-refusal branch is unreachable from tape input, because
   `Parse.parseApp` gates first.
8. **`asks.txt` deliberately untouched.** New asks produce no records without a
   paid sweep; adding lines would have been a tick with nothing behind it.
9. **The record shape did not need growing.** `app` already carried everything
   the run needs.

## Results — batch 15, seat B landed 2026-08-01 (numbers re-run by PM/QA, not taken on report)

**`ui/Dev.hx` (297 new) — the ledger read as a surface.** Pure core
(`known chain depth meet path dist at walk`) + string renderings
(`short acts dag cells`) + a `#if js` panel assembled entirely from existing
styled blocks (`.pal .rows .node .v .prop .pk .pv`) — **zero CSS written**.
`ui/tests/TestDev.hx` (292 new) drives it over a **forked** history
(`root─v1─v2─v3`, `v1─v4` head), which is the only fixture shape where a
distance is not the same as a count.

**Distance, defined and gated:** ops on the walk down to the deepest shared
ancestor and back up; `-1` for a version the ledger does not hold — unreachable
is never zero away.

| Gate | Before → After | Re-run by PM/QA |
|---|---|---|
| `ui.tests.TestDev --interp` | — → **536 / 0** | **confirmed, exit 0** |
| `ui.tests.TestShell --interp` | 13956/0 → **14004 / 0** | **confirmed, exit 0** |
| `ui.tests.TestHist` · `TestLog` | 33/0 · 23/0, unmoved | on report |
| `ui.Main --js` | exit 0, 615587 bytes, 91 `ui_Dev` refs | on report |

`git diff ui/Shell.hx` is **exactly two hunks, 5 insertions** — one `table()`
row and one `act()` case. The mount-seam contract held to the byte.

**The claim the whole instrument rests on, checked directly:** `Dev.at` calls
`Ledger.state(h.genesis, h.versions, h.ops, v)` — the fold from genesis, never
`h.cur`. Ablation A3 (return the cache instead) goes red 21 F with *"the tip
reads 9, not 3"*. The devtool shows the theorem rather than a copy of it.

Nine ablations watched red then restored. The three that matter: **A2** —
`walk` applying `o` instead of `Ops.invert(o)` on the down leg reds 8 F with
*"walking 3 ops from … did not land on …"*, which is the bridge between the
number and its meaning; **A1** — dropping the down-leg reds 29 F including
*"the distance is not symmetric"*, so symmetry is not a vacuous restatement;
**A4** — `known` always true reds 5 F, *"an unknown version measured a distance"*.

### Negative results, and the one that is a live defect elsewhere

1. **`Ledger` failed the Face Law and the gate caught it.** `chrome string
   "Ledger" leaked the grammar word "edge"` — L-**edge**-r. Renamed to
   `History`. D53's substring-collision rule firing on real text, not a
   hypothetical.
2. **A registry row with no act ships past every cheap gate — filed, not
   fixed.** Delete the `act()` case, keep the `table()` row: `Shell.act` is
   written to `throw 'command "$n" is on the table with no act'` and
   **TestShell stays green at 14004/0**. `commands()` is never called under
   interp (it reads `st`, which only `mount()` sets), so D44's dead-control law
   is enforced **only in the browser selftest** — the one gate that owes four
   runs. `ui/tests/TestShell.hx` was outside B's write set. **This is the ninth
   consecutive batch in which a gate's own reach was the defect found.**
3. Deleting the seam row originally left TestShell green — nothing pinned the
   seam's existence. Fixed inside the write set by adding `seam()` to TestDev,
   which now reds 1 F.
4. **One branch untested by construction, stated rather than claimed:**
   `Dev.walk` takes inverses in reverse order *within* a version, but every
   version in this ledger carries exactly one op (`Hist.step` commits one), so
   no assertion distinguishes reverse from forward there.

**What interp cannot reach, said plainly:** everything `#if js` in `Dev.hx` —
`toggle shut open draw full span`, the panel's boxes, the version-row click
that re-reads state, the toggle-off. They type-check and are in the bundle (91
refs); **no assertion drives a click or measures a box.** All 536 assertions
are the pure core and the string renderings. Panel geometry is inherited from
existing CSS, not proven by a dump. **`TestDev` is not registered in
`ui/verify_canvas.sh`** — that file was outside the write set. Standing debt.

## Results — batch 15, seat C landed 2026-08-01 (numbers re-run by PM/QA)

**Verdict: option 3 — a correct refusal, and C wrote zero bytes.** That is the
right answer and it was reached by reading the taped bytes, not by assuming.

Both documents are **malformed JSON**, not refused grammar: the model closed
`root.kids` with `}` where `]` was due — char 575 on 011, char 907 on 005, the
same offsets Python's `json.loads` refuses at. The throw is
`kernel/canonical/Canonical.hx:159`, a textbook `parseArray` loop, and it is
correct. **Neither document ever reached gate 1 or gate 2** — the grammar was
never consulted. `finish_reason` is `stop` on both, so it is not truncation.

**The prompt hypothesis was tested and killed, not waved off.** Record 015
("six plants **in a grid** and their prices") is the same ask shape and parses
clean; 011 uses only `stack`/`text`/`button`, the three commonest kinds in the
corpus, and does not. The failure correlates with no feature of the ask, the
kinds, or the prompt: 3 of 16 first calls arrived malformed, and the existing
repair loop recovered 1 of the 3. Record **014 is the control that closes it** —
identical defect class, identical tail signature `}]}}}`, repaired on try 1.

**`tries=0` on a refused record is a hole in the record type, not a
measurement.** `Repaired` is `RApp(app, attempts) | RTrail(trail)`
(`kernel/ir/Ir.hx:185`) — the count exists only on the success arm, so a refusal
writes the default. The real signal is `trail.length`: 005 spent its **full**
budget (3, two live repair rounds, both still malformed); 011 stopped at 1
because `Repair.take`'s identical-bytes rule caught a byte-identical echo and
saved a paid call. Both mechanisms worked exactly as written.

**Gate:** `kernel/verify_ircore.sh` exit 0, ALL GATES PASSED — parse 24/0,
repair 16/0, `js` byte-identical to `cpp`, p50 0.227ms p99 0.838ms (bound 5ms).
`parity.txt` **untouched** — `git status --porcelain` prints nothing, so
additive-only holds trivially. No verdict flipped; seat A was not disturbed.

**The negative result worth the most: the fix C refused to make.** A
bracket-balancer in the reader, or accepting `}` where `]` is due, would have
turned both records green — and is precisely the forbidden move, because it
makes malformed documents parse. Generation proposes, the grammar decides.

### Filed, not fixed — one real lever, and why it was not pulled

`Golem.mend` (`kernel/golem/Golem.hx:164`) sends `why.render() + "\n" + bytes`
as the *user* message under the unchanged `HOW` system prompt, which opens "You
write one JSON document". **Nothing in the repair turn says the document was
refused and a correction is wanted** — and 011's byte-identical echo is the
evidence the model read the repair turn as a fresh ask. Adding one sentence to
the mend turn is cheap and plausibly recovers a share of the 3-in-16 malformed
first calls.

C did not pull it, correctly: **a prompt change cannot be verified without
spending provider money, and an unverified prompt edit is a claim, not a unit.**
It needs `GOLEM_KEY` and a re-sweep, red-first against 005 and 011.
→ **`parked`, DEVICE sitting** (the one act that closes it: one keyed sweep).

### Found by C inside seat A's write set, relayed to A the same session

1. **The tape is unreplayable at HEAD.** All 16 records carry `wire` as a
   **string** (the first envelope only), never an array — verified across all 16
   by PM/QA. `TestTape.replay:58` guards on exactly that and returns
   `"shapeless"`, which equals no recorded verdict, so **every record should
   fail**. The recorder grew an array; the tape predates it. The offline-replay
   claim is fiction until this is repaired, and nobody had run it to see. The
   guard did its job — the shape is the finding, as its own comment intends.
   `kernel/golem/tape/` is **untracked**, so git will not recover a bad rewrite.
2. **Two different failures wear one word.** `refused` in this tape means either
   "bytes that are not JSON" or "a document the grammar refuses" — and today it
   only ever means the first. Any assertion treating `refused` as a grammar
   verdict measures the wrong thing.

---

# Tandem — batch 13, dispatched 2026-08-01T01:52+0200 (PM/QA, attended, main)

Head of the batch is the finding batch 12 ended on: `ui/verify_canvas.sh` exits
1 with **eight red selftests** (`swap press dense dev told keys peek run`). It is
a **standing** red, not a regression — a clean `HEAD` worktree scored 17 PASS
with every selftest `—` (never reached), so the red was invisible for three
sessions while port 8011 was held by a live review. Port 8011 is the user's
review server; the gate serves on **8117** (`CANVAS_PORT`), so it is not a
blocker and never was.

| Seat | Owns | Unit | Gate |
|---|---|---|---|
| **A** | `ui/Shell.hx`, `ui/tests/TestShell.hx`, `ui/verify_canvas.sh` | the eight red selftests. All 23 selftest identifiers are present in `Shell.hx`, so this is a **runtime** red, not the merge-deletion class. Plus the owed `ACT_PLANT=1` run, never yet watched naming its planted dead control | `bash ui/verify_canvas.sh` exit 0, 8 `no` → 0, each fix red-first |
| **B** | `ui/HarnessEdit.hx`, `ui/verify_editor.sh` | owed item 3 — `HarnessEdit.hx` still creates a native `select`. Mirror `graft` 9's mechanism from `Shell.hx` (read-only): `slot(n)` a function of the name alone so no state reaches the box, `says(n,s)` reads state. Ground-truth the "gate is broken" claim first (D124) | `bash ui/verify_editor.sh` exit 0, a leg that reds when a native `select` reappears |
| **C** | `kernel/**` | the **demo blocker** — `Parity.welds()` orders alphabetically `feat foot hero hours price`; the demo narrates `hero features hours footer`. Declare the order where a gate can see it; alphabetical is an artifact of `readdir`, not a decision | `verify_ircore` 0 · `verify_corpus` 0 · `verify_emit` 0, `parity.txt` **additive only**, `js == cpp` |

**Contract status: locked.** No seat writes another's file. B reads `Shell.hx`
and never writes it; if sharing the dial needs a `Shell.hx` edit, B duplicates
minimally and names the debt. `parity.txt` is additive — if C's reorder would
rewrite the golden, that is a fork C **stops** on and reports, never resolves.

---

# Tandem — batch 12, dispatched 2026-08-01 (PM/QA, attended, main)

Demo is **2026-08-02**, tomorrow. Script: a sentence builds a comic-shop page
section by section (hero, features, **hours**, footer); a bad proposal is
refused by name on screen; one price is edited live; the URL serves.

Three seats, file-disjoint, contract locked before implementation.

| Seat | Owns | Unit | Gate |
|---|---|---|---|
| **A** | `ui/Shell.hx`, `ui/Hist.hx`, `ui/tests/TestShell.hx` | `sect` 4.2 — Accept welds the proposed section through `Sect.weld` and commits **one** op through `Hist`; a weld refusal renders the kernel's own text in the status strip and the phase stays holding | `TestShell` ≥12568/0, raised |
| **B** | `ui/verify_canvas.sh`, `ui/tests/golden/*` | the **overlap gate leg** — dump `.top > *` rects at 1440px, assert no two intersect. D68 rule 1 made measurable. The `flex:none` fix is currently ungated: deleting it leaves `TestShell` green. Plus the **two owed canvas runs** (port 8011 was bound) | `bash ui/verify_canvas.sh` 0, leg count up, red-first watched |
| **C** | `kernel/corpus/sect/*.json`, `kernel/tests/Parity.hx`, `kernel/tests/Emitted.hx`, `kernel/tests/golden/**` | (1) `kernel/corpus/sect/hours.json` — the demo script names **hours** and no such section exists. (2) `Emitted.stem()` takes the basename, so `sect/hero.json` writes `golden/emit/hero.react` with the prefix dropped — a future top-level collision makes `diff -r` pass **silently** | `verify_ircore` 0 · `verify_corpus` 0 · `verify_emit` 0, `parity.txt` additive only, `js == cpp` |

**Contract status: locked.** Boundaries: no seat writes another's file. C's
`hours.json` moves `golem`'s derived shot count — C reports the new number,
edits nothing in `golem/`. B files any `Shell.hx` need to A rather than making it.

**A stale board is a clobber.** Recorded 2026-08-01: PM/QA dispatched three
seats from a session-start board still rendering **batch 11** while this file
held batch 12. Two seats correctly wrote zero bytes (their units were already
landed); the third opened `ui/Shell.hx` — batch 12 seat A's file — and had its
landed slot-rule work **silently deleted** by the sibling between two gate runs
(`grep -c rigid ui/Shell.hx` → `0`, found by grepping its own identifier back).
No gate could see the loss. **Read this file before dispatch, never a rendered
board**; the board is a rendering and renderings lag. This is the second
recorded instance of two seats on `ui/Shell.hx`, and the first was predicted in
writing at 2026-08-01T01:19 and dispatched into anyway.

**Disjoint write sets do not give disjoint gates.** Recorded 2026-08-01 by a
seat that watched `golem/verify_golem.sh` exit non-zero for ~50s over a
half-written `kernel/corpus/sect/hours.json` it never touched — the derived
shot list is the coupling, and it is the feature. A seat's gate reads files
other seats own, so **a red naming a path outside your write set is not your
red**: re-run once, and if it names another seat's file, report it and wait.
Debugging it is debugging the wrong subsystem. Each seat's contract states its
gate's **read** set, not only its write set.

**Not in this batch, and why.** The command palette re-land (`workspace` 10.2,
un-ticked 2026-08-01 — `openPal`/`score`/`sift` count 0, recoverable from
`git show c4cf0c3:ui/Shell.hx`) lives in `ui/Shell.hx`, the same file as seat A's
demo blocker. Two seats on one file is overlap, so it is sequenced next, not
parallel. A dead ⌘K shows in the demo's first ten seconds — it is the batch-13 head.


## Results — batch 12, landed 2026-08-01 (all numbers re-run by PM/QA, not taken on report)

| Seat | Landed | Refused, and why that is right |
|---|---|---|
| **A** `ui/` | `sect` **4.2 TICKED** — `join(host, guest)` reads the host root's own kid count and returns `Sect.weld`'s verdict **unchanged**; `PApp` → one `Hist.Doc.step`, `PRefusal` → the kernel's own text in the strip and the phase stays holding. `TestShell` 12568 → **13682/0**. Four ablations watched red. Also took the relayed `rul` collision: the Rulers toggle is now `rule`, so `.rul` names only the overlay | running `ui/verify_canvas.sh` (port 8011 held by the owner's review) and ablating `kernel/ir/Sect.hx` — another seat could have been compiling in that window |
| **B** `ui/verify_canvas.sh` | the **overlap leg**, 17 → 19 legs: every `.top` child at max-content width, no two rects intersecting, n ≥ 8 so an empty bar cannot pass vacuously. Red-then-green watched against a throwaway copy of the built bundle | killing the review to satisfy its own gate. The two banked canvas runs stay owed |
| **C** `kernel/` | `kernel/corpus/sect/hours.json` — corpus 20 → **21**, `parity.txt` 115 → **117**, golden emit 120 → **125**. `Emitted.stem()` now prefixes the path, closing a collision where `diff -r` passed **silently** over an overwritten project (old stem: 5 projects from 2 documents; new: 10) | editing `golem/`, `ui/`, or `kernel/ir/Sect.hx`. Reported `Golem.sectPaths()` 4 → 5 rather than touching it |

**Three gates that were lying, all found by ablation, none by reading.**

1. `TestCorpus.hx:60` counted a **refused** document as passed — a corpus file the
   grammar could not read printed `RFD` and the suite exited 0. Repaired in place
   by PM/QA (`passed++` → `failed++`); C's grep workaround in `verify_corpus.sh`
   deleted. Ablation: breaking `hours.json` gives `20 passed, 1 failed`; the old
   branch gave `21 passed, 0 failed` on the identical break.
2. `Emitted.stem()` took the **basename**, so a future top-level `hero.json` would
   have shared a golden directory with `sect/hero.json` and `diff -r` would have
   passed silently. Fixed by prefixing the stem; no document renamed.
3. The toolbar overlap fix was **ungated** — and the premise was also wrong.
   Removing `flex: none` does not shrink the device select (a bare `<select>` is
   `flex: 0 1 auto` and *grows*); flexbox reflows siblings, it never overlaps them.
   The real cause was one bare word naming two concepts: `verb("rul", …)` inheriting
   the overlay's `position:absolute`. D53 failing in CSS rather than in the IR.

**Two things an agent may not close.**

- **`ui/verify_canvas.sh` owes THREE runs** (two banked + B's new leg). Port 8011 is
  bound by the owner's live review. One run with the port free closes the in-page
  Accept check under weld semantics, the `rule` rename actually sitting in the bar,
  and B's overlap leg going green. `REVIEW` sitting.
- **Q-sect-1 now names six bare words**, not two: `sect`, `weld`, `hero`, `feat`,
  `price`, `foot`, plus `hours` and five node ids from C. One question, one closure.
  `DECIDE` sitting.

**The demo defect that is not code.** `Parity.welds()` assembles the welded page
**alphabetically** — `feat → foot → hero → hours → price`. The 2026-08-02 script
narrates `hero → features → hours → footer`. Every section exists and welds clean;
they land in the wrong order on screen. The ordering must come from the caller.
**This is the last thing between the tree and the demo.**

**Not attempted, and sequenced next.** The command palette re-land (`workspace` 10.2)
stayed out because it shares `ui/Shell.hx` with A's weld. Recoverable in full from
`git show c4cf0c3:ui/Shell.hx`. A dead ⌘K shows in the demo's first ten seconds.

---

## Previous batch (11) — archived below

# tandem — 2026-08-01T01:17+0200 (batch 12) — THE ASK, THE FACE, THE GATE

**Batch 11 seat A is void: `sect` 3.1 and 3.2 landed under a sibling session and
are ticked with evidence inline.** Verified before dispatch, not taken on report:
`kernel/ir/Sect.hx` exists, `parity.txt` carries the weld block. Batch 12 takes
the three units that are actually open.

Dispatch precondition satisfied 2026-08-01T01:17+0200: the union of all six
files hashed `7a66b070…` twice before any seat opened a file.

| Seat | Owns (writes ONLY these) | Task | Gate |
|---|---|---|---|
| **A** | `golem/Golem.hx`, `golem/tests/TestGolem.hx`, `golem/verify_golem.sh` | `sect` 4.1 — the section request: shots read from the `sect/` entries of `tests.Parity.corpus()` (no hand-written path list), prompt carries the serialized standing document and states the answer is one section to **add**, never a replacement | `golem/verify_golem.sh` 0, leg count not regressed |
| **B** | `ui/Shell.hx`, `ui/tests/TestShell.hx` | `graft` 9 — the native `select` device control at `:1085` replaced by a drawn control on the density scale; this is also the **toolbar overlap** defect filed 2026-08-01 from the user's screenshot (Rulers overlaps the device select, `esktop` visible; Publish renders twice). D68 rule 1 — a box is sized by its slot, never by its content | `TestShell` ≥12568/0 |
| **C** | `ui/verify_canvas.sh`, `ui/tests/golden/*` | `graft` 12 — the acting-control gate: every control **derived from Shell's own registry**, driven, and asserted to have changed the document. A rendered control with no command bound exits non-zero naming it. `NOT PROVEN:` lines for multi-touch, non-Chromium, all face judgment | `bash ui/verify_canvas.sh` 0, no leg-count regression |

**Contract status: locked 2026-08-01T01:17+0200, before any seat opened a file.**

**Cross-seat hazards named at dispatch:**
- B and C both act on the toolbar, but their write sets are disjoint: B owns
  `ui/Shell.hx` + `ui/tests/TestShell.hx`, C owns `ui/verify_canvas.sh`.
- C's control list is **derived from Shell's registry functions, never
  hardcoded** — that is the only shape immune to B's in-flight rename of the
  device control. A hardcoded list is a false red against a moving file.
- C picks a free port; `8011` was bound by a live review last session.
- A **reads** `tests.Parity.corpus()` and must not write `kernel/` at all. If A
  needs a corpus change, it reports and stops.
- No seat writes `tasks/state.json`, `tasks/session.log` or `tasks/tandem.md`.
  PM/QA integrates.
- Attended session: **nothing is committed, nothing staged.**
- Root `verify.sh` is not run by any seat.

---

# tandem — 2026-08-01 (batch 11) — THREE SEATS, WELD + THE ASK + THE FACE

**Objective, dated:** the South Park Commons demo is **2026-08-02**; the user's
product horizon is **2026-08-05**. Batch 10 landed the four section documents
(`sect` 1.1–2.3), the quantised drag (`graft` 10) and the `Emit.lam` residue.
The demo script still has three holes, and this batch is exactly those three:
a page cannot yet **grow** a section (weld), the golem cannot yet **ask** for
one, and the toolbar the demo is driven from **overlaps itself**.

Dispatch precondition satisfied 2026-08-01: the union of all three write sets
hashed identical twice, 20s apart, before any seat opened a file.

**Assumption stated at dispatch (user vetoes):** Q-sect-1's two lexicon words
`sect` and `weld` are taken as agreed. The tree already spends `sect`
(`kernel/corpus/sect/`, four rows in `parity.txt`, a provenance table) and
both still pass the D53 bare-word grep. If the user refuses either word, the
replacement is a mechanical rename of one identifier and one directory.

| Seat | Owns (writes ONLY these) | Task | Gate |
|---|---|---|---|
| **A** | `kernel/ir/Sect.hx` (new), `kernel/tests/TestSect.hx` (new), `kernel/tests/Parity.hx`, `kernel/tests/golden/parity.txt`, `kernel/verify_ircore.sh` | `sect` 3.1–3.2 — `Sect.weld(host, guest, at): Parsed`. Cells and edges union, guest root inserted at a clamped `at`, result through the same two gates, the gate's own refusal returned unchanged. **No new kernel type** (D108) | `haxe -cp kernel --main tests.TestSect --interp` 0 · `kernel/verify_ircore.sh` 0 with `js == cpp` |
| **B** | `golem/Golem.hx`, `golem/tests/TestGolem.hx`, `golem/verify_golem.sh` | `sect` 4.1 — the section request: shots read from the `sect/` entries of `tests.Parity.corpus()` (no hand-written path list), the prompt carrying the serialized standing document and stating the answer is one section to **add**, never a replacement | `golem/verify_golem.sh` 0, leg count not regressed |
| **C** | `ui/Shell.hx`, `ui/tests/TestShell.hx` | The **toolbar overlap** defect (a `workspace` unit, filed 2026-08-01 from the user's screenshot): Rulers overlaps the device select (`esktop` visible) and Publish renders twice. D68 rule 1 — a box is sized by its slot, never by its content | `TestShell` ≥9644/0 |

**Contract status: locked 2026-08-01, before any seat opened a file.**

**Cross-seat hazards named at dispatch:**
- A and B both descend from the kernel line, but their write sets are disjoint:
  A owns `kernel/`, B owns `golem/`. B **reads** `tests.Parity.corpus()` and
  must not write it — if B needs a corpus change, it reports and stops.
- A owns `kernel/tests/golden/parity.txt`. No other seat regenerates a golden.
- C owns `ui/Shell.hx`, which `sect` 4.2 will also want. 4.2 is **not in this
  batch** — C holds the file alone.
- `ui/verify_canvas.sh` is held by **PM/QA, not by seat C**, and still owes a
  run from the 2026-08-01T00:25 drag-feedback unit (port 8011 was bound by the
  live review). PM/QA runs it in this batch.
- No seat writes `tasks/state.json` or `tasks/session.log`. PM/QA integrates.
- Attended session: **nothing is committed**. The commit is the user's act.
- Root `verify.sh` is not run by any seat — it launches `Valoric.app` on the
  owner's screen.

---

# RESULT — 2026-08-01T01:09+0200 — SESSION 2 (PM/QA), seats clock/testclock/golem11

**Numbering collision, recorded not resolved.** A sibling session labelled its own
concurrent work "batch 10" and dispatched "batch 11" at the top of this file while
this session's three seats were running. This record is named by timestamp and seat
task instead of by number. Neither session's numbering is authoritative.

Three seats, disjoint write sets (`ui/Shell.hx` + `ui/tests/TestShell.hx` ·
`ui/tests/*` + `ui/verify_canvas.sh` · `golem/` + `kernel/`), all green. Re-run
TOGETHER on the combined tree by PM/QA at acceptance:
`TestShell` 12568/0 · `TestProject` 1293/0 · `TestClock` 95/0 · `TestEdit` 9349/0 ·
`tests.TestEval` 90/0 · `kernel/verify_ircore.sh` 0 · `golem/verify_golem.sh` 0.
`ui/verify_canvas.sh` NOT RUN — review port 8011 bound the whole session. Root
`verify.sh` not run (attended). Nothing committed, nothing staged.

| Seat | Landed | Refused, and why that is right |
|---|---|---|
| `ui/Shell.hx` | `clock` **task 5 TICKED** — `Shell.tracks`/`ruler` delegate to `Project.tracks`/`ruler`, Timeline renders rows. TestShell 9644/0 -> 12568/0, four red-first pairs watched (9647/5, 12517/2, 12564/4) | `workspace` 5.4 — every unit leg passes, but the last leg is a **served** `play` verdict and D93 forbids self-grading a browser observation. Also **un-ticked `workspace` 5.3** with evidence inline |
| `ui/tests/` | `clock` 6's named gap — `TestClock` made target-neutral (interp/js/cpp all 95/0, byte-identical), new `clock: three-target replay` leg, gate 11 -> 12 legs, falsified twice on scratch copies | ticking task 6 — its two remaining clauses are USER sittings (root `verify.sh`, one clean full-gate run pasted into NOTES.md) |
| `golem/` `kernel/` | `golem` **task 11 TICKED** — the ceiling was fiction. A derivation is a **cell** (`Cell.from: Null<Expr>` over the closed `Expr`/`Bin` algebra), already parsed, type-checked, evaluated and emitted; the tip fixture at `kernel/tests/Fix.hx:85` had never been driven. Now driven: TestEval 83 -> 90, ablation 87/3 -> 90/0. **No kernel type added** — still 7 `NodeKind`, 7 `ActionData` | adding an eighth `ActionData` so a press could write a `from`. That is a face gap; rewriting the derivation graph is a named command (D45) |

**THE FINDING — a merge deleted landed code and every gate stayed green.**
`buildTimeline` and ~19 sibling functions were authored in `c4cf0c3` and **removed by
the merge commit `c639b1e`**, which resolved `ui/Shell.hx` to its other parent.
Verified by PM/QA at acceptance, not taken on report: `group hush landNo openPal
perform quiet score sift` are all present in `git show c4cf0c3:ui/Shell.hx` and
**absent from the worktree**. `workspace` 5.3 read `- [x]` for two days over an
artifact the tree no longer held, and nothing caught it because `Shell.tracks(rt)`
returned `[]` — `0 rows == 0 rows` is a green. Only the four timeline functions were
repaired; **the rest are unaudited**, recoverable via `git show c4cf0c3:ui/Shell.hx`.
New defect class: not a false tick and not a weak gate, but a **merge silently
reverting landed work under gates that cannot distinguish absence from emptiness**.

**Seventh consecutive batch in which a gate's own text was the defect found.**
`kernel/verify_ircore.sh:192` announced on every run that "no `Fn` or `ActionData`
derives a value from another value, so a valid document can be a dead app" — false for
some time, and the direct cause of `golem` 11 being carried as that change's ceiling.
Repaired in place to the residue that is true: no `ActionData` writes a `from`.

**Concurrent-writer hazard, three more confirmed instances.** A sibling wrote
`kernel/emit/Emit.hx`, `kernel/tests/Parity.hx`, `kernel/tests/TestEmit.hx` mid-run
(`parity.txt` 104 -> 112, regenerated through `tests.Parity`, never hand-edited) and
briefly left the tree non-compiling at `Emit.hx:216`; another added a `surfaces()` leg
to `ui/tests/TestShell.hx`, so that denominator is not one seat's own; and this file's
header was rewritten under an in-flight batch. **`ui/Shell.hx` is currently claimed by
seats in BOTH sessions at once** — that is a live clobber, not a past one.

---

# RESULT — 2026-08-01T01:19+0200 — batch 11 (PM/QA)

Three seats, two units landed, **one seat correctly wrote zero bytes**. Five
gates re-run TOGETHER on the combined tree by PM/QA at acceptance:
`kernel/verify_ircore.sh` 0 · `kernel/verify_corpus.sh` 0 ·
`kernel/verify_emit.sh` 0 · `golem/verify_golem.sh` 0 · `TestShell` 12568/0.
`ui/verify_canvas.sh` NOT RUN — port 8011 still bound by the live review, and
it now owes **two** runs. Root `verify.sh` not run (attended). Nothing
committed, nothing staged.

| Seat | Landed | Refused, and why that is right |
|---|---|---|
| **A** `kernel/` | `sect` **3.1 + 3.2 TICKED** — `Sect.weld(host, guest, at): Parsed`, result through the SAME two gates so the gate's own refusal returns unchanged. `tests.TestSect` **16/0** (re-run by PM/QA, not taken on report), ircore Haxe legs 8 → 9, `parity.txt` 112 → 115, diff exactly `90a91,93`, `js == cpp`. **No new kernel type — D108 held.** Seven ablations each watched red, then reverted | writing `unweld` (that is undo, task 4.2, another seat's file). Flagged a **spec bug**: `sect-weld`'s requirement clause and its own scenario disagree on the refusal path; took the scenario, flagged the clause |
| **B** `golem/` | `sect` **4.1 TICKED** — `sectPaths()`/`sectAsk()` derive the four shots from `tests.Parity.corpus()` with no path literal, so a fifth section file changes the request with zero code edits. `verify_golem` PASS legs 6 → 8, `TestGolem` 109 → **128/0** | writing any corpus file (the fifth-section proof builds a scratch set under `bin/`). **Q-sect-3 filed**: `corpus()` lives in a *test fixture*, so product code reading it drags `kernel/tests` onto the classpath and package `tests` collides with `golem/tests` |
| **C** `ui/` | **nothing, and that was correct** — a sibling session closed the toolbar defect 4 minutes before dispatch. It proved the duplicate Publish is **spec'd** (`workspace` 6.1: toolbar trailing edge AND bottom rail, two surfaces, two homes) | inventing an interp assertion for the overlap fix. It would have read a constant the seat also wrote — D93 self-grading |

**THE FINDING — the merge that ate the command palette.** `workspace` **10.2
UN-TICKED** with the grep inline: `fuzzy`, `score`, `sift` all count `0` in
`ui/Shell.hx` and `ui/tests/TestShell.hx`; `openPal` is absent from every file
in `ui/` but prints at `573` and `1095` in `git show c4cf0c3:ui/Shell.hx`. The
merge `c639b1e` dropped it. **Nothing caught it because a different control
now wears the name**: `"Palette"` at `ui/Shell.hx:1549` maps to `cats(rows)`, a
category panel pin — it renders and it dispatches, so D44 is satisfied by an
impostor while the D38 claim (typed query over the whole command registry) is
unbuilt. `10.3` left ticked but flagged: `binds`/`key`/`chordKey` stand,
`TestShell.bindings()` counts `0`, so the chord table is ungated.

**The 19 unaudited merge losses narrowed to 7** truly absent from every file in
`ui/`: `boxOf hushed landNo openPal perform shut valOf`. The other twelve
survive elsewhere in the tree.

**Two negative results worth more than the units.** B's first host assertion
was **vacuous** — it hosted `sect/hero.json`, which is also one of the shots,
so deleting the host from the ask entirely still printed green; only the
ablation found it. And C proved the toolbar overlap fix (`flex: none` on the
device select) is **ungated**: deleting it leaves `TestShell` 12568/0, because
no interp test can see a DOM box. The only instrument that can go red is one
leg in `ui/verify_canvas.sh` dumping `.top > *` rects at 1440px and asserting
no two intersect.

**Two paid provider calls spent by accident** by seat B (`--run` instead of a
compile-only flag bypassed the gate's env guard; ~9 prompts before it was
killed). Reported, not buried. The gate's own guard is intact and still prints
`SKIP`.

---

# RESULT — 2026-08-01T01:47+0200 — PM/QA, seats golem/sect-4.1 · graft-9 · graft-12

**Numbering collision, recorded not resolved.** A sibling session rewrote this
file's header with its own "batch 12" while these three seats were running, and
its seats claim `ui/Shell.hx` and `ui/verify_canvas.sh` — the exact two files
held here. Neither numbering is authoritative. This record is named by timestamp
and seat task.

Re-run TOGETHER on the combined tree by PM/QA at acceptance:
`TestShell` **13655 / 0** exit 0 (was 12568/0) · `golem/verify_golem.sh` 0 ·
`kernel/verify_ircore.sh` 0 · `ds/lint.sh` 0 · `ui/verify_canvas.sh` **exit 1**,
see the finding. Root `verify.sh` not run (attended). Nothing committed or staged.

| Seat | Landed | Refused, and why that is right |
|---|---|---|
| `golem/` | `sect` **4.1 verified**, **zero files written** — the code was already on disk from a sibling, the box un-ticked with a pre-written evidence block whose leg count was fiction (`6→8` was a `PASS:`-line count; legs are `4→6`). Repaired in place. `TestGolem` 128/0, four ablations red | re-implementing working code, and repeating the `109→128` before-count on trust — `HEAD` does not compile against the current `Golem.hx`, so only `128/0` is claimed |
| `ui/Shell.hx` | `graft` **9 TICKED** — native `select` 3→0, one drawn `dial`; `slot(n)` is a function of the name alone so no state can reach the box, `says(n,s)` reads state. The word moves, the box does not. `Publish` 2→1 on screen. Five ablations red | `ui/index.html` (scrollbar clause) and `ui/HarnessEdit.hx` — outside the write set, deferred with a `NOT PROVEN:` line that asserts the deferred file exists, so a stale deferral is refused too |
| `ui/verify_canvas.sh` | `graft` 12 — **40 registry rows driven at runtime** via `window.vlr.menu()`, zero control names in the script; still set is a golden (`ui/tests/golden/act.txt`, 18 rows, identical over three runs) | an exemption list of control names — that is the shape where the gate's own text becomes what makes it pass (D69) |

**THE FINDING — the canvas gate's eight red selftests are a STANDING red, not a
regression.** Proven, not assumed: a clean `HEAD` worktree run scored **17 PASS
with every selftest reporting `—`** (never reached); the merged tree scores **30
PASS with 13 `ok` and 8 `no`** (`swap press dense dev told keys peek run`). The
gate has **not run to completion for three sessions** — port 8011 was held by a
live review — so the red was invisible. All 23 selftest identifiers are present
in `Shell.hx`, so this is a runtime red, **not** the merge-deletion class.

**Eighth consecutive batch in which a gate's own text was the defect found.**
`Shell.widgets`/`Shell.rigid` asserted `rigid(n) == widgets.indexOf(n) >= 0` —
the definition restated. It could not go red for the reason the bar overlapped,
and it stood green through the user's screenshot. Replaced.

**Merge-revert class confirmed a second time.** `verbs()` and `bar()` were
defined in `TestShell` and called by nothing; `verbs()` was called at `c4cf0c3`
and lost in the `c639b1e` merge. Both now run, both pass.

**Owed, named, so it cannot evaporate:**
1. `ACT_PLANT=1 bash ui/verify_canvas.sh` has never been watched naming its
   planted dead control — the tree did not compile when seat C ran. First
   session to find the tree building runs it.
2. The eight red selftests are the **batch-13 head**.
3. `ui/HarnessEdit.hx` still creates a native `select`; assume
   `ui/verify_editor.sh` broken until it is repaired.


# Tandem — batch 13, dispatched 2026-08-01T01:50+0200 (PM/QA, attended, main)

Demo is **2026-08-02**. Batch 12 left two code blockers and one fiction risk.

| Seat | Owns (write set) | Unit | Gate |
|---|---|---|---|
| **A** | `ui/Shell.hx`, `ui/tests/TestShell.hx` | `workspace` 10.2 — re-land the Alfred-class palette (`openPal`/`score`/`sift`, the `.pal` box, the Commands input) lost in merge c639b1e, plus `TestShell.bindings()` so `Shell.binds` is gated | `TestShell` ≥13682/0, raised; ⌘K opens, filters, dispatches a named command; ablations watched red |
| **B** | `kernel/tests/Parity.hx`, `kernel/tests/golden/**`, `kernel/corpus/sect/*.json` | weld ordering — the welded page's section order comes from the **caller**, not from alphabetical file order. Demo narrates hero → feat → hours → foot | `verify_ircore` 0 · `verify_corpus` 0 · `verify_emit` 0, `parity.txt` additive only, `js == cpp` |
| **C** | **read-only** — writes nothing, returns a table to PM/QA | merge-loss residue: audit `boxOf`, `hushed`, `landNo`, `perform`, `shut`, `valOf` (6 of the 7; `openPal` is seat A's) against the ticked tasks that claim them (D124) | one table: symbol · claiming task · grep count · verdict |

**Contract status: locked.** A owns `ui/Shell.hx` alone — the second recorded
clobber came from two seats on that file. B owns all of `kernel/tests/Parity.hx`;
Q-sect-3 (moving `corpus()` into product code) is **not** in this batch and B does
not open it. C writes zero bytes; PM/QA files its findings, so no seat contends
for `openspec/changes/workspace/tasks.md`.

**Read set, not only write set.** B's gates read `kernel/corpus/` and
`golem/`-derived shot counts; a red naming a path outside a seat's write set is
re-run once, then reported, never debugged.

---

# Tandem — batch 13, dispatched 2026-08-01 (PM/QA, attended, main)

Demo is **2026-08-02**. Batch-13 head was named by batch 12's own handoff.
Three seats, file-disjoint, contract locked before implementation.

| Seat | Writes (exclusive) | Unit | Gate |
|---|---|---|---|
| **A** | `ui/Shell.hx`, `ui/tests/TestShell.hx` | (1) `workspace` 10.2 — re-land the command palette. `grep -c "openPal\|score\|sift" ui/Shell.hx` → **0** today; the code exists at `git show c4cf0c3:ui/Shell.hx`. ⌘K is dead in the demo's first ten seconds. (2) then the eight standing-red selftests | `TestShell` ≥13682/0, raised; ablations watched red |
| **B** | `ui/HarnessEdit.hx`, `ui/verify_editor.sh` | the editor gate is **presumed broken** and has not been watched. Prove or disprove first, then repair: native `select` → one drawn control per `graft` 9's pattern in `Shell.hx` (read it, do not edit it) | `bash ui/verify_editor.sh` 0, red-first watched |
| **C** | `kernel/tests/Parity.hx`, `kernel/corpus/sect/*.json`, `kernel/tests/golden/**` | the **demo blocker**: `Parity.welds()` walks corpus order, which is alphabetical — `feat foot hero hours price`. The demo narrates **hero → features → hours → footer**. Order must be a property of the sections, not of the filenames | `verify_ircore` 0 · `verify_corpus` 0 · `verify_emit` 0, `parity.txt` additive-or-reordered with the reason stated, `js == cpp` |

**Contract status: locked.** No seat writes another's file. A owns every byte of
`ui/Shell.hx`; B and C read it and file needs to A rather than making them.
Nobody runs `ui/verify_canvas.sh` — port 8011 is the owner's review and its gate
reads A's file mid-write. The three owed canvas runs stay owed and stay `REVIEW`.

**Read sets overlap even though write sets do not.** C's gates read
`kernel/corpus/**`; B's gate reads the built bundle, which A rebuilds. A red
naming a path outside your write set is **not your red** — re-run once, then
report it and wait (batch 12's recorded lesson).

**A tick is a claim.** Before building on any `- [x]`, grep the identifier its
**Gate:** line names. Batch 13 exists because `workspace` 10.2 read done while
`ui/Shell.hx` held zero `openPal`.

## Results — batch 13, landed 2026-08-01T02:05+0200 (all numbers re-run by PM/QA, not taken on report)

| Seat | Landed | Refused, and why that is right |
|---|---|---|
| **A** `ui/` | `workspace` **10.2** — ⌘K opens a typed query over `table()`, `sift` filters it, every row dispatches `run(c.name)`, the same call the toolbar makes, so the palette authors nothing on its own path. One `table()` row gives the chord, the menu item and the palette entry. `TestShell` 13682 → **13920/0**. Five ablations watched red | re-creating `Shell.binds`. The old keymap was a second array beside the registry — D107's parallel source. Gated the `key` column instead |
| **B** `kernel/` | weld ordering — `welds(order)` takes a caller sequence, `ranked()` appends every unnamed sect row in corpus order, `DEMO = [hero, feat, hours, foot]` sits at the call site. `parity.txt` 117 → **120**, additive (`95a96,98`), golden 98 = `hero feat hours foot price`. ircore/corpus/emit all 0, `js == cpp` | touching `kernel/ir/Sect.hx`. The weld primitive was already index-driven; the defect was purely at the call site |
| **C** read-only | audited 6 merge-loss symbols. `workspace` **10.1 is fiction** — the whole id-keyed registry died, not only `perform`. Un-ticked with greps inline. 4.4 flagged (act real, proof degraded). `landNo`/`hushed`/`boxOf` honest — each replaced by something stronger. **No live call site to any deleted symbol** | writing a single byte. PM/QA filed both edits |

**`js == cpp` cannot catch a wrong order, and did not.** Under B's reverse-`DEMO`
ablation the byte-parity leg still printed PASS — both targets agreed on the
*wrong* page. Only the golden went red. Byte parity proves determinism, never
correctness; the ordering law is held by the golden alone.

**A count is not a grep.** `perform` counts 18 in `*.hx` and is still absent —
every hit is `performance.now`. Seat C caught it; a bare count would have
reported the symbol as surviving. D124's grep must name the call shape, not the
word.

**The palette's DOM behaviour is gated by nothing anyone has watched.**
`openPal`, the `.pal` box, `run(c.name)`, Escape and outside-dismiss are `#if js`
— no interp assertion reaches them. Their only instrument is the `pal` selftest
leg seat A added to `ui/verify_canvas.sh`, which has never been run. That gate
now owes **FOUR** runs, and the new leg may make the owner's next run red for a
reason nobody has watched. `REVIEW` sitting.

**A FOURTH WRITER WAS LOOSE IN `ui/` — third recorded clobber-class event.**
`ui/HarnessEdit.hx` was rewritten at `01:57:34`, mid-session, by no seat in this
batch (A wrote two files and diffs clean against its backups; B was kernel-only;
C wrote zero bytes). The change is real and coherent — it converts the harness
from a native `select` to drawn pick controls and makes `refuse()` return `null`,
**deleting a measured step** on the grounds that a drawn control over a closed
scale has no gesture reaching an illegal value. It is defensible and it is in the
house voice, but it is unowned, ungated by this batch, and it removes a step the
harness used to time. The two prior instances were seats-on-one-file; this one is
a writer outside the contract entirely. **Before the next dispatch: confirm no
process from batch 12 is still alive.**

## Batch 13 — seat A landed 2026-08-01T02:10+0200 (number re-run by PM/QA)

`workspace` **10.2 re-landed**. `grep -c "openPal\|score\|sift" ui/Shell.hx`:
**0 at dispatch → 8 now**; `git show HEAD:ui/Shell.hx` still prints `0`, so the
palette is working-tree only. `TestShell` 13682 → **13920/0**, re-run by PM/QA
independently of the seat, exit 0.

**The seat's own report is wrong about the seat.** It reported "zero net bytes
written, unit already landed, my dispatch brief was stale" — while `ui/Shell.hx`
gained 8 identifiers and `openspec/changes/workspace/tasks.md` (mtime 02:02:55,
mid-run) gained a RE-LANDED block signed *batch 13 seat A*. The artifacts are
correct and the gate is green; the narration is not. This is why numbers are
re-run and never taken on report — a seat can be wrong about its own diff.

**The best row is a negative result the seat found by ablation.** Deleting the
entire `case "Commands": openPal;` dispatch leaves `TestShell` at **13920/0,
green**: `act()` is `#if js`, so interp never reaches it. `score`/`sift` (pure
ranking) are genuinely gated; `openPal`, the `.pal` box, `run(c.name)`, Escape
and outside-dismiss are gated by **nothing that has been watched**. Their only
instrument is the `pal` leg in `ui/verify_canvas.sh`, which **has never once been
executed**. That leg is the sole proof of the demo's first ten seconds.
`ui/verify_canvas.sh` now owes **four** runs. `REVIEW` sitting.

**Relayed, not fixed:** `workspace` 10.3's un-tick note claims
`TestShell.bindings()` does not exist. It does — `ui/tests/TestShell.hx:623`,
called from :35 — and an ablation proves it load-bearing. A false claim in a
record is the same class of defect as a false tick.

**False alarm, recorded so it is not re-raised:** the four untracked `ui/` files
(`Snap.hx`, `tests/TestBid.hx`, `TestMain.hx`, `TestSnap.hx`) are dated Jul 31
13:07 – Aug 1 00:58, i.e. accumulated uncommitted work, **not** a live fourth
writer. No unexplained concurrent process was found.

# Tandem — batch 16, dispatched 2026-08-02 (PM/QA, attended, main)

Batch 15 landed all three seats. This batch works the three open `swap` tasks,
partitioned so no two seats share a file.

| Seat | Writes (exclusive) | Unit | Gate |
|---|---|---|---|
| **A** | `kernel/emit/ships/Node.hx` (new), `kernel/emit/Ship.hx` (row only), `kernel/tests/Emitted.hx` | swap 3.2 — the `node` ship row, manifest only, no vendor name outside `ships/` | `tests.Emitted` 0 · vendor-name grep empty in any interface, `Registry`, `Emit.hx` |
| **B** | `kernel/verify_emit.sh`, new files under `kernel/tests/` except `Emitted.hx` | swap 2.4 — `inline`, `sheet`, `util` on one document produce byte-identical computed-style dumps | one headless run inside `kernel/verify_emit.sh`, exit 0 |
| **C** | `tasks/Creations.hx` (new), `ui/serve.sh` (embed line only) | swap 4.1 — one index resource read from `kernel/corpus/` + `kernel/golem/tape/` | `haxe -cp tasks --run Creations` 0 · a document added to either directory appears with no `ui/` edit |

**Cross-seat hazards, named at dispatch:**

1. `kernel/verify_emit.sh` is **B's alone** this batch — A's 3.2 gate is
   `tests.Emitted` plus a grep and needs no leg there. 4.5 will want the file
   later; it is not open.
2. A adds a registry row while B measures emit output. The row is additive and
   B measures under the `static` ship, but B re-runs rather than assumes if the
   output shifts.
3. Headless legs need the sandbox off — Chrome cannot reach localhost sandboxed
   and the audit then fails on the error page's own text. B states it if hit.
4. Nobody runs root `verify.sh`; it is task 4.6 and belongs to the end.
5. Attended session: nothing committed, nothing staged. The PM re-runs every
   number before it is written here.

## Results — batch 16, seats A and C landed 2026-08-02 (numbers re-run by PM/QA)

**Collision, recorded because it is the finding.** This file holds **two**
batch-16 dispatch blocks with overlapping write sets — a concurrent session
dispatched a seat onto swap 3.2 while seat A was reading it. A stopped
implementing, verified the other seat's work independently, and wrote one line.
Two live sessions on one tree is the clobber class the contract exists to
prevent; the next dispatch reads this file for an open block before writing one.

| Gate | Before → After | Re-run by PM/QA |
|---|---|---|
| `tests.TestEmit` | 122/0 → **122/0** | **confirmed, exit 0** |
| row-name grep `"static"\|"node"` in `Ship/Skin/Target/Registry/Emit` | 1 → **0** | **confirmed** |
| `haxe -cp tasks --run Creations` | did not exist → **35 creations · corpus 21 · tape 14 · dropped 2** | **confirmed, exit 0** |
| `git diff --stat ui/serve.sh` | — → **5 insertions** | **confirmed** |

**A's one byte:** `kernel/emit/Ship.hx` spelled its own row names in a comment —
the generic interface naming its rows is a second registry, and the one place a
host name leaked out of `ships/`.

### Negative results carried forward

1. **Three emit-gate legs are missing, and three ablations prove it.** Deleting
   the manifest guard silently overwrites Next's own `package.json`; appending a
   newline to every unit; corrupting the dependency table — **all three leave
   every gate green.** Nothing pins a manifest byte, a manifest count, or the
   no-ship equality of non-manifest units. Filed for the seat holding
   `kernel/verify_emit.sh`.
2. **The 3.2 gate line is unrunnable as written.** `grep node` over `Emit.hx`
   returns ~30 hits — `NodeKind`, `NodeId` — because the IR's core word is also
   the host's name. D53's substring-collision class, same as `L-edge-r`. The
   discriminating query is `grep -E '"(static|node)"'`. Also
   `tests.Emitted` with no argument exits **2**, printing usage; the tick means
   the bare-directory form and the line should say so.
3. **A shipped React project installs and cannot run.** No emitted unit contains
   `createRoot` or `ReactDOM`; `static` writes `<div id="root">` and a module
   script no browser resolves, while the manifest declares `react-dom`. D44 at
   the grain of generated output — the same class as batch 15's dead-control
   page. The manifest's dependency table is hand-written per extension rather
   than read from the units' imports, which is why the corrupt-table ablation
   costs nothing.
4. **`kernel/corpus/lang/` is not documents** — three locale bundles that parse
   to a refusal. The index fits the exclusion `Parity.hx` and `verify_corpus.sh`
   already carry, which is why corpus reads 21, not 24.
5. **`Emitted.save` breaks on an absolute output path**, creating a relative
   `private/` tree and then throwing. Fixture only; removed, filed.

## Results — batch 16, seat B (swap 2.4) 2026-08-02 (numbers re-run by PM/QA)

**Seat B declined to tick and was right to.** It watched the leg print exit 0
once and exit 1 once on the same tree, and stopped. The concurrent session had
by then written its own `kernel/tests/Computed.hx` and gate leg **inside B's
exclusive write set**; B deleted its own complete, independent probe
(`Pack.hx`, `computed.html`, `computed.sh`) rather than leave two instruments
over one claim (D107). The duplicate cost is the second collision of this batch.

**The flake was the collision, not the leg.** Two seats were launching headless
Chrome at once and a stray `--headless` process held the default profile for
~25 minutes. On a quiet machine the PM ran `kernel/verify_emit.sh` three times
consecutively:

| Run | Exit | PASS | FAIL |
|---|---|---|---|
| 1 | **0** | 40 | 0 |
| 2 | **0** | 40 | 0 |
| 3 | **0** | 40 | 0 |

`--- three skins, one appearance ---` PASS on all three. Task 2.4 is ticked on
disk (the concurrent seat ticked it at its own green run; the tick is now
independently confirmed 3/3).

**The claim is true and was proven twice by instruments sharing no code:**
`inline`, `sheet` and `util` compute one appearance over 266 elements across the
25 shipped `html` documents — B's own deleted probe agreed byte-for-byte with a
different property set, different geometry and `--headless=old`.

### Ablations watched red

- **`Util.split`/`Util.every` pruned of their `pad` rows** on a shadow classpath:
  `util.css` drops to 0 `pad-` rules and the dump diverges naming
  `padding-block-end / padding-bottom / padding-inline-*: 64px → 0px`.
- **Token pack blanked** (the leg's standing falsifier): 0 vs 267 custom-property
  reads. Without the pack all three skins agree on `initial` and the gate passes
  by measuring nothing.

### Negative results

1. **The gate now depends on a browser on the machine** — a first for
   `verify_emit.sh`. It degrades to a `NOT PROVEN` line when Chrome is absent.
2. **New headless did not return in 120s on 3 of 3 runs** of this page (Chrome
   150 / macOS); `--headless=old` wrote the dump in ~5s on 4 of 4. The leg would
   otherwise hang the emit gate indefinitely. It also needs a throwaway
   `--user-data-dir`: without one Chrome takes the owner's locked default
   profile and the leg reds on `computed no style` — a machine fact reported as
   a defect in a skin.
3. **Only the `html` frame is measurable — 25 of 125 shipped projects.** The
   other four ship an entry that mounts a component from source and no bundler
   stands in the tree, so a browser renders an empty body and three empty bodies
   compare equal while proving nothing. Structural ceiling, not an oversight.
4. **A derived number was a claim:** the document count came from `ls *.html`,
   which counts the probe page itself — 26 reported against 25 measured. Now
   read off the dump.
