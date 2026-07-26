#!/bin/sh
# dispatcher.sh — reads state.json, determines next task, prints agent prompt
# Usage: bash tasks/dispatcher.sh
# Output: writes state.json, prints prompt for the next student session

cd "$(dirname "$0")/.." || exit 1
STATE_FILE="tasks/state.json"

if [ ! -f "$STATE_FILE" ]; then
  echo '{"wave":0,"change":null,"task":null,"gates":{},"blocked":false,"blocked_reason":"no state file","archived":[]}' > "$STATE_FILE"
fi

# Wave order: (valoric-ds ∥ m10-event-ledger) → ir-core → m11 → (m12 ∥ m13) → m14
WAVES='[["valoric-ds","m10-event-ledger"],["ir-core"],["m11-canvas-projection"],["m12-direct-edit","m13-scale-ir"],["m14-sync-deploy"]]'

CURRENT=$(python3 -c "
import json, sys
s = json.load(open('$STATE_FILE'))
print(json.dumps(s))
")

WAVE=$(echo "$CURRENT" | python3 -c "import json,sys; print(json.load(sys.stdin)['wave'])")
BLOCKED=$(echo "$CURRENT" | python3 -c "import json,sys; print(json.load(sys.stdin)['blocked'])")

if [ "$BLOCKED" = "True" ]; then
  echo "⚠  BLOCKED — see state.json blocked_reason"
  exit 1
fi

# Print what the next agent needs
echo "━━ DISCIPATCHER REPORT ━━"
echo "Wave: $WAVE"
echo "Changes: $(echo "$WAVES" | python3 -c "import json,sys; w=json.load(sys.stdin); print(' '.join(w[$WAVE]))" 2>/dev/null || echo 'all done')"
echo "State: $(echo "$CURRENT" | python3 -c "import json,sys; s=json.load(sys.stdin); print(f\"{s['change'] or 'none'} / {s['task'] or 'none'}\")")"
echo ""
echo "Next action: $(echo "$CURRENT" | python3 -c "
import json,sys
s=json.load(sys.stdin)
if s['task'] and not s['blocked']:
    print('continue wave ' + str(s['wave']) + ': ' + s['change'] + ' task ' + s['task'])
elif not s['change']:
    print('launch wave ' + str(s['wave']) + ' first change')
else:
    print('check gates, advance')
")"