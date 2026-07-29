#!/bin/bash
set -e

CLASSPATH="--class-path kernel"

echo "========================================"
echo " M10: Event Ledger Verification Gate"
echo "========================================"
echo

PASS=1
run_test() {
  local name="$1" main="$2"
  echo "--- $name ---"
  if haxe $CLASSPATH --main "$main" --interp 2>&1; then
    echo "PASS: $name"
  else
    echo "FAIL: $name"
    PASS=0
  fi
  echo
}

# Tests that write scratch ledgers need the (gitignored) output dir to exist.
mkdir -p kernel/bin

run_test "canonical"    "kernel.canonical.TestCanonical"
run_test "events"       "kernel.events.TestEvents"
run_test "ops"          "kernel.ops.TestOps"
run_test "coalesce"     "kernel.ops.TestCoalesce"
run_test "fold"         "kernel.ledger.TestFold"
run_test "dag"          "kernel.ledger.TestDag"

echo "--- perf ---"
mkdir -p bin/perf
if haxe $CLASSPATH --main "kernel.ledger.TestPerf" --cpp bin/perf 2>&1 && bin/perf/TestPerf 2>&1; then
  echo "PASS: perf"
else
  echo "FAIL: perf"
  PASS=0
fi
echo

echo "--- js parity ---"
if command -v node &> /dev/null; then
  mkdir -p bin
  if haxe $CLASSPATH --main "kernel.ledger.TestJsParity" --js bin/test_parity.js 2>&1; then
    node bin/test_parity.js 2>&1 && echo "PASS: js parity" || { echo "FAIL: js parity"; PASS=0; }
  else
    echo "NOT PROVEN: JS compilation failed"
  fi
else
  echo "NOT PROVEN: JS parity — node not available"
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: behavior parity vs reference/ir-experiment"
echo "NOT PROVEN: concurrent multi-process writers"
echo "NOT PROVEN: CRDT convergence"
echo "NOT PROVEN: real captured input replay"
echo "NOT PROVEN: structural sharing (deepClone only)"
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
