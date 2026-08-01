# Tasks: range

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `kernel`, `scale`, `face`.

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/range/NOTES.md` and stop that task — never improvise around it.

- [x] 1. `ds/tokens.json` — `stroke`, `weight`, `measure`, `elevation.hard`,
      `type.scale.5/6/7`. Regenerate `ds/valoric.css` via `ds/Emit.hx`;
      inspect the emitted custom properties.
- [x] 2. `kernel/scale/Scale.hx` — `Stroke`, `Border`, `Elev`, `Measure`,
      `Align`, `Family`, `Weight`, `Track` enums; `Ts5 Ts6 Ts7`; the seven
      `Style` fields; name tables and `read*` readers in the existing idiom;
      private numeric tables extended so refusals stay total.
- [x] 3. `kernel/scale/Scale.hx` — `cssOf` in declared emission order, `step`
      before its typographic overrides. Test: emission determinism, literal
      freedom, the byte-exact declarations in the spec's scenarios.
- [x] 4. `kernel/ir/Ir.hx` — `NImg`, `NGrid`, `Cols`; `kernel/ir/Ser.hx` and
      `Parse.hx` round-trip; gate-2 non-empty `alt`. Test: styled round-trip
      property, `alt` refusal byte-exact.
- [x] 5. `kernel/eval/Site.hx` — render `NImg` and `NGrid`; logical
      `start`/`end` alignment keywords. Test `kernel/tests/TestSite.hx`.
- [x] 6. `ds/modes/` — `essential`, `brutal`, `clay`, `editorial` packs, each
      varying a non-colour group. Retire `ds/themes/`.
      First clause DONE 2026-07-31: all four packs are achromatic (`clay` and
      `editorial` carried `ink`/`paper`/`blue` and no longer do), each moves
      7–30 token lines and no two render the same sheet; `ds/lint.sh` (d)
      refuses a colour group in a mode pack. Second clause PARTIAL: the kernel
      half landed 2026-07-31 (batch 7 seat B) — `kernel/tests/TestSite.hx` now
      reads `ds/modes/`, the `violet` colour pair is replaced by pairwise
      sheet-distinctness across all four packs plus metric named-token/neighbour
      checks (40/0 → 50/0), and the gate's retirement leg is derived by grep
      instead of asserted in prose. One reader remains and it is outside the
      kernel seat: `tasks/Pub.hx:25-27,102` (overlay list + `themes/` fallback).
      CLOSED 2026-07-31 (batch 7, PM/QA seat), same sitting: the three packs
      were read before deletion and Q5 answered by that read — `dusk`/`violet`
      are pure colour, `press`'s only non-colour group (`Instrument Serif` + a
      3-step scale) is already carried by `ds/modes/editorial.json` with a
      superset 8-step scale, so retiring drops nothing. `tasks/Pub.hx` overlay
      rows and the `themes/` fallback cut, `ds/themes/` deleted. Seat B's grep-
      derived leg flipped to `PASS: ds/themes/ retired` **unaided** — the
      difference between a leg that reads the tree and one that asserts prose.
      Gates watched: `kernel/verify_range.sh` exit 0, `TestSite` 50/0,
      `haxe -cp tasks --run Pub` exit 0.
      Two defects found and fixed while in `Pub.hx`, both D44: the fallback
      swallowed a failed read into `null`, so deleting the directory would have
      silently emitted three extra pages per document byte-identical to base
      under `.dusk.`/`.violet.`/`.press.` names — a named pack that does not
      resolve now throws. And `Pub` assumed `bin/site` existed, so it crashed on
      a clean checkout (`bin/` is gitignored build output); it now creates it.
- [x] 7. `kernel/corpus/` — one Cargo-class document authored through
      `tasks/Sites.hx`, replacing the permuted demo matrix. `tasks/Pub.hx`
      emits it once per mode.
- [x] 8. `kernel/verify_range.sh` wired into root `verify.sh`; mode-pack
      totality and non-colour-variance checks; `NOT PROVEN:` lines for
      anything the gate cannot reach.
