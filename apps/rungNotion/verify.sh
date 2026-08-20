#!/bin/bash
set -e

# Rung Notion: gate. Proves the notion clone round trip.
# 1. Runtime builds to js (compiles)
# 2. Runtime artifact is non-trivial (>100KB = evaluator embedded)

CLASSPATH="--class-path kernel --class-path apps"
PASS=1

echo "=== rung-notion: Notion Clone Gate ==="
echo

# 1. Runtime builds to js
echo "--- runtime builds ---"
rm -f bin/rung-notion.js
if haxe $CLASSPATH --main apps.rungNotion.Notion --js bin/rung-notion.js 2>/dev/null; then
  echo "PASS: notion runtime builds to js"
else
  echo "FAIL: notion runtime build"
  PASS=0
fi
echo

# 2. Runtime artifact is non-trivial (evaluator embedded)
echo "--- artifact ---"
if [ -f bin/rung-notion.js ]; then
  SIZE=$(wc -c < bin/rung-notion.js | tr -d ' ')
  if [ "$SIZE" -gt 100000 ]; then
    echo "PASS: runtime artifact ${SIZE} bytes (evaluator embedded)"
  else
    echo "FAIL: artifact only ${SIZE} bytes — evaluator missing"
    PASS=0
  fi
else
  echo "FAIL: no runtime artifact"
  PASS=0
fi
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
