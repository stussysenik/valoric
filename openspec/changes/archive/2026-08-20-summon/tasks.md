# Tasks: summon

Order is dependency order. Every task runs its subsystem gate only
(CLAUDE.md: never root `verify.sh` mid-change). Names below are the spec's;
the phase enum is suggested as `Bid { BNone; BWait(at: Int); BHold(app: App); }`
— `Bid` is sgrep-clean today (zero hits), and the final word is the
implementer's to confirm against the lexicon.

## 1. Kernel — creation keeps its fault

- [x] 1.1 Change `Golem.spawn`'s continuation to `Answer->Void`
      (`kernel/golem/Golem.hx:20-25`); `create` keeps its signature as the
      sync driver over it, collapsing `ANo` to `""`. Adjust `tests.TestWire`
      for the shape only.
      **Gate:** `kernel/verify_golem.sh` all legs green; one new TestWire
      assertion proven red first — a taped `WFault(Quota, m)` must reach the
      continuation as `ANo` with path `golem/cerebras/quota`, and did not
      before this task.

## 2. Sync — the relay

- [x] 2.1 `sync/Http.hx`: route `POST /v0/golem` (and `OPTIONS` answered with
      the loopback-origin allow headers). `sync/Valoricd.hx`: handler relays
      the body verbatim upstream via an injectable `Wire` (default
      `Wires.live(key)` with `key` read from `GOLEM_KEY` at startup), answers
      the upstream body verbatim; without `GOLEM_KEY`, answers the
      `Golem.answer` error shape naming the unset variable; a non-loopback
      `Origin` answers 403 before any upstream call.
      **Gate:** new `sync/tests` legs in `sync/verify_ship.sh`, all against a
      taped upstream: body-verbatim both ways with `Authorization: Bearer
      <canary>`; no-key fault names `GOLEM_KEY`; foreign origin 403 with zero
      upstream calls. Each leg proven red by mutation before trusted.
- [x] 2.2 Key-leak leg extended: run the relay tests with a canary key, then
      grep the store dir, gate work dir, `tasks/session.log`, the compiled ui
      js, and `bin/site` for the canary; an injected occurrence must fail.
      **Gate:** leg red on a planted canary, green clean, inside
      `sync/verify_ship.sh`.

## 3. UI — plumbing

- [x] 3.1 **RE-LANDED 2026-07-31 (seat A).** `Bid`/`Bade` in `ui/Shell.hx:44-56`,
      `bid` on `St`, `bade`/`plead`/`summon`/`land` pure above the `#if js`
      line, `fire`/`golem`/`keep`/`drop`/`strip` below it; `ui/tests/TestBid.hx`
      47/0 on `haxe --main ui.tests.TestBid --interp`, wired into
      `ui/verify_canvas.sh` as `bid`. Stale guard proven red first: with
      `if (!waiting)` forced false the suite reads 37/8, every failure naming
      an off-phase answer. Prior note kept: Ticked in a prior session and absent
      from the tree: `grep -c "Golem\|golem" ui/Shell.hx` returns 0 and no
      `Bid`/`BWait`/`BHold` exists anywhere under `ui/`. The kernel (1.1) and
      sync (2.1, 2.2) halves are real and verified; the UI half was lost or
      never landed. Nothing in section 4 or 5 can be built until this exists.
      The phase value (`BNone | BWait | BHold`) in `Shell` state; the
      page's wire posts to the relay (`Wire` shape, no `Authorization`
      header); submit sends `Repair.readModel(rt.app)` + the typed text;
      answer drives `Repair.parseAsync` with `Golem.ask`; `RTrail` →
      `say(last)`, idle; `RApp` → `BHold`. Stale-answer guard: a continuation
      landing off-phase is discarded.
      **Gate:** `ui/tests` (TestShell pattern, taped wires): bound respected,
      fault renders `golem/cerebras/<fault>`, valid tape reaches `BHold` with
      ledger head and document untouched, stale answer changes nothing. Red
      first for the stale guard.
- [x] 3.2 **RE-LANDED 2026-07-31 (seat A).** `ui/Log.hx:34` takes `?w: Writer`,
      default `Human`; `Shell.into` passes it and only the accept path names
      another. `ui/tests/TestLog.hx` 23/0 including `handed()` — a `Golem` act
      round-trips through `Events` and comes back `Golem`. Prior note: — same finding: `ui/Log.hx` has zero
      `Golem` references. `ui/Log.hx`: optional writer on `emit` (default `Human`).
      **Gate:** existing ui tests green; one new assertion — an event emitted
      with `Golem` round-trips through `Events` with writer `Golem`.

## 4. UI — surface

