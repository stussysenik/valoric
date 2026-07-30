# NOTES: ship

## N1 — Nim → Haxe retarget (2026-07-27, teacher)

Authored while D1 was contested; D1 is now agreed (Haxe everywhere) and the
`ledger` and `kernel` this change sits on are built in Haxe. Bindings
retargeted, provisional banner removed. No law changed. Binding map:

| was (Nim) | is (Haxe) |
|---|---|
| `sync/wire.nim` | `sync/Wire.hx` (package `sync`) |
| `sync/store.nim` | `sync/Store.hx` |
| `sync/client.nim` | `sync/Client.hx` |
| `sync/valoricd.nim` | `sync/Valoricd.hx`, built `--cpp` to `bin/valoricd` |
| — | `sync/Http.hx` (**new** — see N2) |
| `sync/verify_m14.sh` | `sync/verify_ship.sh` |
| "m10" / "ir-core" naming | `ledger` / `kernel` (the changes' real names) |

Target split, which Nim did not force: `Wire.hx` and `Store.hx` are pure and
run on all three targets (`--interp`, `--js`, `--cpp`) like the rest of the
kernel; `Valoricd.hx` and `Client.hx` bind `sys.net`/`sys.io` and are `--cpp`
only. Keeping the pure half target-portable means the wire and store
properties join the existing three-way parity discipline instead of being
tested once on one backend.

## N2 — the retarget forces one new module: `sync/Http.hx`

Nim's standard library ships `asynchttpserver`; **Haxe's does not.** `sys.net.Socket` and `sys.net.Host` exist on hxcpp, but there is no HTTP server in the standard distribution, and pulling one in would breach the self-contained law (canon 20: one binary, no dependency chains).

So the HTTP surface is now *specified* rather than assumed — a new requirement
in the spec bounds it to the smallest thing the gate exercises: request line +
headers to CRLFCRLF, exact `Content-Length` body read behind a byte ceiling,
response with `Content-Length` and `Connection: close`. No keep-alive, no
chunked transfer, no compression, no TLS, one connection at a time.

This is a **scope addition the Nim spec hid**, and it is honest to name it:
roughly 150–250 lines that the garden math's "sync+deploy ≈ 1.5k" did not
count. Concurrency is explicitly `NOT PROVEN` — a single-connection server is
sufficient for loopback and for the round-trip gate, and anything more is
public-hosting work that lives behind the user gate.

## N3 — the serving seam is now named and enforced

The Nim spec said "one pure ir-core seam `render(stateBytes): html`" without
naming it. The kernel's real entry points are `kernel.eval.Eval.init` /
`Eval.renderView(rt): String` (canonical view JSON) and
`kernel.ledger.Ledger.state(...)`. The retarget therefore specifies a new thin
wrapper, `Eval.renderPage(stateBytes: String): String`, and adds a **compile
test** that `sync` builds against a façade exposing only `Ledger` and
`renderPage` — turning "one pure seam" from prose into something a gate can
fail. Without that test the law was unenforceable, which is the defect class
`lessons.md` (2026-07-26) names: a gate that cannot fail is not a gate.

## N4 — what is deliberately untouched

- **D23 (signed events, NOSTR-class relays)** stays sequenced behind this
  change, per the user's own product-first gate. Nothing here signs; nothing
  here forecloses signing, because wire records carry ledger records opaquely
  and an event gains a signature field additively.
- **Public hosting** remains the blocking user gate. No artifact of this
  change names a domain, provider, TLS setting, or billing mechanism — the
  spec has a requirement asserting exactly that, checkable by grep.

## N5 — the version-hash recipe was not written down (student, tasks 2–3)

> **CLOSED 2026-07-29 (teacher).** The recipe is now normative in
> `kernel/LEDGER-FORMAT.md` (Hash Recipe: one recipe per hashed field, Op→`id`,
> Version→`v`) and required by the `ledger` spec ("A version is named by its
> own hash"). D67 records the decision. Consequence 1 below is resolved by
> `ledger` task 9 — `commit` names by the recipe and the golden ledger
> regenerates hash-named — so `ship` task 8 no longer meets a ledger it cannot
> push. `Store.vhash` was right; it was just the only place the law existed.
> The note stands unedited below as the record of how it was found.

The spec says the creation id is "the version hash of its DAG root" and that
the server "recompute[s] every op id and version hash ... per the ledger
change's recipe". The ledger change writes down only the **op** recipe
(`kernel/LEDGER-FORMAT.md`: SHA-256 hex of the record's canonical bytes with
the id field set to `""`). No version recipe exists in either change, and
`Ledger.commit` still names versions `v0`, `v1`, … — a counter, not a hash.

Implemented in `sync/Store.vhash` by applying the ledger's own recipe to the
version record, the only reading consistent with `Version {v: hash, …}`:

    sha256( canonical( {"ops": [...], "parents": [...], "v": ""} ) )

Two consequences the user should see rather than discover:

1. **A ledger written by `Ledger.commit` cannot be pushed.** Its `v` values are
   `v0`/`v1`, which fail the recomputation and are refused
   `packs[k].v: hash mismatch`. Either `commit` starts naming versions by this
   hash (a `kernel` edit, not this change's territory) or task 7's golden
   ledger is produced hash-named. Task 8's round-trip gate will hit this.
2. If the user prefers a different version recipe, it belongs in
   `kernel/LEDGER-FORMAT.md` and `Store.vhash` follows it — one line.

## N6 — what the stored op set is derived from (task 3)

The three-file ledger persists events, versions and HEAD; ops are not a file.
So verified append rebuilds the stored op set as `Ops.coalesce(stored events)`
plus the ops of packs accepted earlier in the same send. This is sound exactly
as far as coalescing is deterministic over a shared event prefix (a ledger
law), and it is the reason packs must arrive in the sender's file order.
`NOT PROVEN:` an op named by a version but produced by a *different* coalescing
of the same events — no test constructs that, because no writer can.

## N7 — the HTTP surface reads any stream, not just a socket (task 4, 2026-07-27)

`Http.hx` parses from `haxe.io.Input` — the type of `sys.net.Socket.input` —
so the module carries no `sys` import and the tests drive it with
`BytesInput`, no peer. Refusals are a thrown `Fail {code, body}`; the server
loop (task 6) maps it to bytes with `Fail.res().bytes()`.

Choices the spec leaves open, made here:

- **Ceilings are named constants**: body `CAP = 16777216`, request line +
  headers `HEAD = 8192`. Neither number appears in any spec; changing either
  is one line.
- **413 is the body ceiling only.** A head over its ceiling, a malformed
  request line, a header without a colon, a duplicate header, a non-integer
  `Content-Length`, and a truncated head or body are all 400 — the spec
  names 413 only for the body case.
- **The 404 body is exactly the five method/path pairs**, newline-joined,
  nothing else — the scenario's "and nothing else" read literally.
- **Response header order is fixed** (`Connection`, `Content-Length`,
  optional `Content-Type`), so response bytes are a function of
  `(code, body, type)` — tested byte-exact.
- `HTTP/1.0` request lines are accepted; everything else on the version
  token is refused.

Termination proof: removing the Eof refusal in the body reader makes the
truncated-body test loop forever (killed by timeout) — the refusal is the
mechanism that prevents the spec's hang, shown red/green.

`NOT PROVEN:` behavior against a real socket peer — blocking-read timeouts,
partial TCP segments, and a peer that stalls without closing (Eof never
arrives; task 6's `setTimeout` owns that). Concurrency, per the spec, stays
`NOT PROVEN`. Tests ran 29/0 on `--interp` and `--js`; `--cpp` not run here.

## `sync/verify_ship.sh` exists before task 8 (2026-07-29, student)

Ledger task 9's proof — that a `Ledger.commit`-written ledger pushes without a
refusal — lives in `sync/tests/TestStore.hx`, and `sync/` had no gate, so it
would have run once and never again. The script was written now with what
exists (wire, store, HTTP, plus a layering grep proving `kernel/` names no
`sync` module) and wired into root `verify.sh`.

Task 8 stays open and owns the rest: `renderPage`, `valoricd`, the client, the
push/clone byte-compare, and the live-URL fetch. The gate prints those as its
first `NOT PROVEN:` block, so a reader cannot mistake it for the round trip.

Defect found and fixed by that grep's sibling test: `run_test` originally piped
`haxe` into `tail`, so the pipeline reported `tail`'s status and a failing test
would still have printed `PASS`. Output is captured, not piped.

## N6 — one curl ended the process (student, task 6)

`Http.phrase` throws on a status outside `{200, 400, 404, 413}`. Three handlers
(`send`, `pull`, `boundary`) returned `501` and `serve`'s catch-all returned
`500`, so **every one of those four paths threw while framing the response**.
The throw from a handler is caught by `serve`'s `catch (e: Dynamic)`, which
builds `Res(500)` — and `phrase(500)` throws *inside the catch block*, where
nothing catches it. `main`'s accept loop called `serve(client)` untried, so the
exception left the loop and the process exited: `curl /v0/boundary` was enough
to kill `valoricd`.

Proven pure before it was fixed (`Res(501).bytes()` and `Res(500).bytes()` both
throw `status N: outside the closed set`), which is why no socket was needed to
find it.

Three parts to the fix, and the third is the one that matters:

1. `500` joins the closed set — it is a status a handler can now emit.
2. `501` disappears, because no handler is unimplemented any more.
3. `serve` is wrapped at the call site: one connection cannot end the process.
   A server that dies on a request it does not like is not a server, and the
   closed-status law was only the way in.

The regression leg is `TestServe`'s *"every route frames a response"* — all six
routes, asserting `res.bytes()` does not throw. Falsified by restoring the `501`
answer on `boundary`: the run aborts rather than reporting, which is the original
failure exactly.

## N7 — the flat store was never servable

`handlePage` read `<store>/<c>.json` — a single document file — while
`Store.append` (task 3, gate-green) writes `<store>/<c>/ledger/`, the three-file
ledger the spec requires. Two incompatible layouts in one binary, and the gate
only ever exercised the flat one, which is what let the `NOT PROVEN` line read
"only the static-file deploy path is gated" while the real path was untested.

`page` now loads the ledger, folds to the serving head via `Ledger.state`, and
renders. The flat path is deleted, not kept as a fallback: it addressed content
by document hash, which is not a creation id, so nothing it served could ever
have been pushed to.

Consequence for the gate: seeding a servable store needs the ledger, so
`sync/tests/Seed.hx` builds a creation **from events** — one `Key` event per
top-level key, ops derived by `Ops.coalesce`. That is not a convenience: `page`
folds through `Ops.coalesce(events)`, so a hand-authored op is invisible to the
fold and would serve genesis. `Seed.build` is the single definition of that
construction and `TestServe` is its other caller.

The strongest assertion in the unit falls out of it: the served page must be
**byte-identical** to `Eval.renderPage` called directly on the document. That
proves the fold reproduced the document and closes the hole where a refusal page
passes for a served one — a marker check alone cannot tell those apart.

## N8 — the façade compile test cannot be built as written (task 5b, OPEN)

Task 5b and the *"Serving is the run projection"* requirement ask for a compile
test in which `sync` builds against "a kernel façade exposing only `Ledger` and
`renderPage`". **That façade is impossible against this change's own wire spec.**
`Pack` carries ledger *version, op and event* records, and every wire byte is
required to flow through `kernel/canonical/Canonical.hx` — so `Wire.hx` and
`Store.hx` legitimately name `kernel.canonical.*`, `kernel.events.Event`,
`kernel.ops.Ops` and `kernel.ledger.Version` today. A façade of two types would
not compile, and one wide enough to compile is a second copy of the kernel's API
— the most expensive line in a diff.

The **law** in the same sentence is unambiguous and is the part worth gating:
*no `sync` module imports `kernel.ir` or constructs an `Rt`.* That is the reach
past the seam; carrying ledger records is not.

Claude's pick (0.85), not implemented, because it edits a requirement:
re-word 5b as a compile-time check over the typed module graph — refuse any
`sync.*` module that references `kernel.ir.*` or `kernel.eval.*` other than
`Eval.renderPage` — and prove it by planting an import. That is a genuine
compile failure, it catches transitive reach, and it introduces no duplicate of
the kernel. USER DECIDES whether to correct the requirement's mechanism; the
grep-only alternative is weaker (no transitive reach) and is not recommended.

Not a blocker for task 7: nothing in the client depends on how 5b is proven.

## N9 — task 6 gate output (2026-07-30, student)

`bash sync/verify_ship.sh`, exit 0, from a clean shell:

```
--- wire ---   64 passed, 0 failed        PASS
--- store ---  37 passed, 0 failed        PASS
--- http ---   29 passed, 0 failed        PASS
--- serve ---  46 passed, 0 failed        PASS
--- layering ---                          PASS: kernel/ names no sync module
--- round trip ---
PASS: round trip — seed / serve / fetch
PASS: the server survives every route it answers
PASS: the boundary is served, integer-priced, float-free
PASS: an unknown route names the five it serves
--- public bind refused ---
PASS: a public bind exits non-zero printing exactly the user gate

NOT PROVEN: valoric push / valoric clone — all five endpoints answer and
            are gated, over a socket and through Valoricd.handle, but no
            client drives them end to end (ship task 7).
NOT PROVEN: concurrent connections — the server answers one at a time.
NOT PROVEN: public hosting, auth/accounts, encryption at rest,
            multi-device concurrent push, payments.

ALL GATES PASSED
```

Five unit legs falsified by name and restored to 46/0:

| mutation | fails |
|---|---|
| `boundary` answers `501` again | run aborts — the N6 crash |
| `bind` always returns null | 3 bind legs |
| headless 404 text reworded | *the body names the missing head, verbatim* |
| unstored head silently dropped | *the head is listed as refused* |
| `offer` always needs nothing (the shipped stub) | *need equals the offered leaves* |

Two shell legs were seen red before they were green: the round trip failed while
`$C` was a Haxe error string (`--` is not the arg separator; `--run` is), and the
bind leg killed the script under `set -e` until the non-zero exit was read with
`set -e` off.

Observation for the kernel owner, not fixed here (`kernel/` was held by another
agent this session): `Eval.renderPage(bytes, null, …)` falls back to
`haxe.Resource.getString("tokens")`, which is `null` on a compile without
`--resource`, and `Site.themed` then null-accesses inside the JSON parser
rather than refusing. `valoricd`'s cpp build embeds the resource so it is not
live there; `TestServe` passes the pack explicitly.

## Next unit

**Task 7 — `sync/Client.hx`.** `valoric push`: offer → need-set → ordered send →
advisory head, printing the live URL. `valoric clone`: empty offer → empty-have
pull → write `events.jsonl` (ascending `i`), `versions.jsonl` (received order),
`HEAD`. All five endpoints it needs are live and gated (N6/N7).

`sync/Push.hx` is **dead and must be deleted by task 7, not extended**: it POSTs
to `/v0/upload`, a route that has never existed in `Http.ROUTES`, and on failure
writes `store/<hash>.json` in the *client's* working directory and prints
`<server>/c/<hash>` as though it had pushed. Both halves are wrong — the flat
path is unservable (N7) and the printed URL is a claim about a machine it never
reached.

Then task 5b (blocked on N8's decision) and task 8 (the round-trip gate, which
gains push/clone byte-compare once the client exists).
