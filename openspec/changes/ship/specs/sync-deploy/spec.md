# Spec: sync-deploy

> **Language: Haxe (D1 agreed 2026-07-26). Depends on: `ledger`, `kernel`.**
> Implementation in a fresh student session — never this one.

The ledger format (`openspec/changes/ledger/specs/event-ledger/spec.md`,
made legible in `kernel/LEDGER-FORMAT.md`) **is** the sync payload — this spec
defines no new persistent format, only wire envelopes around ledger records. All
wire bytes obey the ledger change's canonical law: canonical JSON (RFC 8785 discipline),
keys sorted by UTF-8 bytes, no insignificant whitespace, **integers only** —
floats are unrepresentable on the wire. Optional fields are omitted keys,
never sentinels.

Module layout (package `sync`, one class per file, matching the kernel's
convention): `sync/Wire.hx`, `sync/Store.hx`, `sync/Client.hx`,
`sync/Http.hx`, `sync/Valoricd.hx`, `sync/tests/`. The store and wire modules
are headless: zero HTTP knowledge in `Store.hx`, zero filesystem knowledge in
`Wire.hx`. All canonical bytes flow through `kernel/canonical/Canonical.hx` —
this change adds no serializer.

Targets: `Wire.hx` and `Store.hx` compile and test on `--interp`, `--js` and
`--cpp` (they are pure); `Valoricd.hx` and `Client.hx` are `--cpp` only, since
they bind `sys.net` and `sys.io`.

## ADDED Requirements

### Requirement: Creation identity is the genesis hash
A creation's id `c` SHALL be the version hash of its DAG root — the unique
version whose `parents` is empty. A ledger with zero or multiple root versions
is not a creation and SHALL be refused with a path-qualified reason. `c` is
the creation's name on every endpoint and in every wire record; no registry,
no account, no counter assigns it.

#### Scenario: Id derives from content
- **GIVEN** the golden ledger
- **WHEN** the client computes its creation id twice, and the server computes it independently after push
- **THEN** all three values are the identical hash of the root version

#### Scenario: Wrong-root pack refused
- **GIVEN** a send for creation `c` containing a rooted version whose genesis hash is not `c`
- **THEN** the server refuses that pack with reason `packs[k].v: root <hash> is not creation <c>` and stores none of its records

### Requirement: Wire records are closed, canonical, integers-only
The wire vocabulary SHALL be a closed set of exactly five record shapes —
`Offer {c, leaves}`, `OfferAck {need, have, head?}`, `Send {c, head?, packs}`,
`SendAck {stored, refused}`, `Pack {v, ops, ev}` — where `v` is a ledger
version record, `ops` a list of ledger op records, `ev` a list of ledger event
records, `leaves`/`need`/`have`/`stored` lists of version hashes, `head` an
omitted-or-present version hash, and `refused` a list of `{h, reason}`.
`parse(serialize(x)) == x` and `serialize(parse(bytes)) == bytes` SHALL hold
for every wire record. Any unknown key, unknown shape, or non-integer number
SHALL be refused with a path-qualified reason — never coerced, never ignored.

#### Scenario: Wire round-trip byte identity
- **GIVEN** any valid wire record (property-based, ≥1000 cases)
- **WHEN** serialized, parsed, and re-serialized
- **THEN** the two byte sequences are identical

#### Scenario: No vector clocks are representable
- **GIVEN** a record carrying a per-writer counter map or any key outside the closed shapes
- **THEN** parse returns a path-qualified refusal — the CRDT-shaped-not-CRDT-implemented law is enforced by the closed wire grammar, not by convention

### Requirement: Frontier negotiation by offered leaves
`POST /v0/offer` with body `Offer {c, leaves}` SHALL return
`OfferAck {need, have, head?}` where `need` is the subset of offered leaves
the server does not store, `have` is the server's current leaf set for `c`
(empty for an unknown creation), and `head` is the server's serving head if
set. Offering empty `leaves` is lawful and is how a client learns the server
frontier before pull or clone.

#### Scenario: Unknown creation needs everything
- **GIVEN** a server that has never seen creation `c`
- **WHEN** the client offers its leaves
- **THEN** `need` equals the offered leaves, `have` is empty, and `head` is omitted

