#!/bin/bash
set -e

echo "========================================"
echo " ship: Sync Subsystem Gate"
echo "========================================"
echo

CP="--class-path kernel --class-path ."
PASS=1
PORT="${VALORIC_PORT:-9187}"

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

ok() { echo "PASS: $1"; }
no() { echo "FAIL: $1"; PASS=0; }

run_test "wire"  "sync.tests.TestWire"
run_test "store" "sync.tests.TestStore"
run_test "http"  "sync.tests.TestHttp"
run_test "golem" "sync.tests.TestGolem"

# The kernel is the store's only dependency, never the reverse: a sync module
# on the kernel's classpath would let the server dictate the ledger's shape.
echo "--- layering ---"
if grep -rn "^import sync\.\|sync\.Wire\|sync\.Store" kernel > /dev/null 2>&1; then
  no "kernel/ names a sync module"
else
  ok "kernel/ names no sync module"
fi

# One way in. Every byte that reaches a stored ledger passes the verified
# append in Store.hx, so there is no path that writes a creation without
# recomputing its names. A `cp` into the store is the defect this refuses.
WRITERS=$(grep -rln "Ledger.saveVersion\|Ledger.saveHead\|Events.append" sync --include='*.hx' \
  | grep -v "^sync/tests/" | tr "\\n" " " | sed "s/ $//" || true)
if [ "$WRITERS" = "sync/Store.hx" ]; then
  ok "Store.hx is the only writer of a stored ledger"
else
  no "a ledger writer outside Store.hx: $WRITERS"
fi
echo

echo "--- loopback law ---"
# Public hosting is user-gated. A bind address that could accept a stranger is
# refused by name and the process exits non-zero — never served weakly.
if OUT=$(haxe $CP --run sync.Valoricd --host 0.0.0.0 --listen "$PORT" --store bin/sync/none 2>&1); then
  no "a public bind was accepted"
else
  case "$OUT" in
    *"not loopback"*) ok "a public bind is refused: $OUT" ;;
    *) no "a public bind failed without naming the reason: $OUT" ;;
  esac
fi
echo

# The round trip: seed a corpus document into a ledger, build valoricd, push
# the ledger, fetch the live page, clone it back, and compare the three files
# byte for byte. Nothing below writes the server's store except a push.
echo "--- round trip ---"
SRC=bin/sync/rt/src
DST=bin/sync/rt/clone
SRV=bin/sync/rt/store
rm -rf bin/sync/rt
mkdir -p "$SRC" "$DST" "$SRV"

