# Tasks: m13-scale-ir

> **Language: Nim — PROVISIONAL ON D1 (contested); laws are language-independent.
> Depends on: ir-core, valoric-ds. Implementation in a fresh student session —
> never this one.**

MATLAB law: one step → compile → run its test → inspect → next. Never commit
or stage. If the spec is ambiguous, write the question to
`openspec/changes/m13-scale-ir/NOTES.md` and stop that task — never improvise
around it. Prerequisite: ir-core gates green.

- [ ] 1. `kernel/scale.nim` — `ColorRole`, `TypeStep`, `Radius`, `Motion`
      enums; private numeric token tables; `tighter`/`looser`/`smaller`/
      `larger`/`soften`. Test: endpoint saturation, family closure, soften
      fixed points, exhaustive composition (length ≤8), negative-compile
      (rank arithmetic, int→enum conversion). Run the tests; inspect.
- [ ] 2. `kernel/ir.nim` — add `style: Style` to every `Node` kind branch;
      canonical serialization (`style` key sorted-in, present fields only,
      absent when empty; names never values). Test: styled round-trip
      property (≥1000 cases), empty-style-absent law. Run; inspect.
- [ ] 3. `kernel/ir.nim` parser — style parsing with gate-1 refusals:
      nearest-token form for numbers (space/step/radius/motion), roles-only
      form for hex and ramp strings, closed-set form for unknown names,
      `"style":{}` refusal. Test: every message in the spec asserted
      byte-exact. Run; inspect.
- [ ] 4. `kernel/ir.nim` parser — gate-2 applicability table (`fg`/`step`
      text-bearing only; `motion` interactive only). Test: both exact
      refusal scenarios plus the allowed-combinations sweep. Run; inspect.
- [ ] 5. `kernel/scale.nim` — `cssOf`; gate cross-checks (enum names vs
      `ds/tokens.json`; emitted var names vs `ds/valoric.css`; light-theme
      totality) with their `NOT PROVEN:` fallbacks. Test: emission
      determinism, literal-freedom regexes, cross-checks. Run; inspect.
- [ ] 6. Styled golden doc (golden counter app + styles exercising every
      prop); `renderView` carry-through; `nim js` parity fixtures. Write
      `kernel/verify_m13.sh` and wire it into root `verify.sh`. Run the full
      gate from a clean shell; paste gate output (including all `NOT PROVEN:`
      lines) into NOTES.md.
