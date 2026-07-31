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

---

## 2026-07-30 — tasks 6, 7, 8: the push actually pushes (agent C)

### The wall: the served page and the pushed ledger were two disjoint stores

`Store.append` wrote a three-file ledger at `<store>/<c>/ledger/`.
`Valoricd.handlePage` read `<store>/<c>.json`. Nothing connected them. The only
writer of that flat file was `deploy.sh`, which `cp`d a corpus document into the
store and printed a URL — and `verify_ship.sh`'s "round trip" leg did the same
thing with `echo` + `shasum` before fetching it. So the gate wrote the file it
then proved was servable, and the entire push protocol (`Offer`/`Send`/`Pull`/
`Boundary`) returned 501 underneath a passing gate.

`sync/Push.hx` was the same defect in the client: it POSTed to `/v0/upload`, a
route `Http.route` does not define, and on failure wrote a local file and
printed a live URL as though the push had landed.

Both are deleted. `GET /c/<c>` is now a fold of the stored ledger, so what a
reader sees is what was pushed and there is no second copy to drift.

### Genesis is `{}` — which is what makes a ledger self-contained

A creation's document exists only as the ops that built it. Folding a seeded
`kernel/corpus/field.json` ledger from the empty object reproduces the document
byte-identically (2796 bytes, checked directly). That is why the server needs no
side-channel document: the three files are the creation.

`Client seed` is the honest replacement for `deploy.sh` — one struct event per
top-level field, one version per op, written through the store's own verified
append, so a seed that could not be pushed cannot be created either.

### Shapes that fell out rather than being invented

- **Pull returns a `Send`.** A pull and a push carry the same closed record in
  opposite directions, so a clone is an append of what a push appended and the
  wire stays at five records.
- **Offer reports, it does not compute.** A server cannot walk a DAG it does not
  hold, so it answers `have` = its own leaves and the client subtracts via
  `Store.need`. This is why a re-push moves zero bytes.
- **`Store.pack` is the inverse of `Store.append`** — gated directly
  (`packsOf` → `append` into a fresh dir → byte-identical).

### Gate output — `bash sync/verify_ship.sh`, clean shell, exit 0

```
--- wire ---   64 passed, 0 failed        PASS
--- store ---  46 passed, 0 failed        PASS   (was 37)
--- http ---   29 passed, 0 failed        PASS

--- layering ---
PASS: kernel/ names no sync module
PASS: Store.hx is the only writer of a stored ledger

--- loopback law ---
PASS: a public bind is refused: refused: --host 0.0.0.0 is not loopback;
      valoricd binds 127.0.0.1, localhost, ::1 only

--- round trip ---
PASS: seed names the creation by its genesis hash: 95f551d6…8da1e2
PASS: valoricd compiles
PASS: push sends the whole creation
PASS: re-push sends nothing
PASS: re-push changes zero server bytes
PASS: the live URL serves the creation (8462 bytes)
PASS: an unstored creation is an exact 404
PASS: an unknown route names the five endpoints
PASS: an unstored head is refused, never written
PASS: a malformed offer names the missing field
PASS: clone appends every version
PASS: the boundary is byte-stable across two starts
PASS: clone events.jsonl is byte-identical to source
PASS: clone versions.jsonl is byte-identical to source
PASS: clone HEAD is byte-identical to source
PASS: the store holds ledgers only, no document beside them

ALL GATES PASSED
```

### Red legs — each defect injected, gate observed failing, then reverted

1. **A second writer of a stored ledger.** `Client.clone` calling
   `Ledger.saveHead` directly instead of `Store.setHead` →
   `FAIL: a ledger writer outside Store.hx`.
2. **A lossy pack.** `while (i <= o.to)` → `while (i < o.to)` in `Store.pack`,
   dropping each op's last event → `store 44 passed, 2 failed`.
3. **A lossy pull.** `handlePull` dropping its last pack → `FAIL: clone
   events.jsonl differs from source` (and versions.jsonl, HEAD).

### Two defects the red runs exposed in the gate itself

- **`set -e` killed the gate before its verdict.** `Client` exits 1 on a
  refusal, so a command substitution around a legitimately-refusing push
  aborted the script mid-run — it printed neither `ALL GATES PASSED` nor
  `SOME GATES FAILED`. The four client calls now carry `|| true` so the gate
  reads the output and reports. A gate that dies instead of reporting is the
  same class of defect as one that passes wrongly.
- **A stale daemon answered the round trip.** An earlier aborted run left a
  `valoricd` holding port 9187; the next run's push, fetch and clone all went
  to that *old binary*, and the clone legs failed for reasons unrelated to the
  code under test. The gate now refuses to start when the port is already in
  use (`FAIL: port <n> is already in use — the round trip would test another
  process`). A gate that talks to a process it did not start is proving
  nothing about this build.

Also: a failed seed now SKIPS the round trip instead of reporting the same
defect five more times; and `Http.phrase` gained `500`, which previously threw
`status 500: outside the closed set` from inside the catch-all — so an
unexpected server error produced no response at all rather than a 500.

### Task 5b is left OPEN, deliberately — the façade is a spec question

5b asks for a compile test proving `sync` builds against a kernel façade
exposing only `Ledger` and `renderPage`. Measured: `sync` names **twelve**
kernel types — `canonical.{Canonical,JsonValue,JsonObject}`,
`events.{Event,Events,EventKind,Writer}`, `ops.{Op,Ops}`, `ledger.Ledger`,
`eval.Eval`. Narrowing to two would leave the store unable to recompute an op
id or an event's bytes, which is the whole of verified append. So the façade as
written is not the seam that exists, and ticking it would require either a
fiction or a redesign nobody specced. Left open with the measurement recorded.

**OPEN QUESTION (2026-07-30, holder: teacher):** what is the kernel façade
`sync` is allowed to name? Closed by a spec edit to 5b naming the real seam,
not by an implementation.