#### Scenario: Empty offer reads the frontier
- **GIVEN** a server storing creation `c` with leaves {B, C} and head B
- **WHEN** a client offers `leaves: []`
- **THEN** the ack is `need: []`, `have: [B, C]` and `head: B`

### Requirement: The need-set is the reachable difference under a closure invariant
The client SHALL compute the versions to send as
`reachable(need leaves) − reachable(server's have leaves)`, walking `parents`
to genesis. This is sound because the store maintains a **closure invariant**:
the server SHALL never store a version whose parents are not already stored,
whose named ops are not present in its packs or store, or whose ops' event
index ranges are not fully covered by present events — violations are refused
per pack with a path-qualified reason. Therefore every ancestor of a stored
leaf is stored, always.

#### Scenario: Only the divergent suffix travels
- **GIVEN** server stores genesis→A→B and client stores genesis→A→B→C→D
- **WHEN** the client offers, then sends
- **THEN** exactly the packs for C and D cross the wire — genesis, A, B do not

#### Scenario: Orphan pack refused
- **GIVEN** a send containing version D whose parent C is neither stored nor in the same send
- **THEN** the server refuses D with reason `packs[k].v.parents[0]: <hash> not stored`, stores every valid pack in the send, and lists D under `refused`

### Requirement: Transfer preserves append order and is idempotent
Packs SHALL be sent in the sender's `versions.jsonl` file order (which is a
topological order by the closure invariant), with each pack's events ordered
ascending by `i`; the server SHALL append newly stored records in arrival
order. Storing a record whose hash is already present SHALL be a byte-level
no-op that still counts the hash in `stored`. Before storing, the server
SHALL recompute every op id and version hash from canonical bytes per the
ledger change's recipe and refuse any mismatch path-qualified — content addressing is
verified, never trusted.

#### Scenario: Re-push changes zero bytes
- **GIVEN** a server already storing the golden ledger
- **WHEN** the full push runs again
- **THEN** the response lists every hash as `stored`, `refused` is empty, and the server's store bytes are identical before and after (byte-compare)

#### Scenario: Tampered record refused
- **GIVEN** a pack whose op bytes were altered after its `id` was computed
- **THEN** the server refuses with reason `packs[k].ops[j].id: hash mismatch` and stores nothing from that pack

### Requirement: Push is deploy; head is an advisory pointer
`POST /v0/send` with body `Send {c, head?, packs}` SHALL verify and store
packs, then — iff `head` is present and its hash is now stored — set the
creation's serving head to it. The head is a pointer, not data: it lives in
the server's per-creation `ledger/HEAD` (ledger file), and updating it is the
entire meaning of "deploy". The moment the send returns, `GET /c/<c>` serves
the pushed state — there is no build step, no artifact, no pipeline between
the ledger arriving and the URL being live.

#### Scenario: One push, live URL
- **GIVEN** a fresh server and the golden ledger with client HEAD at leaf D
- **WHEN** `valoric push` completes
- **THEN** the server's `ledger/HEAD` for `c` contains D's hash and `GET /c/<c>` returns HTTP 200

#### Scenario: Unstored head ignored, stated
- **GIVEN** a send whose `head` names a hash absent from store and packs
- **THEN** packs are stored normally, the serving head is unchanged, and the ack's `refused` includes `{h: <head>, reason: "head: not stored; serving head unchanged"}`

### Requirement: Divergent heads are branches; no merge is representable
The server SHALL store both children as sibling leaves when two ledgers extend
the same version with different children — the emergent-branch law
crossing the wire unchanged. There SHALL be no merge operation, no conflict
record, no reconciliation state anywhere in the wire grammar or the store:
the last push that names a stored head moves the serving pointer, and every
branch remains a readable, foldable, servable line of history.

#### Scenario: Second device creates a sibling, not a conflict
- **GIVEN** the server stores genesis→A→B (head B) pushed from device 1
- **WHEN** device 2, holding genesis→A→C, pushes with head C
- **THEN** the server stores B and C as siblings of A, serving head is C, `state(B)` and `state(C)` both fold correctly, and no record anywhere marks a "conflict"

