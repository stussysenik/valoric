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

# D109: an archetype without a named source does not ship. The IR carries no
# provenance field and must not grow one, so the register is a sidecar and this
# is what makes it load-bearing rather than prose: a new document with no row
# fails here on the commit that adds it.
echo "--- every document names its provenance ---"
REG="kernel/corpus/PROVENANCE.md"
# The walk goes deeper than `tests.Parity.corpus()` reads, deliberately: the read
# descends exactly one level, so a document buried two levels down would be
# covered by no gate at all. Here it has no row and fails, which is the signal.
# `lang/` carries the served page's locale bundles, not documents — the same
# exclusion `tests.Parity.NONDOC` states (Q-sect-2).
DOCS=$(find kernel/corpus -name '*.json' -not -path 'kernel/corpus/lang/*' | sed 's|^kernel/corpus/||; s|\.json$||' | sort)
MISSING=""
for n in $DOCS; do
  grep -q "\`$n\`" "$REG" || MISSING="$MISSING $n"
done
if [ -z "$MISSING" ]; then
  echo "PASS: $(echo "$DOCS" | wc -w | tr -d ' ') documents, each with a row in $REG"
else
  echo "FAIL: no provenance row in $REG for:$MISSING"
  PASS=0
fi
echo

# A part of a page is not a router. `screen` is the one kind whose meaning is
# "this document chooses between routes", so a section carrying it is claiming
# to be a whole page and would weld a router inside a router.
echo "--- no section declares a router ---"
BAD=""
for f in kernel/corpus/sect/*.json; do
  grep -q '"k":"screen"' "$f" && BAD="$BAD $f"
done
if [ -z "$BAD" ]; then
  echo "PASS: $(ls kernel/corpus/sect/*.json | wc -l | tr -d ' ') sections, none declaring \"k\":\"screen\""
else
  echo "FAIL: a section declares a router (\"k\":\"screen\"):$BAD"
  PASS=0
fi
echo

# Black and white is the corpus, not a mode: every paint a section names must be
# an achromatic token, so a fresh page is a wireframe because the archetypes say
# so and colour arrives when a parameter is written (D127) — never by a toggle.
echo "--- no section names a chromatic role ---"
BAD=""
for f in kernel/corpus/sect/*.json; do
  for p in $(grep -oE '"(fg|bg|p)":"[^"]+"' "$f" | sed 's/.*:"//; s/"$//' | sort -u); do
    case "$p" in
      ink-*|paper-*) ;;
      *) BAD="$BAD $f:$p" ;;
    esac
  done
done
if [ -z "$BAD" ]; then
  echo "PASS: every paint in kernel/corpus/sect is ink-* or paper-*"
else
  echo "FAIL: a section names a chromatic role:$BAD"
  PASS=0
fi
echo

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
