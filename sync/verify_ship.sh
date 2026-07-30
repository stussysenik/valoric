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
run_test "serve"  "sync.tests.TestServe"
run_test "client" "sync.tests.TestClient"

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

# The round trip over the socket: seed a creation in a *local* store, push it to
# an empty server, fetch the URL the push printed, and clone it back into a third
# store. The server store is never written except by the protocol, so this leg
# proves what the unit tests cannot — the framing, the connect, and two processes.
echo "--- round trip ---"
if haxe --class-path kernel --main kernel.eval.Web --js bin/kernel.js > /dev/null 2>&1 && \
   haxe --cpp bin/valoricd --main sync.Valoricd --class-path kernel \
     --class-path . --resource ds/tokens.json@tokens \
     --resource bin/kernel.js@kernelrt > /dev/null 2>&1 && \
   haxe --cpp bin/valoric --main sync.Client --class-path kernel \
     --class-path . > /dev/null 2>&1; then
  STORE=$(mktemp -d)
  LOCAL=$(mktemp -d)
  BACK=$(mktemp -d)
  C=$(haxe $CP --run sync.tests.Seed "$LOCAL" kernel/corpus/field.json 2>&1 | tail -1)
  if [ ${#C} -ne 64 ]; then
    echo "FAIL: the seed printed no creation id"
    echo "$C" | head -3
    PASS=0
  fi

  PORT=9090
  bin/valoricd/Valoricd --listen 127.0.0.1:$PORT --store "$STORE" &
  PID=$!
  sleep 2

  set +e
  URL=$(bin/valoric/Client push --store "$LOCAL" --c "$C" --to 127.0.0.1:$PORT 2>&1)
  PUSHED=$?
  bin/valoric/Client clone --store "$BACK" --c "$C" --from 127.0.0.1:$PORT > /dev/null 2>&1
  CLONED=$?
  set -e

  BODY=$(curl -s "$URL" 2>&1 || true)
  BOUND=$(curl -s "http://127.0.0.1:$PORT/v0/boundary" 2>&1 || true)
  MISS=$(curl -s "http://127.0.0.1:$PORT/admin" 2>&1 || true)
  # The status that used to end the process: a route that answered outside the
  # closed set threw while framing, past any handler that could reply.
  ALIVE=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:$PORT/c/$C" 2>&1 || true)
  kill $PID 2>/dev/null || true

  if [ "$PUSHED" -eq 0 ] && [ "$URL" = "http://127.0.0.1:$PORT/c/$C" ]; then
    echo "PASS: push over the socket prints the URL it just made live"
  else
    echo "FAIL: push did not print its live URL (exit $PUSHED)"
    echo "$URL" | head -3
    PASS=0
  fi

  if [ "$CLONED" -eq 0 ] && diff -r "$LOCAL/$C/ledger" "$BACK/$C/ledger" > /dev/null 2>&1; then
    echo "PASS: clone over the socket is byte-identical to the source ledger"
  else
    echo "FAIL: clone did not reproduce the source ledger (exit $CLONED)"
    diff -r "$LOCAL/$C/ledger" "$BACK/$C/ledger" 2>&1 | head -5
    PASS=0
  fi

  rm -rf "$STORE" "$LOCAL" "$BACK"

  if echo "$BODY" | grep -q "data-valoric-creation=\"$C\"" && \
     echo "$BODY" | grep -q "<!doctype html>"; then
    echo "PASS: round trip — push / serve / fetch"
  else
    echo "FAIL: round trip — expected a served creation"
    echo "$BODY" | head -5
    PASS=0
  fi

  if [ "$ALIVE" = "200" ]; then
    echo "PASS: the server survives every route it answers"
  else
    echo "FAIL: the server died before the last fetch (got '$ALIVE')"
    PASS=0
  fi

  if echo "$BOUND" | grep -q '"usd_cents_per_month":4000' && \
     ! echo "$BOUND" | grep -q '\.'; then
    echo "PASS: the boundary is served, integer-priced, float-free"
  else
    echo "FAIL: the boundary is not the declared record"
    echo "$BOUND" | head -3
    PASS=0
  fi

  if [ "$(echo "$MISS" | wc -l | tr -d ' ')" = "5" ]; then
    echo "PASS: an unknown route names the five it serves"
  else
    echo "FAIL: an unknown route did not name the closed set"
    PASS=0
  fi
else
  echo "FAIL: round trip — valoricd did not compile"
  PASS=0
fi
echo

# Public hosting is a blocking user gate: the binary refuses a non-loopback bind
# and opens no socket. Unit-tested as sync.Valoricd.bind; proven here as an exit.
echo "--- public bind refused ---"
if [ -x bin/valoricd/Valoricd ]; then
  # A non-zero exit is the pass condition here, so set -e must not read it as
  # the script's own failure.
  set +e
  OUT=$(bin/valoricd/Valoricd --listen 0.0.0.0:9099 --store "$(mktemp -d)" 2>&1)
  CODE=$?
  set -e
  WANT="public hosting is user-gated: see openspec/changes/ship — binding 127.0.0.1 only"
  if [ "$CODE" -ne 0 ] && [ "$OUT" = "$WANT" ]; then
    echo "PASS: a public bind exits non-zero printing exactly the user gate"
  else
    echo "FAIL: a public bind was not refused (exit $CODE)"
    echo "$OUT" | head -3
    PASS=0
  fi
else
  echo "FAIL: no binary to test the bind law against"
  PASS=0
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: concurrent connections — the server answers one at a time."
echo "NOT PROVEN: public hosting, auth/accounts, encryption at rest,"
echo "            multi-device concurrent push, payments."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
