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
- [x] 5b. Compile test proving `sync` builds against a kernel façade
      exposing only `Ledger` and `renderPage` — the seam exists and is
      gated, the *no-reaching-past-it* proof does not.
      Landed 2026-07-31: `sync/tests/seam/` is the façade, put last on the
      classpath so Haxe searches it first (it prepends each `-cp`, which is the
      opposite of the obvious reading and is why the first attempt passed
      vacuously against the real kernel). It answers `kernel.eval` with a
      `renderPage` and nothing else and `kernel.ir` with poison modules that
      define no type of their own name; `Ledger`, `Canonical`, `Events` and
      `Ops` stay real, because the wire records carry them by law (NOTES N8).
      A reach past the seam is therefore a **compile error**, which catches
      transitive reach a grep cannot see. Falsified twice by name and restored:
      `kernel.ir.Ir.MAX_DEPTH` in a reachable body of `Store.dir` →
      *Module kernel.ir.Ir does not define type MAX_DEPTH*; `renderPage` →
      `renderView` → *Class<kernel.eval.Eval> has no field renderView*. Gate:
      `sync/verify_ship.sh` leg `--- the seam ---`, both mains green, exit 0.
      OPEN, and it is wording only: the requirement sentence still reads
      "a kernel façade exposing only `Ledger` and `renderPage`", which N8
      proved unbuildable as written. The teacher owes it one line — the
      normative half ("no `sync` module imports `kernel.ir` or constructs an
      `Rt`") is what this leg gates.
- [x] 6. `sync/Valoricd.hx` — single hxcpp binary, `--listen`/`--store`,
      loopback refusal law, endpoints `POST /v0/offer`, `POST /v0/send`,
      `GET /v0/pull/<c>`, `GET /v0/boundary`, `GET /c/<c>`. Test:
      empty-offer frontier read, unknown-creation offer, public-bind refusal
      message, boundary byte-stability across two starts, golden creation
      200 with the marker, no-head creation exact 404 body.
      Landed 2026-07-30: `Valoricd.handle(store, tokens, method, path, query,
      body)` is the whole server — routing, dispatch and every refusal — taking
      the store root as an argument and touching no socket, so `main` is the
      socket shell and `sync/tests/TestServe.hx` is the second caller. The
      endpoints are exercised with no process, no port and no sleep (46/0).
      Three of the five routes answered `501` and the catch-all `500`, neither
      admitted by `Http.phrase`'s closed set, and the throw escaped past the
      accept loop: **one `curl /v0/boundary` ended the process** (NOTES N6).
      `handlePage` read a flat `<store>/<c>.json` that `Store.append` never
      writes and no push could ever address, so the serving path was untested
      while the gate reported green (NOTES N7). `page` now folds the stored
      ledger through `Ledger.state` and the served bytes are asserted
      **identical** to `Eval.renderPage` on the document — a marker check alone
      cannot separate a served page from a refusal page. `Http.Req` gains
      `query` (the pull endpoint's `?have=` had no representation). The bind law
      is `Valoricd.bind(host)`, pure and unit-tested, and proven as a non-zero
      exit printing exactly the user-gate text. Gate: `sync/verify_ship.sh`
      exit 0, ALL GATES PASSED — wire 64/0, store 37/0, http 29/0, serve 46/0,
      layering, four round-trip legs, the bind refusal. Five unit legs and two
      shell legs falsified by name (NOTES N9).
- [x] 7. **Delete `sync/Push.hx`** — it POSTs to `/v0/upload`, a route that has
      never existed, and on failure writes `store/<hash>.json` in the client's
      own directory and prints `<server>/c/<hash>` as though it had pushed: an
      unservable path (N7) and a URL naming a machine it never reached. Replace,
      never extend. Then `sync/Client.hx` — `valoric push`: offer → need-set → ordered send
      → advisory head; prints the live URL. `valoric clone`: empty offer →
      empty-have pull → write `events.jsonl` (ascending `i`),
      `versions.jsonl` (received order), `HEAD`. Test: fresh-server push,
      re-push changes zero server bytes, unstored-head refusal surfaced,
      clone byte-identical to source file by file, sibling-push scenario
      (device 2 head-move, both branches foldable).
      Landed 2026-07-30: `Push.hx` deleted, not extended. The transport is an
      argument — `Client.push(store, c, call)` / `Client.clone(store, c, call)`
      over `typedef Call = (method, target, body) -> String` — so the protocol
      is provable with no port, the same handle/main split the server uses;
      `Client.net(host, port)` is the module's only socket and
      `sync/tests/TestClient.hx` passes a call that reaches `Valoricd.handle`
      with identical bytes. **The need-set is computed by the client, never read
      from the ack**: the server's `need` names the offered *leaves* it lacks,
      while what must travel is every version between the two frontiers, so
      `ack.need` on a two-commit push sends the tip whose parent the server has
      never seen. The falsifier is a gate leg (`the span between the frontiers`),
      not a comment. **`Store.packs` is the one pack construction**, called by
      the server's pull and the client's push — it was duplicated inside
      `Valoricd.pull`, and two copies would let a pulled creation and a pushed
      one disagree while both gates stayed green. `Http` gains the mirror of the
      pair it already had — `ask` frames a request, `res` reads a response, over
      the same head reader, body reader and ceiling — so the client adds no
      second HTTP; a response with no `Content-Length` is refused rather than
      guessed at, because this peer is valoricd and always writes one. **A
      printed URL is a claim about a machine**: `push` refuses an empty local
      HEAD and raises the server's head refusal instead of printing, which is
      N7's defect made unrepresentable. Gate: `sync/verify_ship.sh` exit 0,
      ALL GATES PASSED — wire 64/0, store 37/0, http 37/0, serve 46/0,
      client 24/0, layering, and a socket round trip that seeds a *local* store,
      pushes to an empty server, fetches the URL the push printed, and clones
      back into a third store byte-identically (`diff -r`). Eight mutations
      falsified by name, all red, all restored (NOTES N10).
- [x] 8. **Round-trip gate.** **CORRECTED 2026-07-31 (seat C): "write" is the
      defect — `sync/verify_ship.sh` exists and is already wired into both `v`
      (`ship)`) and root `verify.sh:117`.** The real work is to REPAIR it, and it
      is currently **non-terminating**: the public-bind leg leaves
      `Valoricd --listen 0.0.0.0:9099` listening instead of exiting non-zero, and
      the file holds **two conflicting `--- round trip ---` blocks** using two
      different `sync.Client` CLIs, one dead `else` branch reading an unset
      `$OUT`, and two different valoricd build lines — the second drops
      `--resource bin/kernel.js@kernelrt`, so the gate tests the static build
      against the standing runtime contract. Collapse to one block, settle which
      CLI is real from `sync/Client.hx`, pick the build line deliberately, and
      make the bind leg unable to leave a daemon standing. See NOTES N11. The
      legs it must end up proving: wire properties → need-set properties → idempotence
      byte-compare → sibling scenario → start `valoricd` on loopback → push
      golden ledger → clone to a fresh dir → byte-compare
      `events.jsonl`/`versions.jsonl`/`HEAD` → fetch the live URL, assert
      200 + `data-valoric-creation="<c>"` → print the five `NOT PROVEN:`
      lines (public hosting, auth/accounts, encryption at rest, multi-device
      concurrent push, payments). Run from a clean shell; paste the full
      gate output into NOTES.md.
      Landed 2026-07-31: the two blocks are one, over the CLI `sync/Client.hx`
      actually has (`push|clone --c --store --to`); the build line keeps
      `--resource bin/kernel.js@kernelrt`, so the round trip serves the runtime
      build. **The gate could not have run at all**: the merge that produced the
      two blocks also textually unioned `Valoricd.hx`, `Store.hx` and `Http.hx`,
      and `sync` did not compile — duplicate `LOOPBACK`, `Unmatched patterns:
      Golem`, `Unknown identifier: pack` (NOTES N12). Repaired by keeping one
      protocol and grafting the relay onto it. New legs: a port-in-use guard
      (a stale daemon answering reads as a pass), a wait on the listener rather
      than a sleep, per-file `cmp` of the three ledger files, idempotence by
      hash before/after a re-push, boundary byte-stability across two starts,
      and the 404 route count **derived from `Http.ROUTES`** rather than the
      literal 5 that the relay route had already falsified. Two defects the
      gate found: a re-push leg and the single-writer law, which is now real —
      `Valoricd.send` and `Client.clone` write HEAD through `Store.setHead`,
      so `Store.hx` is the only writer of a stored ledger. Gate:
      `bash sync/verify_ship.sh` exit 0, ALL GATES PASSED, 25 PASS, zero FAIL —
      wire 64/0, store 46/0, http 41/0, serve 46/0, client 24/0, golem 16/0.
