# Proposal: golem — the proposer seam

> **Language: Haxe 4.3.x — D1 agreed. Depends on: kernel (built, gate-green:
> `ir_repair` 17/0).** Proposal only; no spec, no code until the user approves.
> Implementation belongs to a fresh student session.

## Why

The socket already exists and is empty. `Repair.parseWithRepair(bytes, propose)`
bounds the loop at two proposer invocations, ends early when a proposal is
byte-identical to its input, and returns the refusal trail in encounter order —
17/0 green. The hole in it is one typedef:

```haxe
typedef Proposer = String->Refusal->String;
```

Nothing in the kernel has to be widened for a golem to exist. This change
supplies the provider side of a seam that is already proven, which is why it is
cheap and why it is safe.

It is also the single place in the system where a statistical process touches
the product, and the fence is already built. A provider returns **bytes**, never
an `App`. Those bytes face the same two gates as bytes typed by a human: gate 1
shape, gate 2 graph, path-qualified refusal on failure. A provider therefore
cannot widen the algebra, cannot suppress a refusal, and cannot make an invalid
document valid — it can only propose. That is the Determinism Principle
expressed as a type: generation proposes, the grammar disposes.

## What Changes

**Two call shapes, one interface.** D21's shape — `key + prompt + document bytes
in → proposed bytes out` — resolves to exactly two entry points:

| shape | signature | role |
|---|---|---|
| create | `prompt → bytes` | text becomes a candidate document |
| repair | `bytes, refusal → bytes` | the existing `Proposer`, unchanged |

Both return bytes. Neither returns a parsed value. The judge stays the parser.

**Provider is a registry entry.** A closed `ProviderKind` plus a record carrying
endpoint, pinned model id, and request limits. Adding a provider is adding one
branch, and the compiler enumerates every call site that must handle it — the
same extension discipline `canvas_extension` already gates for backends ("a
dummy `BackendKind` compiles with `Shell.hx` untouched"). Cerebras is the first
entry; it is not a special case in the code.

**The synchronous-`Proposer` problem.** `Proposer` is a synchronous function.
`haxe.Http.request()` blocks on sys targets, but the JS target has no blocking
HTTP — so a network provider **cannot** be passed to `parseWithRepair` as it
stands on the target the face actually runs on. This is the one real design
decision in the change, and it is load-bearing enough to be an open question
rather than a silent pick.

The recommended resolution keeps the proven policy and changes only who drives
it: extract the loop's *policy* into a pure step function — attempt count,
identical-bytes stop, trail accumulation — and let a synchronous driver and an
asynchronous driver both run it. The bound then lives in exactly one place
instead of being reimplemented in a shell, and the existing sync entry point
keeps its signature and its bytes, so the 17/0 gate must pass unchanged as the
proof the refactor was behaviour-preserving.

**Key handling is a gate, not a convention.** The provider key never enters a
document, never enters a ledger event, never appears in a refusal message, a
log line, or a serialized session. Provider configuration is session state, not
document state. The gate greps a serialized document, the ledger file, and
`tasks/session.log` for the key's value and fails if it appears — mechanical,
not a review promise.

**Failure is a refusal, never an exception.** Network error, timeout, malformed
response, and quota exhaustion all become refusals carrying the gate and path
they occurred at. The existing "unrepresentable stays unbillable" bound extends
to "unreachable stays unbillable": at most two provider calls per parse, and an
identical proposal spends nothing further.

**Gates never touch the network.** Every gate runs against a recorded-transcript
provider fixture, so parity, determinism, and byte-golden discipline survive.
One opt-in script exercises the live provider and requires the key in the
environment; it is not part of `verify.sh`.

## Capabilities

- `golem-proposer` — the provider seam (delta spec in `specs/golem-proposer/`).

## Dependencies

- **kernel** (`ir-core`) — normative for `Proposer`, `Refusal`, `Repaired`. This
  change supplies a provider and may re-drive the loop; it changes no policy and
  no bytes.
- **ledger** — a proposal becomes ops only after it parses. A refused proposal
  writes nothing, so a golem cannot corrupt an append-only history.
- **data** — creation is capped by the algebra: until collections land, a
  prompt can only yield counter-class documents. Sequencing consequence, not a
  code dependency.

## Non-goals

Each belongs to a named later change; this change must refuse rather than
approximate them:

- **prompt corpus and eval harness** — measuring proposal quality is `bench`.
- **streaming, token-by-token UI, multi-turn chat** — the seam is one shot in,
  one document out.
- **agentic tool use** — the provider never calls back into the kernel.
- **provider routing, fallback, cost accounting** — one pinned provider per
  session in v0.
- **any chrome** — the control that invokes a golem belongs to `editor` /
  `workspace`. This change ships no surface.

## Open questions for the user

1. **Repair driver.** Extract the bound into a pure policy shared by a sync and
   an async driver, refactoring a gate-green file with 17/0 as the
   behaviour-preserving proof? Recommendation: yes — the alternative duplicates
   the two-attempt bound into the shell, where it will drift. (0.85)
2. **Model pin.** The registry entry pins one Cerebras model id rather than
   tracking "latest", so a proposal is reproducible against a recorded
   transcript. Needs the actual model id from the user. (0.9)
3. **HTTP ownership.** `ship` specifies `sync/Http.hx` for serving; golem needs
   a *client*. Recommendation: golem carries its own client seam and does not
   wait on `ship`. (0.8)
4. **Creation in v0, or repair only?** D21's shape includes prompt→bytes.
   Recommendation: both, with the honest note that creation is worth little
   until `data` lands. (0.8)
