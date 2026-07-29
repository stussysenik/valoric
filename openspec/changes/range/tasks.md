# Tasks: range

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `kernel`, `scale`, `face`.

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/range/NOTES.md` and stop that task — never improvise around it.

- [ ] 1. `ds/tokens.json` — `stroke`, `weight`, `measure`, `elevation.hard`,
      `type.scale.5/6/7`. Regenerate `ds/valoric.css` via `ds/Emit.hx`;
      inspect the emitted custom properties.
- [ ] 2. `kernel/scale/Scale.hx` — `Stroke`, `Border`, `Elev`, `Measure`,
      `Align`, `Family`, `Weight`, `Track` enums; `Ts5 Ts6 Ts7`; the seven
      `Style` fields; name tables and `read*` readers in the existing idiom;
      private numeric tables extended so refusals stay total.
- [ ] 3. `kernel/scale/Scale.hx` — `cssOf` in declared emission order, `step`
      before its typographic overrides. Test: emission determinism, literal
      freedom, the byte-exact declarations in the spec's scenarios.
- [ ] 4. `kernel/ir/Ir.hx` — `NImg`, `NGrid`, `Cols`; `kernel/ir/Ser.hx` and
      `Parse.hx` round-trip; gate-2 non-empty `alt`. Test: styled round-trip
      property, `alt` refusal byte-exact.
- [ ] 5. `kernel/eval/Site.hx` — render `NImg` and `NGrid`; logical
      `start`/`end` alignment keywords. Test `kernel/tests/TestSite.hx`.
- [ ] 6. `ds/modes/` — `essential`, `brutal`, `clay`, `editorial` packs, each
      varying a non-colour group. Retire `ds/themes/`.
- [ ] 7. `kernel/corpus/` — one Cargo-class document authored through
      `tasks/Sites.hx`, replacing the permuted demo matrix. `tasks/Pub.hx`
      emits it once per mode.
- [ ] 8. `kernel/verify_range.sh` wired into root `verify.sh`; mode-pack
      totality and non-colour-variance checks; `NOT PROVEN:` lines for
      anything the gate cannot reach.