C=$(haxe $CP --run sync.Client seed --from kernel/corpus/field.json --into "$SRC" 2>&1 | tail -1 || true)
if [ ${#C} -eq 64 ]; then
  ok "seed names the creation by its genesis hash: $C"
else
  no "seed did not name a creation: $C"
  C=""
fi

# A daemon this gate did not start would answer every request below, and a
# stale binary answering them reads as a pass. The port must be ours.
if lsof -ti ":$PORT" > /dev/null 2>&1; then
  no "port $PORT is already in use — the round trip would test another process"
  C=""
fi

# The round trip is only meaningful over a creation that exists. Running it
# against a failed seed reports the same defect five more times and buries it.
if [ -z "$C" ]; then
  echo "SKIPPED: round trip — no creation to push"
elif haxe --cpp bin/valoricd --main sync.Valoricd --class-path kernel \
  --class-path . --resource ds/tokens.json@tokens > /dev/null 2>&1; then
  ok "valoricd compiles"

  bin/valoricd/Valoricd --listen "$PORT" --store "$SRV" > bin/sync/rt/srv.log 2>&1 &
  PID=$!
  # Wait for the listener rather than sleeping a guessed interval.
  for _ in $(seq 1 40); do
    grep -q "listening" bin/sync/rt/srv.log 2>/dev/null && break
    sleep 0.25
  done

  PUSH=$(haxe $CP --run sync.Client push --from "$SRC/$C/ledger" --to "http://127.0.0.1:$PORT" 2>&1 || true)
  case "$PUSH" in
    *"4 of 4 versions stored"*) ok "push sends the whole creation" ;;
    *) no "push did not store the creation: $PUSH" ;;
  esac

  # Idempotence: a second push computes an empty need set, so zero bytes move.
  BEFORE=$(cat "$SRV/$C/ledger/events.jsonl" "$SRV/$C/ledger/versions.jsonl" | shasum -a 256)
  AGAIN=$(haxe $CP --run sync.Client push --from "$SRC/$C/ledger" --to "http://127.0.0.1:$PORT" 2>&1 || true)
  AFTER=$(cat "$SRV/$C/ledger/events.jsonl" "$SRV/$C/ledger/versions.jsonl" | shasum -a 256)
  case "$AGAIN" in
    *"0 of 4 versions stored"*) ok "re-push sends nothing" ;;
    *) no "re-push sent versions the server already had: $AGAIN" ;;
  esac
  [ "$BEFORE" = "$AFTER" ] && ok "re-push changes zero server bytes" \
                           || no "re-push rewrote the server's ledger"

  # The live page is a fold of the pushed ledger — there is no second copy.
  CODE=$(curl -s -o bin/sync/rt/page.html -w "%{http_code}" "http://127.0.0.1:$PORT/c/$C")
  if [ "$CODE" = "200" ] && grep -q "data-valoric-creation=\"$C\"" bin/sync/rt/page.html \
     && grep -q "<!doctype html>" bin/sync/rt/page.html; then
    ok "the live URL serves the creation ($(wc -c < bin/sync/rt/page.html | tr -d ' ') bytes)"
  else
    no "the live URL did not serve the creation (status $CODE)"
  fi

  # A creation with no stored version is a 404 naming what was asked for.
  MISS=$(curl -s -w " [%{http_code}]" "http://127.0.0.1:$PORT/c/nosuch")
  [ "$MISS" = "creation nosuch not found [404]" ] \
    && ok "an unstored creation is an exact 404" \
    || no "unexpected 404 body: $MISS"

  # An unknown route names the closed set rather than guessing.
  ROUTES=$(curl -s -w "[%{http_code}]" "http://127.0.0.1:$PORT/nope")
  case "$ROUTES" in
    *"GET /c/<c>"*"[404]") ok "an unknown route names the closed set" ;;
    *) no "an unknown route did not name the set: $ROUTES" ;;
  esac

  # An advisory head naming a version the store lacks is refused, not written.
  BAD=$(curl -s -X POST --data \
    "{\"c\":\"$C\",\"head\":\"$(printf '0%.0s' $(seq 64))\",\"packs\":[]}" \
    "http://127.0.0.1:$PORT/v0/send")
  case "$BAD" in
    *"not stored"*) ok "an unstored head is refused, never written" ;;
    *) no "an unstored head was accepted: $BAD" ;;
  esac

  # A malformed record is answered with the parser's path-qualified refusal.
  MAL=$(curl -s -w "[%{http_code}]" -X POST --data '{"c":"x"}' "http://127.0.0.1:$PORT/v0/offer")
  case "$MAL" in
    *'offer: missing key "leaves"'*"[400]") ok "a malformed offer names the missing field" ;;
    *) no "a malformed offer was not refused by path: $MAL" ;;
  esac

  B1=$(curl -s "http://127.0.0.1:$PORT/v0/boundary")
  CLONE=$(haxe $CP --run sync.Client clone --c "$C" --from "http://127.0.0.1:$PORT" --into "$DST" 2>&1 || true)
  case "$CLONE" in
    *"4 versions into"*) ok "clone appends every version" ;;
    *) no "clone did not land the creation: $CLONE" ;;
  esac

  kill $PID 2>/dev/null || true
  wait $PID 2>/dev/null || true

  # Byte stability across two starts: the frontier is derived from the store,
  # so restarting the server cannot change what it reports.
  bin/valoricd/Valoricd --listen "$PORT" --store "$SRV" > bin/sync/rt/srv2.log 2>&1 &
  PID2=$!
  for _ in $(seq 1 40); do
    grep -q "listening" bin/sync/rt/srv2.log 2>/dev/null && break
    sleep 0.25
  done
  B2=$(curl -s "http://127.0.0.1:$PORT/v0/boundary")
  kill $PID2 2>/dev/null || true
  wait $PID2 2>/dev/null || true
  [ -n "$B1" ] && [ "$B1" = "$B2" ] && ok "the boundary is byte-stable across two starts" \
                                    || no "the boundary changed across a restart"

  # The whole point: a clone is its source, file by file.
  for f in events.jsonl versions.jsonl HEAD; do
    if cmp -s "$SRC/$C/ledger/$f" "$DST/$C/ledger/$f"; then
      ok "clone $f is byte-identical to source"
    else
      no "clone $f differs from source"
    fi
  done

  # The store holds ledgers and nothing else — no flat document beside them
  # for a reader to drift from.
  STRAY=$(find "$SRV" -maxdepth 2 -name '*.json' | head -5)
  [ -z "$STRAY" ] && ok "the store holds ledgers only, no document beside them" \
                  || no "a document sits beside the ledger: $STRAY"
