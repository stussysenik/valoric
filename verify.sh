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

# Canvas subsystem gate (wave 3)
if [ -f ui/verify_canvas.sh ]; then
  echo "=== Canvas Gate ==="
  (cd "$(dirname "$0")" && bash ui/verify_canvas.sh) || PASS=0
  echo
fi

# Sync subsystem gate (wave 5) — wire, store, HTTP surface
if [ -f sync/verify_ship.sh ]; then
  echo "=== Ship Gate ==="
  (cd "$(dirname "$0")" && bash sync/verify_ship.sh) || PASS=0
  echo
fi

# Mac subsystem gate (wave 4) — the shipped artifact
if [ -f mac/verify_mac.sh ]; then
  (cd "$(dirname "$0")" && bash mac/verify_mac.sh) || PASS=0
  echo
fi

echo "========================================"
if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED (waves 1-3)"
else
  echo "SOME GATES FAILED"
  exit 1
fi
