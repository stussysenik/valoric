#!/bin/bash
# exe.sh — valoric full-stack launcher
# One command to build, serve, and open the product.
set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"
PORT="${1:-8080}"

echo "◆ valoric — full-stack product workbench"
echo

# Check deps
for cmd in haxe neko go python3; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "✗ missing: $cmd (install it first)"
    exit 1
  fi
done
echo "✓ dependencies: haxe $(haxe --version), go $(go version | cut -d' ' -f3), neko, python3"

# Build workbench (Haxe → JS)
echo -n "◆ building workbench... "
haxe --resource "$ROOT/ds/tokens.json@tokens" \
     --resource "$ROOT/kernel/tests/golden/counter.json@counter" \
     --resource "$ROOT/kernel/corpus/clock.json@clock" \
     --resource "$ROOT/kernel/corpus/menu.json@menu" \
     --main ui.Main --js "$ROOT/bin/canvas.js" -cp "$ROOT/ui" -cp "$ROOT/kernel" -cp "$ROOT/ds" 2>&1
echo "done"

# Build Golem generator (Haxe → neko)
echo -n "◆ building generator... "
haxe -cp "$ROOT/kernel" -cp "$ROOT/golem" -cp "$ROOT/ds" --main golem.Gen --neko "$ROOT/bin/golem.n" 2>&1
echo "done"

# Build Go backend
echo -n "◆ building backend... "
(cd "$ROOT/backend" && go build -o "$ROOT/bin/valoric-backend" .) 2>&1
echo "done"

echo
echo "◆ starting server on http://127.0.0.1:$PORT"
echo "  workbench → http://127.0.0.1:$PORT/ui/"
echo "  generate  → POST /api/generate {\"prompt\": \"...\"}"
echo "  health    → GET  /healthz"
echo "  boundary  → GET  /v0/boundary"
echo

# Kill old instances
for p in 8080 8081 8082; do
  lsof -ti ":$p" 2>/dev/null | xargs kill 2>/dev/null || true
done

# Start backend
"$ROOT/bin/valoric-backend" &
BACKEND_PID=$!

# Wait for it to be ready
for i in $(seq 1 10); do
  if curl -s "http://127.0.0.1:$PORT/healthz" >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

echo "✓ valoric is running (pid $BACKEND_PID)"
open "http://127.0.0.1:$PORT/ui/"

# Trap for cleanup
trap "kill $BACKEND_PID 2>/dev/null; echo; echo '◆ stopped'" INT TERM EXIT

# Keep running
wait $BACKEND_PID
