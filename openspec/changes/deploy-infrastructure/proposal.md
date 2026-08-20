# Proposal: deploy-infrastructure (public hosting)

> **Language: Haxe (D1 agreed).** Depends on: `ship`, `levelsio-mvp`.
> The user gate (public hosting) was OPENED by user ruling on 2026-08-19.

## Why

`valoricd` is a complete, working sync + serve server that was bound to
loopback by law (`sync/Valoricd.hx`). The `ship` change made public hosting a
blocking USER GATE; the user opened it. The deliverable is a live URL,
deployed on free-tier infrastructure with a minimal footprint.

## The biggest problem, solved

The blocker was the **bind law itself**: `bind()` refused every non-loopback
host. Everything else (reverse proxies, TLS containers) was a workaround.
Crossing the gate directly removed the law and its test; `valoricd` now binds
any host. No proxy layer exists: Fly.io terminates TLS at the edge and
forwards plain HTTP to the binary on port 4640.

## What Changes

- **`sync/Valoricd.hx`**: bind law removed (gate crossed), test updated
  (`sync/tests/TestServe.hx`), relay admits the deployed origin via
  `VALORIC_ORIGIN` (third-party origins still 403).
- **`deploy/infra/Dockerfile`**: multi-stage — hxcpp build stage, debian-slim
  runtime, non-root uid 1000, `CMD --listen 0.0.0.0:4640`.
- **`deploy/infra/fly.toml`**: free tier (shared-cpu-1x, 256MB), internal
  port 4640, `force_https`, volume for the store.
- **`deploy/infra/.github/workflows/deploy.yml`**: push to `main` deploys.
- **`deploy/infra/README.md`**: runbook (setup, verify, day-2 items).

## Architecture

```
Internet ──TLS──▶ Fly.io edge ──HTTP──▶ valoricd 0.0.0.0:4640
                                         (ledger store on volume)
```

## Non-goals

- No auth, no accounts — free tier serves publicly; write endpoints are open
  to the internet (the product: type → live URL).
- No database, no external storage — the store is a local volume.
- No multi-region, no auto-scaling, no custom domain initially.
- No reverse proxy inside the container — Fly edge handles TLS.

## Success criteria

- `curl https://<app>.fly.dev/` returns the Valoric landing page.
- `curl -X POST https://<app>.fly.dev/v0/generate` (template path) returns a
  creation id.
- The creation renders at `GET /c/<id>`.
- `docker build -f deploy/infra/Dockerfile -t valoric .` exits 0.
- Push to `main` triggers deploy automatically.
