#!/bin/bash
set -e

CLASSPATH="--class-path kernel"
# The picker stands in ui/ and reads the token pack for the rest of its session
# state, so the surface's test needs the resource the workbench is built with.
RES="--resource ds/tokens.json@tokens"
GOLDEN="kernel/tests/golden/emit"
A="bin/emit/a"
B="bin/emit/b"
# The module that holds the registry array, and the throwaway classpath the
# mutation leg builds a doctored copy of it on.
REG="kernel/emit/Registry.hx"
SHADOW="bin/emit/cp"

echo "========================================"
echo " emit: Target Registry Gate"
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

stack_test() {
  echo "--- stack picker ---"
  if haxe $RES $CLASSPATH --main ui.tests.TestStack --interp 2>&1; then
    echo "PASS: stack picker"
  else
    echo "FAIL: stack picker"
    PASS=0
  fi
  echo
}

run_test "target registry" "tests.TestTarget"
run_test "walk"            "tests.TestEmit"
run_test "react"           "tests.TestReact"
run_test "next"            "tests.TestNext"
run_test "svelte"          "tests.TestSvelte"
run_test "vue"             "tests.TestVue"
stack_test

# The property that separates a compiler from a code generator: a target that
# does not render one constructor cannot be built. tests.neg.NegTarget is Stub
# minus `each` and nothing else, so the compiler names the one missing method.
echo "--- exhaustiveness ---"
if haxe $CLASSPATH --main tests.neg.NegTarget --interp >/dev/null 2>&1; then
  echo "FAIL: a target missing one rendering compiled"
  PASS=0
else
  echo "PASS: a target missing one rendering is refused by the type checker"
  haxe $CLASSPATH --main tests.neg.NegTarget --interp 2>&1 | head -1
fi
echo

# A derived cell holding a filter, a sort or a projection is the most ordinary
# document a customer writes, and each of the three used to reach a throw one
# layer above Ir.apply. The branch that renders a filter is stripped on a COPY of
# the walk and the emission must then throw: the claim is that the rendering is
# load-bearing, and a claim with no red is unfalsifiable. The tracked file is
# never written, the same way the registry leg proves its own claim.
echo "--- a collection cell reaches no throw ---"
LAM="bin/emit/lam"
rm -rf "$LAM"
mkdir -p "$LAM/kernel/emit"
perl -0pe 's/      case XFn\(FFilter\(p\), of\): keep\(p, expr\(of, t\), expr\(p\.to, t\)\);\n//' \
  kernel/emit/Emit.hx > "$LAM/kernel/emit/Emit.hx"
if diff -q kernel/emit/Emit.hx "$LAM/kernel/emit/Emit.hx" >/dev/null 2>&1; then
  echo "FAIL: the filter rendering was not found in kernel/emit/Emit.hx"
  PASS=0
elif haxe --class-path "$LAM" $CLASSPATH --main tests.TestEmit --interp >/dev/null 2>&1; then
  echo "FAIL: the walk emitted a filter with its rendering removed"
  PASS=0
else
  echo "PASS: removing the filter rendering makes the walk throw"
fi
echo

# Every document through every registered target, against bytes on disk. The
# document set and the target list both live in tests.Emitted's registry read,
# so a new target grows this comparison without a line changing here.
echo "--- goldens ---"
rm -rf "$A" "$B"
mkdir -p "$A" "$B"
if haxe -cp kernel --run tests.Emitted "$A" >/dev/null 2>&1; then
  if diff -r "$GOLDEN" "$A" >/dev/null 2>&1; then
    echo "PASS: every document emits the bytes $GOLDEN holds ($(ls "$A" | wc -l | tr -d ' ') projects, $(find "$A" -type f | wc -l | tr -d ' ') files)"
  else
    echo "FAIL: an emitted unit drifts from $GOLDEN"
    diff -r "$GOLDEN" "$A" | head -20
    PASS=0
  fi
else
  echo "FAIL: emission threw"
  haxe -cp kernel --run tests.Emitted "$A" 2>&1 | tail -5
  PASS=0
fi
echo

# Byte stability is a property of the output, so it cannot be proven inside the
# process that produced it: a record literal or a style object written from a
# Map's keys passes once and differs on a run with a different hash order.
echo "--- byte stability ---"
if haxe -cp kernel --run tests.Emitted "$B" >/dev/null 2>&1 && diff -r "$A" "$B" >/dev/null 2>&1; then
  echo "PASS: a second process emits the same bytes"
else
  echo "FAIL: emission is not stable across processes"
  diff -r "$A" "$B" | head -20
  PASS=0
