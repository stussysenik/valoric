# sync/ — the sync seam (wire · daemon · store · client)

OWNS:
The socket protocol, the relay daemon, the server-side store view, and the
client push/clone loop. `sync/Valoricd.hx` (`handle`, `boundary` — the one
request router, every route a named case), `sync/Client.hx` (`push`, `clone` —
the client loop that ships a ledger over the wire), `sync/Http.hx` (`Route` —
the closed route set), `sync/Wire.hx` (the codec), `sync/Store.hx` (`creation`,
`leaves`, `reach`, `need`, `list`, `packs`, `dir` — the server's view of the
project store; `list` derives the index at read time from the stored ledgers,
so a manifest file is refused), `sync/Step.hx` (the convergence step). Tests
in `sync/tests/` (`Seed` — writes a creation from a corpus archetype; `Read.hx`
— reads a server store with no sync code on its classpath).

REFUSES:
- Will not invent projects from stray directories — `sync.Store.list` omits any
  `store/<c>` with no readable `versions.jsonl`.
- Will not hold a flat document beside the ledger for a reader to drift from —
  the store holds ledgers only (grep-proven in `verify_ship.sh`).
- Will not let a second index drift from the ledgers — there is no manifest
  file; the index is `fold` of the ledgers at read time.

INTERFACE:
Neighbors talk to the store through `sync/Store`, never the folder: call
`sync.Store.list(root)`, `sync.Store.dir(root, c)`, `sync.Store.packs`. The
backend reads it via `backend/main.go` `handleStoreList` (`/api/store`). The
daemon is the one writer of creations (`sync.tests.Seed` is the test seam).
`sync/run.sh` boots the daemon; `sync/verify_ship.sh` is the gate.

DONE-LIST:
Mechanically proven, with gates:
- `sync/verify_ship.sh` — seeds a creation (`sync.tests.Seed`), push/clone over
  the socket, asserts the store holds ledgers only (no stray `.json`); the
  project index is byte-stable across two server starts.
- `sync/run.sh` boots the daemon for a live run.
- `NOT PROVEN`: convergence under concurrent edits from two clients (the spec
  claims it; the gate proves push/clone and index stability, not multi-writer
  convergence); live sync on device.
