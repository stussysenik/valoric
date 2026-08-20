# Proposal: ship (the value tier)

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `ledger`, `kernel`.
> Implementation in a fresh student session — never this one.

## Why

The paid tier *is* the ledger, replicated (canon 21–22): revenue object =
data object. The `ledger` change froze the canonical byte-stable ledger format
as the day-one revenue contract; `ship` is that contract crossing a wire —
hosted sync plus one-click deploy at $40/mo flat, no credits, no metering,
because a failed generation is unrepresentable and therefore unbillable (§3).
Deploy is not a build pipeline: it is the ledger arriving at a server that
serves every creation as a live URL (canon 17, runtime-first) — the remix-loop
distribution mechanic of §10. The deliverable is the complete protocol and
server on localhost; the public-hosting decision (domain, provider, TLS,
money) is a blocking USER GATE, not a default.

## What Changes

- **Replication protocol over the append-only ledger**: client offers its
  version-DAG frontier (leaf hashes); server answers with what it lacks;
  client sends the missing versions/ops/events as content-addressed packs.
  Idempotent by construction (storing a record whose hash exists is a no-op).
  **CRDT-shaped, not CRDT-implemented**: append-only + DAG means no conflict
  is representable — divergent heads coexist as sibling branches by the
  ledger's emergent-branch law; no vector clocks, no multi-writer merge.
- **`valoricd`, a single binary** built from Haxe through hxcpp: stores
  per-creation ledgers in the ledger change's three-file format, loopback-bound
  by law, and serves each creation as a **live URL** — `GET /c/<id>` folds the
  serving head and renders through the kernel's evaluator seam.
- **One-click deploy = push**: the ledger arriving at the server makes the URL
  live; nothing else exists between "created" and "deployed".
- **The $40 boundary stated as data**: free (everything local, forever) vs
  paid (this replication + serving, hosted) — declared as a canonical
  integers-only record, enforced by nothing here.
- **Round-trip gate**: push the golden ledger → clone into a fresh dir →
  byte-identical `events.jsonl` / `versions.jsonl` / `HEAD` → the served URL
  renders. Gates print what they did not prove.

## Retarget note (2026-07-27)

Authored against Nim while D1 was contested. D1 is now **agreed — Haxe for
everything**, and the ledger and kernel this change sits on are built in Haxe.
Bindings retargeted, provisional banner removed, no law changed. The one
substantive addition the retarget forces: Haxe's standard library has
`sys.net.Socket` but **no HTTP server**, so the minimal HTTP/1.1 surface
`valoricd` needs is now specified rather than assumed. See `NOTES.md` N1–N2.

## Dependencies

- **D1 (kernel language)** — **agreed**: Haxe. Bindings are Haxe; every law
  in this change is language-independent.
- **D9 ($40 flat / open-core) — agreed** (user-originated); this change turns
  it into wire-visible data.
- **`ledger`** — the ledger format IS the sync payload (normative:
  `openspec/changes/ledger/specs/event-ledger/spec.md` and
  `kernel/LEDGER-FORMAT.md`). No wire type re-defines a ledger type.
- **`kernel`** — the run projection depends on its evaluator: one pure seam
  over canonical snapshot bytes.
- **D23 (protocol seams: signed events, NOSTR-class relays)** — proposed, and
  the user's own gate sequences it *behind* this change. Nothing here signs,
  and nothing here forecloses signing: an event gains a signature field
  additively, and the wire records carry ledger records opaquely.
- **USER GATE (crossed 2026-08-19)**: public hosting — domain, provider, TLS,
  money. The user ruling opened the gate: provider is Fly.io free tier, TLS is
  Fly-edge-terminated, domain is `<app>.fly.dev`, money is unchanged (free
  tier). The gate's code (the bind law) was removed and its test updated;
  see `openspec/changes/deploy-infrastructure`.

## Non-goals

- **No accounts, no auth** — localhost has one user: the owner.
- **No payments plumbing** — the $40 boundary is declared data; billing is a
  later change behind the user gate.
- **No CRDT merge** — no vector clocks, no operational transform, no
  automatic reconciliation of divergent heads; branches coexist, period.
- **No public internet exposure** (was a non-goal; crossed by user ruling
  2026-08-19 — see deploy-infrastructure).
- No encryption at rest, no multi-tenant quotas, no server admin UI, no
  incremental/streaming live-reload of running creations (a later change).
- No TLS termination, no HTTP/2, no chunked transfer, no keep-alive — the
  server speaks the smallest HTTP/1.1 that the gate exercises.

## Success criteria

- A student session implements the change from the spec alone, zero
  clarifying questions, in ≤3 burst days (garden math: sync+deploy ≈ 1.5k).
- Round-trip gate green from a clean shell: push → clone → byte-identical
  three files → served URL renders with the creation id embedded.
- Re-running push against an already-synced server changes zero bytes on the
  server (idempotence observed, not assumed).
- Explicit `NOT PROVEN:` lines for public hosting, auth/accounts, encryption
  at rest, multi-device concurrent push, payments.
