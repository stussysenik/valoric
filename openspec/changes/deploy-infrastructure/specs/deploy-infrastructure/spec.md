# Specification: deploy-infrastructure

## Requirements

### REQ-INFRA-01: Public bind (user gate crossed)
`valoricd` SHALL bind any host passed to `--listen`; the bind law and its
refusal are removed.

- **Scenario: public bind succeeds**
  - GIVEN the server starts with `--listen 0.0.0.0:4640`
  - THEN the process binds and prints `listening on http://0.0.0.0:4640`
  - AND a `GET /` on the bound address returns the landing page

- **Scenario: relay origin admit**
  - GIVEN `VALORIC_ORIGIN` is set to the deployed host
  - WHEN a POST `/v0/golem` carries `Origin: https://<deployed host>`
  - THEN the origin check passes (no 403)
  - WHEN a POST carries `Origin: https://evil.example`
  - THEN the response is 403

### REQ-INFRA-02: Docker image
The deployment SHALL ship a multi-stage Dockerfile:

- Stage 1 (`builder`): Haxe 4.3, compiles `valoricd` (hxcpp).
- Stage 2 (`runtime`): debian-slim, non-root uid 1000, exposes 4640, runs
  `valoricd --listen 0.0.0.0:4640`.

- **Scenario: image builds**
  - GIVEN Docker is available
  - WHEN `docker build -f deploy/infra/Dockerfile -t valoric .` runs
  - THEN the image builds and exits 0

- **Scenario: non-root runtime**
  - GIVEN the image is built
  - WHEN a container starts
  - THEN the process runs as uid 1000

### REQ-INFRA-03: Fly.io free tier
The deployment SHALL include `fly.toml`:

- App: `valoric`, region `iad`
- Internal port 4640, `force_https = true`
- VM: shared-cpu-1x, 256MB (free allowance)
- Volume `valoric_store` mounted at `/home/valoric/store`
- `VALORIC_ORIGIN` set to the deployed host

- **Scenario: deploy**
  - GIVEN the app exists and the volume is created
  - WHEN `fly deploy --config deploy/infra/fly.toml` runs
  - THEN the app is reachable at `https://valoric.fly.dev`

### REQ-INFRA-04: CI/CD
The deployment SHALL include a GitHub Actions workflow: push to `main` →
build → deploy to Fly.io, using the `FLY_API_TOKEN` secret.

- **Scenario: push deploys**
  - GIVEN a commit lands on `main`
  - WHEN the workflow runs
  - THEN the app is redeployed automatically

### REQ-INFRA-05: Verification surface
The deployment SHALL verify with curl:

- `GET /` → 200 landing page
- `POST /v0/generate` (template path) → creation id
- `GET /c/<id>` → the creation renders

## Dependencies

- **D1 (kernel language)** — agreed: Haxe
- **`ship`** — the sync server this change puts on the internet; USER GATE
  crossed 2026-08-19 by user ruling
- **`levelsio-mvp`** — the product spec this makes publicly reachable
