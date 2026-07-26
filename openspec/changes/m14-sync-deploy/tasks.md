# Tasks: m14-sync-deploy

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/m14-sync-deploy/NOTES.md` and stop that task — never
improvise around it. Public hosting is USER-GATED: no task below touches a
domain, provider, TLS, or billing; loopback is the complete deliverable.

- [ ] 1. `sync/wire.nim` — the five closed wire records (`Offer`, `OfferAck`,
      `Send`, `SendAck`, `Pack`) over m10 canonical values; serializer,
      parser with path-qualified refusals. Test: property round-trip byte
      identity (≥1000 cases), unknown-key refusal, float refusal,
      vector-clock-shape refusal.
- [ ] 2. `sync/store.nim` — creation-id derivation (genesis hash; zero/multi
      root refusal), reachability walk, need-set as reachable difference.
      Pure, no I/O. Test: only-the-divergent-suffix property, id stability.
- [ ] 3. `sync/store.nim` — verified append: recompute op ids and version
      hashes, closure invariant (parents, ops, event ranges), arrival-order
      append into an m10 three-file ledger, already-present ⇒ byte no-op.
      Test: orphan refusal, tamper refusal, idempotent re-append
      byte-compare, m10 kernel reads the store directly.
- [ ] 4. `sync/valoricd.nim` — single binary, `--listen`/`--store`, loopback
      refusal law, endpoints `POST /v0/offer`, `POST /v0/send`,
      `GET /v0/pull/<c>`, `GET /v0/boundary`. Test: empty-offer frontier
      read, unknown-creation offer, public-bind refusal message,
      boundary byte-stability across two starts.
- [ ] 5. `sync/client.nim` — `valoric push`: offer → need-set → ordered send
      → advisory head; prints the live URL. Test: fresh-server push, re-push
      changes zero server bytes, unstored-head refusal surfaced.
- [ ] 6. `sync/client.nim` — `valoric clone`: empty offer → empty-have pull →
      write `events.jsonl` (ascending `i`), `versions.jsonl` (received
      order), `HEAD`. Test: clone of the golden push is byte-identical to
      the source ledger, file by file.
- [ ] 7. Serving — `GET /c/<c>` folds the serving head and renders through
      the ir-core seam `render(stateBytes): html`, root carrying
      `data-valoric-creation="<c>"`. Test: golden creation returns 200 with
      the marker; no-head creation returns the exact 404 body; sibling-push
      scenario (device 2 head-move, both branches foldable).
- [ ] 8. **Round-trip gate.** Write `sync/verify_m14.sh` and wire it into
      root `verify.sh`: wire properties → need-set properties → idempotence
      byte-compare → sibling scenario → start `valoricd` on loopback → push
      golden ledger → clone to a fresh dir → byte-compare
      `events.jsonl`/`versions.jsonl`/`HEAD` → `curl` the live URL, assert
      200 + `data-valoric-creation="<c>"` → print the five `NOT PROVEN:`
      lines (public hosting, auth/accounts, encryption at rest, multi-device
      concurrent push, payments). Run from a clean shell; paste the full
      gate output into NOTES.md.
