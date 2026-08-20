# syntax=docker/dockerfile:1.4
# deploy/infra/Dockerfile — build valoricd (hxcpp), run it.
# The public-hosting user gate is crossed (2026-08-19); the binary binds
# 0.0.0.0 and Fly.io terminates TLS at the edge. No reverse proxy in-image.

# ── Stage 1: build valoricd ──────────────────────────────────────────────────
FROM haxe:4.3-bookworm AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    g++ zlib1g-dev libssl-dev \
    && rm -rf /var/lib/apt/lists/* \
    && haxelib install hxcpp

WORKDIR /src
COPY kernel ./kernel
COPY svc ./svc
COPY ds ./ds

RUN haxe --class-path kernel --main kernel.eval.Web --js /src/bin/kernel.js

RUN haxe \
    --cpp /src/bin/valoricd \
    --main svc.Valoricd \
    --class-path kernel \
    --class-path . \
    --resource ds/tokens.json@tokens \
    --resource bin/kernel.js@kernelrt

# ── Stage 2: runtime ─────────────────────────────────────────────────────────
FROM debian:bookworm-slim AS runtime

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --uid 1000 --create-home valoric
USER valoric
WORKDIR /home/valoric

COPY --from=builder /src/bin/valoricd/Valoricd /home/valoric/valoricd
RUN mkdir -p /home/valoric/store

EXPOSE 4640

CMD ["/home/valoric/valoricd", "--listen", "0.0.0.0:4640", "--store", "/home/valoric/store"]