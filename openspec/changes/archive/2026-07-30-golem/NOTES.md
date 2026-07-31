# golem — NOTES

## LANE: HELD BY ANOTHER SESSION 2026-07-30 (observed by agent B)

Agent B opened golem at 12:55, then found it already under active construction by
another session and yielded within the same session, before writing a line of code.

Evidence, in case a later session doubts it: `kernel/golem/Provider.hx`, `Golem.hx`
and `Wire.hx` existed at 12:59 with mtimes inside the preceding 15 minutes, and
`kernel/ir/Repair.hx` was rewritten at 12:57:06 *between* agent B's Read of it and a
grep of the same file — the loop-state type was renamed `Step` -> `Mend` in that
window. Tasks 1-3 (policy extraction, sync driver, async driver) are implemented in
the tree already; `TestRepair` is 24/0.

**Method note, earned here and worth more than the yield:** agent B's first two
"is anyone in this file" checks used `find -newermt`, which on this machine is `bfs`,
not GNU find. `bfs` rejects relative timestamps — it printed a parse error and exited
**0** with empty output, which reads exactly like "no active writers." Both checks
were fiction. `find -mmin -<n>` is the working instrument here and is what produced
the evidence above. A silent-empty result from an unfamiliar tool must be proven to
mean absence before it is read as absence.

**LANE RESOLVED 2026-07-30.** The session agent B detected was agent A, and its
read of the tree was accurate on every point: the three files, the `Step` ->
`Mend` rename mid-grep, and `TestRepair` at 24/0. All 12 tasks are now closed and
`kernel/verify_golem.sh` is green, so the lane is free. The method note stands on
its own and belongs in `tasks/lessons.md`, not only here.

## N1 — the proposal's number was stale: `ir_repair` is 24/0, not 17/0

Both the proposal and every task line cite `ir_repair` 17/0 as the
behaviour-preserving proof. The suite is **24 assertions**, and had been before
this change: `tryProposal`, `golemProposal`, `golemRefused` and `snapshotRead`
grew it past 17 in an earlier session, so 17/0 was already fiction when the spec
was written.

Worse than stale: `tasks/state.json` **already held the correction** —
`ir_repair: "passed — 24/0 (was 17/0, +3 golem tests…)"`. The spec and all twelve
task lines were written against a number the factory's own state file had already
superseded. A record is only load-bearing if the next artifact reads it.

Measured, not assumed. `HEAD:kernel/ir/Repair.hx` could not answer — it predates
`tryProposal`/`readModel`, so the suite does not compile against it. The
pre-refactor loop was reconstructed byte-for-byte in a scratch overlay classpath
and the suite run against both:

| loop | result |
|---|---|
| pre-refactor (reconstructed `while` body) | 24 passed, 0 failed |
| extracted `start`/`step`/`take` policy | 24 passed, 0 failed |

The assertions compare rendered refusal strings by exact text and trail length,
so equal counts here are equal trails. The extraction is behaviour-preserving.

## N2 — `Step` was taken, so the loop state is `Mend`

`enum Step { PKey; PField; PRow; }` is already an address step in the algebra.
One word means one concept (D53), so the repair loop's carried state is `Mend`.
The sgrep test passes: `Mend` returns the loop state and nothing else.

## N3 — `Golem` the class and `Golem` the writer are the same concept

`kernel.events.Writer` has had a `Golem` branch since the ledger landed, and it
shadows the class wherever both are imported. This is **not** a lexicon collision
to fix by renaming: a bare `Golem` query returns the concept and all its uses,
which is what D53 asks for. Consumers that need the writer qualify it
(`kernel.events.Writer.Golem`); neither was renamed.

## N4 — a provider fault lands at gate 1, and that is a compromise

`Gate` is closed at `G1Shape | G2Graph` — the document's two gates. A network
error, a timeout, a malformed response and an exhausted quota are none of them:
they happen upstream, before any bytes exist to shape-check. This change must not
widen the algebra, so a provider fault is encoded as `G1Shape` with a path naming
the seam and which boundary gave way:

    golem/cerebras/net      golem/cerebras/timeout
    golem/cerebras/quota    golem/cerebras/malformed

Honest reading: no bytes arrived, and no bytes is exactly what the shape gate
refuses. But the `gate` field now says "shape" for a fault that never reached the
shape gate. Filed as **Q-golem-1** rather than decided here.

## N5 — the sync `Proposer` cannot carry a fault, and does not pretend to

`typedef Proposer = String->Refusal->String` returns bytes. There is no room in it
for the provider's own refusal, so `Golem.repair` returns the **input bytes** on a
fault: the loop's identical-bytes stop ends the attempt and nothing further is
spent. The trail then holds the document's refusal and not the boundary's.

