#!/bin/bash
set -euo pipefail

PASS=1

echo "========================================"
echo " verify_ds.sh — face subsystem gate"
echo "========================================"
echo

# Step 1: canonical round-trip
echo "--- [1/3] canonical round-trip ---"
python3 -c "
import json
raw = open('ds/tokens.json').read()
d = json.loads(raw)
rt = json.dumps(d, sort_keys=True, separators=(',', ':'))
assert raw == rt, 'canonical mismatch'
print('OK: tokens.json is canonical')
" && echo "PASS" || { echo "FAIL"; PASS=0; }
echo

# Step 2: emission stability
echo "--- [2/3] emission stability ---"
rm -f /tmp/valoric1.css /tmp/valoric2.css
haxe --class-path . --run ds.Emit
cp ds/valoric.css /tmp/valoric1.css
haxe --class-path . --run ds.Emit
cp ds/valoric.css /tmp/valoric2.css
if diff /tmp/valoric1.css /tmp/valoric2.css > /dev/null 2>&1; then
  echo "OK: deterministic emission"
else
  echo "FAIL: emission not deterministic"
  diff /tmp/valoric1.css /tmp/valoric2.css
  PASS=0
fi
rm -f /tmp/valoric1.css /tmp/valoric2.css
echo

# Step 3: lint
echo "--- [3/3] lint ---"
bash ds/lint.sh && echo "LINT PASS" || { echo "LINT FAIL"; PASS=0; }
echo

echo "========================================"
if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
