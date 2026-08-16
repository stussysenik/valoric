#!/bin/bash
set -uo pipefail

# ds/lint.sh — refuse raw values in UI source. Every colour is a token, every
# length lives on the lattice, nothing in ui/ hardcodes a pixel. LINT_DIRS
# overrides the trees checked (the canvas gate points it at a deliberately-
# dirty fixture dir to prove the lint can fail); LINT_SKIP empty disables the
# fixture exclusion for that run.

DIRS="${LINT_DIRS:-ui}"
SKIP="${LINT_SKIP-*/tests/fixtures/*}"

FILES() {
  # prototype.html is a standalone demo, not production code — never linted
  local extra="-not -path '*/prototype.html'"
  if [ -n "$SKIP" ]; then
    find "$1" -type f -not -path '*/prototype.html' -not -path "$SKIP"
  else
    find "$1" -type f -not -path '*/prototype.html'
  fi
}

# collect violations into a temp file so we can both print and count them
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT

# (a) raw hex colour literals — a colour is a token reference, never #RRGGBB
for dir in $DIRS; do
  [ -d "$dir" ] || continue
  FILES "$dir" | while IFS= read -r f; do
    grep -n '#[0-9a-fA-F]\{3,8\}' "$f" 2>/dev/null | while IFS=: read -r n rest; do
      echo "$f:$n: raw hex color literal"
    done || true
  done
done >> "$TMP"

# (b) px value not in the token set — every length resolves to a scale step
if [ -f ds/valoric.css ]; then
  VALID=$(grep -o '[0-9]\+\.[0-9]\+px\|[0-9]\+px' ds/valoric.css | LC_ALL=C sort -u)
  for dir in $DIRS; do
    [ -d "$dir" ] || continue
    FILES "$dir" | while IFS= read -r f; do
      grep -n '[0-9]\+\.[0-9]\+px\|[0-9]\+px' "$f" 2>/dev/null | while IFS=: read -r n rest; do
        while IFS= read -r p; do
          [ -z "$p" ] && continue
          if ! echo "$VALID" | grep -qxF "$p"; then
            echo "$f:$n: px value $p not in token set"
          fi
        done < <(echo "$rest" | grep -o '[0-9]\+\.[0-9]\+px\|[0-9]\+px' || true)
      done || true
    done
  done >> "$TMP"
fi

cat "$TMP"
V=$(grep -c '^[^[:space:]]*[0-9]:' "$TMP" || true)
if [ "${V:-0}" -gt 0 ]; then
  exit 1
fi
exit 0
