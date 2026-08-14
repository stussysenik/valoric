# Spec: auth-sync

> **Language: Haxe (D1 agreed 2026-07-26). Depends on: `ship`, `ledger`, `kernel`.**
> Implementation in a fresh student session — never this one.

This spec adds an identity layer around the `ship` sync protocol. It defines no
new wire record — the five closed records of `ship` stay five — and no new
persistent format: a user is a namespace above the existing per-creation
`store/<c>/ledger/`. All auth bytes are HTTP headers, not ledger records, so the
ledger's canonical law is untouched. Where this spec is silent on store, wire, or
transfer semantics, `openspec/changes/ship/specs/sync-deploy/spec.md` is
normative.

Module layout (package `sync.auth`, one class per file): `sync/auth/Provider.hx`,
`sync/auth/Google.hx`, `sync/auth/Tokens.hx`. The server reads a provider config
at startup; the client reads a token from a flag or the environment. All three
modules are pure (`--interp`/`--js`/`--cpp`); only `Valoricd` wires them to the
socket, and it does so behind the existing `handle` seam so every property is
provable with no port.

## ADDED Requirements

### Requirement: A user is a verified token, not an account

The server SHALL recognize a user solely as the `sub` (subject) claim of a
token that a configured provider has signed and that is still valid (not
expired, correct `aud` and `iss`). There SHALL be no account table, no password,
no session store, no server-minted credential on the sync path. The provider
seam SHALL be a single pure function:

`Provider.verify(token: String, now: Int): Outcome<User, Refusal>`

where `User {sub, exp, iss}` is the verified identity and `Refusal {code,
reason}` names why verification failed (one of `no-token`, `bad-token`,
`expired`, `wrong-aud`, `wrong-iss`, `tampered`). `Outcome` is a closed two-case
type — `Ok(u)` or `Err(r)` — never a sentinel, never an exception for control
flow. The `now` argument makes expiry deterministic and testable without clock
mocking.

#### Scenario: Valid token yields its subject
- **GIVEN** a token signed by the configured provider, with `aud` matching the
  server's client id, `iss` matching the provider's issuer, and `exp` in the
  future
- **WHEN** `Provider.verify(token, now)` runs
- **THEN** it returns `Ok(User {sub, exp, iss})` where `sub` equals the token's
  subject

#### Scenario: Expired token is refused with the reason
- **GIVEN** a token whose `exp` is before `now`
- **WHEN** it is verified
- **THEN** it returns `Err(Refusal {code: "expired", reason: ...})` and no `User`

#### Scenario: Tampered token is refused
- **GIVEN** a token whose signature does not match its payload
- **WHEN** it is verified
- **THEN** it returns `Err(Refusal {code: "tampered", reason: ...})`

### Requirement: The provider seam is Google today, swappable forever

`sync/auth/Google.hx` SHALL implement `Provider` by verifying Google OIDC
`id_token`s: fetch Google's public certs from `https://www.googleapis.com/oauth2/v3/certs`
(cache them, re-fetch on cache miss or when a key id is unknown, honour
`Cache-Control`), parse the JWT header to find the key id, verify the signature
over `header.payload` with the matching cert, and validate `aud` (must equal the
configured Google client id), `iss` (must be `https://accounts.google.com` or
`accounts.google.com`), and `exp` (must be after `now`). The function SHALL be
pure given a deterministic cert source — `Google.verify(token, now, certs)` takes
the certs as an argument, and `Google.live(certsUrl)` returns a `Provider` that
fetches them, so every property runs against a fixture cert with no network.

#### Scenario: Fixture cert verifies a fixture token
- **GIVEN** a token signed by the fixture private key and the matching fixture
  cert
- **WHEN** `Google.verify(token, now, [fixtureCert])` runs with valid aud/iss/exp
- **THEN** it returns `Ok(User {sub})`

#### Scenario: Wrong aud is refused
- **GIVEN** a validly signed token whose `aud` is not the configured client id
- **WHEN** verified
- **THEN** `Err(Refusal {code: "wrong-aud", reason: ...})`

### Requirement: Per-user store namespace

