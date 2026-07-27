#!/bin/sh
# Overnight factory runner. One headless process per unit — fresh context every
# time, disk is the only memory. Contract in tasks/loop.md.
#
#   MODEL=sonnet UNITS=60 MAX_USD=4 tasks/night.sh
#
# Stops on: blocked state, two consecutive units that produce no commit,
# a non-zero exit twice in a row, three units killed at the MAX_MIN wall,
# or UNITS reached.

set -u
cd "$(dirname "$0")/.." || exit 1

MODEL="${MODEL:-opus}"
MAX_USD="${MAX_USD:-8}"   # per-unit ceiling; API billing only, ignored on subscription
UNITS="${UNITS:-40}"
MAX_MIN="${MAX_MIN:-25}"  # per-unit wall clock; the runner's only clock of its own
LOG="tasks/night.out"

PROMPT='Read tasks/loop.md first and follow it exactly. Do ONE unit of work from tasks/state.json .next, honouring wave order and the blocked flag. Record it (state.json, session.log, todo.md), commit it on the current branch with a one-line conventional message, then stop. Do not start a second unit. Do not push, merge, or switch branches.'

branch=$(git rev-parse --abbrev-ref HEAD)
case "$branch" in
  night/*) ;;
  *) echo "refusing to run on '$branch' — cut a night/YYYY-MM-DD branch first" >&2; exit 1 ;;
esac

command -v claude >/dev/null || { echo "claude CLI not on PATH" >&2; exit 1; }
command -v jq     >/dev/null || { echo "jq not on PATH" >&2; exit 1; }

echo "night run: branch=$branch model=$MODEL units=$UNITS budget=\$$MAX_USD/unit" | tee -a "$LOG"
echo "permissions are skipped for this run — the loop can run any command in this repo" | tee -a "$LOG"

idle=0
fail=0
stall=0
i=0

while [ "$i" -lt "$UNITS" ]; do
  i=$((i + 1))

  if [ "$(jq -r '.blocked' tasks/state.json)" = "true" ]; then
    echo "stop: state.json blocked — $(jq -r '.blocked_reason // "no reason recorded"' tasks/state.json)" | tee -a "$LOG"
    break
  fi

  before=$(git rev-parse HEAD)
  echo "--- unit $i/$UNITS $(date '+%Y-%m-%dT%H:%M%z') @ $before" | tee -a "$LOG"

  # The unit runs in the background so the runner keeps a clock. Without one, a
  # unit parked on API backoff is indistinguishable from a unit doing the work —
  # 2026-07-27 lost eight hours inside one process this way. Context lives on
  # disk, so a killed unit costs only its own turn.
  claude -p "$PROMPT" \
    --model "$MODEL" \
    --max-budget-usd "$MAX_USD" \
    --dangerously-skip-permissions \
    >> "$LOG" 2>&1 &
  unit=$!

  waited=0
  killed=0
  while kill -0 "$unit" 2>/dev/null; do
    if [ "$waited" -ge $((MAX_MIN * 60)) ]; then
      pkill -P "$unit" 2>/dev/null
      kill "$unit" 2>/dev/null
      killed=1
      break
    fi
    sleep 10
    waited=$((waited + 10))
  done
  wait "$unit"
  status=$?

  after=$(git rev-parse HEAD)

  if [ "$killed" -eq 1 ]; then
    stall=$((stall + 1))
    echo "unit $i stalled past ${MAX_MIN}m — killed (consecutive stalls: $stall)" | tee -a "$LOG"
    [ -n "$(git status --porcelain)" ] && echo "  tree left dirty; the next unit finishes or reverts it" | tee -a "$LOG"
    [ "$stall" -ge 3 ] && { echo "stop: three stalled units — the wait is upstream, not in the work" | tee -a "$LOG"; break; }
    continue
  fi
  stall=0

  if [ "$status" -ne 0 ]; then
    fail=$((fail + 1))
    echo "unit $i exited $status (consecutive failures: $fail)" | tee -a "$LOG"
    [ "$fail" -ge 2 ] && { echo "stop: two consecutive failures" | tee -a "$LOG"; break; }
  else
    fail=0
  fi

  if [ "$before" = "$after" ]; then
    idle=$((idle + 1))
    echo "unit $i produced no commit (consecutive idle: $idle)" | tee -a "$LOG"
    [ "$idle" -ge 2 ] && { echo "stop: nothing left this loop can do" | tee -a "$LOG"; break; }
  else
    idle=0
    echo "unit $i committed $(git log -1 --format='%h %s')" | tee -a "$LOG"
  fi
done

echo "night run ended after $i units — $(git rev-list --count "$(git merge-base HEAD main)"..HEAD) commits on $branch" | tee -a "$LOG"
