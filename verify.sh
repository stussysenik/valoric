#!/bin/bash
set -e

echo "========================================"
echo " Valoric verify.sh — cumulative"
echo "========================================"
echo

PASS=1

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

# Canvas subsystem gate (wave 3)
if [ -f ui/verify_canvas.sh ]; then
  echo "=== Canvas Gate ==="
  (cd "$(dirname "$0")" && bash ui/verify_canvas.sh) || PASS=0
  echo
fi

echo "========================================"
if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED (waves 1-3)"
else
  echo "SOME GATES FAILED"
  exit 1
fi
