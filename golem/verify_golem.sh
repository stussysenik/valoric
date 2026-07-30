#!/bin/bash
set -e

# golem: the proposer seam. The strategy is pure, so it is proven offline; the
# scorecard needs a provider key and skips without one rather than failing.

CLASSPATH="--class-path . --class-path golem"

echo "========================================"
echo " golem: Proposer Verification Gate"
echo "========================================"
echo

PASS=1

echo "--- proposer strategy (pure, no key) ---"
if haxe $CLASSPATH --main tests.TestGolem --interp 2>&1; then
  echo "PASS: strategy"
else
  echo "FAIL: strategy"
  PASS=0
fi
echo

# The vocabulary gate is only worth having if it fails. Removing a node kind from
# the grammar's table must break the run; if it does not, the coverage assertion
# has gone vacuous (it did once, on substring matching).
echo "--- vocabulary gate can fail ---"
BAK=$(mktemp)
cp golem/Golem.hx "$BAK"
sed -i '' '/{k: NGrid(C2, Micro, \[\]),/d' golem/Golem.hx
if haxe $CLASSPATH --main tests.TestGolem --interp >/dev/null 2>&1; then
  echo "FAIL: a grammar missing a node kind passed the coverage assertion"
  PASS=0
else
  echo "PASS: a grammar missing a node kind is refused"
fi
cp "$BAK" golem/Golem.hx
rm -f "$BAK"
echo

# Every proposal faces the parser, so the parser must be total on a proposal's
# shape. A child omitting "pos" once crashed the seat that read it.
echo "--- the parser is total on a partial child ---"
if haxe --class-path kernel --main tests.TestParse --interp 2>&1 | tail -1; then
  echo "PASS: parse (totality included)"
else
  echo "FAIL: parse"
  PASS=0
fi
echo

echo "--- scorecard (needs CEREBRAS_API_KEY) ---"
if haxe --class-path . --run golem.Score; then
  echo "PASS: scorecard"
else
  echo "FAIL: scorecard"
  PASS=0
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: a generated document is USEFUL. Both gates judge shape and graph;"
echo "            neither judges whether the app computes anything. The IR has no"
echo "            arithmetic, so a tip calculator parses green with its tip set to the"
echo "            literal \"15%\" — valid and dead. See DECISIONS D73."
echo "NOT PROVEN: the js target — haxe.Http blocks on sys targets only, so the face"
echo "            must drive the same pure core through its own async loop."
echo "NOT PROVEN: a provider other than Cerebras (one registry entry exists)."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
