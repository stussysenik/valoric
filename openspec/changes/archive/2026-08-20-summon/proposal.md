# Proposal: summon — the golem in the face

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`,
> `golem-proposer` — built, `kernel/verify_golem.sh` 11 legs green), `ledger`,
> `editor` (the sealed mutation path in `ui/Hist.hx`), `workspace` (the one
> command registry in `ui/Shell.hx`), `ship` (`sync/Valoricd.hx`,
> `sync/Http.hx`). Proposal + spec + tasks.

## Why

The golem exists and no hand can reach it. The seam is proven —
`Golem.spawn`/`ask` over a `Wire`, the repair loop bounded at two invocations
(`kernel/ir/Repair.hx:17-32`), every provider failure a `Refusal` at
`golem/cerebras/<fault>`, eleven offline gate legs — but the archive's own
closing line stands: *"until a surface exists a golem is reachable only from a
test and from run.sh"* (`openspec/changes/archive/2026-07-30-golem/NOTES.md`).
The thesis sentence — generation proposes, the grammar disposes — is currently
demonstrable only in a terminal. The journey names accepting a golem proposal
safely as the fire flower (VALORIC.mdx §10); this change is where that moment
becomes a thing a person can do.

The change is plumbing and surface only. One named command through which a
person asks for a creation or a change; the golem proposes bytes; the two gates
dispose; an ACCEPTED proposal becomes exactly one reversible ledger step through
the existing single mutation path; every accept/reject is a labeled preference
event (canon 16). Nothing about how good the proposals are, and nothing about
the process that will one day surround them.

## What Changes

**One registry row, three phases.** `golem` joins `Shell.commands()` — the one
registry that already yields the menu item, the palette row, and the chord from
a single entry (`ui/Shell.hx:301-328`). The command opens a prompt field built
on the palette's own block shape. The ask has exactly three phases, held as one
closed value: idle, waiting, holding a proposal. The registry derives from the
phase, so Accept and Reject exist as commands only while a proposal stands, and
a control that renders always acts (D44).

**The user's prompt is content, not chrome.** The neutral-voice law binds every
string the product prints; it does not bind what the person types, any more than
it binds the words inside their creation. The chrome around the field stays
lawful: `Golem` (noun), `Accept`/`Reject` (commands), values in the strip.

**The key lives in the daemon.** A browser page cannot hold a provider secret in
shipped bytes, and the provider's CORS policy is not ours to command. The face
reaches the provider only through `valoricd`: one new route relays the request
body verbatim to the pinned provider and the response body verbatim back, adding
the `Authorization` header from its own environment. The key exists in exactly
one process, which is also the process the $40 tier already is (canon 21/22:
the paid seam is hosted sync — the relay is that seam's first paid verb). The
existing key-leak gate extends to the new artifacts.

**Pending and refusal are strip values.** Between ask and answer the status
strip's gesture region shows a value — the elapsed time of the ask — and no
geometry moves (D68). A fault renders through the existing `say()` as the
refusal it already is, path `golem/cerebras/<fault>`. Q-golem-1 (whether `Gate`
grows a wire branch) stays open and is specced around, not resolved.

**Accept is one op on the sealed path.** An accepted proposal goes through
`Doc.morph` (the kernel's remount, state surviving) and `into()` — the same
seam every editor gesture uses — so it becomes one `Op` with forward and
inverse patches and rides the existing `walk()` undo with zero new undo code.
The op's Struct event carries writer `Golem`; the accept and reject verdicts
are `Accept`/`Reject` events with writer `Human`. Both writers and both kinds
already exist in the event schema — no schema invention.

## Capabilities

- `golem-face` — new: the command, the field, the strip presentation, the
  accept/reject act, the relay (delta in `specs/golem-face/`).
- `golem-proposer` — modified: `spawn`'s continuation keeps the fault
  (delta in `specs/golem-proposer/`).

## Dependencies

- **Q-golem-1 (open, user)** — provider faults stay `G1Shape` with a
  `golem/<provider>/<fault>` path. This spec renders them through the existing
  refusal surface and takes no position; if the user widens `Gate`, only
  rendered refusal text changes here.
- **Q-golem-2 (open, user)** — the model pin is unproven against a live
  provider. Nothing in this change opens a socket in a gate; the parked sitting
  closes both the pin and the live round trip, now through the relay as well.

## Non-goals

Each is a named refusal, not an omission:

- **The generated designer process (D49).** Gated on its scholar pass (parked
  SCHOLAR item, `tasks/state.json`). No requirement in this change cites it,
  and no surface here sketches a multi-perspective designer UX. This change is
  the socket that process will one day speak through, nothing more.
- **Artboard preview of a pending proposal.** The proposal is presented in the
  strip; the artboard shows only committed state. Previewing uncommitted
  documents reopens the screen-vs-ledger contract and belongs to the designer
  process change.
- **Prompt persistence.** The prompt is session state in v0; recording asks in
  the ledger is the designer process's substrate.
- **Streaming, multi-turn, provider choice, cost accounting** — unchanged
  non-goals from the golem change.
- **Public hosting of the relay.** `valoricd` stays loopback-only; the relay
  refuses non-loopback origins. TLS, accounts, and billing remain `ship`'s
  user-gated future.
