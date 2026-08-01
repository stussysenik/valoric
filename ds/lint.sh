#!/bin/bash
set -euo pipefail

echo "=== ds/lint.sh ==="

# Which trees carry UI source. LINT_DIRS overrides (the canvas gate points it
# at a deliberately-dirty fixture dir to prove the lint can fail); LINT_SKIP
# set to empty disables the fixture exclusion for that run.
DIRS="${LINT_DIRS:-src web ui}"
SKIP="${LINT_SKIP-*/tests/fixtures/*}"

# Where the mode packs live. MODE_DIR overrides so this check can be shown to
# fail against a doctored copy without editing a shipped pack.
MODE_DIR="${MODE_DIR:-ds/modes}"

# The colour groups of ds/tokens.json. A mode is a token pack that varies the
# non-colour axes — type, stroke, radius, elevation, space, motion, measure,
# track, weight — so naming one of these is the Palette law failing at the
# grain of one file: surfaces stay achromatic and the four crayons only mark
# state, which a pack that remaps a ramp overrides wholesale.
COLOUR_GROUPS="amber blue green ink paper red semantic focus-ring grid-dot"

FILES() {
  if [ -n "$SKIP" ]; then
    find "$1" -type f -not -path "$SKIP"
  else
    find "$1" -type f
  fi
}

PREPARE() {
  echo
  echo "--- (a) hex color literals ---"
  for dir in $DIRS; do
    [ -d "$dir" ] || continue
    FILES "$dir" | while IFS= read -r f; do
      grep -n '#[0-9a-fA-F]\{3,8\}' "$f" 2>/dev/null | while IFS=: read -r n rest; do
        echo "$f:$n: raw hex color literal"
      done || true
    done
  done

  echo
  echo "--- (c) font-size declarations ---"
  for dir in $DIRS; do
    [ -d "$dir" ] || continue
    FILES "$dir" | while IFS= read -r f; do
      grep -n 'font-size[[:space:]]*:' "$f" 2>/dev/null | while IFS=: read -r n rest; do
        echo "$f:$n: font-size declaration outside ds/valoric.css"
      done || true
    done
  done

  echo
  echo "--- (d) colour groups in a mode pack ---"
  if [ -d "$MODE_DIR" ]; then
    for f in "$MODE_DIR"/*.json; do
      [ -f "$f" ] || continue
      for g in $COLOUR_GROUPS; do
        if grep -q "\"$g\"[[:space:]]*:" "$f"; then
          echo "$f:1: colour group \"$g\" in a mode pack"
        fi
      done
    done
  fi

  echo
  echo "--- (b) px value check ---"
  if [ ! -f ds/valoric.css ]; then
    echo "WARNING: ds/valoric.css missing, skipping px check"
  else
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
    done
  fi
}

OUT=$(PREPARE)
echo "$OUT"

echo
echo "--- unverifiable ---"
echo "NOT PROVEN: crayon-meaning misuse — golem colors used outside golem surface"
echo "NOT PROVEN: 3–5-element composition law"

V=$(echo "$OUT" | grep -c '^[^[:space:]]*[0-9]:' || true)
echo
if [ "${V:-0}" -gt 0 ]; then
  echo "FAIL: $V violation(s) found"
  exit 1
fi

echo "OK: no violations"
