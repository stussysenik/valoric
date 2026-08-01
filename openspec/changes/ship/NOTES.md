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

## N11 — seat C, 2026-07-31: the gate could not run, and why (5b + 8 both OPEN)

**Nothing in this session was ticked.** Tasks 5b and 8 are untouched and remain
open. What follows is the diagnosis that has to land before either can start.

**The gate does not terminate.** `bash sync/verify_ship.sh` ran past 600s. The
hang is not the round trip — it is the *public bind* leg (line ~340):
`bin/valoricd/Valoricd --listen 0.0.0.0:9099` is expected to exit non-zero, and
instead **binds and listens**. Three orphaned daemons were found holding
0.0.0.0:9099, one 44 minutes old, from earlier runs by other seats. So task 6's
tick — "proven as a non-zero exit printing exactly the user gate text" — is
false against the binary that was on disk. The binary was stale: the source law
(`Valoricd.bind`) is correct, but `bin/valoricd/Valoricd` had been rebuilt by
the gate's *second* round-trip block, which is a different build line than the
first. A gate that leaves a listening daemon on failure poisons every later run,
including other seats'.

**`sync/verify_ship.sh` contains two `--- round trip ---` blocks** (from ~line 63
and from ~line 164) that are not variants of one leg — they are a botched merge:

1. They use **two different `sync.Client` CLIs**. The first calls
   `push --store <d> --c <c> --to 127.0.0.1:PORT`; the second calls
   `seed --from <json> --into <d>` and `push --from <ledger> --to http://...`.
   At most one of these is the real CLI, so at least one block is dead.
2. The first block's `else` branch (~lines 153-158) is the **public-bind
   handler's body** — it `case`s on `$OUT`, which is unset there — attached to a
   *compile* failure. A compile failure would print "a public bind is refused".
3. The first block builds valoricd **with** `--resource bin/kernel.js@kernelrt`;
   the second builds it **without**. The second overwrites the first, so the
   binary the gate actually tests is the **static** one. Under the standing
   runtime contract (`Site.live()`), the gate silently proves the wrong build.

Task 8 is therefore not "write `sync/verify_ship.sh`" — the file exists and is
wired into both `v` (`ship)`) and root `verify.sh` (line 117). **The task text is
the defect.** The real work is: collapse the two blocks into one, settle which
`Client` CLI is real, pick the build line deliberately against the runtime
contract, and make the bind leg unable to leave a daemon standing.

**Three committed compile errors in `sync/` were found and are now gone**, but
only one repair is this seat's. At 13:07-13:08 a **concurrent writer** was
editing `sync/Valoricd.hx`, `sync/Http.hx` and `sync/Store.hx` — mid-diagnosis,
`Store.packsOf`'s `pack(` typo repaired itself under this seat and `handle`
gained the `?heads` parameter this seat was about to add. Seat C stopped writing
those three files rather than race. The errors were: duplicate `LOOPBACK`
declaration (`Valoricd.hx:32` String vs `:60` `Array<String>`), `Unmatched
patterns: Golem` in `handle`, and `Store.hx` calling a non-existent `pack`.

**`summon` 2.1 was a false tick and is now real.** `Valoricd.handleGolem` did not
exist while `sync/tests/TestGolem.hx` and the `POST /v0/golem` route were
committed against it. The concurrent writer landed it; `TestGolem` now runs 16/0.

**Seat C's own two edits**, both derivations replacing a retyped constant, both
watched green:
- `sync/tests/TestServe.hx:95` asserted the 404 body had exactly `5` lines.
  `Http.ROUTES` gained `POST /v0/golem`, making it six, so `serve` was **45/1**.
  Now `== Http.ROUTES.length`, and `serve` is **46/0**.
- `sync/verify_ship.sh` had the same `5` hardcoded in its unknown-route leg. Now
  derived from `Http.hx` (`NROUTES=6`).

**Unit legs, all six run this session on `--interp`:** wire 64/0, store 46/0,
http 41/0, serve 46/0, client 24/0, golem 16/0. **The full gate was never seen
green — it has not been run to completion since the bind leg was found hanging.**

