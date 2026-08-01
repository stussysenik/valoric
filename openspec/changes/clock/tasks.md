# Tasks: clock

> **Language: Haxe (D1 agreed).** Depends on: `kernel`, `workspace`.
> Implementation in a fresh student session — never this one.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/clock/NOTES.md` and stop that task — never improvise around
it.

- [x] 1. `kernel/ir/Ir.hx` — `App.clock: Null<CellId>`; gate-2 check refusing
      a clock that names no cell or a cell that is not `TInt`, path-qualified
      at `clock`. Test: both refusals with exact paths, a valid clock parses.
- [x] 2. `kernel/ir/Ser.hx` + `Parse.hx` — the optional `clock` key, emitted
      iff present, accepted in the closed key set. Test: `counter.json`,
      `kitchen.json` and the parity golden re-serialize byte-identically with
      no `clock` key; a clock-bearing document round-trips byte-identically on
      `--interp`, `--js`, `--cpp`.
- [x] 3. Determinism proof — advance a clock-bearing document through a
      recorded delta sequence twice and across the three targets; canonical
      states byte-identical. Add the grep asserting no `kernel/` module
      references a date, time, or timer API.
- [x] 4. `ui/Shell.hx` — `Play` writes the clock cell only, by the frame's
      elapsed delta, through `Eval.pulse` and the existing `into()` seam so
      every run leaves a version behind. The registry entry is absent when the
      document names no clock, so toolbar, menu, palette and keymap lose it
      together. Test: an unrelated `TInt` cell is unchanged after a run; the
      counter document exposes `Play` nowhere; stop/resume continues from the
      stopped value.
- [x] 5. `ui/Project.hx` — motion-carrying as the one-hop edge read; Timeline
      track rows and the inspector's motion rows both derived from it; the
      ruler reads the clock cell's value. Test: one edge ⇒ one row; edge
      removed ⇒ zero rows with ruler and header intact; the two surfaces agree
      over generated documents; the ruler's leading value equals the snapshot's
      cell value.
      **DERIVATION (2026-08-01, seat A session 1):** `Project.moves/tracks/ruler`
      landed, `TestProject` 1250/0 → 1293/0.
      **CONSUMER (2026-08-01, seat A session 2):** `Shell.tracks(rt)` is
      `[for (t in Project.tracks(rt)) t.name]` and `Shell.ruler(rt)` — a new
      parameter; it took none — is `Project.ruler(rt)`. Both had stood as
      stubs returning `[]` and a token scale with no document in it, so the
      Timeline drew zero rows for a clock document. Red-first watched:
      `9647 passed, 5 failed` naming all four legs (one row, its kind, the two
      surfaces disagreeing, the ruler leading with `0 ms`), then `12519/0`.
      The inspector row is `Clock`, not `Motion` — `kernel/scale/Scale.hx:501`
      already spends `Motion` on the style algebra's duration axis.
      Two corrections the red forced, both kept: the moving part reads
      **`Label`** (`Say.kind` of `NText`), and a document naming no clock now
      leaves the ruler's five marks **empty** rather than printing a `0 ms`
      token scale — a time reading with no clock behind it is a number that is
      true of nothing. `slots()`'s old `ticks[0] == "0 ms"` assert encoded the
      pre-clock stand-in and was rewritten to the clock-less contract.
- [ ] 6. **Gate.** Extend `ui/verify_canvas.sh` (or a `clock` section within
      it) and re-run root `verify.sh`: byte-identity of the three fixtures,
      both gate-2 refusals, the three-target determinism replay, the no-timer
      grep, `Play`-absent-without-a-clock, only-the-clock-moves, and the
      two-surfaces-agree property. Print the `NOT PROVEN:` line for
      frame-exact replay. Red/green: reverting task 4's single-cell write to
      the old advance-every-`TInt` behaviour must fail the gate. Paste the
      full output into NOTES.md.
      **Partial (2026-08-01):** the `clock` section and its named red/green leg
      are in `ui/verify_canvas.sh` and both directions were watched print; the
      `NOT PROVEN` frame-exact line is added. The three-target determinism
      replay is now closed too: `ui.tests.TestClock` prints through a
      `#if js`-guarded `say` instead of `Sys.println`, builds and runs
      byte-identically on `--interp`, `--js` (node) and `--cpp`, and the
      `clock: three-target replay` leg diffs the three streams. Both its
      directions were watched go red on a scratch copy. Still open: root
      `verify.sh` (not an agent's to run — it launches `Valoric.app`), and the
      full canvas gate as one run (`ui/verify_canvas.sh` refuses at line 11
      while the user's review port 8011 is bound). Both are USER/DEVICE
      sittings. Detail in NOTES.md.
- [x] 7. Correct `workspace`'s Motion text where it now understates the tree:
      the `workspace-shell` spec's stand-in note is removed and its Play and
      Timeline bullets point at this capability. No new requirement — the law
      lives here.
      **TICKED 2026-08-01 (batch 14, seat C).** Two halves:
      (1) the `workspace-shell` spec's Motion section already points at this
      capability at HEAD (f87697e, verified not by this seat): the Play bullet
      reads "normative in the `clock` change's `motion-clock` capability — not
      here", the Timeline bullet "normative in `motion-clock`", and the
      original stand-in phrasing ("starts scrubbing time", "triggering
      evaluation time advance") is gone. No edit needed there — the spec's
      own history already removed it.
      (2) `workspace/tasks.md` 5.5 still understated the tree in its NAMED
      LIMIT: "no node kind carries motion (`tracks()` is empty, which is why
      5.3's timeline has zero rows)". Corrected against the tree —
      `Project.moves/tracks/ruler` (ui/Project.hx:259/274/286) are the
      one-hop clock-edge derivation, `Shell.tracks(rt)`/`Shell.ruler(rt)`
      read them (ui/Shell.hx:426/433), `buildTimeline()` draws one `.tl-row`
      per `tracks(rt)` under the `Track` header (ui/Shell.hx:2253), and the
      inspector's motion row is the same derivation — `Say.rows` pushes
      `{name: "Clock", val: Project.ruler(rt)[0]}` (ui/Project.hx:713).
      Corrected text records the surviving limit (rows come from `Say`, never
      a Motion-only panel) and points at `motion-clock`. No new requirement
      was added — the law lives in `motion-clock/spec.md`.