### Requirement: Pull mirrors push; clone reconstructs a byte-identical ledger
`GET /v0/pull/<c>?have=<comma-joined hashes>` SHALL stream, as JSONL of
`Pack` records in the server's `versions.jsonl` order, exactly
`reachable(server leaves) − reachable(have)`; empty `have` streams the whole
creation. `valoric clone` SHALL offer empty leaves (learning `have` and
`head`), pull with empty `have`, and write a fresh ledger directory:
`events.jsonl` ascending by `i`, `versions.jsonl` in received order, `HEAD`
from the ack's `head`. Because transfer preserves append order end-to-end, a
clone of a single-source creation SHALL be byte-identical to the source
ledger; cross-device interleavings make no byte-identity claim (multi-device
concurrent push is NOT PROVEN).

#### Scenario: Clone equals source, byte for byte
- **GIVEN** the golden ledger pushed from one client to a fresh server
- **WHEN** `valoric clone` writes it into a fresh directory
- **THEN** `events.jsonl`, `versions.jsonl`, and `HEAD` are each byte-identical to the source files

### Requirement: valoricd is a single loopback-bound binary

`sync/Valoricd.hx` SHALL build to one self-contained native binary through hxcpp (`haxe --class-path . --main sync.Valoricd --cpp bin/valoricd`, canon 18) with exactly two flags: `--listen` (default `127.0.0.1:4640`) and `--store` (default `./store`). It SHALL persist each creation as an unmodified three-file ledger at `store/<c>/ledger/` — a server ledger is readable by any ledger reader with no sync code. `valoricd` SHALL refuse to start on any non-loopback address with the plain-language refusal `public hosting is user-gated: see openspec/changes/ship — binding 127.0.0.1 only`.

#### Scenario: Public bind refused, quietly, with the reason
- **GIVEN** `valoricd --listen 0.0.0.0:4640`
- **WHEN** it starts
- **THEN** it exits non-zero printing exactly the user-gate refusal, and no socket is opened

#### Scenario: Store is a plain ledger
- **GIVEN** a pushed creation
- **WHEN** `kernel.ledger.Ledger.loadVersions` / `loadHead` read
  `store/<c>/ledger/` directly, with no `sync` module on the classpath
- **THEN** load succeeds and `Ledger.state(...)` reproduces the client's
  canonical state bytes

### Requirement: The HTTP surface is the smallest one the gate exercises

`sync/Http.hx` SHALL implement, over `sys.net.Socket`, only the HTTP/1.1 subset this protocol needs: read a request line and headers terminated by CRLFCRLF, read exactly `Content-Length` body bytes, and write a response with `Content-Length` and `Connection: close`. It SHALL NOT implement keep-alive, chunked transfer, compression, HTTP/2, or TLS. A request whose method/path pair is outside the closed set (`POST /v0/offer`, `POST /v0/send`, `GET /v0/pull/<c>`, `GET /v0/boundary`, `GET /c/<c>`) SHALL receive HTTP 404 with a plain-language body naming the closed set. A body exceeding a fixed byte ceiling SHALL be refused with HTTP 413 rather than buffered without bound. Connections are handled one at a time; concurrency is explicitly `NOT PROVEN`.

#### Scenario: Unknown route names the closed set
- **GIVEN** a running `valoricd`
- **WHEN** `GET /admin` is fetched
- **THEN** the response is HTTP 404 and the body lists exactly the five
  supported method/path pairs and nothing else

#### Scenario: The request reader terminates on a truncated body
- **GIVEN** a request declaring `Content-Length: 1000` whose peer sends 10
  bytes and closes
- **THEN** the server refuses that request without hanging and without
  storing any record

### Requirement: Serving is the run projection

`GET /c/<c>` SHALL: load the creation's ledger via `kernel.ledger.Ledger`, fold to the serving head's snapshot (`Ledger.state(...)`), and render through exactly one pure kernel seam — `kernel.eval.Eval.renderPage(stateBytes: String): String`, a new thin wrapper over the existing `Eval.init` / `Eval.renderView` path that takes canonical snapshot bytes and returns an HTML document — returning HTTP 200 with the document root carrying `data-valoric-creation="<c>"`. The `sync` package SHALL NOT reach past that seam: no `sync` module imports `kernel.ir` or constructs an `Rt`, proven by a compile test in which `Store.hx` and `Valoricd.hx` build against a kernel façade exposing only `Ledger` and `renderPage`. This is canon 17 made mechanical: every creation is a live URL because the runtime is an interpreter over the IR; no code is generated, emitted, or built to serve. An unknown `c` or a creation with no serving head SHALL return HTTP 404 with a plain-language body naming which of the two it was.

