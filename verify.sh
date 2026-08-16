#!/bin/bash
set -e

echo "========================================"
echo " Valoric verify.sh — cumulative"
echo "========================================"
echo

PASS=1

# Repository shape — one language set, one place per category, short names.
# Runs first: a misfiled script is cheaper to find than a failing subsystem.
if [ -f tasks/verify_layout.sh ]; then
  (cd "$(dirname "$0")" && sh tasks/verify_layout.sh) || PASS=0
  echo
fi

# Record integrity — the README's derived regions against the records they
# read. A rundown that disagrees with state.json is a false report.
if [ -f tasks/Readme.hx ]; then
  echo "=== Rundown Gate ==="
  (cd "$(dirname "$0")" && haxe -cp tasks --run Readme --check) || PASS=0
  echo
fi

# Body lint — the four registers in DOCS/VALORIC.mdx, linted like code:
# register uniqueness, append-only records, authored numerals, roadmap words,
# link resolution, orphaned records, demo freshness and reachability, and the
# evidence fold (capability status derived from gate evidence, and the
# stale-scale shape the 2026-07-29 board bug left behind).
if [ -f DOCS/lint.sh ]; then
  echo "=== Body Lint ==="
  (cd "$(dirname "$0")" && sh DOCS/lint.sh) || PASS=0
  echo
fi

# Face subsystem gate
if [ -f ds/verify_ds.sh ]; then
  echo "=== Face Gate ==="
  (cd "$(dirname "$0")" && bash ds/verify_ds.sh) || PASS=0
  echo
fi

# Ledger subsystem gate
if [ -f kernel/verify_m10.sh ]; then
  echo "=== Ledger Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_m10.sh) || PASS=0
  echo
fi

# Kernel subsystem gate (wave 2)
if [ -f kernel/verify_ircore.sh ]; then
  echo "=== Kernel Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_ircore.sh) || PASS=0
  echo
fi

# Emit subsystem gate (wave 4)
if [ -f kernel/verify_emit.sh ]; then
  echo "=== Emit Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_emit.sh) || PASS=0
  echo
fi

# Data corpus gate (wave 4) — corpus documents round-trip and gate prints N/5
if [ -f kernel/verify_corpus.sh ]; then
  echo "=== Corpus Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_corpus.sh) || PASS=0
  echo
fi

# Scale subsystem gate (wave 4)
if [ -f kernel/verify_scale.sh ]; then
  echo "=== Scale Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_scale.sh) || PASS=0
  echo
fi

# Range subsystem gate (wave 4.5) — style algebra, modes, image/grid nodes
if [ -f kernel/verify_range.sh ]; then
  echo "=== Range Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_range.sh) || PASS=0
  echo
fi

# Golem subsystem gate — the proposer seam. Offline: every leg replays a
# recorded transcript, so this opens no socket and needs no key. The live
# provider is kernel/golem/run.sh, opt-in and deliberately not here.
# A missing gate fails rather than being skipped: the [ -f ] guard above is how
# the editor gate was nearly stranded silently when its file moved.
if [ -f kernel/verify_golem.sh ]; then
  echo "=== Golem Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_golem.sh) || PASS=0
  echo
else
  echo "FAIL: kernel/verify_golem.sh is missing — a gate cannot be skipped by absence"
  PASS=0
fi

# Morph subsystem gate — a second generation reshapes a running app and the
# user's work survives. One survival policy, and the editor's structural move
# reads the same one. Offline; no window.
if [ -f kernel/verify_morph.sh ]; then
  echo "=== Morph Gate ==="
  (cd "$(dirname "$0")" && bash kernel/verify_morph.sh) || PASS=0
  echo
else
  echo "FAIL: kernel/verify_morph.sh is missing — a gate cannot be skipped by absence"
  PASS=0
fi

# Template library gate — every template under templates/ parses gate-clean
# (G1 shape + G2 graph) through tasks/Templates.hx, the same gate a runtime
# mount applies. The indexer drops and names any refusal, exiting non-zero, so
# a broken template cannot ship silently. Mandatory: a missing indexer fails
# rather than being skipped, the same rule as the golem/morph gates above.
if [ -f tasks/Templates.hx ]; then
  echo "=== Template Gate ==="
  (cd "$(dirname "$0")" && haxe -cp tasks -cp kernel --run Templates) || PASS=0
  echo
else
  echo "FAIL: tasks/Templates.hx is missing — a gate cannot be skipped by absence"
  PASS=0
fi

# Canvas subsystem gate (wave 3)
if [ -f ui/verify_canvas.sh ]; then
  echo "=== Canvas Gate ==="
  (cd "$(dirname "$0")" && bash ui/verify_canvas.sh) || PASS=0
  echo
fi

# Editor subsystem gate (wave 4) — selection, fractional index, inspector
# edits, gesture undo, corpus event path, morph law, and the golem seam.
if [ -f ui/verify_editor.sh ]; then
  echo "=== Editor Gate ==="
  (cd "$(dirname "$0")" && bash ui/verify_editor.sh) || PASS=0
  echo
fi

# Sync subsystem gate (wave 5) — wire, store, HTTP surface
if [ -f sync/verify_ship.sh ]; then
  echo "=== Ship Gate ==="
  (cd "$(dirname "$0")" && bash sync/verify_ship.sh) || PASS=0
  echo
fi

# Generate gate (act zero) — taped generate seam, no live LLM call
echo "=== Generate Gate ==="
(cd "$(dirname "$0")" && haxe --class-path kernel --class-path . --main sync.tests.TestGenerate --interp 2>&1 | tail -3) || PASS=0
echo

# Mac subsystem gate (wave 4) — the shipped artifact
if [ -f mac/verify_mac.sh ]; then
  (cd "$(dirname "$0")" && bash mac/verify_mac.sh) || PASS=0
  echo
fi

echo "========================================"
if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