The store path SHALL be `store/<user>/<c>/ledger/` — one directory level above
the `ship` layout, where `user` is the verified `sub`. `Store.dir(root, user, c)`
SHALL compute it; the existing `Store.dir(root, c)` SHALL remain as the
single-user path and continue to resolve to `store/<c>/ledger/` (the implicit
`local` user), so `ship`'s gates stay green byte-for-byte. Every `ship` endpoint
that takes a creation id SHALL, in auth mode, first resolve the caller's user
from their token and call `Store.dir(root, user, c)`. A user SHALL never read or
write another user's directory: the server derives the path from the verified
token, never from the request body or query.

#### Scenario: Two users, same creation id, two directories
- **GIVEN** user A and user B each push creation `c` to one server
- **WHEN** the server stores them
- **THEN** `store/A/<c>/ledger/` and `store/B/<c>/ledger/` both exist and hold
  independent bytes; neither user's token resolves to the other's path

#### Scenario: Single-user mode is byte-identical to ship
- **GIVEN** a server started without `--auth`
- **WHEN** a client pushes the golden ledger with no token
- **THEN** the bytes land at `store/<c>/ledger/` and the `ship` round-trip gate
  passes unchanged

### Requirement: Bearer auth on mutating endpoints

`POST /v0/offer`, `POST /v0/send`, `GET /v0/pull/<c>`, and `GET /v0/projects`
SHALL require `Authorization: Bearer <token>`. The server SHALL read the header
before routing, verify the token against the configured provider, and bind the
resulting `user` to the request for the handler's scope. A request to one of
these endpoints with no `Authorization` header, a non-`Bearer` scheme, or an
empty token SHALL receive HTTP 401 with body `authorization: bearer token
required`. A request with a token the provider did not sign, or that is expired
or wrong-aud, SHALL receive HTTP 403 with body naming the refusal code
(`authorization: tampered`, `authorization: expired`, `authorization: wrong-aud`).
`GET /v0/boundary` and `GET /c/<c>` SHALL stay open — no token, no header check —
a live URL is meant to be shared. The golem relay keeps its own existing key
check (`ship`); this requirement does not touch it.

#### Scenario: No token on a mutating endpoint is 401
- **GIVEN** an auth-mode server
- **WHEN** `POST /v0/offer` is sent with no `Authorization` header
- **THEN** the response is HTTP 401 with body `authorization: bearer token
  required` and no record is stored

#### Scenario: Forged token is 403 naming the code
- **GIVEN** an auth-mode server and a token with a bad signature
- **WHEN** `POST /v0/send` carries `Authorization: Bearer <forged>`
- **THEN** HTTP 403 with body `authorization: tampered` and no record is stored

#### Scenario: Valid token resolves the user
- **GIVEN** an auth-mode server and a valid token for user A
- **WHEN** `GET /v0/projects` carries it
- **THEN** HTTP 200 and the body lists only user A's creations

#### Scenario: Live URL stays open
- **GIVEN** a pushed creation with a serving head
- **WHEN** `GET /c/<c>` is fetched with no token
- **THEN** HTTP 200 with the rendered page — auth mode does not lock the public
  surface

### Requirement: A user sees only their own creations

`GET /v0/projects` in auth mode SHALL list only the verified user's creations
(`Store.list(root, user)`). `GET /v0/pull/<c>` and `POST /v0/send` SHALL resolve
`c` under the verified user; a creation id that belongs to another user is
indistinguishable from one that does not exist — the server SHALL return the same
404 for "not yours" as for "not present", so the existence of other users'
creations is not leakable by status code.

#### Scenario: User A cannot read user B's creation
- **GIVEN** user B has pushed creation `c`; user A has not
- **WHEN** user A pulls `c` with a valid token
- **THEN** HTTP 404 with the same body as a never-pushed creation — no bytes of
  B's creation cross the wire, and the status reveals nothing

#### Scenario: The index is per-user
- **GIVEN** user A has 2 creations and user B has 3 on one server
- **WHEN** each lists with their own token
- **THEN** A sees 2 and B sees 3; neither sees the other's

### Requirement: The client presents the token; the token touches no disk

