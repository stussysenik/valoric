# Tasks: emit

> **Language: Haxe (D1 agreed).** Depends on: `kernel`.
> Implementation in a fresh student session — never this one.
> Deadline: demo 2026-08-05 (user direction 2026-07-30).

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage in an attended session. If the spec is ambiguous, write
the question to `openspec/changes/emit/NOTES.md` and stop that task — never
improvise around it.

Gate for every task below is `kernel/verify_emit.sh` unless named otherwise.
Never run root `verify.sh` mid-change: it launches `Valoric.app` on the owner's
screen. It runs once, at the end.

Tasks 1–5 are the demo's critical path. Tasks 6–9 are the same architecture
widened and may land after Wednesday without weakening the claim.

- [x] 1. `kernel/emit/Target.hx` — the interface and the registry. One method
      per `NodeKind` constructor (7) and one per `ActionData` constructor (7),
      plus `name`, `ext`, and the state/derived/handler primitives. The registry
      is one `Map<String, Target>` with its insertion order preserved. Test: the
      registry is empty-but-typed and a compile of a stub target succeeds; a
      stub missing one method fails compilation naming that method.

- [x] 2. `kernel/emit/Emit.hx` — the single walk over an `App`, parameterised by
      `Target`. Exhaustive match on `NodeKind` and `ActionData` with no default
      branch. Cells become state units in cell-list order, edges become the
      target's reactive read, actions become handlers. Test: a grep for any
      target name in `Emit.hx` returns zero; the walk visits every node of
      `counter.json` exactly once, asserted by a counting stub target.

- [x] 3. `kernel/emit/targets/React.hx` — the first real target. Cells to
      `useState`, derived cells to a plain `const` computed above the return,
      actions to handler functions, nodes to JSX. Test: `counter.json` emits a
      component whose `useState` count and names equal the document's
      non-derived cell list, whose derived cells carry no setter, and whose
      output is byte-identical across two emissions.

- [x] 4. `kernel/verify_emit.sh` + goldens — the gate. Emits every golden
      document through every registered target, compares to committed goldens,
      re-emits in a second process for byte stability, and asserts the
      exhaustiveness property by compiling a target with one rendering removed
      and requiring a non-zero exit. Register `emit` in the root `v` script's
      `sub()` verb list. Test: the gate exits 0 on the clean tree, and each of
      its three checks was shown to fail by name on a mutated fixture.

- [x] 5. `kernel/emit/targets/Svelte.hx` and `Vue.hx` — the proof that a target
      is an entry. Neither task may edit `Emit.hx` or `React.hx`; the gate
      asserts both files are byte-unchanged across this task. Test: all three
      targets emit `counter.json` and the kitchen-sink document, goldens
      committed, and the diff of `Emit.hx` and `React.hx` across the task is
      empty.

- [x] 6. `kernel/emit/targets/Next.hx` — the project layout over React: route
      file placement, the client directive, and the minimum config. Delegates
      every element and action rendering to React. Test: zero duplicated element
      strings between `Next.hx` and `React.hx` (grep), and the emitted tree
      carries the route file at the path the framework requires.

- [x] 7. The stack picker, derived. The surface that offers a target reads
      `Target.registry` in order; no written list exists. Test: the offered
      option values equal the registry names, and removing an entry removes the
      option with the surface file byte-unchanged.

- [x] 8a. Widen `Target`'s eight NodeKind methods to lead with `id: NodeId`
      (D125). The served page addresses every element by node id; the walk holds
      it and was dropping it at the interface, so task 8b cannot be written
      without this. Mechanical and behaviour-free: React/Svelte/Vue/Next ignore
      the parameter. Test: every golden byte-unchanged across the change, and
      `tests.neg.NegTarget` still fails naming `each`/`screen` rather than an
      arity mismatch. Gate: `kernel/verify_emit.sh` ALL GATES PASSED.

- [x] 8b. Fold `kernel/eval/Site.hx` onto the registry as the `html` target, so
      the tree holds one walk and not two. This task is done only when the
      existing `site` tests are still green at their prior count — a regression
      here is a worse outcome than two walks, so it reverts rather than
      negotiates. Test: `site 38/0` unchanged (38, not the 37 an earlier note
      recorded), `kernel/verify_ircore.sh` green, and `Site.hx` no longer
      contains its own node traversal. The mechanism is derived and written out
      in `NOTES.md` § "Task 8b, derived" — implement that, do not re-derive it.

