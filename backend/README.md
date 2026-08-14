# backend/ — the Go relay seam (HTTP · store · site · sync proxy)

OWNS:
The Go HTTP seam that fronts the static site, the project store API, and the
sync proxy. `backend/main.go` — `handleHealth`, `handleStatic`, `handleSite`,
`handleSyncProxy`, `handleStoreList`, `handleGenerate`; `backend/go.mod`. This
is the only Go in the production set, bounded to HTTP relay: it serves the
emitted site, exposes `/api/store` (reading `sync.Store` through a bridge),
proxies sync, and routes `/api/generate`. It does not own the document model —
the document is `kernel.*`, and the store index is `sync.Store.list`.

REFUSES:
- Will not redefine the document model — the IR, fold, canonical form, and
  ledger live in `kernel.*`; the backend only relays bytes the kernel produces.
- Will not hold a second index — `/api/store` reads `sync.Store.list`, it does
  not build its own.
- Will not widen the route set without a named case in `main.go`.

INTERFACE:
Neighbors reach it over HTTP: the UI calls `/api/store`, `/api/generate`; the
sync client hits the proxy. `handleStoreList` is the bridge onto
`sync.Store.list`. `go test ./backend` exercises the handlers.

DONE-LIST:
Thinly gated:
- `go test ./backend` — handler-level tests.
- `NOT PROVEN`: this folder has no `backend/verify_*.sh` and is not wired into
  root `verify.sh` — the only mechanical check is `go test ./backend`. Live
  HTTP against a running daemon, the `/api/generate` path end-to-end, and the
  sync proxy under load are all ungated. This is the weakest-gated car-part;
  a defect here is caught by observation, not a script, until a verify script is
  added.
