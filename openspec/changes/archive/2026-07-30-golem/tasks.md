# golem — tasks

Student session. Implement the spec at `specs/golem/spec.md` exactly. Ambiguity is a
bug in the spec — flag it, never improvise. Gate with `kernel/verify_golem.sh`; do not
run root `verify.sh` until the unit is finished.

**Closed 2026-07-30 (agent A). All 12 done, `kernel/verify_golem.sh` 9/9 ok, exit 0.**
Every "17/0" below is corrected to **24/0** — the suite had grown past 17 before this
change, so the number in the spec was already fiction (NOTES N1).

- [x] 1. Extract the repair loop's policy into a pure step function: attempt count,
      identical-bytes stop, trail accumulation. No I/O. Prove behaviour-preserving by
      `ir_repair` staying 24/0 with byte-identical trails.
      → `Repair.start/step/take/halt` + `Mend`/`Next` in `kernel/ir/Ir.hx`. Proven
      against a byte-for-byte reconstruction of the pre-refactor loop in a scratch
      overlay classpath: 24/0 both sides (NOTES N1). `Step` was taken by the address
      algebra, so the loop state is `Mend` (NOTES N2).
- [x] 2. Drive the step function from the existing synchronous entry point. Signature
      and returned bytes unchanged.
      → `Repair.parseWithRepair` is now four lines over the policy; signature
      identical, `tests.TestRepair` 24/0.
- [x] 3. Add the asynchronous driver over the same step function. Prove it honours the
      two-invocation bound and produces a trail byte-identical to the sync driver.
      → `Repair.parseAsync` + `Asker`/`Answer`. `TestGolem.bound()` drives both against
      the same always-invalid transcript: 2 calls each, counted **at the wire**, 3
      refusals, trails compared as joined text.
- [x] 4. Define `ProviderKind` as a closed enum plus a record carrying endpoint, pinned
      model id, and request limits. Prove a dummy branch fails compilation only at the
      switches that must handle it.
      → `kernel/golem/Provider.hx`: `ProviderKind`, `Provider {url, model, cap, wait}`,
      `Reg.of`/`Reg.name`. Gate leg 3 writes a `Dummy` branch into an overlay copy,
      compiles, and fails if any error lands outside `golem/Provider.hx` — proven red by
      adding a `switch k` to `Golem.hx`.
- [x] 5. Implement `create: prompt → bytes`. Returns `String`; never a kernel type.
      → `Golem.create`. `TestGolem.bytes()` asserts the return is `String` and that the
      caller's own `Parse.parseApp` is what yields the `App`.
- [x] 6. Bind `repair` to the unchanged `Proposer` typedef.
      → `Golem.repair(g, w): Proposer`, assigned to a `Proposer`-typed local in
      `TestGolem.sameSig()` and passed to the untouched `parseWithRepair`.
- [x] 7. Map every provider failure — network error, timeout, malformed response, quota
      exhaustion — to a `Refusal` carrying gate and path. No exception escapes.
      → `Fault {Net, Time, Junk, Quota}` → `Golem.no` → `golem/cerebras/<fault>`. All
      four driven through the loop (`netless`, `timeout`, `junked`, `quota`); gate leg 6
      greps `kernel/golem` for `throw` and is proven red by adding one. The gate field
      is a named compromise — `Gate` is closed at the document's two gates (NOTES N4,
      **Q-golem-1**).
- [x] 8. Record provider transcripts as fixtures. Every gate leg runs offline against
      them.
      → `kernel/tests/golden/golem/{ok,fix,same,no1,no2,junk,quota}.json`, real
      chat-completion shape. `Wires.taped` consumes them in order and faults on
      over-read, so an unexpected extra call is visible instead of answered by a stale
      response.
- [x] 9. Add the key-leak gate: grep a serialized document, the ledger file, and
      `tasks/session.log` for the key's value. Zero occurrences; an injected occurrence
      fails.
      → Gate leg 7 runs the suite with a canary key, greps `bin/golem/doc.json`,
      `bin/golem/events.log`, `bin/golem/refusals.txt` and `tasks/session.log`, then
      spikes a copy to prove the same grep can find it. Proven red by appending the key
      to a refusal message.
- [x] 10. Add Cerebras as the first registry entry. It is one branch, not a special
      case. Live exercise lives in an opt-in script outside `verify.sh`.
      → One `Cerebras` branch; gate leg 4 proves no `.hx` outside the registry names a
      provider. `kernel/golem/run.sh` + `tests.LiveGolem` is the one real request, it
      refuses without `GOLEM_KEY`, and it is not wired into `verify.sh`. The pinned
      model id is an assumption, not the user's answer (**Q-golem-2**).
- [x] 11. Route accepted bytes to the ledger only through `Ops.applyOp` with writer
      `Golem`, per the `golem-seam` living spec. Compile-time test proves no second
      write path.
      → `TestGolem.sealed()` commits created bytes as an `Op` through `Ops.applyOp` and
      reads the applied state back; the event carries `Writer.Golem`. Gate leg 5 greps
      `kernel/golem` for `Ledger.` and for any `Ops|Ledger|Store` symbol at all — the
      boundary references no writer, so it cannot hold a second path. Proven red by
      importing `Ledger`.
- [x] 12. Write `kernel/verify_golem.sh` beside the code it proves; every leg offline.
      → 9 legs, all offline, wired into root `verify.sh` with a **failing** absent
      branch rather than the `[ -f ]` skip that nearly stranded the editor gate. Six
      falsifications proven red. Found and fixed a second defect in the gate itself:
      two legs read `tail`'s exit status instead of the compiler's and printed `ok` over
      a failing suite (NOTES N7).

## Not done here, by design

- **No chrome.** The control that invokes a golem belongs to `editor`/`workspace`;
  until one exists a golem is reachable from a test and from `run.sh` only. Nothing is
  displayed, so nothing is claimed (D44).
- **No js client.** `Wires.live` is sys-only; the async driver exists precisely so one
  can be dropped in later without the bound moving (NOTES N6, **Q-golem-3**).
- **No proposal-quality measurement.** That is `bench`.
