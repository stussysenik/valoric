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
- [x] 5. `kernel/eval/Eval.hx` — add the `renderPage(stateBytes): String`
      seam (thin wrapper over the existing `init` / `renderView` path,
      emitting the HTML document with `data-valoric-creation`). Test: pure,
      deterministic, byte-identical across `--interp`/`--js`/`--cpp`.
      Landed 2026-07-29: emission lives in `kernel/eval/Site.hx`;
      `Site.css` is now the single token-pack → CSS derivation and
      `ds/Emit.hx` calls it, so the stylesheet and a served page cannot
      drift. A served page has no runtime behind it, so the web target
      admits the editorial subset (stack, text, each) and refuses a
      document carrying a button or an input, naming the node — D44 held
      by refusal rather than by a dead control. Themes are overlays over
      the base pack (`ds/themes/`); language packs key authored node ids
      (`kernel/corpus/lang/`) and never touch ledger data. Gate:
      `tests.TestSite` 27/0 in `kernel/verify_ircore.sh`, plus a
      cpp-vs-interp byte comparison of the served page.
      Web fit 2026-07-29: the page carries a viewport, a `measure` centres
      the column it names, grid columns ride a class derived from `Ir.cols`
      and collapse to 2 at 52rem and 1 at 34rem, a row wraps rather than
      pushing the page sideways, and no workbench token reaches a served
      creation — the document's own `pad` is the page gutter. Gate:
      `tests.TestSite` 37/0. The page gutter itself (`--space-page`, 64px)
      is knowingly large on a phone; shrinking it means a fluid space
      token, which reaches the workbench and D68, so it waits on a
      decision rather than being patched at the emitter.
- [ ] 5b. Compile test proving `sync` builds against a kernel façade
      exposing only `Ledger` and `renderPage` — the seam exists and is
      gated, the *no-reaching-past-it* proof does not.
      MEASURED 2026-07-30: the façade as written is not the seam that
      exists. `sync` names twelve kernel types, not two —
      `canonical.{Canonical,JsonValue,JsonObject}`, `events.{Event,Events,
      EventKind,Writer}`, `ops.{Op,Ops}`, `ledger.Ledger`, `eval.Eval`.
      Narrowing to two means the store cannot recompute an op id or an
      event's bytes, which is the whole of verified append — so this task
      is a spec question (what is the seam?), not an implementation one,
      and is left open rather than ticked against a façade nobody built.
      What IS gated today: `kernel/` names no `sync` module (layering
      leg), and `Store.hx` is the only writer of a stored ledger.
- [x] 6. `sync/Valoricd.hx` — single hxcpp binary, `--listen`/`--store`,
      loopback refusal law, endpoints `POST /v0/offer`, `POST /v0/send`,
      `GET /v0/pull/<c>`, `GET /v0/boundary`, `GET /c/<c>`. Test:
      empty-offer frontier read, unknown-creation offer, public-bind refusal
      message, boundary byte-stability across two starts, golden creation
      200 with the marker, no-head creation exact 404 body.
      Landed 2026-07-30: `GET /c/<c>` is a FOLD OF THE STORED LEDGER, not
      a file beside it. It previously read `<store>/<c>.json`, a flat
      document only `deploy.sh` ever wrote by `cp` — so the served page
      and the pushed ledger were two disjoint stores and nothing connected
      them. `deploy.sh` is deleted; the store now holds ledgers only and
      the gate asserts no document sits beside one. Offer reports rather
      than computes (a server cannot walk a DAG it does not hold): it
      answers `have` = its leaves and the client subtracts. Pull returns a
      `Send` — a pull and a push are the same closed record in opposite
      directions, so no sixth wire shape was added. An advisory head
      naming an unstored version is refused, never written.
- [x] 7. `sync/Client.hx` — `valoric push`: offer → need-set → ordered send
      → advisory head; prints the live URL. `valoric clone`: empty offer →
      empty-have pull → write `events.jsonl` (ascending `i`),
      `versions.jsonl` (received order), `HEAD`. Test: fresh-server push,
      re-push changes zero server bytes, unstored-head refusal surfaced,
      clone byte-identical to source file by file, sibling-push scenario
      (device 2 head-move, both branches foldable).
      Landed 2026-07-30. `sync/Push.hx` is DELETED: it POSTed to
      `/v0/upload`, a route `Http.route` does not define, and on failure
      wrote a local file and printed a live URL as though the push had
      landed — a success claim over a path that never ran. `Client.hx`
      replaces it with three verbs over one socket implementation
      (`Http.request`/`Http.recv` mirror `Res.bytes`/`Http.read`, so there
      is one HTTP subset, not two). `seed` is how bytes become a creation
      outside the workbench: one struct event per top-level field folded
      from the empty object, written through the store's own verified
      append — so a seed that could not be pushed cannot be created.
      Genesis is `{}`, which makes the three files self-contained: the
      fold of a seeded `field.json` ledger is byte-identical to the
      document (2796 bytes). Sibling scenario is gated in
      `sync.tests.TestStore` (two leaves off one parent, each folding from
      genesis), not over HTTP — concurrent push stays NOT PROVEN.
- [x] 8. **Round-trip gate.** Write `sync/verify_ship.sh` and wire it into
      root `verify.sh`: wire properties → need-set properties → idempotence
      byte-compare → sibling scenario → start `valoricd` on loopback → push
      golden ledger → clone to a fresh dir → byte-compare
      `events.jsonl`/`versions.jsonl`/`HEAD` → fetch the live URL, assert
      200 + `data-valoric-creation="<c>"` → print the five `NOT PROVEN:`
      lines (public hosting, auth/accounts, encryption at rest, multi-device
      concurrent push, payments). Run from a clean shell; paste the full
      gate output into NOTES.md.
