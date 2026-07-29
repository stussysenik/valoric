# Tasks: ship

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `ledger`, `kernel`.
> Implementation in a fresh student session — never this one.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/ship/NOTES.md` and stop that task — never improvise around
it. Public hosting is USER-GATED: no task below touches a domain, provider,
TLS, or billing; loopback is the complete deliverable.

- [x] 1. `sync/Wire.hx` — the five closed wire records (`Offer`, `OfferAck`,
      `Send`, `SendAck`, `Pack`) over the ledger's canonical values;
      serializer and parser with path-qualified refusals, all bytes through
      `kernel/canonical/Canonical.hx`. Test: property round-trip byte
      identity (≥1000 cases), unknown-key refusal, float refusal,
      vector-clock-shape refusal. Runs on `--interp`, `--js`, `--cpp`.
- [x] 2. `sync/Store.hx` — creation-id derivation (genesis hash; zero/multi
      root refusal), reachability walk, need-set as reachable difference.
      Pure, no I/O, no HTTP. Test: only-the-divergent-suffix property, id
      stability.
- [x] 3. `sync/Store.hx` — verified append: recompute op ids and version
      hashes, closure invariant (parents, ops, event ranges), arrival-order
      append into a three-file ledger, already-present ⇒ byte no-op. Test:
      orphan refusal, tamper refusal, idempotent re-append byte-compare,
      `kernel.ledger.Ledger` reads the store directly with no `sync` module
      on the classpath.
- [x] 4. `sync/Http.hx` — the minimal HTTP/1.1 surface over `sys.net.Socket`:
      request line + headers to CRLFCRLF, exact `Content-Length` body read
      with a byte ceiling, response with `Content-Length` and
      `Connection: close`, closed method/path set, 404 naming the set, 413
      over the ceiling, no hang on a truncated body. Test: unknown-route
      body, truncated-body termination.
- [ ] 5. `kernel/eval/Eval.hx` — add the `renderPage(stateBytes): String`
      seam (thin wrapper over the existing `init` / `renderView` path,
      emitting the HTML document with `data-valoric-creation`). Test: pure,
      deterministic, byte-identical across `--interp`/`--js`/`--cpp`;
      compile test proving `sync` builds against a façade exposing only
      `Ledger` and `renderPage`.
- [ ] 6. `sync/Valoricd.hx` — single hxcpp binary, `--listen`/`--store`,
      loopback refusal law, endpoints `POST /v0/offer`, `POST /v0/send`,
      `GET /v0/pull/<c>`, `GET /v0/boundary`, `GET /c/<c>`. Test:
      empty-offer frontier read, unknown-creation offer, public-bind refusal
      message, boundary byte-stability across two starts, golden creation
      200 with the marker, no-head creation exact 404 body.
- [ ] 7. `sync/Client.hx` — `valoric push`: offer → need-set → ordered send
      → advisory head; prints the live URL. `valoric clone`: empty offer →
      empty-have pull → write `events.jsonl` (ascending `i`),
      `versions.jsonl` (received order), `HEAD`. Test: fresh-server push,
      re-push changes zero server bytes, unstored-head refusal surfaced,
      clone byte-identical to source file by file, sibling-push scenario
      (device 2 head-move, both branches foldable).
- [ ] 8. **Round-trip gate.** Write `sync/verify_ship.sh` and wire it into
      root `verify.sh`: wire properties → need-set properties → idempotence
      byte-compare → sibling scenario → start `valoricd` on loopback → push
      golden ledger → clone to a fresh dir → byte-compare
      `events.jsonl`/`versions.jsonl`/`HEAD` → fetch the live URL, assert
      200 + `data-valoric-creation="<c>"` → print the five `NOT PROVEN:`
      lines (public hosting, auth/accounts, encryption at rest, multi-device
      concurrent push, payments). Run from a clean shell; paste the full
      gate output into NOTES.md.