- [x] 8c. The regression 8b left: the served runtime shipped four emitters it can
      never call. `kernel/eval/Site.hx` renders through the `html` entry, so the
      js build reaches module `kernel.emit.Target`, whose module-level `reg` is a
      static initializer that constructs all five targets — and `-dce std` only
      strips the standard library. Split the registry into
      `kernel/emit/Registry.hx`; `Target.hx` declares types only, so a build pays
      for a target exactly when it names one. Test: `wc -c bin/kernel.js` and
      `grep -c React bin/kernel.js` before and after, the served page byte
      identical, every gate count unmoved.

      **Evidence, watched print 2026-07-31.** `bin/kernel.js` **345,162 →
      318,230 bytes (−26,932, −7.8%)**; `grep -c React` **83 → 0**; Svelte 18→0,
      Vue 25→0. `Emit` 44 and `Html` 18 refs remain and are load-bearing — that
      is the walk and the target the page renders through. Served page
      byte-identical across the split: TestSite prints `field page: 8403 bytes,
      sum 550432585` on both arrangements. `kernel/verify_emit.sh` **exit 0** —
      TestTarget 15/0, TestEmit 25/0, TestReact 33/0, TestNext 85/0, TestSvelte
      21/0, TestVue 28/0, TestStack 54/0, 25 projects / 35 files, mutation leg
      `dropping 'vue' leaves (stacks: html react next svelte)`.

      **Why not `-dce full`, measured rather than argued.** Built against the
      pre-split arrangement it yields a **545-byte** `kernel.js`: dead-code
      elimination cannot see `Web.init`/`press`/`edit`, which are named only
      inside the `js.Syntax.code` string that assigns `window.V`, so it deletes
      the entire runtime. Every control on every served page would die, and no
      gate in this tree reads a browser — a fix whose failure mode is invisible
      to every gate is the forbidden direction (D93).

      **Correction retracted 2026-07-31, per D124.** The line here previously
      claimed `site 38/0` was stale and the true count 44. Measured again on a
      quiet tree: `kernel/verify_ircore.sh`'s **`--- site ---`** leg prints
      `TestSite: 38 passed, 0 failed`, and the **`--- runtime page ---`** leg —
      the same suite rebuilt with `--resource bin/kernel.js@kernelrt` — prints
      `TestSite: 44 passed, 0 failed`. The 44 was that second leg read as the
      first. **`site` is 38/0 and has not moved.** `kernel/tests/TestSite.hx` is
      unmodified against HEAD.

      **`kernel/verify_emit.sh` no longer mutates a tracked file.** The mutation
      leg wrote `kernel/emit/Target.hx` and restored it under a `trap`; the trap
      lost a race against a concurrent session and left the file on disk missing
      its `Vue()` row. It now writes a doctored copy of the registry module to
      `bin/emit/cp/` and prepends that to the classpath, so Haxe resolves the cut
      registry and the tracked tree is never written. The gate is no longer
      single-runner.

- [x] 9. **A second provider, and the fallback order.** Landed 2026-07-31 as one
      unit with `golem` task 13 — the two named the same work. The task's
      premise was wrong on one point and it is corrected rather than worked
      around: the registry named here (`golem/Golem.hx:17`, a `Prov` record
      keyed by a string name) was not the registry the gates prove. It is
      deleted; `kernel/golem/Provider.hx`'s closed `ProviderKind` is the one
      registry, and `golem/Golem.hx` now reads it. `Groq` joins `Cerebras`,
      `Reg.order()` is the fallback order, and `Reg.env(k)` derives each row's
      variable from its one name so a row cannot name a variable no caller
      looks for.
      Gate: `golem/verify_golem.sh` exit 0 (strategy 109/0, was 85/0) ·
      `kernel/verify_golem.sh` exit 0, 14 ok / 0 FAIL.
      Proof, each falsified first on a shadow classpath: `pick` returning the
      first row regardless → `FAIL: the first key absent selects the second, got
      cerebras` (107/2); the refusal dropping its variable list → `FAIL: …
      "CEREBRAS_API_KEY" is absent` (106/3); `Reg.order()` cut to one row →
      `FAIL: the fallback order holds more than one provider, got 1` (95/1).
      No key present opens no round trip — `Golem.trips` counts at the one place
      `post` opens one, and a gate leg asserts the counter is inside it.

- [x] 10. **The corpus list, collapsed to one derivation** (Finding 3 of
      `N-corpus5`). `TestCorpus.docs`, `Emitted.DOCS` and `Parity.hx:40-44` were
      three hand-written renderings of one list, so a sixth document reaching two
      of the three made the gates disagree while all read green.
      `tests.Parity.corpus()` now reads `kernel/corpus/` and sorts it; the three
      fixtures and the provenance leg of `kernel/verify_corpus.sh` are four
      renderings of that one read. Written in `Parity.hx` because it is the only
      one of the three that compiles for JS as well as C++ and eval, and
      `sys.FileSystem` does not exist on the JS target.
      Gate: `kernel/verify_corpus.sh` `corpus: 12/12 representable`,
      `kernel/verify_emit.sh` `80 projects, 112 files`, both exit 0.
      Proof: `cp clock.json zzprobe.json` is seen by all four readers with no
      second edit — `corpus: 13/13`, `# zzprobe.json` in the parity payload,
      `zzprobe.{html,react,next,svelte,vue}` emitted, and
      `FAIL: no provenance row … for: zzprobe`. Removed after.

