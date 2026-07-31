# Tasks: scale

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `kernel`, `face`.
> Implementation in a fresh student session — never this one.

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/scale/NOTES.md` and stop that task — never improvise around
it. Prerequisite: kernel gates green (they are — `verify.sh` all green at
2026-07-27).

- [x] 1. `kernel/scale/Scale.hx` — `ColorRole`, `TypeStep`, `Radius`,
      `Motion` enums; private numeric token tables; `tighter`/`looser`/
      `smaller`/`larger`/`soften`; the four `read*` readers in the kernel's
      existing `Ir.readRank` idiom. Test `kernel/tests/TestScale.hx`: ladder
      saturation, family closure, soften fixed points, exhaustive composition
      (length ≤8). Negative compiles `kernel/tests/neg/NegScaleInt.hx`,
      `NegScaleHex.hx`, `NegScaleNull.hx`, `NegScaleArith.hx` wired through
      the gate's existing `neg_test`. Run; inspect.
- [x] 2. `kernel/ir/Ir.hx` — add `style: Style` to `Node`; `kernel/ir/Ser.hx`
      — canonical style serialization (`style` key sorted-in, `Some` fields
      only, key absent when every field is `None`; token names never values).
      Extend `kernel/tests/Gen.hx` to generate styles. Test: styled
      round-trip property (≥1000 cases), empty-style-absent law. Run;
      inspect.
- [x] 3. `kernel/ir/Parse.hx` — style parsing with gate-1 refusals:
      nearest-token form for numbers (space/step/radius/motion), roles-only
      form for hex and ramp strings, closed-set form for unknown names,
      `"style":{}` refusal. Test: every message in the spec asserted
      byte-exact. Run; inspect.
- [x] 4. `kernel/ir/Parse.hx` — gate-2 applicability table (`fg`/`step`
      text-bearing only; `motion` interactive only). Test: both exact refusal
      scenarios plus the allowed-combinations sweep. Run; inspect.
- [x] 5. `kernel/scale/Scale.hx` — `cssOf`; gate cross-checks (enum names vs
      `ds/tokens.json`; emitted var names vs `ds/valoric.css`; light-theme
      totality) with their `NOT PROVEN:` fallbacks. Test: emission
      determinism, literal-freedom regexes, cross-checks. Run; inspect.
- [x] 6. Styled golden doc `kernel/tests/golden/styled.json` (golden counter
      app + styles exercising every prop); view render carry-through; extend
      `kernel/tests/Parity.hx` so `--interp`/`--js`/`--cpp` cover the style
      layer. Write `kernel/verify_scale.sh` and wire it into root
      `verify.sh`. Run the full gate from a clean shell; paste gate output
      (including all four `NOT PROVEN:` lines) into NOTES.md.
