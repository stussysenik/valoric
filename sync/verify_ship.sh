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

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: the round trip — ship tasks 5-8 own renderPage, valoricd,"
echo "            the client, and the push/clone byte-compare. This gate proves"
echo "            the wire, the store and the HTTP surface in isolation only."
echo "NOT PROVEN: public hosting, auth/accounts, encryption at rest,"
echo "            multi-device concurrent push, payments."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