- [x] 10a. **`stock` — the sixth archetype.** A collection written on one screen
      and read on another: a router of two, an intake screen holding a draft
      field and an append, a listing screen holding the repeater over the same
      collection. No existing document holds a router and an append together, and
      none carries a numeric field beside a string one in a repeated row.
      Provenance row in `kernel/corpus/PROVENANCE.md`: observable public
      convention (a stock listing with a separate intake page). `clock.json` was
      rewritten to canonical bytes in the same unit — it parsed to the same
      document but did not round-trip, which the widened gate caught.

- [x] 10b. **`count` crashed every export.** `Emit.lam` grouped `FCount` with the
      payload λs and threw `gate 2 admitted count into an emitted expression`,
      while `Ir.apply`, `Ir.fns`, `readFn`, `fnName` and the golem grammar all
      carry `count` as wire form — so a document that pulsed correctly in the
      editor crashed the instant it was served or exported, on all five targets
      (`Emit.expr` routes every `XFn` through `lam`). `FCount` now renders
      `<of>.length`; only the three payload λs still throw. `stock.json` gained
      the derived cell `n = count(items)` and the `tally` text it feeds, so the
      goldens exercise it — no corpus document held a `count`, which is why the
      throw was never observed.
      Gate: `kernel/verify_emit.sh` `80 projects, 112 files` exit 0,
      `kernel/verify_corpus.sh` `corpus: 12/12 representable` exit 0,
      `kernel/verify_ircore.sh` ALL GATES PASSED (`TestIr` 213/0, page 8403
      bytes sum 550432585 unmoved). `tests.TestReact.tally` names it.

- [x] 10c. **The fourth rendering of the corpus list.** `TestMorph.corpusGolden`
      hand-wrote ten names and guarded them with
      `if (!sys.FileSystem.exists(path)) continue;`, so `clock` and `stock` were
      silently unmorphed and the guard made every future drift silent by
      construction. It now reads `Parity.corpus()` with no guard, and a corpus
      document the parser refuses fails the gate by name instead of vanishing.
      Gate: `kernel/verify_morph.sh` `TestMorph` 29/0 over a 132-pair golden.

- [x] 10d. **The Q27 residue: the three collection λs crashed every export.**
      `Emit.lam` threw for `FProject | FSort | FFilter` and `Emit.app` reaches it
      through `expr()` because derived cells are emitted, so a document holding a
      sorted or filtered list — the most ordinary thing a customer builds — served
      and exported on no target. Latent only because `Ir.readFn` has no wire word
      for the three, which is a spelling accident, not a guarantee. All three now
      render, on all five registry entries, with no target file touched and no new
      kernel type: `project` is `.map` over a subscripted field, `sort` is
      `Ir.sortItems` projected into JS (seat pairs carrying their authored index,
      `Ir.valRank` read off the erased JS value, the index breaking every tie, so
      the permutation is a function of the data and not of the host's
      `Array.sort`), `filter` is `Ir.keepItems` with `Ir.eqVal`'s structural
      equality and its operand evaluated once at the call. A filter is rendered by
      `expr` rather than `lam` — its payload is an expression, which is Ir.eval's
      own division — and `lam` keeps a throw for the edge path, which is
      `Ir.apply`'s `into a slot` line. `Emit.reads` gained the predicate's cells to
      match `Ir.exprCells`; without it a filter emits above the declaration of the
      value its predicate reads.
      Gate: `kernel/verify_emit.sh` exit 0, 14 → 15 legs, 18 → 19 PASS lines, `120 projects, 168
      files` unmoved. `tests.TestEmit` 25/0 → 33/0, `tests.TestReact` 35/0 → 41/0;
      Next/Svelte/Vue/Target unmoved (85/21/28/15, all 0 failed) — every target
      fell out of the shared walk. `kernel/verify_ircore.sh` ALL GATES PASSED.
      Red first: the walk threw `gate 2 admitted filter into an emitted
      expression` at `Emit.hx:266` before the change, and the new gate leg strips
      the filter branch on a shadow classpath to keep that red reproducible.

## Open questions

- **Q-emit-1 (holder: user).** The emitted app has not been run in a browser
  under any gate, by design — the toolchain to do so is not in the tree and the
  tooling law admits `sh`/Haxe/Ruby only. Adding node to *verify emitted output*
  is a different act from authoring in node, and it is a decision, not a commit.
  Until it is decided, "the emitted React app runs" is an owner review verdict
  and must not appear as a gate result.
