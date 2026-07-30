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
- [ ] 4. `ui/Shell.hx` — `Play` writes the clock cell only, by the frame's
      elapsed delta, through `Eval.pulse` and the existing `into()` seam so
      every run leaves a version behind. The registry entry is absent when the
      document names no clock, so toolbar, menu, palette and keymap lose it
      together. Test: an unrelated `TInt` cell is unchanged after a run; the
      counter document exposes `Play` nowhere; stop/resume continues from the
      stopped value.
- [ ] 5. `ui/Project.hx` — motion-carrying as the one-hop edge read; Timeline
      track rows and the inspector's motion rows both derived from it; the
      ruler reads the clock cell's value. Test: one edge ⇒ one row; edge
      removed ⇒ zero rows with ruler and header intact; the two surfaces agree
      over generated documents; the ruler's leading value equals the snapshot's
      cell value.
- [ ] 6. **Gate.** Extend `ui/verify_canvas.sh` (or a `clock` section within
      it) and re-run root `verify.sh`: byte-identity of the three fixtures,
      both gate-2 refusals, the three-target determinism replay, the no-timer
      grep, `Play`-absent-without-a-clock, only-the-clock-moves, and the
      two-surfaces-agree property. Print the `NOT PROVEN:` line for
      frame-exact replay. Red/green: reverting task 4's single-cell write to
      the old advance-every-`TInt` behaviour must fail the gate. Paste the
      full output into NOTES.md.
- [ ] 7. Correct `workspace`'s Motion text where it now understates the tree:
      the `workspace-shell` spec's stand-in note is removed and its Play and
      Timeline bullets point at this capability. No new requirement — the law
      lives here.
