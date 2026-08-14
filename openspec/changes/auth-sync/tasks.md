# Tasks: auth-sync

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `ship`, `ledger`, `kernel`.
> Implementation in a fresh student session — never this one.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/auth-sync/NOTES.md` and stop that task — never improvise
around it. Public hosting of an authenticated server is USER-GATED: no task
below touches a domain, provider, TLS, or billing; loopback multi-user is the
complete deliverable.

- [ ] 1. `sync/auth/Provider.hx` — the provider seam: the closed `Outcome`
      type (`Ok(User)` | `Err(Refusal)`), the `User` and `Refusal` records, and
      the `Provider` interface as a single pure function
      `verify(token, now): Outcome<User, Refusal>` with the six refusal codes
      (`no-token`, `bad-token`, `expired`, `wrong-aud`, `wrong-iss`,
      `tampered`). Test: every refusal code is reachable and named; `Outcome` is
      exhaustive (match has no default). Pure, runs on `--interp`/`--js`/`--cpp`.
- [ ] 2. `sync/auth/Tokens.hx` — a JWT parser over canonical bytes: split
      `header.payload.signature`, base64url-decode header and payload, return
      the claims map; refuse a token that is not three dot-separated parts, that
      has a non-object header or payload, that lacks `kid`/`alg`/`exp`/`aud`/
      `iss`/`sub`. Pure. Test: a well-formed token decodes to its claims; each
      malformed shape is refused with a path-qualified reason. No crypto here —
      parsing only; verification lives in `Google.hx`.
- [ ] 3. `sync/auth/Google.hx` — `Google.verify(token, now, certs): Outcome`:
      use `Tokens.hx` to parse, find the cert by `kid`, verify the signature
      over `header.payload`, validate `aud` (= configured clientId), `iss`
      (Google's two issuers), `exp` (> now); return `Ok(User)` or the matching
      `Err`. `Google.live(certsUrl)` returns a `Provider` that fetches and caches
      certs (re-fetch on miss / unknown `kid`). Test: fixture cert + fixture
      token → `Ok(User)`; expired, wrong-aud, wrong-iss, tampered, unknown-kid
      → the matching `Err`. All legs run against fixture certs, no network.
      Pure given `certs`.
- [ ] 4. `sync/Store.hx` — add `dir(root, user, c)` returning
      `root/user/c/ledger`; keep the existing `dir(root, c)` resolving to
      `root/c/ledger` (single-user path, byte-identical to `ship`). Add
      `list(root, user)` listing only that user's creations. Test: two users,
      same `c` → two independent directories; `list` returns only the owning
      user's ids; single-user `dir`/`list` behave exactly as `ship` specifies.
- [ ] 5. `sync/Valoricd.hx` — auth mode: read `--auth <provider.json>` at
      startup (absent → single-user, the default); parse `provider`, `clientId`,
      `certsUrl`; refuse to start (non-zero, plain-language) on a malformed
      file. Read `Authorization: Bearer` before routing on the four mutating
      routes; verify against the held `Provider`; bind the resulting `user` to
      the request. No-token → 401 `authorization: bearer token required`;
      failed-verify → 403 `authorization: <code>`. Boundary, `/c/<c>`, and the
      golem relay stay as they are (open / their own key check). Test: the
      `handle` seam gains a `user` argument the tests inject, so every auth
      property is provable with no socket — valid token resolves the user;
      no-token/forged → exact status and body; single-user `handle` calls
      (no token, no `--auth`) behave exactly as `ship` specifies.
- [ ] 6. `sync/Client.hx` — `--token <t>` flag (fall back to `VALORIC_TOKEN`);
      send `Authorization: Bearer <t>` on every request; hold it in memory only;
      never log or persist it. Fail before the network with a plain-language
      message when a token is needed (auth-mode server) but absent. Test: flag
      and env reach the header; missing token exits non-zero before `net` is
      called; token is absent from captured stdout/stderr and from any path the
      client writes.
- [ ] 7. **Per-user isolation gate.** `sync/verify_auth.sh` runs the legs in
      the spec's "Gates print what they did not prove" requirement: provider
      verification (task 1–3), per-user namespace + cross-user 404 (task 4),
      bearer enforcement (task 5), client token handling (task 6), single-user
      byte-identical to `ship` — and prints the seven `NOT PROVEN:` lines
      verbatim. Wire it into root `verify.sh`. Run from a clean shell; paste
      the full gate output into NOTES.md.
