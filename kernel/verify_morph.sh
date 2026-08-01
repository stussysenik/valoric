#!/usr/bin/env bash
# The morph gate. A second generation reshapes a running app; the user's work
# survives by one rule, defined once. Offline, no network, no window.
set -u
cd "$(dirname "$0")/.." || exit 1

PASS=1
fail() { echo "FAIL: $1"; PASS=0; }

echo "--- survival policy ---"
if haxe -cp kernel --main tests.TestMorph --interp 2>&1; then
  echo "PASS: morph"
else
  fail "morph"
fi
echo

# The rule exists once. `Doc.morph` carried its own copy of it until 2026-07-30;
# two bodies is how the editor's structural move and a generated document drift
# apart on what survives. This does not police every conceivable carry path —
# it holds the two facts that regressed: one policy, and one delegating caller.
echo "--- one definition ---"
DEFS=$(grep -rn "function survive(" --include="*.hx" kernel ui sync 2>/dev/null | wc -l | tr -d ' ')
if [ "$DEFS" = "1" ]; then
  echo "PASS: survive() is defined once"
else
  fail "survive() is defined $DEFS times, expected 1"
fi

BODY=$(grep -A3 "function morph(rt: Rt, doc: App)" ui/Hist.hx 2>/dev/null)
if echo "$BODY" | grep -qE "Morph\.(morph|remount)" && ! echo "$BODY" | grep -q "Eval.init"; then
  echo "PASS: the editor's morph delegates rather than re-implements"
else
  fail "ui/Hist.hx morph carries a body of its own again"
fi
echo

# The editor's structural move and a generated document must carry state by the
# identical rule, so the editor's own laws are part of this gate.
echo "--- the editor reads the same rule ---"
# Not piped into tail: a pipeline's status is the last command's, so `| tail`
# would make this leg incapable of failing.
EDIT=$(haxe --resource ds/tokens.json@tokens \
            --resource kernel/tests/golden/counter.json@counter \
            --main ui.tests.TestEdit --interp 2>&1)
EDIT_RC=$?
echo "$EDIT" | tail -1
if [ "$EDIT_RC" -eq 0 ]; then
  echo "PASS: edit"
else
  fail "edit"
fi
echo

# A gate that cannot go red proves nothing. Shadow the policy with a mutated
# copy on an earlier classpath and require the suite to refuse it.
echo "--- falsification ---"
NEG=bin/morphneg/kernel/eval
mkdir -p "$NEG"

red() {
  local name="$1" sed_expr="$2"
  sed "$sed_expr" kernel/eval/Morph.hx > "$NEG/Morph.hx"
  if diff -q "$NEG/Morph.hx" kernel/eval/Morph.hx >/dev/null 2>&1; then
    fail "the $name mutation did not apply — the leg proves nothing"
    return
  fi
  if haxe -cp bin/morphneg -cp kernel --main tests.TestMorph --interp >/dev/null 2>&1; then
    fail "$name passed while mutated"
  else
    echo "PASS: $name goes red"
  fi
}

# Carry by id alone — the Nim prior art's presence-only rule, which our eqTy
# predicate corrects.
red "carry without a type check" 's/else if (Ir\.eqTy(old, c\.ty)) kept\.push(c\.id);/else if (true) kept.push(c.id);/'
# Stop reporting what the morph dropped.
red "silent survival record" 's/if (!here\.exists(c\.id)) c\.id\];/if (false) c.id];/'
# Carry state before the candidate has faced the gates.
red "state carried before the gate" 's/case PRefusal(r): SRefusal(r);/case PRefusal(r): SOk(was);/'

rm -rf bin/morphneg
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
  exit 0
fi
echo "GATES FAILED"
exit 1
