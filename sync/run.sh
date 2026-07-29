#!/bin/bash
# Build and run valoricd.
# Usage: run.sh [--listen PORT] [--store PATH] [--build-only]
set -e
cd "$(dirname "$0")/.."

PORT="${VALORIC_PORT:-8080}"
STORE="${VALORIC_STORE:-store}"
mkdir -p "$STORE"

# Build the server binary.
echo "--- building valoricd ---"
haxe --cpp bin/valoricd --main sync.Valoricd \
  --class-path kernel --class-path . \
  --resource ds/tokens.json@tokens 2>&1

if [ "$1" = "--build-only" ]; then
  echo "built bin/valoricd/Valoricd"
  exit 0
fi

echo "--- starting valoricd ---"
exec bin/valoricd/Valoricd --listen "$PORT" --store "$STORE"
