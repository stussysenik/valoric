#!/bin/bash
set -e

CLASSPATH="--class-path kernel"

echo "========================================"
echo " ir-core: Kernel Verification Gate"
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

# An illegal state must be rejected by the compiler, not by a test.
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
neg_test "NegId"
neg_test "NegFloat"
neg_test "NegVal"
neg_test "NegStep"
echo

run_test "ir types"      "tests.TestIr"
run_test "serialize"     "tests.TestSer"
run_test "parse"         "tests.TestParse"
run_test "repair"        "tests.TestRepair"
run_test "weld"          "tests.TestSect"
run_test "eval"          "tests.TestEval"
run_test "interactions"  "tests.TestAct"
run_test "todos"         "tests.TestTodos"
run_test "site"          "tests.TestSite"
run_test "runtime"       "tests.TestRuntime"

# The runtime page (D86) is a property of the build, not of the document: the
# same test runs again with the evaluator embedded, so both the static refusal
# and the live control are proven by one suite.
echo "--- runtime page ---"
if haxe $CLASSPATH --main kernel.eval.Web --js bin/kernel.js >/dev/null 2>&1 && \
   haxe $CLASSPATH --main tests.TestSite --interp --resource bin/kernel.js@kernelrt 2>&1; then
  echo "PASS: runtime page"
else
  echo "FAIL: runtime page"
  PASS=0
fi
echo

# The web seam is pure, so the page it renders is the same bytes under every
# compiler. The test prints its own length and checksum; the gate compares one
# target's line against the other's.
echo "--- web seam parity ---"
haxe $CLASSPATH --main tests.TestSite --interp 2>/dev/null | grep "^field page:" > bin/site_interp.txt
if haxe $CLASSPATH --main tests.TestSite --cpp bin/site_cpp >/dev/null 2>&1; then
  ./bin/site_cpp/TestSite | grep "^field page:" > bin/site_cpp.txt
  if diff -q bin/site_interp.txt bin/site_cpp.txt >/dev/null; then
    echo "PASS: the served page is the same bytes on cpp and interp"
    cat bin/site_interp.txt
  else
    echo "FAIL: the served page drifts between targets"
    diff bin/site_interp.txt bin/site_cpp.txt
    PASS=0
  fi
else
  echo "FAIL: tests.TestSite does not build on cpp"
  PASS=0
fi
echo

# Dual-target byte parity: serialization, every refusal rendering, and the
# scripted 20-step trace must be identical on C++ and JS, and equal the golden.
echo "--- dual-target parity ---"
GOLDEN="kernel/tests/golden/parity.txt"
if haxe $CLASSPATH --main tests.Parity --cpp bin/parity >/dev/null 2>&1; then
  ./bin/parity/Parity > bin/parity_cpp.txt
  if diff -q "$GOLDEN" bin/parity_cpp.txt >/dev/null; then
    echo "PASS: cpp matches the golden payload"
  else
    echo "FAIL: cpp drifts from $GOLDEN"
    diff "$GOLDEN" bin/parity_cpp.txt | head -10
    PASS=0
  fi
  if command -v node >/dev/null 2>&1; then
    haxe $CLASSPATH --main tests.Parity --js bin/parity.js >/dev/null 2>&1
    node bin/parity.js > bin/parity_js.txt
    if diff -q bin/parity_cpp.txt bin/parity_js.txt >/dev/null; then
      echo "PASS: js is byte-identical to cpp (serialize, refusals, 20-step trace)"
    else
      echo "FAIL: js drifts from cpp"
      diff bin/parity_cpp.txt bin/parity_js.txt | head -10
      PASS=0
    fi
  else
    echo "NOT PROVEN: js parity — node not available"
  fi
else
  echo "FAIL: cpp build of tests.Parity"
  PASS=0
fi
echo

echo "--- perf (native, gated) ---"
if haxe $CLASSPATH --main tests.Perf --cpp bin/perfk -D release >/dev/null 2>&1 && ./bin/perfk/Perf; then
  echo "PASS: perf"
else
  echo "FAIL: perf"
  PASS=0
fi
echo

# The bound is real: with 6ms injected into the timed pulse, this must fail.
echo "--- perf gate can fail ---"
if haxe $CLASSPATH --main tests.Perf --cpp bin/perfslow -D release -D slowpulse >/dev/null 2>&1; then
  if ./bin/perfslow/Perf 100 >/dev/null 2>&1; then
    echo "FAIL: a 6ms pulse passed the 5ms gate"
    PASS=0
  else
    echo "PASS: an injected 6ms pulse exits non-zero"
  fi
else
  echo "NOT PROVEN: slowpulse build unavailable"
fi
echo

echo "--- perf (js, gated) ---"
if command -v node >/dev/null 2>&1; then
  if haxe $CLASSPATH --main tests.Perf --js bin/perf.js >/dev/null 2>&1 && node bin/perf.js; then
    echo "PASS: js perf"
  else
    echo "FAIL: js perf"
    PASS=0
  fi
else
  echo "NOT PROVEN: js perf — node not available"
fi
echo

# Single write path: every mutation in the golem/repair seam goes through
# Ops.applyOp. No kernel code calls a Ledger function directly.
echo "--- single write path ---"
LEDGER=$(grep -rnE 'Ledger\.' kernel/ --include="*.hx" | grep -vE 'Test|\.ledger\.' | grep -v 'kernel/ledger/' || true)
if [ -z "$LEDGER" ]; then
  echo "PASS: no kernel code calls a Ledger function directly"