fi
echo

# The walk holds the interface, never a switch over which target it is. The
# names are read from the registry, so this stays true of a target added later.
echo "--- the walk names no target ---"
for n in $(haxe -cp kernel --run tests.Emitted names); do
  if grep -qi "$n" kernel/emit/Emit.hx; then
    echo "FAIL: kernel/emit/Emit.hx names the target '$n'"
    grep -ni "$n" kernel/emit/Emit.hx | head -3
    PASS=0
  else
    echo "PASS: the walk does not name '$n'"
  fi
done
echo

# A project target places a unit; it does not render one. Every element and
# action it answers is forwarded, so any of these strings standing in the file
# is a rendering that now exists twice and can be fixed in one copy only.
echo "--- no rendering is written twice ---"
DUP=0
for s in '<div' '<span' '<button' '<input' '<img' 'useState' 'onClick' '.map('; do
  if grep -qF -- "$s" kernel/emit/targets/Next.hx; then
    echo "FAIL: kernel/emit/targets/Next.hx writes React's '$s'"
    DUP=1
    PASS=0
  fi
done
if [ "$DUP" -eq 0 ]; then
  echo "PASS: the project target holds no element or action rendering"
fi
echo

# The served page is a registry entry too, so the tree holds one walk and not
# two. A node traversal needs three things a document read does not: the layout
# declaration it writes, the paint it reads off the style, and the id it scopes a
# repeated row by. None of the three may stand in the envelope.
echo "--- the served page holds no second walk ---"
WALK=0
for s in 'flex-direction' 'cssOf' 'scopeId'; do
  if grep -qF -- "$s" kernel/eval/Site.hx; then
    echo "FAIL: kernel/eval/Site.hx walks nodes itself — it writes '$s'"
    grep -nF -- "$s" kernel/eval/Site.hx | head -3
    WALK=1
    PASS=0
  fi
done
if [ "$WALK" -eq 0 ]; then
  echo "PASS: the envelope holds no node traversal; Emit.app renders the body"
fi
echo

# A stack is a registry entry, never a code change in ui/. Dropping the last
# entry must drop exactly that option with the surface file byte-unchanged —
# proven against a mutated COPY of the registry module on a classpath searched
# before kernel/, so the tracked file is never written. A gate that edits a
# tracked file is repo-global the same way `git stash` is: no trap makes it safe
# against a concurrent session, and this leg once left Target.hx on disk missing
# a registry row when the trap lost that race.
echo "--- removing a target removes its option ---"
LAST=$(haxe -cp kernel --run tests.Emitted names | tail -1)
CAP=$(echo "$LAST" | awk '{print toupper(substr($0,1,1)) substr($0,2)}')
SUM=$(shasum ui/Shell.hx | cut -d' ' -f1)
rm -rf "$SHADOW"
mkdir -p "$SHADOW/kernel/emit"
perl -0pe "s/,\n  new kernel\\.emit\\.targets\\.$CAP\\(\\)//" "$REG" > "$SHADOW/$REG"
CUT=$(haxe $RES --class-path "$SHADOW" $CLASSPATH --main ui.tests.TestStack --interp 2>&1 | grep '^stacks:' || true)
if [ -z "$CUT" ]; then
  echo "FAIL: with '$LAST' dropped the picker printed no option list at all"
  PASS=0
elif echo "$CUT" | grep -qw -- "$LAST"; then
  echo "FAIL: the picker still offers '$LAST' after the registry dropped it"
  PASS=0
elif [ "$(shasum ui/Shell.hx | cut -d' ' -f1)" != "$SUM" ]; then
  echo "FAIL: ui/Shell.hx changed to drop the '$LAST' option"
  PASS=0
else
  echo "PASS: dropping '$LAST' leaves ($CUT) with ui/Shell.hx byte-unchanged"
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: the emitted app runs in a browser — the toolchain to do so is not"
echo "            in the tree and admitting one is a decision, not a commit (Q-emit-1)."
echo "            'the emitted React app runs' is an owner review verdict, never a gate."
echo "NOT PROVEN: arithmetic past 2^31 — Ir.clamp saturates and JS carries doubles, so"
echo "            a sum past the int bounds differs. Named divergence, not an oversight."
echo "NOT PROVEN: an emitted component's paint outside Valoric — the style object holds"
echo "            var() token references and no target writes the sheet. Site.css is the"
echo "            one derivation and it needs the token pack, which no target is handed."
echo "            The 'html' entry answers this for itself from Site's own envelope; a"
echo "            component target still needs the sheet placed beside it by its owner."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
