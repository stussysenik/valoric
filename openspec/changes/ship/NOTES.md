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
