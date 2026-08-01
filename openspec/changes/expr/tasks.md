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
- [x] 8. `golem/Golem.hx` — the grammar rows for `read-int`, the five operators
      and the derived cell, with `TestGolem` deriving coverage from `Ir.fnName`
      and `Ir.bins` against the rendered table. Prove the failure by deleting
      the `read-int` row mid-gate and requiring a non-zero exit. No other prompt
      text changes; the scorecard is not re-run to claim a number.
      Gate: `bash golem/verify_golem.sh` exit 0, ALL GATES PASSED —
      TestGolem 85/0, the vocabulary leg deletes `{f: FReadInt,` from the
      shadow copy and requires the suite to refuse it by name (red by name:
      `"read-int" appears in no word position`, 84/1), the tracked file
      shasum-unchanged, no trap/BAK residue. The scorecard leg skips (no
      `CEREBRAS_API_KEY` in the environment). Companion gates re-run in the
      same batch: `kernel/verify_golem.sh` exit 0 11/11 (leg 4 repaired —
      `ui/tests/` excluded on the `kernel/tests/` precedent, seat A's
      refusal-path asserts; see NOTES N12), `kernel/verify_ircore.sh` ALL
      GATES PASSED (TestIr 208/0, TestSite 38/0 · 44/0 kernelrt, page 8403 /
      sum 550432585), `kernel/verify_emit.sh` ALL GATES PASSED (25 projects /
      35 files byte-stable).
- [x] 9a. `Ir.withRoot(app, root)` — the one place an `App` is rebuilt, copying
      `cells`/`edges` deeply and carrying `v` and `clock` by construction so no
      caller can drop a field it forgot to name.
      Test: `TestIr.rebuild()` — the new root installs, `clock` and `Cell.from`
      survive, and mutating the result never reaches the source.
      Gate: `haxe --class-path kernel --main tests.TestIr --interp` — **208/0**
      (red first: `Class<kernel.ir.Ir> has no field withRoot`, TestIr.hx:129).
- [x] 9b. **Landed 2026-08-01 (batch 14 seat B) — the grep is in the gate.**
      DONE: `ui/Edit.hx`'s five rebuild sites (194, 240, 263, 327, 363) call
      `Ir.withRoot`; `TestEdit.carries()` is the round-trip test the task names
      (a clock-bearing, derived-cell-bearing document through all five seats).
      Gate watched: `haxe --class-path ui --resource ds/tokens.json@tokens
      --resource kernel/tests/golden/counter.json@counter --resource
      kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu
      --main ui.tests.TestEdit --interp` — **200/0** (was 171/0). Red first, in
      a scratch copy: one site reverted to a field literal without `clock` ⇒
      **197 passed, 3 failed**, by name.
      DONE: the App-literal grep in `kernel/verify_ircore.sh` — leg
      `--- no App literal is rebuilt by field enumeration outside kernel/ir/ ---`,
      the rebuild shape `v: <path>.v` over `kernel/**` and `ui/**` product code
      (`--exclude-dir=tests --exclude='Test*.hx'`, `kernel/ir/` excluded), red
      naming file:line on any hit. **Red first, by name:
      `kernel/eval/Eval.hx:502`** — an App literal in `Eval.fold`
      (`v: rt.app.v`) that N14's candidate-1 measurement missed. Converted via
      the new `Ir.app(v, cells, edges, root, ?clock)` beside `withRoot` — the
      spec's "at minimum withRoot" sanctions the sibling — so the only App
      construction in product code is `kernel/ir/`. Planted the exact defect
      shape `{v: app.v, cells: app.cells, edges: app.edges, root: root}` in a
      scratch copy of `ui/Edit.hx:315`: the leg FAILs naming it. Gate after:
      **25 PASS / 0 FAIL, ALL GATES PASSED** — TestIr 227/0, TestSite 50/0
      static · 56/0 runtime, page 8403 bytes sum 550432585 unmoved, cpp ==
      golden, js == cpp. Filed residue, recorded in NOTES N15: from-scratch App
      literals at `ui/Main.hx:39` (`empty()`) and `ui/HarnessEdit.hx:243` spell
      every field (the intended-value class, out of this seat's write set);
      `ui/tests/TestProject.hx:376` (a test) is now convertible with `Ir.app`.
- [x] 9c. `Ir.apply(FCount, VList)` computes the item tally, closing the
      three-way disagreement between `check`/`readFn`/`fns` (which all name
      `count`) and `apply` (which threw `gate 2 admitted count into a slot`
      from `Eval.init`'s derived pass). Empty list counts `0`; a non-collection
      falls to the ill-typed-edge throw every other wire-form λ falls to. Red
      first: the throw reproduced by name at `Ir.hx:277 ← Ir.hx:324 ←
      Eval.hx:67`, then green.
      Gate: `grep -c 'FCount, VList' kernel/ir/Ir.hx` ≥ 1 AND
      `grep -c 'countCell' kernel/tests/TestIr.hx` ≥ 2 AND `tests.TestIr` 213/0.
      Filed, not fixed (out of seat, NOTES N12/N13): `Emit.lam` throws on
      `FCount` for all five targets; `verify_ircore.sh`'s last NOT PROVEN line
      is stale.
- [x] 10. Gate. `kernel/verify_ircore.sh` green from a clean shell including
      `cpp == js` byte parity on the new refusals, the tip fixture's state and
      the trace; `golem/verify_golem.sh` green. Paste the output — including
      every `NOT PROVEN:` line — into NOTES.md, then run root `verify.sh` once.
      Both gates watched at **EXIT 0** 2026-07-31; full output in NOTES.md
      § "Task 10 — GREEN". TestIr 213/0 · TestSite 38/0 + 44/0 · page 8403
      bytes sum 550432585 · cpp == golden, js == cpp · p99 0.921ms.
      Root `verify.sh` is NOT run and is parked to the user's DEVICE sitting:
      it launches `Valoric.app` onto the user's screen, and three seats hold
      the tree.
