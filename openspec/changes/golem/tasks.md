# golem — tasks

Ledger for the proposer seam. Implements `openspec/changes/golem/proposal.md`.
Gate: `golem/verify_golem.sh`.

## Built 2026-07-30 (student, attended)

- [x] 1. **Provider registry.** ~~`Prov` record (name, url, model, cap, temp,
  waits) with `Golem.CEREBRAS` as the first entry. Adding a provider is adding a
  record, not a branch.~~ **Superseded by task 13, 2026-07-31.** The record was
  the second of two registries on disk and it lost: the registry is
  `kernel/golem/Provider.hx`'s closed `ProviderKind`, so adding a provider is
  adding a constructor and the compiler enumerates every switch that must answer
  for it. `Prov` is deleted. `temp` and `waits` were never per-provider — they
  are this subsystem's request policy and are now `Golem.TEMP` / `Golem.WAITS`.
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

- [x] 11. **Expressions in the IR** — re-measured 2026-08-01 and the ceiling is
  gone. The recorded text looked at the edge; a derivation is a *cell*, and
  `Cell.from: Null<Expr>` (`kernel/ir/Ir.hx:141`) over `XBin`/`XCell`
  (`Ir.hx:44,55,364`) already reads two sources. Closed without widening the
  primitive set — still 7 `NodeKind`, 7 `ActionData`. Proven by driving the
  archetype: `tests.TestEval.tipCalculator` writes `bill = "100"` and reads
  `tip == 15` and `tip-label == "15 (15%)"`, then moves `rate` to prove the
  second source is live. `kernel/verify_ircore.sh` EXIT 0 (22 PASS / 0 FAIL),
  ablation 3 red / restored 0 red. The gate's own `NOT PROVEN` line asserting
  this ceiling was fiction and was repaired in place. Residue, which is a face
  gap and not a kernel one: no `ActionData` writes a `from`, so a derivation is
  authored upstream and never by a press. See NOTES N5, which supersedes N1.
- [x] 12. **The js driver.** `Proposer` is synchronous and `haxe.Http` blocks on
  sys targets only, so the face cannot pass a network proposer to
  `parseWithRepair` as it stands. The proposal names the resolution: extract the
  loop's *policy* into a pure step function that a sync driver and an async
  driver both run, so the bound stays in one place. Untouched here — the CLI and
  the scorecard are sys-target callers.

  **Landed 2026-07-31.** The policy is `Repair.start` / `step` / `take` / `halt`
  — pure, total, network-free, holding the two-invocation bound and the
  identical-bytes stop in one place. Two drivers run it: `parseWithRepair`
  (sync) and `parseAsync` (continuation-passing). `Wire` takes a continuation,
  so `Wires.post` answers with `haxe.Http` on sys and `XMLHttpRequest` on js
  without the policy knowing which target it is on. The extraction and the js
  wire landed in `kernel/ir/Repair.hx` and `kernel/golem/Wire.hx` before this
  seat opened; **what this seat added is the proof they work**, because the
  async claim was vacuous until it was measured:
  - `tests.TestGolem.awaited` / `awaitedStop` — the loop driven by a wire that
    *defers*. Every prior leg used `Wires.taped`, which answers inside the call,
    so `bound()`'s "async" driver had only ever run synchronously. Deferred: one
    request stands open before the first answer, the same 2 provider calls are
    spent, and the trail is byte-identical to the sync driver's. `TestGolem`
    30/0 → **39/0**.
  - `kernel/verify_golem.sh` leg 10, *one policy, two targets*: the seam is
    compiled to js and **run under node**, and `--interp` and `node` outputs are
    compared byte-for-byte, with a spiked copy proving the comparison can fail.
    Compiling only ever proved a client could be built. 11 → **14 ok legs**.

  Gate: `kernel/verify_golem.sh` exit 0, 14 ok / 0 FAIL · `golem/verify_golem.sh`
  exit 0, strategy 85/0. Still not proven and named in both gates: no XHR has
  completed, because no gate leg may open a socket.

- [x] 13. **A second provider**, to prove the registry is a registry.
  **Landed 2026-07-31.** The fork was closed by direction, route 1: the closed
  enum is the registry, because it is the shape 14 gate legs prove and D53
  refuses one name meaning two things. `golem/Golem.hx`'s `Prov` record is
  deleted and the subsystem reads `kernel.golem.Reg`; `Groq` is the second row.
  Three things landed with it, each falsified first on a shadow classpath (no
  tracked file mutated — sibling sessions hold this tree):
  - **`Reg.order()`** — the fallback order, first row first. `Reg.pinned()` is
    now `of(order()[0])` rather than a second statement of which row is first.
  - **`Reg.env(k)`** — each row's variable derived from its one name
    (`CEREBRAS_API_KEY`, `GROQ_API_KEY`), so a row cannot declare a variable no
    caller looks for and a refusal can list what it looked for by walking the
    order.
  - **`Golem.pick(read)`** — walks the order, takes the first row whose key is
    present, and otherwise returns `PNone` naming every variable in the order it
    tried them. `PNone` carries no provider and no key, so the branch that
    reaches the network is unreachable without one *by construction*. The reader
    is injected, so all three behaviours are measured with no environment and no
    socket.

  Reconciled while collapsing: the two registries disagreed on the model and the
  ceiling. `Reg`'s Cerebras row now carries `gpt-oss-120b` / `cap 32768` — the
  pair the 10/10 scorecard in task 7 was actually measured on. `llama-3.3-70b`
  at `cap 4096` would truncate a larger app mid-JSON.

  Gate: `golem/verify_golem.sh` exit 0 — strategy **109/0** (was 85/0), plus a
  new leg pair (`class Prov` is gone; `trips++` is inside `post`).
  `kernel/verify_golem.sh` exit 0, **14 ok / 0 FAIL**. Its leg-3 overlay sed no
  longer re-types the row list — it inserts `Dummy;` before the closing brace,
  so the overlay keeps working as rows are added instead of silently failing to
  match; leg 4's grep now catches `groq` as well as `cerebras`.

  Still NOT PROVEN, and the gate says so: that Groq answers. Only Cerebras has
  ever returned bytes; a second live scorecard needs a key and a socket, so it
  is the user's sitting.
- [x] 14. **Sketch dialect, or not. Decided 2026-08-01 (batch 14 seat B):
      stay canonical — no sketch dialect, no code, and that is the landing.**
      The deciding evidence the task names — the repair-count distribution —
      is not recorded anywhere in the tree (`grep -rn 'repairs='` over every
      md/txt/log: zero hits); the scorecard prints it per prompt at live-run
      time only. The single recorded scorecard number (task 7) says the
      canonical form cleared **10/10 valid, 0 copied** within the two-turn
      bound, including the prompts that must spell the unnatural parts (`pos`
      strings, `{"t":"rec","fields":[…]}`). The claim that the canonical form
      costs repairs on those parts is N4's assertion, never measured. The
      dialect's cost: a second wire surface (a new parser for generated text
      to fuzz — N2's lesson), refusals remapped across the dialect boundary
      (kintsugi signal diluted), benefit unmeasurable without a paid live run.
      Reopening condition: a future scorecard run **archived in NOTES.md**
      showing repairs ≥1 on `pos`/rec shapes. Decision record: NOTES N8.