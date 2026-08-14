# NOTES: auth-sync

## N1 — what "figured out" means here, and what it does not

The framing question was: *is multi-user login + cloud sync figured out?* Answer:
**the single-user case is** (`ship`, gate-green); **multi-user is not, and this
change makes it figured out on loopback.** Specifically:

- **Identity.** `ship` has none — `GOLEM_KEY` is the golem AI relay's allowance
  key, not a user. This change adds identity as a verified token (provider
  seam, Google first). No accounts, no passwords, no sessions.
- **Isolation.** `ship`'s store is `store/<c>/ledger/` — one global namespace.
  This change makes it `store/<user>/<c>/ledger/`; a user never reads another's
  bytes; "not yours" and "not present" return the same 404 so existence isn't
  leakable.
- **Enforcement.** Four mutating endpoints go from "trust everyone" to "bearer
  token required"; the two public surfaces (`/v0/boundary`, `/c/<c>`) stay
  open.

What stays **NOT PROVEN** (and is honest to name): public hosting of an
authenticated server (the bind law + user gate stand), token refresh &
revocation (a stolen token is valid until it expires), concurrent multi-user
push, payments, and a second provider. Local multi-user is the complete
deliverable.

## N2 — why a provider seam, not "just Google"

The reference (breakdex-flutter) uses Google Sign-In directly. Valoric's law
(D108: the IR describes structure, not a vendor; a vendor's shape leaking in is
the named failure) applies to auth the same way it applies to data: the wire
never carries a Google-specific field — only an opaque bearer token and a
provider-verified `sub`. `Provider.hx` is one function; `Google.hx` is one
implementation; swapping is one file. This is the same shape as `refine`/
`directus` (D110) applied to identity.

A consequence the student should see: **the token is an opaque string to the
server.** The server never parses Google's user profile, never reads `email` or
`picture` off the wire, never depends on a Google API shape. It verifies the
signature, checks `aud`/`iss`/`exp`, and uses `sub` as a stable namespace name.
If the user later wants Apple, GitHub, or a passwordless passkey provider, the
server does not change.

## N3 — the bearer check sits *before* routing, not in every handler

`Valoricd.serve` reads the request, then routes. The cleanest seam is one
pre-route step in `serve` (or a wrapper around `handle`): if `--auth` is set
and the route is one of the four mutating routes, read `Authorization: Bearer`,
verify, bind `user`. The handlers (`offer`, `send`, `pull`, `projects`) already
take `store` — they gain `user` as an argument and call `Store.dir(root, user,
c)`. This keeps `handle`'s existing pure-test call path intact (inject `user`
directly, no socket) and confines the auth change to: the pre-route step, the
`user` argument threading, and `Store.dir`. The golem relay keeps its own
origin/key check untouched — two different auth concerns, two different seams,
no merging.

## N4 — single-user mode is the default and must stay byte-identical

`ship`'s round-trip gate is the regression floor. `--auth` is **absent** by
default → no token read, no provider, `Store.dir(root, c)` resolves to
`store/<c>/ledger/` exactly as today. The existing `ship` tests must pass with
zero changes. The detector: task 7's gate includes a "single-user byte-identical
to `ship`" leg that runs the `ship` round-trip with no token and byte-compares.

## N5 — token handling on the client: memory only, never disk

A token is a secret for the length of a command. The client reads `--token` or
`VALORIC_TOKEN`, holds it in a local, sends `Authorization: Bearer`, and writes
it nowhere — not to the store dir, not to a config file, not to a log line, not
to a URL (URLs end up in server logs and browser history). The detector is a
test that runs the command and asserts the token is absent from captured
stdout/stderr and from every path the client touched. This mirrors breakdex's
rule (OAuth tokens in platform secure storage, never `SharedPreferences`); on a
short-lived CLI the equivalent is "memory for one command, then gone."

## N6 — migration of existing stores

Existing `store/<c>/ledger/` directories are the implicit `local` user. Rather
than move them (a one-way operation the user must own), single-user mode keeps
reading `store/<c>/ledger/` directly. A store that later runs in auth mode
simply starts accumulating `store/<user>/<c>/ledger/` alongside the old layout;
the two modes address disjoint paths. A bulk migration (relayout every existing
creation under `store/local/`) is a later, user-gated operation — not this
change.

## N7 — what the Google implementation actually needs from the network

`Google.hx` fetches Google's public certs (`/oauth2/v3/certs`) and caches them.
That is the only network the auth path needs, and it is a read of public,
static-key material — not a secret, not a user datum. The cache re-fetches on a
miss or an unknown `kid`; `Cache-Control` is honoured. All verification
properties run against a fixture cert with no network (the `certs` argument),
so the gate is deterministic. The live path (`Google.live`) is exercised by a
single smoke leg against the real endpoint, clearly marked `NOT PROVEN` for the
lockdown CI case.

## N8 — pre-foreseen bottlenecks (so the next session does not re-derive them)

1. **Haxe has no JWT/OIDC library** (same class of gap `ship` N2 named for
   HTTP). `Tokens.hx` + `Google.hx` specify the minimal surface: base64url
   decode, RSA/ECDSA signature verify over `header.payload`, claim checks. This
   is ~200 lines the garden math should count, not assume.
2. **Signature verification needs a crypto backend Haxe's std does not ship
   for every target.** `--cpp` can reach a native lib; `--interp`/`--js` may
   need a pure-Haxe SHA-256/RSA. The seam (`Google.verify` takes `certs`, does
   not import the crypto backend directly) lets the implementation pick the
   backend per target without changing the spec. The gate runs on `--interp`
   with a fixture; `--cpp` parity is `NOT PROVEN` until a backend is chosen.
3. **Token refresh is the client's job, and it is untested.** A long push that
   outlives the token's `exp` will start getting 403 mid-transfer. The client
   should mint a fresh token and retry the whole command (the protocol is
   idempotent). This is `NOT PROVEN` — a retry leg is a good first task if it
   bites.
4. **Concurrent multi-user push** is `NOT PROVEN` (`ship` is single-connection;
   auth does not change that). Two users pushing at once is the sibling-branch
   scenario with a `user` prefix — sound by construction, but not load-tested.
5. **The bind law still refuses non-loopback.** Multi-user on the *local*
   machine is the deliverable; multi-user across the network is the public
   hosting user gate. Do not confuse the two.

## N9 — relation to the $40 boundary

`ship` declares hosted sync + serve as the paid capability. Auth makes that
capability *multi-tenant enforceable*: once a server can tell users apart, it can
host more than one. The boundary record itself does not change — auth is the
mechanism that makes the existing "paid: hosted-sync-and-serve" claim true for
N users, not a new pricing tier. No billing logic is added here.

## Next unit

**Task 1 — `sync/auth/Provider.hx`.** The closed `Outcome` type and the six
refusal codes. Pure, no deps, the foundation everything else builds on. Read the
spec requirement "A user is a verified token, not an account" and its three
scenarios before writing; the `now` argument is what makes expiry testable
without mocking the clock.
