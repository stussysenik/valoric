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
[ $found -eq 0 ] && echo '  (nothing — pre-birth)'
if [ -x verify.sh ]; then ./verify.sh; else echo '  gates: NOT PROVEN — no verify.sh yet (repo birth pending)'; fi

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
for wave in 'valoric-ds m10-event-ledger' 'ir-core' 'm11-canvas-projection' 'm12-direct-edit m13-scale-ir' 'm14-sync-deploy'; do
  line=''
  for c in $wave; do
    [ -d "openspec/changes/$c" ] && line="$line ∥ $c [$(progress "openspec/changes/$c")]"
  done
  [ -n "$line" ] && echo "  wave $i:${line# ∥}"
  i=$((i+1))
done
echo '━━ OPEN GATES (block everything) ━━'
echo '  1. D1 kernel language — contested (rec: Haxe everywhere 0.75, 2026-07-26)'
echo '  2. ir-experiment reference — unpinned (clone from github.com/stussysenik/ir-experiment; SSH key required)'
echo '  3. Repo birth — no first commit yet; verify.sh not seeded'
