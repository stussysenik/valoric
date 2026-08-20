# deploy/infra — public hosting (user gate crossed 2026-08-19)

`valoricd` now binds any host (the bind law and its test were removed from
`sync/Valoricd.hx`; `DOCS/OPS.md` and `openspec/changes/ship` record the
crossing). Fly.io terminates TLS at the edge — there is no reverse proxy
inside the container.

## Local build

```sh
docker build -f deploy/infra/Dockerfile -t valoric .
```

## One-time Fly.io setup

```sh
fly auth login
fly apps create valoric            # rename in fly.toml if the name is taken
fly volumes create valoric_store --region iad --size 1
fly secrets set GOLEM_KEY=<key>    # only if the golem relay should answer
fly deploy --config deploy/infra/fly.toml
```

`VALORIC_ORIGIN` in fly.toml admits the deployed origin to the golem relay
(any third-party origin is still 403).

## Verify

```sh
curl https://valoric.fly.dev/                      # landing page, 200
curl -X POST https://valoric.fly.dev/v0/generate \
  -H 'content-type: application/json' -d '{"template":"field"}'   # free tier
```

## CI/CD

`deploy/infra/.github/workflows/deploy.yml` deploys on push to `main`
(needs repo secret `FLY_API_TOKEN`).

## Day-2 items (NOT PROVEN)

- `listen(1)` backlog in `main()` — bump if public concurrency drops connections
- Stripe `checkout` builds `success_url` from loopback — needs the public host
- Custom domain: `fly certs add <domain>` when the user wants one
