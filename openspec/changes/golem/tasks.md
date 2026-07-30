# golem — tasks

Ledger for the proposer seam. Implements `openspec/changes/golem/proposal.md`.
Gate: `golem/verify_golem.sh`.

## Built 2026-07-30 (student, attended)

- [x] 1. **Provider registry.** `Prov` record (name, url, model, cap, temp, waits)
  with `Golem.CEREBRAS` as the first entry, pinned to `gpt-oss-120b`. Adding a
  provider is adding a record, not a branch.
- [x] 2. **Pure strategy, impure shell.** `grammar` / `rows` / `acts` / `shots` /
  `unfence` / `turns` / `content` / `ask` are total and network-free; only `post`
  does I/O. 73/0 in `tests.TestGolem` with no key and no socket.
- [x] 3. **The grammar is derived, not typed.** Kind and action names in the
  system prompt come from `Ir.kindName` / `Ir.actName` via the `NODES` / `ACTS`
  tables, and ranks, columns, λs and `MAX_DEPTH` interpolate from `Ir` statics.
  A coverage assertion coupled to `Type.getEnumConstructs` fails when the algebra
  grows and the prompt does not.
- [x] 4. **The example bank is gate-proven documents, not prose.** `shots` reads
  `kernel/corpus/*.json`; the test asserts each one parses and round-trips to its
  stored bytes, so an example cannot drift from the parser.
- [x] 5. **Create + repair on the kernel's own bound.** One create call, then
  `Repair.parseWithRepair` drives at most two proposer invocations. The budget
  stays in `kernel/ir/Repair.hx`; `golem` cannot widen it. Truncation is repaired
  by *not* replaying the oversized body; invalidity by replaying it beside the
  pathed refusal.
- [x] 6. **The accepted document is canonical.** `Ser.serializeApp` of the parsed
  `App` is what is returned, never the text the model typed.
- [x] 7. **Scorecard.** `golem.Score`, ten held-out prompts, create + ≤2 repairs,
  bar 7/10. Skips with exit 0 when no key is set. **Measured 2026-07-30:
  `10/10 valid, 0 copied, avg 21973ms` (`gpt-oss-120b`).**
- [x] 8. **Anti-retrieval check.** A proposal byte-identical to any example is
  scored `COPY` and fails the run. Added after the first run returned `todos.json`
  verbatim (1221B, 0 repairs) for the prompt "a todo list…".
- [x] 9. **Gate.** `golem/verify_golem.sh`: strategy, a proven-failing vocabulary
  gate, parser totality, then the scorecard. Closes the kernel gate's standing
  `NOT PROVEN: golem integration (repair seam exercised by stubs only)`.
- [x] 10. **Kernel defect found and fixed.** `Parse.hx` dereferenced null in the
  `str` / `int` / `obj` / `arr` seats, so a child omitting `"pos"` crashed the
  parser instead of refusing — a totality violation. Guarded in the four seats,
  `found(null)` reads "nothing", regression in `tests.TestParse.totality()`.
  Kernel gate re-run green, cpp == js byte parity intact.

## Open

- [ ] 11. **Expressions in the IR** — the ceiling this change measured. No `Fn`
  or `ActionData` derives a value from another value and an edge reads one `src`,
  so a tip calculator, a stopwatch and a strength meter parse green and do
  nothing. This is a `kernel` change, not a `golem` one; it is the unit that
  turns `valid` into `useful`. See D73.
- [ ] 12. **The js driver.** `Proposer` is synchronous and `haxe.Http` blocks on
  sys targets only, so the face cannot pass a network proposer to
  `parseWithRepair` as it stands. The proposal names the resolution: extract the
  loop's *policy* into a pure step function that a sync driver and an async
  driver both run, so the bound stays in one place. Untouched here — the CLI and
  the scorecard are sys-target callers.
- [ ] 13. **A second provider**, to prove the registry is a registry.
- [ ] 14. **Sketch dialect, or not.** The canonical wire form costs repairs on
  the unnatural parts (`pos` strings, `{"t":"rec","fields":[{"k","v"}]}`). Decide
  from the repair-count distribution the scorecard now records, not from taste.