#### Scenario: Golden creation renders
- **GIVEN** the golden ledger pushed with its head
- **WHEN** `GET /c/<c>` is fetched
- **THEN** the response is HTTP 200 and the body contains `data-valoric-creation="<c>"`

#### Scenario: Headless creation says so
- **GIVEN** a creation stored via a send that never set a head
- **WHEN** its URL is fetched
- **THEN** HTTP 404 with body `creation <c>: no serving head — push with a head to deploy`

### Requirement: The $40 boundary is data
The free/paid boundary SHALL exist as a canonical, integers-only record
served at `GET /v0/boundary`, byte-stable across runs:

| capability | tier |
|---|---|
| kernel, workbench, all projections, local run | `free` — forever |
| the ledger itself: user-owned local files, full history, branch/replay/diff | `free` — forever |
| local everything: create, edit, fold, serve on your own machine | `free` — forever |
| hosted replication (this protocol) + hosted serving (live URLs) | `paid` — 4000 cents/mo flat |
| any per-generation, per-token, or per-failure charge | unrepresentable — a failed generation cannot exist, so it cannot be billed |

Wire form: `{"free":["kernel","ledger","local-everything"],"paid":{"hosted-sync-and-serve":{"usd_cents_per_month":4000}},"credits":[]}`.
Tonight the server enforces nothing — the boundary is declared, not gated
(auth and payments are NOT PROVEN); declaring it in v0 is what makes the
revenue seam a first-commit property instead of a retrofit.

#### Scenario: Boundary is byte-stable and integer-priced
- **GIVEN** two fresh server starts
- **WHEN** `GET /v0/boundary` is fetched from each
- **THEN** the bodies are byte-identical, parse as canonical JSON, contain the integer `4000`, and contain no float anywhere

### Requirement: Public hosting is a blocking USER GATE
This decision SHALL remain open in this spec: hosting publicly — **domain,
provider, TLS, money** — is the user's alone, and no task, code path, config
default, or document of this change may presume its outcome. Localhost is
tonight's **complete** deliverable, not a degraded one: the protocol, the
store, the deploy semantics, and the round-trip gate are all fully exercised
on loopback. When the user decides, hosting lands as a separate change; a
future non-loopback bind gates on that change, never on a flag flip here.

#### Scenario: The gate is visible in the artifacts
- **GIVEN** this change's three artifacts
- **THEN** each names the public-hosting user gate, and no artifact contains a domain name, provider name, TLS configuration, or billing mechanism

### Requirement: Gates print what they did not prove

`sync/verify_ship.sh` (invoked by root `verify.sh`) SHALL run, in order: wire
round-trip properties; need-set/closure properties; idempotent re-push
byte-compare; sibling-branch scenario; **the round-trip gate** — start
`valoricd` on loopback, `valoric push` the golden ledger, `valoric clone`
into a fresh directory, byte-compare `events.jsonl`/`versions.jsonl`/`HEAD`,
fetch `GET /c/<c>` and assert HTTP 200 with `data-valoric-creation="<c>"` —
and SHALL print explicit `NOT PROVEN:` lines for: **public hosting**
(loopback only tonight), **auth/accounts** (server trusts its one local
user), **encryption at rest** (store is plaintext ledger files), **multi-device
concurrent push** (interleaving tested only as the sibling scenario, not
under concurrency), **payments** (the boundary is declared data, not an
enforced gate).

#### Scenario: Round-trip gate is the exit
- **GIVEN** a clean shell in a clean clone
- **WHEN** `sync/verify_m14.sh` runs
- **THEN** every check above passes, the five `NOT PROVEN:` lines print verbatim, and the script exits non-zero if any byte comparison or HTTP assertion fails
