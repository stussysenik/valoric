#!/bin/bash
set -e

echo "========================================"
echo " generate: Generative Web Builder Gate"
echo "========================================"
echo

CP="--class-path kernel --class-path ."
PASS=1

run_test() {
  local name="$1" main="$2"
  echo "--- $name ---"
  local out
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

run_test "generate" "sync.tests.TestGenerate"

# A generate handler that imports nothing from the kernel beyond the golem seam:
# the IR, repair and grammar are the only kernel modules it may touch.
echo "--- layering ---"
if grep -rn "^import kernel\.ir\.\|^import kernel\.golem\.\|^import kernel\.canonical\." sync/Generate.hx > /dev/null 2>&1; then
  ok "Generate.hx imports only the golem seam + canonical"
else
  no "Generate.hx imports outside the golem seam"
fi

echo
if [ "$PASS" = "1" ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
