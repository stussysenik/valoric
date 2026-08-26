#!/bin/bash
# ralph.sh — the shell-level goal loop (OpenCode's Ralph Wiggum equivalent).
#
# Repeatedly feeds the ACTIVE goal in .opencode/GOALS.md to `opencode run`,
# one fresh session per iteration, until the completion promise is met:
# every success-criteria box in GOALS.md checked. The agent does one verified
# slice per iteration and commits it (DOCS/GIT-PROTOCOL.md); this script only
# counts iterations and recognizes the promise.
#
# Assumes exclusive access to the tree (the settle law, CLAUDE.md §16).
# Env: RALPH_MAX (iterations, default 6), RALPH_MODEL (optional model override),
#      RALPH_STOP_AT (HH:MM — hard stop by wall clock, e.g. 07:00).
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"
GOALS="$ROOT/.opencode/GOALS.md"
MAX="${RALPH_MAX:-6}"
STOP_AT="${RALPH_STOP_AT:-}"
MODEL_ARGS=""
[ -n "${RALPH_MODEL:-}" ] && MODEL_ARGS="--model $RALPH_MODEL"

stop_now() {
  [ -n "$STOP_AT" ] || return 1
  [ "$(date +%H%M)" -ge "$(echo "$STOP_AT" | tr -d :)" ] && return 0
  return 1
}

[ -f "$GOALS" ] || { echo "ralph: no $GOALS"; exit 1; }

PROMPT="Work the ACTIVE long-horizon goal in .opencode/GOALS.md. Read it first, then CLAUDE.md. Do exactly the goal's 'next action' — one verified slice, nothing more. Then: (1) check off a success criterion ONLY after really running the gate that proves it, (2) rewrite 'next action' to the single next concrete step toward the nearest open criterion, (3) append one dated line to ## LOG, (4) commit the finished slice per DOCS/GIT-PROTOCOL.md. If every criterion is checked and verified, reply with exactly: GOAL COMPLETE"

for i in $(seq 1 "$MAX"); do
  if stop_now; then
    echo "ralph: stop time $STOP_AT reached after $((i-1)) iterations"
    exit 0
  fi
  OPEN=$(grep -c '^[[:space:]]*- \[ \]' "$GOALS")
  if [ "$OPEN" -eq 0 ]; then
    echo "ralph: completion promise met after $((i-1)) iterations"
    exit 0
  fi
  echo "ralph: iteration $i/$MAX — $OPEN open criteria"
  OUT=$(opencode run --auto $MODEL_ARGS "$PROMPT" 2>&1)
  RC=$?
  printf '%s\n' "$OUT" | tail -5
  if [ $RC -ne 0 ]; then
    echo "ralph: opencode exited $RC at iteration $i"
    exit $RC
  fi
  if printf '%s' "$OUT" | grep -q 'GOAL COMPLETE'; then
    echo "ralph: completion promise printed at iteration $i"
    exit 0
  fi
done

echo "ralph: iteration cap ($MAX) reached with open criteria standing"
exit 1
