#!/bin/bash
# Verify the deploy — gates for the levelsio MVP.
# Runs verify_deploy.sh and verify_coherence.sh.

set -u
cd "$(dirname "$0")"

URL="${1:-http://localhost:3000}"

echo "════════════════════════════════════════"
echo "  Valoric Levelsio — Deploy Verification"
echo "  URL: $URL"
echo "════════════════════════════════════════"
echo ""

echo "── Deploy Endpoints ──"
bash verify_deploy.sh "$URL" || true

echo ""
echo "── Cohesion (the hard part) ──"
bash verify_cohesion.sh "$URL" || true

echo ""
echo "════════════════════════════════════════"
echo "  Done."
echo "════════════════════════════════════════"
