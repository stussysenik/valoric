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

- [ ] 8. Fold `kernel/eval/Site.hx` onto the registry as the `html` target, so
      the tree holds one walk and not two. This task is done only when the
      existing `site` tests are still green at their prior count — a regression
      here is a worse outcome than two walks, so it reverts rather than
      negotiates. Test: `site 37/0` unchanged, `kernel/verify_ircore.sh` green,
      and `Site.hx` no longer contains its own node traversal.

- [ ] 9. `golem/Golem.hx` — a second provider row beside Cerebras, so the demo's
      generation leg does not rest on one key. The provider registry already
      exists (`Golem.hx:17`); this task adds entries and the fallback order, and
      changes no call path. Note: this file belongs to `golem`, not to this
      change — touch nothing else in it. Test: with the first provider's key
      absent, the second is selected; with none present, the refusal names the
      variables it looked for and no network call is made.

## Open questions

- **Q-emit-1 (holder: user).** The emitted app has not been run in a browser
  under any gate, by design — the toolchain to do so is not in the tree and the
  tooling law admits `sh`/Haxe/Ruby only. Adding node to *verify emitted output*
  is a different act from authoring in node, and it is a decision, not a commit.
  Until it is decided, "the emitted React app runs" is an owner review verdict
  and must not appear as a gate result.
