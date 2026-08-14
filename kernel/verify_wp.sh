#!/bin/bash
# WordPress division gate. Subsystem only — never the root verify.sh, which
# launches Valoric.app. Run when the WP target or its test changes.
set -e

echo "========================================"
echo " wordpress: WordPress Division Gate"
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

run_test "wordpress theme emission" "tests.TestWp"

exit $PASS
