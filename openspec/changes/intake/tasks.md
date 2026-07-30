# Tasks: intake

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `grain` (do it first — the
> cuff is where the language line lives), `golem` (built: `golem/Golem.hx`,
> `golem/Gen.hx`, `golem/Score.hx`, gate `golem/verify_golem.sh`), `kernel`
> (`Parse`, `Repair`, both gates), `ledger`.

MATLAB law: one step → compile → run its test → inspect the state → next. Never
commit or stage in an attended session. If the spec is ambiguous, write the
question to `openspec/changes/intake/NOTES.md` and stop that task — never
improvise around it.

**Do not run root `verify.sh` mid-change.** `golem/verify_golem.sh` and
`ui/verify_canvas.sh` are the gates here; the root gate runs once, at task 12.

Read before starting: `openspec/changes/intake/specs/intake/spec.md` (the law),
`openspec/changes/grain/specs/grain/spec.md` (the instrument it speaks through),
`DOCS/READINGS.md` § The intent continuum (why the form beats the prompt box),
`CLAUDE.md` § Face Law.

Every task with a network leg must also pass with no key present — the fixture
path is the default test path, and a task that only works online is not done.

- [ ] 1. `golem/Intake.hx` — the types. `FieldKind`, `Field`, `Intake.first()`
      (at most three fields, no network), and the Face-Law check on every field
      name. Pure, no DOM, no network. Test `golem/tests/TestIntake.hx` under
      `--interp`: the opening set is legal, every name is ≤32 chars and free of
      the forbidden strings, and every `FPick` option is in the lexicon.

- [ ] 2. `Intake.readFields(bytes)` — parse a provider reply into a field set or
      `null`. Reuse the kernel's JSON reader; do not add a second parser. Every
      reply that is not a legal field set returns `null`, including valid JSON
      of the wrong shape. Test: a fixture directory of good and bad replies,
      each asserted, with at least four distinct malformations.

- [ ] 3. `Intake.ask(answered)` — assemble the answered form into one prompt
      string, including the project's ledger state per D32. **This is the single
      prompt-assembly site in the tree**; the cuff's language line calls it too
      (task 9). Test: the same answers produce byte-identical prompts across
      runs; changing one answer changes exactly one region of the prompt.

- [ ] 4. `Golem.fields(answered)` — the provider call returning the next field
      set, through the existing seam, key and error handling. No new provider
      code. Test: with no key, it returns `null` and the caller falls back to
      the fixture path; with the recorded fixture reply, it returns the parsed
      set.

- [ ] 5. The asset node in `kernel/ir/Ir.hx` — hash, format from `{png,jpg,gif}`,
      two `Int` dimensions, no stored aspect. Parser, serializer and the
      byte-golden round trip. Test `kernel/tests/TestIr.hx` and
      `kernel/tests/TestParse.hx` (extend): round-trip byte identity; an
      out-of-set format refuses with the format named; the serialized bytes
      contain no aspect field.

- [ ] 6. `ui/Intake.hx` — the field rows, built from the same block library as
      the inspector (D40: one definition, many placements). `FDrop` accepts a
      file drop, hashes the bytes, writes them to the store, and sets the
      field's value to the hash. An unsupported format refuses by name and
      stores nothing. Test `ui/tests/TestIntake.hx`: each field kind renders one
      control; the drop path refuses `.tiff` by name; the accepted path stores
      once and sets the value.

- [ ] 7. `Phase` in session state and the `Draft` run — gate 1, gate 2, then the
      face lint, retrying within the existing `Repair` bound. A failure returns
      to `Ask` with the path rendered and appends a refusal event. Nothing about
      the artifact's liveness changes in any phase. Test: the liveness scenario
      (a button presses during `Draft`); the failure scenario (refusal appended,
      no proposal event); the no-spinner string sweep across all four phases.

- [ ] 8. The ghost — the candidate drawn in the overlay in the pending role,
      with `Keep` and `Drop` per part and one `Keep All`. Keeping goes through
      the one seam and carries the golem provenance label; dropping writes
      nothing. Test: drop-all leaves bytes identical; a two-of-four keep
      advances the version by exactly those ops; every kept op carries the golem
      label.

- [ ] 9. The language line in the cuff — one text control, grain-scoped, calling
      `Intake.ask` from task 3 and running the same lifecycle. A proposal
      reaching beyond the current grain is refused with the reaching path named,
      before the gates. Test: the over-reach scenario; a tree-wide grep
      asserting exactly one prompt-assembly call site.

- [ ] 10. Answers stay live — the intake record renders its answers as inspector
      rows; editing one re-runs from the version that answer was given at,
      producing a branch. Test: the branch scenario — `state(v)` still returns
      the prior bytes and both versions are reachable.

- [ ] 11. `golem/verify_golem.sh` — the scripted interview over at least ten
      held-out intents, printing valid / refused / dead / kept as four distinct
      numbers plus wall-clock per candidate. A candidate whose actions write a
      literal where a derived value was asked for counts as **dead**, never as
      valid — this is D73's finding turned into a gate.

- [ ] 12. Records and the root gate. Check every verified-and-wired box, write
      `openspec/changes/intake/NOTES.md` (what landed, what the gate proved,
      what it printed as `NOT PROVEN`, the next task by number), update
      `tasks/state.json`, append one `tasks/session.log` line with
      `$(date "+%Y-%m-%dT%H:%M%z")`, then run root `verify.sh` once.
