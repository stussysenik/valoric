#!/bin/bash
set -e

echo "========================================"
echo " ship: Sync Subsystem Gate"
echo "========================================"
echo

CP="--class-path kernel --class-path ."
PASS=1

# Store tests write a scratch ledger; the output dir is gitignored.
mkdir -p bin/sync

run_test() {
  local name="$1" main="$2"
  echo "--- $name ---"
  local out
  # Captured, not piped: a pipeline reports the last command's status, which
  # would let a failing test print PASS.
  if out=$(haxe $CP --main "$main" --interp 2>&1); then
    echo "$out" | tail -2
    echo "PASS: $name"
  else
    echo "$out"
    echo "FAIL: $name"
    PASS=0
  fi
  echo
}

run_test "wire"  "sync.tests.TestWire"
run_test "store" "sync.tests.TestStore"
run_test "http"  "sync.tests.TestHttp"

# The kernel is the store's only dependency, never the reverse: a sync module
# on the kernel's classpath would let the server dictate the ledger's shape.
echo "--- layering ---"
if grep -rn "^import sync\.\|sync\.Wire\|sync\.Store" kernel > /dev/null 2>&1; then
  echo "FAIL: kernel/ names a sync module"
  PASS=0
else
  echo "PASS: kernel/ names no sync module"
fi
echo

# The round trip: build valoricd, deploy a corpus document, start the server,
# fetch it, and assert the response carries the creation marker.
echo "--- round trip ---"
if haxe --cpp bin/valoricd --main sync.Valoricd --class-path kernel \
  --class-path . --resource ds/tokens.json@tokens > /dev/null 2>&1; then
  # Deploy the field document and compute its hash.
  STORE=$(mktemp -d)
  JSON=$(cat kernel/corpus/field.json)
  HASH=$(echo -n "$JSON" | shasum -a 256 | head -c 64)
  echo "$JSON" > "$STORE/$HASH.json"

  # Start valoricd on a dynamic port.
  PORT=9090
  bin/valoricd/Valoricd --listen $PORT --store "$STORE" &
  PID=$!
  sleep 2

  # Fetch the creation.
  BODY=$(curl -s -D - "http://127.0.0.1:$PORT/c/$HASH" 2>&1 || true)
  kill $PID 2>/dev/null || true
  rm -rf "$STORE"

  # Assert the response is a served creation, not a 404 or a refusal.
  if echo "$BODY" | grep -q "data-valoric-creation=" && \
     echo "$BODY" | grep -q "<!doctype html>"; then
    echo "PASS: round trip — deploy / serve / fetch"
  else
    echo "FAIL: round trip — expected a served creation"
    echo "$BODY" | head -5
    PASS=0
  fi
else
  echo "FAIL: round trip — valoricd did not compile"
  PASS=0
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: the full push protocol — Offer/Send/Pull/SendAck are"
echo "            spec-valid but only the static-file deploy path is gated."
echo "NOT PROVEN: public hosting, auth/accounts, encryption at rest,"
echo "            multi-device concurrent push, payments."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