else
  echo "FAIL: a kernel module calls Ledger directly:"
  echo "$LEDGER"
  PASS=0
fi
# Repair.hx uses no Ledger function (the write path is Ops.applyOp through
# Ser/Parse, never a direct ledger call).
LEDGER=$(grep -cE 'Ledger\.' kernel/ir/Repair.hx || true)
if [ "$LEDGER" -eq 0 ]; then
  echo "PASS: Repair.hx calls no Ledger function"
else
  echo "FAIL: Repair.hx calls a Ledger function"
  PASS=0
fi
echo

# The App rebuild is one sanctioned shape: a module outside kernel/ir/ must
# rebuild through Ir.withRoot (or a sibling Ir constructor), never by
# enumerating App fields in a structInit literal — a defaulted field (App.clock,
# Cell.from) raises no compile error, so a forgotten field vanishes silently.
# The rebuild marker is a `v:` field read off another app's `.v`; a from-scratch
# construction spells `v: 0`, where every field is the intended value. Tests are
# excluded: fixtures construct documents from nothing by definition.
echo "--- no App literal is rebuilt by field enumeration outside kernel/ir/ ---"
APP_LIT=$(grep -rnE 'v:[[:space:]]*[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*\.v\b' kernel ui --include='*.hx' --exclude-dir=tests --exclude='Test*.hx' | grep -v 'kernel/ir/' || true)
if [ -z "$APP_LIT" ]; then
  echo "PASS: no App rebuild literal survives outside kernel/ir/ (construction lives in Ir)"
else
  echo "FAIL: an App rebuild literal survives outside kernel/ir/:"
  echo "$APP_LIT"
  PASS=0
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: behavior parity vs reference/ir-experiment — pinned at b42e915, but its"
echo "            irVersion 0.1 IR is a different, larger algebra (themes, screens, intents,"
echo "            derived state, floats, hex colours). Byte parity is not defined between the"
echo "            two schemas; only refusal-category parity is (see kernel NOTES.md N7)."
echo
echo "--- the kernel reads no clock ---"
# Measurement harnesses time by definition; kernel modules do not. The rule is
# every .hx under kernel/ that is not a test.
if grep -rnE '\b(Date|Timer|Sys\.time|getTime|setTimeout|setInterval|requestAnimationFrame)\b' kernel --include='*.hx' --exclude='Test*.hx' --exclude-dir=tests; then
  echo "FAIL: a kernel module reads a wall clock, a timer or a frame counter"
  PASS=0
else
  echo "PASS: no kernel module references a date, time or timer API"
fi
echo
echo "NOT PROVEN: full component vocabulary (4 node kinds, 8 lambdas, 2 slots only)"
# Closed 2026-07-30: golem/verify_golem.sh drives the seam with a live provider
# (scorecard 10/10 valid, 0 copied). What is still not proven is whether an
# accepted document is USEFUL. Closed 2026-08-01: Cell.from carries an Expr and
# XBin composes two XCells, so a derivation reads two sources. Fix.tip() is the
# archetype and tests.TestEval.tipCalculator drives it — one write to bill moves
# both derived cells and both slots. What remains open is authorship, not the
# algebra: no Fn or ActionData a user can press builds a new derivation, so a
# document computes only what the document already said (D73 residue).
echo "NOT PROVEN: a document authoring its own derivation — Cell.from computes"
echo "            (tests.TestEval.tipCalculator: bill 100 at rate 15 tips 15),"
echo "            but no ActionData writes a from, so derivations are authored"
echo "            upstream of the runtime and never by a press (D73 residue)"
echo "NOT PROVEN: the live provider — kernel/golem wires Cerebras and kernel/verify_golem.sh"
echo "            proves the seam against recorded transcripts. One real request is"
echo "            kernel/golem/run.sh, opt-in and outside verify.sh, so no gate has ever"
echo "            spoken to the provider. A client on the face's target is also unwritten:"
echo "            Wires.live is sys-only and answers js with a Net fault."
echo "NOT PROVEN: js pulse latency under a real browser event loop (node-gated: p99 0.482ms)"
echo "NOT PROVEN: exhaustiveness law under future enum growth (human review)"
echo "NOT PROVEN: structural sharing (snapshots copy their cell and slot maps)"
echo "NOT PROVEN: the emitted collection JS has never been executed. Emit.lam renders"
echo "            FProject, FSort and FFilter on every registered target (2026-08-01,"
echo "            Q27 residue closed, kernel/verify_emit.sh leg 15), but every assertion"
echo "            behind that is over source TEXT — and the comparator and the structural"
echo "            equality are the two things a text assertion covers least. A projection"
echo "            also cannot answer a field type's zero: the walk does not carry the"
echo "            operand's type at lam, so the access is a bare subscript. Total in"
echo "            practice, not proven. The eval half is closed —"
echo "            count, filter, sort and project all evaluate (tests.TestEval, TestIr,"
echo "            and the parity sort/project goldens). Project's element type is read"
echo "            from the source's element record, so an empty list keeps its type."
echo "            Every λ still yields int or list,"
echo "            so gate 2 refuses every edge carrying one and no slot ever reads a"
echo "            collection. The output-vs-slot check is non-vacuous and proven in"
echo "            tests.TestParse."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
