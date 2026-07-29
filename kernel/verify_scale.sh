#!/bin/bash
set -e

CLASSPATH="--class-path kernel"

echo "========================================"
echo " scale: Type and Token Verification Gate"
echo "========================================"
echo

PASS=1

neg_test() {
  local main="$1"
  if haxe $CLASSPATH --main "tests.neg.$main" --interp >/dev/null 2>&1; then
    echo "FAIL: tests.neg.$main compiled — the illegal state is representable"
    PASS=0
  else
    echo "PASS: tests.neg.$main refused by the type checker"
  fi
}

echo "--- negative compile ---"
neg_test "NegScaleInt"
neg_test "NegScaleHex"
neg_test "NegScaleNull"
neg_test "NegScaleArith"
echo

echo "--- scale rules ---"
if haxe $CLASSPATH --main tests.TestScale --interp 2>&1; then
  echo "PASS: scale"
else
  echo "FAIL: scale"
  PASS=0
fi
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
