#!/bin/bash
# Deploy a corpus document to the valoricd store.
# Usage: deploy.sh <corpus-name>
# Example: deploy.sh studio
set -e
cd "$(dirname "$0")/.."
NAME="${1:-studio}"
STORE="${VALORIC_STORE:-store}"
mkdir -p "$STORE"

# Compute the content hash for the corpus document.
JSON=$(cat "kernel/corpus/$NAME.json")
HASH=$(echo -n "$JSON" | shasum -a 256 | head -c 64)
cp "kernel/corpus/$NAME.json" "$STORE/$HASH.json"
echo "http://127.0.0.1:${VALORIC_PORT:-8080}/c/$HASH"
