# Proposal: auth-sync (multi-user login + per-user cloud sync)

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `ship`, `ledger`, `kernel`.
> Implementation in a fresh student session — never this one.

## Why

`ship` proved sync for **one** user on loopback: the server trusts every byte it
receives, the store has no notion of who pushed, and `GOLEM_KEY` (the only key in
the system) belongs to the golem AI relay — it is not auth and it is not a user.
A second person on the same machine, or a second machine, has no identity, no
private space, and no way to keep their creations separate from anyone else's.

Multi-user login and per-user cloud sync are **not** figured out. This change
makes them figured out — not by bolting an account table onto a single-user
protocol, but by adding an **identity layer** the protocol already has the shape
for: a creation is already named by a content hash and stored in a namespaced
directory, so a user is just another namespace the server can verify before it
stores. The deliverable is per-user private sync on loopback — the same "complete
on localhost, public hosting is a user gate" posture `ship` established.

The reference model is breakdex-flutter's Google-sign-in + per-user Appwrite
sync: a real identity provider mints a verified token, the client presents it on
every request, and the server scopes all data to that identity. Valoric's version
is provider-agnostic by construction — the wire never carries a Google-specific
field, only an opaque bearer token verified against a configured provider.

## What Changes

- **Identity as a verified token, not an account.** A user is whoever a trusted
  provider (Google, today) attests. The server mints no accounts, stores no
  passwords, keeps no sessions. Auth = "does this request carry a token this
  provider signed, and is it still valid?" A verified token yields a stable
  **user id** (the provider's subject) that names a private namespace.
- **Per-user store namespace.** `store/<user>/<c>/ledger/` replaces
  `store/<c>/ledger/`. Every endpoint that reads or writes by creation id first
  resolves the caller's user from their token and scopes the path to it. Two
  users pushing the same creation id get two directories; one user never sees
  the other's bytes. Migration: existing single-user stores are the implicit
  `local` user and keep working untouched.
- **Bearer auth on every mutating endpoint.** `POST /v0/offer`, `POST /v0/send`,
  `GET /v0/pull/<c>`, `GET /v0/projects` require `Authorization: Bearer <token>`.
  Read-only/public endpoints (`/v0/boundary`, `/c/<c>`) stay open — a live URL
  is meant to be shared. A request without a valid token gets HTTP 401 with a
  plain-language body; a token the provider did not sign gets HTTP 403.
- **A provider seam, not a provider.** `sync/auth/Provider.hx` is one pure
  interface — `verify(token): Outcome<User, Refusal>` — with a single
  implementation, `sync/auth/Google.hx`, that verifies Google's OIDC id_tokens
  against Google's public certs (cached). Swapping the provider is one file; the
  wire records, the store, and the server never mention Google.
- **Client presents the token.** `valoric push|clone|list --token <t>` (or
  `VALORIC_TOKEN`) sends `Authorization: Bearer`. The token is held in memory
  for the command's length, never written to disk, never logged.
- **Gradual rollout.** A server starts in **single-user mode** (today's behavior,
  no token required, the implicit `local` user) unless `--auth` names a provider
  config. Flipping on auth is a one-line server flag; clients that don't present
  a token get 401 and the user knows to sign in. Public hosting of an
  authenticated server is a **blocking USER GATE** — loopback is again the
  complete deliverable.

## Dependencies

- **`ship`** — the sync protocol this change adds auth *to*. Wire records, the
  store, the client, and `valoricd` are reused; auth is a layer around them, not
  a replacement. Normative: `openspec/changes/ship/specs/sync-deploy/spec.md`.
- **`ledger`** — store layout and creation-id derivation are unchanged; this
  change adds a `user` directory above the existing `store/<c>/ledger/`.
- **`kernel`** — unchanged; auth lives entirely in `sync/`.
- **D9 ($40 flat) — agreed**; per-user sync is the "paid" capability the boundary
  already declares. Auth makes multi-tenant hosting enforceable later.
- **USER GATE (blocking, open)**: public hosting of an authenticated,
  multi-tenant server — domain, provider, TLS, money. Localhost multi-user is
  the complete deliverable.

## Non-goals

- **No accounts, no passwords, no sessions, no admin UI.** Identity is fully
  delegated to the provider; the server verifies tokens and nothing else.
- **No payments plumbing** — the $40 boundary is declared data (`ship`); billing
  per user is a later change behind the user gate.
- **No CRDT merge, no cross-user sharing, no collaborative editing** — each
  user's space is private, period. A user who wants to share publishes a live
  URL (`/c/<c>`, read-only, stays open).
- **No public internet exposure** — `valoricd` keeps `ship`'s loopback bind law;
  a non-loopback authenticated server is behind the user gate.
- **No token refresh, no revocation list, no multi-provider chooser UI** — the
  first provider is Google; refresh is the client's job (mint a fresh token and
  retry); revocation is `NOT PROVEN`.

## Success criteria

- A student session implements the change from the spec alone, zero clarifying
  questions, in ≤3 burst days.
- Two users, each with a valid token, each push a creation to one server: each
  sees only their own in `/v0/projects`; a pull with user A's token cannot read
  user B's creation (HTTP 404, no data leak).
- A request with no token or a forged token to a mutating endpoint is refused
  401/403 with a plain-language body naming which of the two it was; the refusal
  stores nothing.
- Single-user mode is byte-identical to `ship` today: the existing round-trip
  gate stays green with no token.
- Explicit `NOT PROVEN:` lines for public hosting, token refresh/revocation,
  concurrent multi-user push, payments, provider swap.
