# Tasks: expr-ir

> **Language: Haxe 4.3.x — D1 agreed.** Laws are language-independent.

MATLAB law: one step → compile → run its test → inspect → next. Never commit or
stage in an attended session. If the spec is ambiguous, write the question to
`openspec/changes/expr/NOTES.md` and stop that task — never improvise around it.

Run only `kernel/verify_ircore.sh` (and `golem/verify_golem.sh` at task 8) while
the change is in flight. Root `verify.sh` launches `Valoric.app` and runs once,
at the end.

- [x] 1. `kernel/ir/Ir.hx` — the types. `Operand` → `Expr` with `XLit`/`XCell`/
      `XField` renamed and `XBin(op, l, r)`/`XFn(f, of)` added; `enum Bin`;
      `binName`/`readBin`/`bins`; `FReadInt` in `Fn`, `fnName`, `readFn`,
      `Ir.fns`; `check(FReadInt, TStr) == COk(TInt)`; `MAX_EXPR = 8`;
      `Cell.from`; `copyExpr` replacing `copyOperand`; `copyCell` carrying
      `from`. Compiles with every call site renamed, no behaviour yet.
      Test: exhaustive-switch assertions over `Expr` and `Bin`,
      `readBin`/`binName` round-trip over `bins`, `readFn` round-trip over
      `fns`, `check` totality including the new λ.
- [x] 2. `Ir.apply(f, v): Val` — the single definition of what a λ computes,
      total over `Ir.fns`, throwing the existing `gate 2 admitted …` message for
      the collection λs. Rewrite `Eval.lam` as its str projection.
      Test: `lam == apply` projected to str for every λ against every value of
      its input type; `read-int` against the nine strs the spec lists.
- [x] 3. `Ir.eval(x: Expr, …): Val` — expression evaluation, total. Saturating
      `Float`-then-clamp arithmetic, `/` truncating toward zero, `%` signed by
      its left operand, `x/0 == x%0 == 0`. The cell and field lookups stay the
      caller's, exactly as `Eval.opVal` reads them today, so one evaluator
      serves the derived pass and the press path.
      Test: the four saturation cases, division and modulo signs, `/0` and `%0`,
      str concatenation, and a depth-8 expression.
- [x] 4. Wire form — `Ser.exprJson` (renamed from `opJson`, two shapes added),
      `Ser.cellJson` emitting `from` iff present and `init` iff present,
      `Parse.readExpr` (renamed from `readOperand`, the two tags added, paths
      extending by `l`/`r`/`of`), `Parse.cell` admitting exactly one of
      `init`/`from`, gate 1's `MAX_EXPR` bound and `unknown operator`.
      Test: round-trip over generated expressions (byte identity both
      directions); every gate-1 refusal string in the spec; the four committed
      fixtures byte-identical.
- [x] 5. Gate 2 — `Parse.exprTy` (renamed from `opTy`, typing `XBin` and `XFn`,
      null propagating through a row-scoped field exactly as a bare field
      propagates today), the `cells[i].from` type check, `XField`-inside-`from`,
      the derived-write refusals at every action seat and the input seat, and
      the cycle check with its deterministic rendering.
      Test: every gate-2 refusal string in the spec, the seven writers refused,
      the self-cycle, the three-cell cycle, and the diamond admitted.
- [x] 6. `kernel/eval/Eval.hx` — the derived pass. A stored topological order on
      `Rt`; `init` seeding, computing, then the genesis pulse; `pulse`
      re-evaluating in that order and adding the edges of changed derived cells
      to the touched set; the derived-write refusal at `writes[i].cell`; the
      stale bipartite comment corrected.
      Test: t0 consistency, `evals` exactly once per fed edge over a derived
      diamond, an unchanged derived value firing nothing, snapshot
      independence, and the derived-write refusal.
- [x] 7. `kernel/tests/golden/tip.json` + `Fix.tip()` — the computing fixture the
      spec names. Test: edit `"200"` ⇒ tip slot `30` and the composed label;
      replay byte-identity twice; the site render matching the workbench view;
      `Parity.hx` gaining a `--- expr ---` section with both refusal classes.
- [ ] 8. `golem/Golem.hx` — the grammar rows for `read-int`, the five operators
      and the derived cell, with `TestGolem` deriving coverage from `Ir.fnName`
      and `Ir.bins` against the rendered table. Prove the failure by deleting
      the `read-int` row mid-gate and requiring a non-zero exit. No other prompt
      text changes; the scorecard is not re-run to claim a number.
- [ ] 9. `Ir.withRoot` and the App-literal grep. Fix `ui/Edit.hx`'s five rebuild
      sites so the clock survives a node edit; add the grep to
      `kernel/verify_ircore.sh` and prove it fails on a planted literal.
      Test: a clock-bearing, derived-cell-bearing document surviving an edit
      round-trip.
- [ ] 10. Gate. `kernel/verify_ircore.sh` green from a clean shell including
      `cpp == js` byte parity on the new refusals, the tip fixture's state and
      the trace; `golem/verify_golem.sh` green. Paste the output — including
      every `NOT PROVEN:` line — into NOTES.md, then run root `verify.sh` once.
