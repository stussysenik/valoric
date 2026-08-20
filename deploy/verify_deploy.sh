#!/bin/bash
# verify_deploy.sh — the four endpoints that are the whole product.
# Runs against a deployed Vercel URL or local vercel dev.

set -u
URL="${1:-http://localhost:3000}"
PASS=0
FAIL=0

check() {
  local name="$1" expected="$2" actual="$3"
  if [ "$actual" = "$expected" ]; then
    echo "  PASS  $name"
    PASS=$((PASS + 1))
  else
    echo "  FAIL  $name — expected '$expected', got '$actual'"
    FAIL=$((FAIL + 1))
  fi
}

echo "→ Landing page"
CODE=$(curl -s -o /tmp/valoric_landing.html -w '%{http_code}' "$URL/")
check "status" "200" "$CODE"
grep -q "Generate a website" /tmp/valoric_landing.html
check "has headline" "0" "$?"
grep -q 'id="q"' /tmp/valoric_landing.html
check "has prompt field" "0" "$?"
grep -q 'id="g"' /tmp/valoric_landing.html
check "has generate button" "0" "$?"
# Face Law: no prose, no roadmap state
! grep -q -i "coming soon\|not built\|beta\|early access" /tmp/valoric_landing.html
check "no roadmap state" "0" "$?"

echo "→ Generate (template path — free tier)"
RESP=$(curl -s -X POST "$URL/api/generate" -H 'Content-Type: application/json' \
  -d '{"template":"landing"}')
echo "  $RESP"
echo "$RESP" | grep -q '"ok":true'
check "template generates" "0" "$?"
CREATION=$(echo "$RESP" | grep -o '"creation":"[^"]*"' | head -1 | cut -d'"' -f4)
echo "$CREATION" | grep -qE '^[0-9a-f]{64}$'
check "has creation id" "0" "$?"

echo "→ Serve (the live page)"
if [ -n "$CREATION" ]; then
  CODE=$(curl -s -o /tmp/valoric_page.html -w '%{http_code}' "$URL/c/$CREATION")
  check "status" "200" "$CODE"
  grep -q "window.V" /tmp/valoric_page.html
  check "has runtime" "0" "$?"
  grep -q "valoric" /tmp/valoric_page.html
  check "has valoric marker" "0" "$?"
  # The page should have actual content, not be empty
  SIZE=$(wc -c < /tmp/valoric_page.html)
  [ "$SIZE" -gt 1000 ]
  check "page has content ($SIZE bytes)" "0" "$?"
fi

echo "→ Sites list"
RESP=$(curl -s "$URL/api/sites")
echo "  $RESP"
echo "$RESP" | grep -q '"ok":true'
check "sites ok" "0" "$?"

echo "→ 404 for missing creation"
CODE=$(curl -s -o /dev/null -w '%{http_code}' "$URL/c/doesnotexist")
check "404" "404" "$CODE"

echo ""
echo "RESULT: $PASS pass, $FAIL fail"
[ "$FAIL" -eq 0 ]
