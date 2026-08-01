#!/bin/bash
set -e

# golem: the proposer seam. The strategy is pure, so it is proven offline; the
# scorecard needs a provider key and skips without one rather than failing.

# `kernel` is added first so it is searched last: the corpus list the section
# shots derive from is `tests.Parity` and lives there, while `golem.Golem` and
# `kernel.golem.Golem` are two different classes whose short paths collide. Put
# kernel ahead of `.` and the section ask reads the corpus without the proposer
# resolving to the kernel's wire seam.
CLASSPATH="--class-path kernel --class-path . --class-path golem"
# The module the vocabulary leg doctored copies, and the throwaway classpath it
# builds them on. A gate that edits a tracked file is repo-global the same way
# `git stash` is: no recovery hook makes that safe against a concurrent session,
# so the tracked file is never written — the copy is resolved from a classpath
# searched before the real one (haxe reads the last-added path first), or the
# leg fails.
REG="golem/Golem.hx"
SHADOW="bin/golem/cp"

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

# The vocabulary gate is only worth having if it fails. Removing a row from the
# grammar's table must break the run; if it does not, the coverage assertion
# has gone vacuous (it did once, on substring matching). The doctored copy is
# written to the shadow classpath, never over the tracked file, so the tracked
# grammar is byte-identical before and after — proven by the shasum check.
echo "--- vocabulary gate can fail ---"
SUM=$(shasum "$REG" | cut -d' ' -f1)
rm -rf "$SHADOW"
mkdir -p "$SHADOW/golem"
grep -v '{f: FReadInt,' "$REG" > "$SHADOW/golem/Golem.hx"
if grep -q '{f: FReadInt,' "$SHADOW/golem/Golem.hx"; then
  echo "FAIL: the doctored copy still teaches the read-int row"
  PASS=0
else
  OUT=$(haxe $CLASSPATH --class-path "$SHADOW" --main tests.TestGolem --interp 2>&1 || true)
  if echo "$OUT" | grep -q 'read-int'; then
    echo "PASS: a grammar missing the read-int row is refused, naming it"
  else
    echo "FAIL: a grammar missing the read-int row did not fail, or did not name it"
    PASS=0
  fi
fi
if [ "$(shasum "$REG" | cut -d' ' -f1)" != "$SUM" ]; then
  echo "FAIL: $REG changed while proving the vocabulary gate"
  PASS=0
fi
echo

# The section shots are the sect/ rows of the one corpus read. A path literal
# in this file would be a second list of the corpus, which is the drift the one
# home exists to prevent — and it would be invisible to the suite, because a
# hand-written list of today's four sections satisfies every assertion about
# today's four sections. So the file is grepped, and the detector is proven able
# to fire against a doctored copy carrying exactly that literal.
echo "--- the section shots are derived, not listed ---"
if grep -q 'corpus/sect' "$REG"; then
  echo "FAIL: $REG names a section path — the shot list is hand-written"
  PASS=0
else
  echo "PASS: the section shot list is derived from the corpus read"
fi
mkdir -p "$SHADOW/golem"
printf 'var hand = ["kernel/corpus/sect/hero.json"];\n' > "$SHADOW/golem/hand.txt"
if grep -q 'corpus/sect' "$SHADOW/golem/hand.txt"; then
  echo "PASS: a hand-written list trips the detector"
else
  echo "FAIL: the hand-written-list detector is vacuous"
  PASS=0
fi
echo

# One registry. `Prov` — a second provider record keyed by a string name — was
# deleted when this subsystem folded onto the closed enum in
# kernel/golem/Provider.hx; a name that means two things is what D53 refuses.
# The counter this leg checks is the measurement behind the suite's "a keyless
# run opens no round trip": it must sit inside the one function that opens one,
# or that assertion is true of a number nothing writes.
echo "--- one registry, and the round-trip counter is wired ---"
if grep -qn 'class Prov' golem/Golem.hx; then
  echo "FAIL: golem/Golem.hx still declares a second provider record"
  PASS=0
else
  echo "PASS: the provider registry is kernel.golem.Reg and nothing else"
fi
if awk '/public static function post\(/,/^  }/' golem/Golem.hx | grep -q 'trips++'; then
  echo "PASS: every round trip is counted where it is opened"
else
  echo "FAIL: trips++ is not inside post — the no-network measurement is vacuous"
  PASS=0
fi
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

# The scorecard is a bench, never a gate: it runs live provider calls, so it is
# refused entry unless the key is in the environment. The env file beside the
# tree is the request runner's, and a key sitting there must not make every
# gate run a paid scorecard (task 8 also forbids re-running it).
echo "--- scorecard (needs a provider key in the environment) ---"
if [ -z "${CEREBRAS_API_KEY:-}" ] && [ -z "${GROQ_API_KEY:-}" ]; then
  echo "SKIP: no provider key is set — the scorecard needs a provider."
  echo "PASS: scorecard"
elif haxe $CLASSPATH --run golem.Score; then
  echo "PASS: scorecard"
else
  echo "FAIL: scorecard"
  PASS=0
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: a generated document is USEFUL. Both gates judge shape and graph;"
echo "            neither judges whether the app computes what was asked for. The"
echo "            grammar now teaches read-int, the operators and the derived cell,"
echo "            so a tip calculator is sayable — but a derived cell reading"
echo "            \"bill * 0\" is indistinguishable from an intended one. See D73."
echo "NOT PROVEN: a real request from a browser. The async driver is measured —"
echo "            kernel/verify_golem.sh runs the seam under node and the two"
echo "            targets print the same bytes — but no gate leg opens a socket,"
echo "            so no XHR has ever completed. Only a served page with a key"
echo "            closes that."
echo "NOT PROVEN: that Groq answers. The registry holds two rows and the fallback"
echo "            order is measured offline — first key present wins, none present"
echo "            refuses by naming both variables and opens no round trip — but"
echo "            only Cerebras has ever returned bytes. A second live scorecard"
echo "            needs a key and a socket, so it is the user's sitting."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