else
  no "round trip — valoricd did not compile"
fi
echo

echo "--- the key leaks nowhere ---"
# The canary is the one the relay suite relays, read from the suite rather than
# retyped: two copies of a secret's name drift and the check silently stops
# looking for the right string.
CANARY=$(grep -o 'zz-relay-canary-[0-9a-z]*' sync/tests/TestGolem.hx | head -1)
if [ -z "$CANARY" ]; then
  no "the relay suite names no canary — the leak check has nothing to look for"
else
  GOLEM_KEY="$CANARY" haxe $CP --main sync.tests.TestGolem --interp > /dev/null 2>&1 \
    || no "the relay suite does not run with a key configured"
  # The served bundle is the byte a stranger reads, so it is compiled here
  # rather than trusted to have been left behind by another gate.
  haxe --resource ds/tokens.json@tokens \
       --resource kernel/tests/golden/counter.json@counter \
       --main ui.Main --js bin/canvas.js > /dev/null 2>&1 \
    || no "the ui does not compile to js — the served bundle cannot be checked"
  LEAKED=$(grep -rl "$CANARY" bin/sync bin/site bin/canvas.js tasks/session.log 2>/dev/null || true)
  if [ -z "$LEAKED" ]; then
    ok "the key appears in no stored ledger, gate artifact, served page or log line"
  else
    no "the key leaked into:"
    echo "$LEAKED"
  fi

  # The same grep must be able to find the key, or the leg above proves nothing.
  mkdir -p bin/sync/spike && printf '%s\n' "$CANARY" > bin/sync/spike/planted.js
  PLANTED=$(grep -rl "$CANARY" bin/sync bin/site bin/canvas.js tasks/session.log 2>/dev/null || true)
  [ -n "$PLANTED" ] && ok "an injected occurrence is found — the leak check is not vacuous" \
                    || no "an injected key was not found: the leak check cannot fail"
  rm -rf bin/sync/spike
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: public hosting — valoricd binds loopback only, with no TLS,"
echo "            domain, or account model behind it."
echo "NOT PROVEN: auth and accounts — any peer on loopback may push."
echo "NOT PROVEN: encryption at rest — the store is plain files."
echo "NOT PROVEN: multi-device CONCURRENT push — siblings are gated in"
echo "            sync.tests.TestStore sequentially; two writers at once are not."
echo "NOT PROVEN: payments."
echo "NOT PROVEN: a live provider call — every relay leg drives a recorded"
echo "            upstream. The Authorization header itself is written only by"
echo "            kernel.golem.Wires.live, which the kernel gate covers; this"
echo "            gate proves the key reaches that builder and nothing else."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
