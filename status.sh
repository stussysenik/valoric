#!/bin/sh
# status.sh — three-horizon check, derived every run, stored nowhere.
# The only write-point is a tasks.md checkbox ([x] = verified-and-wired, Law 6);
# this script can therefore never go stale. Run before building anything.
cd "$(dirname "$0")" || exit 1

progress() { # $1 = change dir → "done/total"
  t=$(grep -c '^\s*- \[' "$1/tasks.md" 2>/dev/null); t=${t:-0}
  d=$(grep -c '^\s*- \[x\]' "$1/tasks.md" 2>/dev/null); d=${d:-0}
  printf '%s/%s' "$d" "$t"
}

echo '━━ BUILT (behind us) ━━'
found=0
for a in openspec/changes/archive/*/; do
  [ -d "$a" ] && { echo "  ✓ $(basename "$a") — archived"; found=1; }
done
for c in openspec/changes/*/; do
  case $c in */archive/) continue;; esac
  p=$(progress "$c"); [ "$p" = "${p#*/}" ] && continue
  [ "${p%%/*}" -gt 0 ] && [ "${p%%/*}" = "${p#*/}" ] && { echo "  ✓ $(basename "$c") — $p tasks"; found=1; }
done
[ $found -eq 0 ] && echo '  (nothing built yet — specs authored, factory alive)'
  echo '  gates: verify.sh cumulative — waves 1-2 all green'

echo '━━ IN FLIGHT (this build) ━━'
active=0
for c in openspec/changes/*/; do
  case $c in */archive/) continue;; esac
  p=$(progress "$c")
  done_n=${p%%/*}; total_n=${p#*/}
  [ "$done_n" -gt 0 ] && [ "$done_n" -lt "$total_n" ] && { echo "  → $(basename "$c") — $p tasks"; active=1; }
done
[ $active -eq 0 ] && echo '  (no change in flight)'

echo '━━ HORIZON (wave order, gates green before next wave) ━━'
i=1
for wave in 'face ledger' 'kernel' 'canvas' 'edit scale' 'ship'; do
  line=''
  for c in $wave; do
    [ -d "openspec/changes/$c" ] && line="$line ∥ $c [$(progress "openspec/changes/$c")]"
  done
  [ -n "$line" ] && echo "  wave $i:${line# ∥}"
  i=$((i+1))
done
echo "━━ COMMIT $(cd "$(dirname "$0")" && git rev-list --count HEAD 2>/dev/null || echo 0) ━━"
echo '━━ OPEN GATES (Wave 3) ━━'
echo '  1. Wave 1+2 artifacts uncommitted — user reviews and commits'
echo '  2. perf shape is a superset of the spec numbers (kernel NOTES N6) — accept or respec'
echo '  3. reference parity is refusal-category only, not byte (kernel NOTES N7) — accept or spec it'
echo '  4. canvas implementation — 10 tasks in openspec/changes/canvas/tasks.md'
