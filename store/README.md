# store/ — the project store (pure data; authority routed to its producer)

OWNS:
Nothing on its own. `store/` is pure data: JSON blobs named by genesis hash under
`store/<c>/`, each a creation's rendered document. There is no `.hx` source here
and no entry file. The ledgers live one level deeper at `store/<c>/ledger/`
(`versions.jsonl`, `events.jsonl`, `HEAD`). Authority over what a creation is,
which projects exist, and the index resides in the producer: `sync/Store.hx`
(`creation`, `leaves`, `reach`, `need`, `list`, `packs`, `dir`), with
`sync.Store.list` deriving the index at read time from the stored ledgers — a
manifest file is refused because a second source of truth for which projects
exist would drift from the ledgers that are the projects.

REFUSES:
- Will not invent projects from stray directories — `sync.Store.list` omits any
  `store/<c>` with no readable `versions.jsonl`.
- Will not hold a flat document beside the ledger for a reader to drift from —
  the store holds ledgers only (grep-proven in `sync/verify_ship.sh`).

INTERFACE:
Consumers talk through `sync/Store`, not the folder: `sync.Store.list(root)`,
`sync.Store.dir(root, c)`, `sync.Store.packs`. The backend reads it via
`backend/main.go` `handleStoreList` (`/api/store`). `sync.tests.Seed` writes a
creation from a corpus archetype; `sync.tests.Read.hx` reads a server store with
no sync code on its classpath.

DONE-LIST:
`store/` has no direct gate and no verify script — it is not a source of truth.
Proof is indirect, through its producer:
- `sync/verify_ship.sh` — seeds a creation (`sync.tests.Seed`), push/clone over the
  socket, and asserts the store holds ledgers only (no stray `.json`); the
  project index is byte-stable across two server starts.
- `backend/main.go` `handleStoreList` is reachable via `go test ./backend`.
- `NOT PROVEN`: the folder itself — correctness is the responsibility of
  `sync/Store.hx`; a defect here is a sync defect, not a store one.
