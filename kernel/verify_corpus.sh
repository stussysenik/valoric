#!/bin/bash
set -e

echo "========================================"
echo " corpus: Data Collection Corpus Gate"
echo "========================================"
echo

PASS=1
run_test() {
  local name="$1" main="$2"
  echo "--- $name ---"
  if haxe --class-path kernel --main "$main" --interp 2>&1; then
    echo "PASS: $name"
  else
    echo "FAIL: $name"
    PASS=0
  fi
  echo
}

run_test "corpus round-trip" "tests.TestCorpus"
run_test "todos application" "tests.TestTodos"
run_test "nav router" "tests.TestNav"

echo "--- collection perf (native, gated) ---"
if haxe --class-path kernel --main tests.PerfCollection -D release --cpp bin/perfcol >/dev/null 2>&1 && ./bin/perfcol/PerfCollection; then
  echo "PASS: collection perf"
else
  echo "FAIL: collection perf"
  PASS=0
fi

echo
if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
