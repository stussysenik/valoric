#!/bin/sh
cd "$(dirname "$0")/.." || exit 1
F="tasks/state.json"
[ ! -f "$F" ] && echo '{"wave":0,"change":null,"task":null,"gates":{},"blocked":false,"blocked_reason":"no state file","archived":[]}' > "$F"

W=$(jq -r '.wave' "$F" 2>/dev/null || echo 0)
B=$(jq -r '.blocked' "$F" 2>/dev/null || echo false)
C=$(jq -r '.change // "none"' "$F")
T=$(jq -r '.task // "none"' "$F")

[ "$B" = "true" ] && echo "BLOCKED — $(jq -r '.blocked_reason' "$F")" && exit 1

case $W in
  0) N="face ledger" ;;
  1) N="kernel" ;;
  2) N="canvas" ;;
  3) N="edit scale" ;;
  4) N="ship" ;;
  *) N="all done" ;;
esac

echo "WAVE $W — $N"
echo "STATE: $C / $T"

if [ "$T" != "none" ]; then
  echo "NEXT: continue wave $W — $C task $T"
elif [ "$C" = "none" ]; then
  echo "NEXT: launch wave $W — first change"
else
  echo "NEXT: check gates, advance"
fi
