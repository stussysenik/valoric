# Tasks: deploy-infrastructure

## 1. Cross the user gate (DONE 2026-08-19)
- [x] 1.1 Remove the bind law from `sync/Valoricd.hx` (bind() and its refusal in main())
- [x] 1.2 Update `sync/tests/TestServe.hx` — gate assertions replaced with relay-origin assertions
- [x] 1.3 Add `VALORIC_ORIGIN` env hook in main() (scheme-stripped; third-party origins still 403)
- [x] 1.4 Record the crossing in `DOCS/OPS.md` and `openspec/changes/ship/proposal.md`

## 2. Minimal Dockerfile
- [x] 2.1 Write `deploy/infra/Dockerfile` — multi-stage hxcpp build, debian-slim, non-root, `--listen 0.0.0.0:4640`
- [x] 2.2 Write `deploy/infra/.dockerignore`
- [x] 2.3 Rename package `sync` → `svc` (POSIX `sync()` collides with the generated C++ namespace on Linux — macOS compiles, g++ does not; folder, package decls, and all references moved)
- [x] 2.4 Builder embeds the evaluator (`kernel.eval.Web` → `bin/kernel.js@kernelrt`) per D86, matching `svc/run.sh`

## 3. Fly.io configuration
- [x] 3.1 Write `deploy/infra/fly.toml` — app valoric, iad, port 4640, shared-cpu-1x 256MB, volume, VALORIC_ORIGIN

## 4. CI/CD
- [x] 4.1 Write `deploy/infra/.github/workflows/deploy.yml` — deploy on push to main

## 5. Runbook
- [x] 5.1 Write `deploy/infra/README.md` — setup, verify, day-2 items

## 6. Verify
- [x] 6.1 Local proof: `valoricd --listen 0.0.0.0:4640` binds; landing 200; relay origin admit + evil 403 (done on host)
- [x] 6.2 `docker build -f deploy/infra/Dockerfile -t valoric .` exits 0; container smoke: landing 200, evil origin 403, loopback relay admits
- [ ] 6.3 `fly apps create valoric` + volume + `fly deploy` — live URL reachable (needs `flyctl auth login`)
- [ ] 6.4 `curl https://valoric.fly.dev/` 200; generate template path returns creation id