`Golem.ask` is the shape that keeps it — `Answer = ABytes | ANo`, and
`Repair.halt` puts the provider's refusal last in the trail. Both drivers run the
one policy, proven by `bound()`: against a transcript that never yields valid
bytes, sync and async spend the same 2 calls and produce byte-identical
3-refusal trails.

## N6 — the live provider is sys-only, and that is the async driver's whole point

`Wires.live` uses `haxe.Http` under `#if sys` and answers any other target with a
`Net` fault, so **there is no client on the target the face runs on**. The async
driver is not decoration: it exists so a js client can be dropped in against the
same policy without the bound moving. None is written.

## N7 — the gate's own second defect, same class as the carry lesson

Two legs ran `haxe … | tail -2` and tested the **pipeline's** status, which is
`tail`'s, not the compiler's. Both printed `ok` over a suite exiting 1. Found by
falsifying the bound (`at.tries == 2` -> `3`): the suite failed 3 assertions, the
gate said `ok`, exit 0. Legs 1 and 2 now capture output and read `$?` from `haxe`.

This is the third instance of one defect class in two days — an unconditional
summary printed beside its own failure. The lesson generalises past `FAIL` flags:
**any leg whose verdict comes from a pipeline is reading the last command's
status, not the one that matters.**

## Open questions

- **Q-golem-1 (2026-07-30, user/teacher).** Should `Gate` carry a third branch
  for the wire, or does a provider fault stay `G1Shape` with a `golem/…` path?
  Closed by a `DECISIONS.md` promotion. Widening `Gate` touches every exhaustive
  switch over it and changes rendered refusal text, so it is a teacher's call,
  not a student's. Confidence the current encoding is adequate: 0.6.
- **Q-golem-2 (2026-07-30, user).** The pinned model id is `llama-3.3-70b` — a
  **placeholder assumption**, not the user's answer to the proposal's OQ2. No
  gate can catch a wrong pin, because every leg replays a transcript; only
  `kernel/golem/run.sh` would. Closed by the user naming the Cerebras model id
  they hold, plus one live run.
- **Q-golem-3 (2026-07-30, agent). CLOSED 2026-07-31 (agent D).** The js client
  is written: `Wires.live` grew an `#elseif js` branch over `XMLHttpRequest`,
  and the loop policy did not move — the reason the async driver was built.
  Two findings the writing turned up, both larger than the wire itself:

  1. **A wire alone would not have reached the face.** `Golem.create` and
     `Golem.repair` read the continuation's effect *inside the call*
     (`var out = ""; w(...); return out`), so a browser client — which answers
     on a later turn — leaves `create` returning the empty string. That is not
     a crash: no bytes is what gate 1 refuses, so the face would have shown a
     provider refusal for what is actually a target mismatch. `Golem.spawn` is
     now the continuation shape and `create` is the synchronous driver over it
     — one body, two drivers, as the repair loop already is. The limit is
     measured in `tests.TestWire`, not left to this paragraph.
  2. **The two targets name a completed non-2xx differently.** `haxe.Http`
     reports a status error with no body, so sys can only call it `Net`; XHR
     delivers the body and `Golem.answer` reads the provider's own error object
     out of it, making an exhausted allowance `Quota`. Both refuse and neither
     yields bytes, so the seam's contract holds identically on both targets —
     only the fault name in the refusal path differs. Recorded rather than
     patched: measuring it needs a socket, and no gate leg may open one.

  Two new legs in `kernel/verify_golem.sh` (11 total): `tests.TestWire` on
  interp, and a js compile whose output must carry a request object and must
  not carry the no-client fault. Both proven red — the dead branch compiles
  fine, which is why the leg greps the output rather than trusting the exit
  code. A third falsification (a wire that answers inside the call) proves the
  deferral is not vacuous.

  **Trap found, carried:** `haxe` searches the **most recently added**
  `--class-path` first, so an overlay named *before* `kernel` is silently
  ignored and its mutation reads green. A falsification appeared to pass for
  exactly this reason before the ordering was corrected.

## What no gate here proves

- **Proposal quality.** Whether a golem's bytes are a *good* document is
  `bench`'s subject. This gate proves only that bad bytes cannot get in.
- **The live provider.** Nine legs, every one against a recorded transcript. No
  gate has ever spoken to Cerebras. `kernel/golem/run.sh` is the one real request
  and is deliberately outside `verify.sh`.
- **A surface.** This change ships no chrome. The control that invokes a golem
  belongs to `editor`/`workspace`, and until one exists a golem is reachable only
  from a test and from `run.sh`.