**Next unit: ship task 8**, in `sync/verify_ship.sh`, inheriting one question it
cannot answer alone — *which `sync.Client` CLI is the real one* (`--store/--c`
or `--from/--into`), since the two round-trip blocks disagree and the answer
decides which block survives. Read `sync/Client.hx`'s arg parser to settle it.
Before anything: `pkill -f valoricd/Valoricd` — stale daemons on 9099 and 9090
will make any leg report another process's answers.

## N12 — 5b and 8 closed (2026-07-31, seat C): one protocol, one round trip

N11's diagnosis was right and is now repaired. What it could not see from the
script alone: **`sync/` did not compile at all.** The merge `c639b1e` unioned two
independent implementations of this change — both night branches had built task 7
— so `Valoricd.hx`, `Store.hx` and `Http.hx` each carried two servers at once.
Three committed compile errors: duplicate `LOOPBACK` (`String` and
`Array<String>`), `Unmatched patterns: Golem` in `handle`, `Unknown identifier:
pack` in `Store.packsOf`. No gate output since the merge could have been real.

**Survivor: the `handle(store, tokens, method, path, query, body)` server** — the
one `Client.hx`, `TestServe`, `TestClient` and `Seed` on disk speak, and the one
tasks 6 and 7 describe. The other branch's unique feature, the **golem relay**,
was grafted onto it rather than dropped: `handleGolem` is back with its four
arguments (the signature `TestGolem` calls), `handle` gained `?heads` to carry
`Origin`, and the origin allowlist is `ORIGINS` so it stops colliding with the
bind law's `LOOPBACK`. Dead halves deleted, not kept as fallbacks: `Http.request`
/`Http.recv` (a second client HTTP beside `ask`/`res`) and `Store.creations`
/`Store.state` (the other branch's page path).

**The single-writer law was fiction until this session.** `--- layering ---`
asserts `Store.hx` is the only writer of a stored ledger; it printed FAIL naming
`Client.hx` and `Valoricd.hx`, both calling `Ledger.saveHead` directly. Both now
go through `Store.setHead`, which refuses a head the store does not hold — so the
check on the way in cannot be forgotten by a second call site. The server keeps
its own refusal wording (`head: not stored; serving head unchanged`) because that
sentence is the *consequence on the server*, which a client store does not have.

**The 404's route count is derived.** `Http.ROUTES` gained `POST /v0/golem` and
both the unit assert and the shell leg still said `5`. The shell leg now reads
the array out of `sync/Http.hx`; a route added without its 404 line still fails,
and a route added *with* one no longer reports itself as the defect.

**Task 5b is answered without editing the requirement.** `sync/tests/seam/` is
the façade — `kernel/eval/Eval.hx` with `renderPage` and nothing else, and
poison modules for `kernel.ir.{Ir,Parse,Repair,Ser}` and `kernel.eval.{Site,
Morph,Web}` that define no type of their own name. `Ledger`, `Canonical`,
`Events` and `Ops` stay real, which is N8's point: the wire records carry them by
law. The gotcha that made the first attempt pass vacuously: **Haxe prepends each
`--class-path`**, so the seam must be given *last* to be searched *first*. With
the seam first, the real `Eval` answered and a planted `renderView` typechecked
against `kernel.eval.Rt`. Falsified twice by name and restored:

| mutation | fails |
|---|---|
| `kernel.ir.Ir.MAX_DEPTH` inside `Store.dir` | *Module kernel.ir.Ir does not define type MAX_DEPTH* |
| `Eval.renderPage` → `Eval.renderView` | *Class<kernel.eval.Eval> has no field renderView* |

The requirement's wording still says "a façade exposing only `Ledger` and
`renderPage`", which N8 proved unbuildable. **DECIDE (teacher/user):** correct
that clause to the mechanism above — one line in
`specs/sync-deploy/spec.md` — or name a different one. The normative half of the
sentence ("no `sync` module imports `kernel.ir` or constructs an `Rt`") is what
the leg gates, and it gates it as a compile error, so transitive reach is caught.

### Gate output — `bash sync/verify_ship.sh`, exit 0, from a clean shell

```
--- wire ---    64 passed, 0 failed        PASS
--- store ---   46 passed, 0 failed        PASS
--- http ---    41 passed, 0 failed        PASS
--- serve ---   46 passed, 0 failed        PASS
--- client ---  24 passed, 0 failed        PASS
--- layering ---
PASS: kernel/ names no sync module
PASS: Store.hx is the only writer of a stored ledger
--- the seam ---
PASS: sync.Valoricd builds against the kernel seam
PASS: sync.Client builds against the kernel seam
--- round trip ---
PASS: valoricd and valoric compile
PASS: seed names the creation by its genesis hash
PASS: push over the socket prints the URL it just made live
PASS: a re-push changes zero server bytes
PASS: round trip — push / serve / fetch
PASS: the server survives every route it answers
PASS: the boundary is served, integer-priced, float-free
PASS: an unknown route names the 6 it serves
PASS: clone events.jsonl is byte-identical to source
PASS: clone versions.jsonl is byte-identical to source
PASS: clone HEAD is byte-identical to source
PASS: the boundary is byte-stable across two starts
PASS: the store holds ledgers only, no document beside them
--- the key leaks nowhere ---
PASS: the key appears in no stored ledger, gate artifact, served page or log line
PASS: an injected occurrence is found — the leak check is not vacuous
--- public bind refused ---
PASS: a public bind exits non-zero printing exactly the user gate

NOT PROVEN: concurrent connections, public hosting, auth/accounts,
            encryption at rest, multi-device concurrent push, payments,
            the live relay (every golem leg replays a recorded upstream).

ALL GATES PASSED
```

25 PASS, zero FAIL. The bind leg terminates: `Valoricd.bind` refuses `0.0.0.0`
before a socket exists, so nothing is left listening. N11 met stale daemons from
earlier runs of the *broken* script, not from this one.

## Next unit

**`ship` has no open task.** Every box 1–8 is ticked and the gate that proves
them printed exit 0 this session. What remains is not an agent's to close:

- **DECIDE (above)** — the 5b requirement's wording in
  `openspec/changes/ship/specs/sync-deploy/spec.md`, one line.
- **REVIEW** — nothing in this change needs the user's eyes to be correct; the
  served pages' review is already filed under the existing REVIEW sitting.

So the next unit is **`openspec/changes/studio/tasks.md`**, task 1, unless the
board says otherwise. Before touching this subsystem again: `sync` compiles only
because two merged servers were collapsed into one — if a future merge brings
back a second `Client.hx` or a second `--- round trip ---` block, the union is
the defect, not the file.

## N13 — the seam leg's non-vacuity is now itself gated (2026-07-31, seat C)

**Nothing was ticked this session; nothing needed to be.** `ship` and `studio`
both stand at zero open tasks and every tick this seat was sent to build on was
re-verified by grep before anything was written (counts in the seat report).
`bash sync/verify_ship.sh` exit 0.

The one real gap found: N12 records that the 5b seam leg **passed vacuously on
its first attempt** — with `sync/tests/seam` given first on the classpath, Haxe
prepends each `-cp`, so the *real* kernel answered and every module "built
against the seam". That defect was repaired at the time by hand and falsified by
hand, but the falsification never became a leg. The leak check ten lines below it
has exactly this leg ("an injected occurrence is found — the leak check is not
vacuous"); the seam had none, so a future classpath-order regression would have
silently returned the leg to proving nothing.

Two legs added, mirroring that pattern:

| leg | proves |
|---|---|
| `the probe reaches past the seam and compiles against the real kernel` | the probe is a valid reference, so the refusal below is the seam and not a typo |
| `a reach past the seam is a compile error — the seam leg is not vacuous` | the poison module bites |

The probe is **generated into `bin/sync/probe/` and deleted after**, never
authored and never a tracked file — the shadow-copy pattern
`kernel/verify_emit.sh:13-14` established, chosen because mutating a tracked file
to falsify is repo-global while sibling sessions hold this tree (N4/tandem).

Falsified by name before it was believed: with the seam classpath removed (an
ineffective seam), the leg prints `FAIL: the seam did not refuse a deliberate
reach past it`. One shell defect found and fixed in the same leg — a failing
compile is the pass condition, so the command substitution needs `|| true` or
`set -e` ends the script mid-gate (exit 1 at 11 PASS). That is the identical
reading the public-bind leg already needed.

**The 404 route count is now 7, and no leg had to change** — `Http.ROUTES` grew
again since N12 recorded 6, and the derived leg absorbed it. The derivation N12
put in is doing the job it was put in for.

**Still open and still not an agent's to close**: the 5b requirement's wording in
`specs/sync-deploy/spec.md` ("a façade exposing only `Ledger` and `renderPage`"),
which N8 proved unbuildable and N12 filed as a DECIDE. The normative half is what
the leg gates, and as of this session it gates it non-vacuously.

## N14 — the steel thread, walked once in order (2026-07-31, seat C)

`create → edit → sync → serve → live URL` is now one gated block in
`sync/verify_ship.sh`, six legs, each naming its own link. Gate exit 0, **36 PASS
zero FAIL** (baseline 30). It is deliberately separate from `--- round trip ---`
above it, because the two are **not the same claim**: the round trip proves the
transport, and a creation can push and clone byte-perfectly while the edit never
reaches the page a stranger loads. That gap is what this block closes.

**The instrument is `sync/tests/Thread.hx` (89 lines), two modes.**

- `edit` — the missing half nothing owned. An authored `Key` event, ops derived
  by `Ops.coalesce` **over the whole event log** (the ops a version names are a
  function of every event before it, not of the new one), a version parented on
  the current head, appended through `Store.append` and committed with
  `Store.setHead`. Nothing hand-built: an op the events do not imply is invisible
  to `Ledger.state` and would serve genesis (N7).
- `render` — folds a stored ledger and renders through the same seam
  `Valoricd.page` serves through, so the bytes that crossed the socket can be
  compared against the bytes the kernel produces. Kept beside `page`
  deliberately: if the server's rendering path changes and this does not, the
  identity leg goes red, which is the drift it exists to catch.

The edit target is `root.kids[0].content` — a **rendered** wordmark. The first
attempt set a new top-level key, which folds correctly and renders *nothing*, so
the page was byte-identical before and after and the thread would have passed
while proving no edit had landed. Dotted paths with `[idx]` are supported by
`Ops.parsePath`; that is what makes a rendered value reachable.

### The five links, each falsified by name

Mutations applied to a **copy of the gate in `bin/`** (gitignored build output),
never to a tracked file — a tracked mutation is repo-global while sibling
sessions hold this tree (N4).

| link broken | the leg that named it |
|---|---|
| archetype does not exist | `FAIL: create — the archetype did not become a creation` |
| the edit never happens | `FAIL: edit — the op path did not move the head: skipped` |
| push aimed at a port with no daemon | `FAIL: sync — the push did not name its URL (exit 1): POST /v0/offer: EOF` |
| the URL names a creation never pushed | `FAIL: serve — … (status 404)` + `assert — served bytes differ (29 vs 331508)` |
| the renderer drops `kernelrt` | `FAIL: assert — served bytes differ (331508 vs 8462)` |

**Two findings worth not re-deriving.**

1. **Byte-identity is necessary and not sufficient.** With the edit removed
   (link 2), the `assert` leg still **PASSED** — server and clone agreed
   perfectly, both on genesis. What caught the lost edit was `sync — the clone
   lands on the edited head, not on genesis` and `serve — … carrying the edit`.
   A thread gated on byte-identity alone would report green having shipped
   nothing. The head assertion is the load-bearing one.
2. **Link 5 is the D86 runtime contract as a number.** A renderer without
   `--resource bin/kernel.js@kernelrt` produces **8,462** bytes; the daemon's
   build produces **331,508**. The served page carries the evaluator, so a
   creation at the far end *runs*. Had the identity leg been written against a
   renderer built without the resource, it would have silently gated the static
   page against the live one.

### NOT PROVEN by the thread, stated so the block cannot be read as more

Two lines added to the gate's own `NOT PROVEN` block, beside the seven standing
ones (concurrency, public hosting, auth/accounts, encryption at rest,
multi-device concurrent push, payments, the live relay):

- **deploy beyond loopback** — the live URL is `127.0.0.1`. No domain, provider,
  TLS or billing is touched; public hosting remains the blocking user gate.
- **a second editor** — the thread walks one author on one device. Concurrent
  editing, conflict and merge are untested here.

Also still out and not newly claimed: the edit is one op on one path, so neither
op ordering under concurrency nor a multi-version fan-in is exercised.