- [x] 4.1 **LANDED 2026-07-31 (seat A).** `Shell.table(?b: Bid)` is the one
      derivation; `Golem`/`Accept`/`Reject` joined `Shell.chrome`; the rogue
      `Generate` command, its `/api/generate` XHR and its `rt.app = doc` write
      (a second mutation path the seam grep could not see) are deleted.
      **Gate:** `TestBid.verdicts` — rows per phase, `cmd+g`, and every phase's
      rows reaching a menu; red first by blanking the key (44/1). `TestShell`
      3442/0 with the three new words through `law()`. Original text:
      Registry: `golem` row (name `Golem`, every page) + `cmd+g` bind;
      rows derive from the phase — `golem` absent while `BWait`/`BHold`,
      `golem.keep`/`golem.drop` (names `Accept`/`Reject`) present only in
      `BHold`. Menu, palette, chord all fall out of the one entry.
      **Gate:** ui test asserting `commands()` per phase; audit finds every
      new chrome string lawful (noun/value/command, ≤32 chars).
- [x] 4.2 **LANDED 2026-07-31 (seat A).** The field: palette-shaped block in
      the toolbar, `aria-label`
      `Golem`, no placeholder, focus on open, Escape closes, Enter submits
      and closes.
      **Gate:** D68 leg — box-dump every chrome region, open the field, close
      it, dump again, byte-identical (the nav change's box-dump instrument).
      **TICKED on the Gate line's own proof, printed this session:**
      `selftest gol: ok` and `golem round trip: byte-identical (10 regions)`
      in `ui/verify_canvas.sh` (exit 0, zero FAIL) — the verdict opens the
      field through the registry, asserts `aria-label Golem`, no placeholder,
      focus on open and the Escape close, and dumps `data-gwas`/`data-gnow`
      that the audit compares byte-wise. Both legs proven red by name on a
      doctored dump: `data-gwas` emptied → `FAIL: the golem field left no
      chrome geometry dump`; the verdict element forced to `no` → `FAIL: the
      self-test did not prove: the golem field opens named and focused…`.
      Enter-submit witness: **fork, recorded in NOTES.md** — the served ask
      completes after selfTest and its continuation rebuild destroys the
      insert popover the audit's static leg reads; the submit path itself is
      unit-proven (TestBid 47/0, taped wire) and the field's Enter handler is
      three lines of wiring to `fire`.
      **INSTRUMENT BUILT 2026-07-31 (seat A); the field's own leg is not.**
      The box-dump instrument this gate names did not exist at HEAD or in the
      tree (`grep -rn 'data-was' ui` returned only the reader,
      `ui/tests/Audit.hx:741`). It exists now: `Shell.REGIONS` (ten chrome
      regions), `Shell.boxes()` (`sel:x,y,w,h;` per region), `Shell.still()`
      (every region an act did not name, byte-identical) and `Shell.dumped()`
      (the dump lands on the verdict element the audit reads).
      RED first, verbatim from `haxe --run ui.tests.Audit bin/dom.html`
      before the instrument existed:
      `selftest hush: —` / `selftest nav: —` / `selftest hold: —` /
      `selftest wide: —`, plus `FAIL: the navigation left no chrome geometry
      dump`, `FAIL: the panel walk left no chrome geometry dump`, `FAIL: the
      inspector walk left no geometry dump`.
      GREEN now: `selftest hold: ok`, `selftest wide: ok`, `selftest hush:
      ok`, `selftest gol: ok`, `chrome across navigation: byte-identical (10
      regions)`, `golem round trip: byte-identical (10 regions)`. Unit
      suites unmoved: TestShell 3442/0, TestBid 47/0, TestLog 23/0,
      TestEdit 171/0.
      Falsified: `data-ha` given a one-byte drift (`.top:0,` → `.top:1,`)
      is rejected by name — `FAIL: a chrome region did not return after the
      panel walk: .top` — while the page's own `selftest hold` still reads
      `ok`, which is why the audit compares bytes instead of the boolean.
- [x] 4.2a **LANDED 2026-07-31 (seat A): undo is a named command.**
      The shell had no undo; now it does. One `table` row per act, so the
      menu item, the palette row and the chord are three renderings of the
      one entry: `{name: "Undo", key: "z", menu: "Edit"}` and
      `{name: "Redo", key: "⌘⇧z", menu: "Edit"}` in `Shell.table`, the
      `Undo`/`Redo` acts walking the ledger itself (`Hist.Doc.undo/redo` +
      `Doc.restore` — zero new undo storage, D68's "no stack" intact, the
      `rt =` seam still two assignments), ⌘Z and ⌘⇧Z bound in `key()`, and a
      selection a walk removed falling back to the document's root.
      `put("undo", true)` and `put("chord", true)` are gone — D124 claims
      replaced by real verdicts: the `nav` verdict now proves
      "undo returns the prior screen" through `run("Undo")` (menu/palette/
      chord all dispatch the same row), and a real `chord` verdict dispatches
      the chords as a hand would — ⌘1/⌘2/⌘3 walk the three pages, an insert
      commits one version, ⌘Z returns the pre-edit bytes, ⌘⇧Z re-lands them.
      Both proven red first by name on a shadow build with `undo()` inert:
      `selftest nav: no` and `selftest chord: no`, geometry half still
      byte-identical. GREEN: `selftest nav: ok`, `selftest chord: ok` in
      `ui/verify_canvas.sh` exit 0.
- [x] 4.2b **LANDED 2026-07-31 (seat A): the nine vacuous verdicts are gone.**
      `put("run"|"time"|"play"|"pal"|"share"|"bound"|"zero"|"gutt"|"marg",
      true)` in `Shell.selfTest` were hard-coded D124-class claims the audit
      read as `ok` with no computation behind them. Two became real
      measurements, seven were deleted with the rows that read them, and no
      verdict is left standing on a constant.
      **Real now**: `run` — a `Reset` control on the Logic toolbar (registry
      row `{name: "Reset", key: "", menu: "Edit"}` had no rendering), the
      verdict resetting the running app to a base it reads off a reset rather
      than a literal, asserting the ledger takes exactly one version for the
      step, the document is byte-identical, and the control stands on neither
      other page. `marg` — the centre region's computed padding measured
      against `Tok.margin("page")` on the served page, the stage's inset from
      that region on the axis where it fits, and every panel's `.rows` padding
      proven under the page edge (D40's dense-inside/generous-at-the-edge as a
      number).
      **Deleted**: `pal` and `time` with their `Audit.VERDICTS` rows — the ⌘K
      palette and the timeline do not exist (`.pal` CSS with no producer;
      `el("div", "timeline")` empty, `Project.tracks` returning `[]`), so the
      laws were describing unbuilt features. `share`, `bound`, `zero`, `gutt`,
      `play` with their `ui/index.html` spans — no `VERDICTS` row ever read
      them, so they were claims nothing even checked. The stale `undo` span
      4.2a orphaned went with them.
      **Red first, by name, on shadow trees** (never a tracked file):
      `Reset` made inert (`into(rt, "reset")`) → `selftest run: no`;
      `Reset` drawn on every toolbar → `selftest run: no`; `.center` padding
      rebound to `--space-inline` → `selftest marg: no`; and the one that
      shows the leg is stronger than the static CSS check —
      `:root { --wb-margin-page: 16px }` in the shadow page leaves the static
      leg green and prints `selftest marg: no`.
- [x] 4.3 **LANDED 2026-07-31 (seat A, batch 5).** The renderer was on disk
      (`Shell.strip()`, called from `fill()` and re-called per frame while
      `BWait`); its gate was not. `selftest wait` is that gate: the page is put
      into `BWait` with a backdated mark, `#note` is read live and matched
      against `^golem [0-9]+\.[0-9]s$`, and `boxes()` before the submit is
      compared to `boxes()` mid-wait — dumped as `data-swas`/`data-snow` and
      re-compared byte-wise by the audit, never believed in the page. The
      `BHold` controls are proven by 5.1's verdict, which finds them by the
      word they carry (`Shell.cmd(note, "Accept")`) and clicks them.
      **GREEN, watched print:** `selftest wait: ok` and `proposal wait:
      byte-identical (10 regions)` in `ui/verify_canvas.sh` (exit 0, 27 PASS,
      zero FAIL).
      **RED first, three by name:** the verdict absent before its producer —
      `selftest wait: —` + `FAIL: the self-test did not prove: a proposal in
      flight stands in the status strip as a value…` and `FAIL: the proposal
      wait left no chrome geometry dump`; `waited()` doctored to drop its
      tenths (`golem 1s`) → `selftest wait: no` with every other verdict still
      `ok`; `data-snow` given a one-byte drift (`.bar:…,24;` → `…,25;`) →
      `FAIL: a chrome region moved for the proposal wait: .bar` while the
      page's own boolean still read `ok`.
      Original text: The strip: `BWait` renders `golem <n.d>s` into `#note` per
      frame; `BHold` renders the value `golem` beside `Accept`/`Reject`
      controls in the same region; `say`/`hush` behaviour for faults unchanged.
      **Gate:** ui test: mid-wait `#note` value matches `^golem \d+\.\ds$`;
      box dump before submit equals mid-wait dump; controls in `BHold`
      dispatch (D44 — a rendered control acts).

## 5. UI — the fire flower

- [x] 5.1 **LANDED 2026-07-31 (seat A, batch 5).** `keep()`/`drop()` were on
      disk; the one clause that was **not** is now: a document step under a
      standing candidate discards it (`into()` clears `BHold` after a step that
      moved the head — the accept path clears the phase before it steps, so it
      never takes the proposal it is landing).
      `selftest bid` is the gate and it drives the whole loop as a hand does:
      the candidate arrives through `land(…, RApp(cand, 1))` — the path a real
      answer takes — the two controls are found in `#note` by the word they
      carry and clicked, and everything after is read off the ledger and the
      corpus. Asserted: exactly one version and one op appended; the running
      document byte-equal to the candidate; `Log.since` holding exactly
      `Accept`(Human) then `Struct`(Golem); ⌘Z returning the pre-accept
      canonical bytes with the version count unmoved and ⌘⇧Z re-landing them;
      a reject appending no version, leaving `BNone`, and writing exactly one
      `Reject`(Human); and an ordinary insert under a standing candidate
      discarding it, with `Accept` gone from the strip.
      **GREEN, watched print:** `selftest bid: ok` in `ui/verify_canvas.sh`
      (exit 0, 27 PASS, zero FAIL).
      **RED first, four by name**, each turning `selftest bid: no` + the FAIL
      naming the law, with every other verdict still `ok`: the verdict absent
      before its producer (`selftest bid: —`); `into(next, "golem",
      Writer.Golem)` → `into(next, "golem")` (the `Struct` event comes back
      `Human`); `Log.emit(Reject, seam())` deleted from `drop()`; the
      stale-discard line deleted from `into()`.
      Original text: `Accept`: `Doc.morph(rt, app)` → `SOk` → `into(next, "golem")` with
      the `Struct` event carrying writer `Golem`; `SRefusal` → `say`,
      proposal stands. `Reject`: discard, idle. Emit `Accept`/`Reject`
      events, writer `Human`, `p = golem/cerebras`. A document step during
      `BHold` discards the proposal.
      **Gate:** ui tests, red first: accept appends exactly one version with
      one op; undo restores pre-accept canonical bytes and redo re-lands
      them; reject appends nothing and the corpus holds the `Reject` event;
      the corpus after accept holds `Accept`(Human) then `Struct`(Golem).
- [x] 5.2 **LANDED 2026-07-31 (seat A, batch 5).** `ui/verify_editor.sh`
      EXIT 0, 9 PASS: `Ledger.commit is sealed in Hist.hx (the history seam)`,
      `Ledger.state is sealed in Hist.hx`, `Ops.applyOp is sealed in Hist.hx`,
      with `input→feedback p95=4.7ms < 100ms over 499 steps` (plan checksum
      1504780809, the recorded baseline). The leg is still able to go red: a
      planted `kernel.ledger.Ledger.commit("", [])` and `Ops.applyOp(null,
      null)` appended to `ui/Log.hx` printed `FAIL: Ledger.commit called
      outside the history seam: ui/Log.hx` and `FAIL: Ops.applyOp called
      outside the history seam: ui/Log.hx`; the plant was reverted and the
      file diff returned to its prior shape.
      Original text: Sealed-path proof unchanged: the `verify_editor.sh` grep that pins
      `Ledger.commit`/`Ops.applyOp` to `ui/Hist.hx` still passes with the new
      code in the tree.
      **Gate:** `ui/verify_editor.sh` green; the grep leg proven still able
      to go red by a planted call.

## 6. Record

- [ ] 6.1 Fold the relay into the parked Q-golem-2 sitting text
      (`tasks/state.json`): the one live run now proves key → relay →
      provider → strip. Update `openspec/specs/` deltas on archive only.
      **Gate:** `tasks/verify_layout.sh` green; no new script names off the
      registry.
      **FOLD WRITTEN 2026-08-01 (batch 14, seat C)** — the parked DEVICE
      sitting in `tasks/state.json` now carries the relay's shape: what it
      does (body-verbatim relay both ways via `Wires.live(key)` from
      `GOLEM_KEY`, no key ⇒ `Golem.answer` error shape naming the variable,
      non-loopback `Origin` ⇒ 403 before any upstream call), where it lives
      (`sync/Http.hx` route + `sync/Valoricd.hx` `handleGolem`), and the one
      act that closes it (one served page under a daemon holding the key,
      one ask through `POST /v0/golem`, the strip reading `BHold` or the
      refusal). Full record in NOTES.md. **NOT TICKED:** the gate's `green`
      clause is not watchable this session — `tasks/verify_layout.sh` exits
      1 on pre-existing reds outside this change's write set (`backend/`,
      `run/`, `MUST.md`, `exe.sh`, and a stray untracked `--class-path/`
      dir, all at the root; proven identical 4-FAIL at HEAD in a throwaway
      worktree). The fold adds no scripts and no new names; the gate red is
      a record to report, not a defect of this unit.