`valoric push|clone|list` SHALL accept `--token <t>`; if absent, the client SHALL
read `VALORIC_TOKEN` from the environment. The token SHALL be sent as
`Authorization: Bearer <t>` on every request and held only in memory for the
command's length. The client SHALL NOT write the token to any file, any store
directory, any log line, or any URL. A command that needs a token and has
neither `--token` nor `VALORIC_TOKEN` SHALL exit non-zero with a plain-language
message naming the flag and the environment variable, before any request is sent.

#### Scenario: Token via flag reaches the header
- **GIVEN** `valoric push --c <c> --store <d> --to <h:p> --token <t>`
- **WHEN** the client sends `/v0/offer`
- **THEN** the request carries `Authorization: Bearer <t>`

#### Scenario: Missing token fails before the network
- **GIVEN** an auth-mode server and a client with no `--token` and no
  `VALORIC_TOKEN`
- **WHEN** `valoric push` runs
- **THEN** it exits non-zero printing the flag and env var names, and no socket
  is opened

### Requirement: Server auth mode is a startup flag, not a request flag

`valoricd` SHALL accept `--auth <provider.json>` (absent → single-user mode, the
default, byte-identical to `ship`). The file SHALL declare at least `provider`
(`"google"`), `clientId` (the Google OAuth client id, the `aud` check), and
`certsUrl` (defaults to Google's v3 certs endpoint). The server SHALL read and
parse it once at startup, refuse to start if it is malformed (plain-language
error, non-zero exit), and hold the resulting `Provider` for its life. There is
no runtime toggle, no per-request auth choice, and no unauthenticated admin
surface.

#### Scenario: No `--auth` is single-user mode
- **GIVEN** `valoricd --listen 127.0.0.1:4640 --store ./store`
- **WHEN** a client pushes with no token
- **THEN** it succeeds exactly as `ship` specifies

#### Scenario: `--auth` with a bad config file fails fast
- **GIVEN** `provider.json` missing `clientId`
- **WHEN** `valoricd --auth provider.json` starts
- **THEN** it exits non-zero printing a plain-language reason naming the missing
  field, and no socket is opened

### Requirement: Public hosting of an authenticated server is a blocking USER GATE

This decision SHALL remain open in this spec: hosting an authenticated,
multi-tenant `valoricd** on a non-loopback address — **domain, provider, TLS,
money** — is the user's alone, and no task, code path, config default, or
document of this change may presume its outcome. The bind law (`ship`) is
unchanged: `valoricd` refuses non-loopback binds with the same refusal. Local
multi-user is tonight's **complete** deliverable, not a degraded one: the
protocol, the per-user store, the bearer check, and the isolation gate are all
fully exercised on loopback.

#### Scenario: The gate is visible in the artifacts
- **GIVEN** this change's artifacts
- **THEN** each names the public-hosting user gate, and no artifact contains a
  domain name, provider name, TLS configuration, or billing mechanism for the
  authenticated server

### Requirement: Gates print what they did not prove

`sync/verify_auth.sh` (invoked by root `verify.sh`) SHALL run, in order: provider
verification properties (valid/expired/tampered/wrong-aud against fixture
certs); per-user namespace isolation (two users, same `c`, independent dirs;
cross-user read returns the same 404 as absent); bearer enforcement (no token →
401, forged → 403 naming the code, valid → 200); client token handling (flag and
env reach the header, missing token fails before the network); single-user mode
byte-identical to `ship` — and SHALL print explicit `NOT PROVEN:` lines for:
**public hosting** (loopback only tonight), **token refresh / revocation**
(tokens are verified as-given; a stolen or stale token is not detected),
**concurrent multi-user push** (interleaving tested only as the two-user
isolation scenario, not under concurrency), **payments** (the $40 boundary is
declared data, not an enforced gate), **provider swap** (Google is the only
implemented provider; the seam is proven but a second implementation is not).

#### Scenario: Isolation gate is the exit
- **GIVEN** a clean shell in a clean clone
- **WHEN** `sync/verify_auth.sh` runs
- **THEN** every check above passes, the seven `NOT PROVEN:` lines print
  verbatim, and the script exits non-zero if any status code, byte comparison,
  or isolation assertion fails
