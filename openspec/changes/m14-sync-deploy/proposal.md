# Proposal: m14-sync-deploy (the value tier)

> **Language: Nim — PROVISIONAL ON D1 (contested). Depends on: m10-event-ledger,
> ir-core.** Executing the standing recommendation per the user's
> tonight-directive; D1 remains `contested` in `DOCS/DECISIONS.md`. A D1 veto
> re-targets bindings; every law in this change is language-independent.

## Why

The paid tier *is* the ledger, replicated (canon 21–22): revenue object =
data object. M10 froze the canonical byte-stable ledger format as the day-one
revenue contract; M14 is that contract crossing a wire — hosted sync plus
one-click deploy at $40/mo flat, no credits, no metering, because a failed
generation is unrepresentable and therefore unbillable (§3). Deploy is not a
build pipeline: it is the ledger arriving at a server that serves every
creation as a live URL (canon 17, runtime-first) — the remix-loop distribution
mechanic of §10. Tonight's deliverable is the complete protocol and server on
localhost; the public-hosting decision (domain, provider, TLS, money) is a
blocking USER GATE, not a default.

## What Changes

- **Replication protocol over the append-only ledger**: client offers its
  version-DAG frontier (leaf hashes); server answers with what it lacks;
  client sends the missing versions/ops/events as content-addressed packs.
  Idempotent by construction (storing a record whose hash exists is a no-op).
  **CRDT-shaped, not CRDT-implemented**: append-only + DAG means no conflict
  is representable — divergent heads coexist as sibling branches by the m10
  emergent-branch law; no vector clocks, no multi-writer merge of a branch.
- **`valoricd`, a single Nim binary**: stores per-creation ledgers in the m10
  three-file format, loopback-bound by law tonight, and serves each creation
  as a **live URL** — `GET /c/<id>` folds the serving head and renders through
  the ir-core evaluator (the run projection).
- **One-click deploy = push**: the ledger arriving at the server makes the URL
  live; nothing else exists between "created" and "deployed".
- **The $40 boundary stated as data**: free (everything local, forever) vs
  paid (this replication + serving, hosted) — declared as a canonical
  integers-only record, enforced by nothing tonight.
- **Round-trip gate**: push the golden ledger → clone into a fresh dir →
  byte-identical `events.jsonl` / `versions.jsonl` / `HEAD` → the served URL
  renders. Gates print what they did not prove.

## Dependencies

- **D1 (kernel language) — CONTESTED**; proceeding provisionally in Nim per
  the tonight-directive, exactly as m10 did.
- **D9 ($40 flat / open-core) — agreed** (user-originated); this change turns
  it into wire-visible data.
- **m10-event-ledger** — the ledger format IS the sync payload (normative:
  `openspec/changes/m10-event-ledger/specs/event-ledger/spec.md` and
  `kernel/LEDGER-FORMAT.md`). No wire type re-defines a ledger type.
- **ir-core** — the run projection depends on its evaluator: one pure seam,
  `render(stateBytes): html`.
- **USER GATE (blocking, open)**: public hosting — domain, provider, TLS,
  money. Localhost is tonight's *complete* deliverable; no artifact of this
  change may presume the gate's outcome.

## Non-goals

- **No accounts, no auth** — localhost has one user: the owner.
- **No payments plumbing** — the $40 boundary is declared data; billing is a
  later change behind the user gate.
- **No CRDT merge** — no vector clocks, no operational transform, no
  automatic reconciliation of divergent heads; branches coexist, period.
- **No public internet exposure tonight** — `valoricd` refuses non-loopback
  binds; the user gate owns that door.
- No encryption at rest, no multi-tenant quotas, no server admin UI, no
  incremental/streaming live-reload of running creations (a later change).

## Success criteria

- A student session implements the change from the spec alone, zero
  clarifying questions, in ≤3 burst days (garden math: sync+deploy ≈ 1.5k).
- Round-trip gate green from a clean shell: push → clone → byte-identical
  three files → served URL renders with the creation id embedded.
- Re-running push against an already-synced server changes zero bytes on the
  server (idempotence observed, not assumed).
- Explicit `NOT PROVEN:` lines for public hosting, auth/accounts, encryption
  at rest, multi-device concurrent push, payments.
