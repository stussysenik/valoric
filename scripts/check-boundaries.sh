#!/usr/bin/env bash
# check-boundaries.sh — machine-checked barrier gate
# Reads specs/boundaries/spec.md, walks imports, fails on violations.
# Exit 0 = clean, exit 2 = violation detected.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SPEC="$ROOT/specs/boundaries/spec.md"

if [[ ! -f "$SPEC" ]]; then
  echo "FAIL: boundary spec not found at $SPEC"
  exit 1
fi

# Known package names (used to identify rule lines vs descriptive text)
KNOWN_PACKAGES="kernel gui seam lab research"

# Parse boundary spec using bash 3.2-compatible variable indirection.
# For each package, we create: MAY_IMPORT_<pkg>="<comma-separated list>"
while IFS= read -r line; do
  # Skip comments and blank lines
  [[ "$line" =~ ^[[:space:]]*# ]] && continue
  [[ -z "${line// /}" ]] && continue

  # Only parse lines that match the rule format: "package | imports | importers"
  # Rule lines start with a known package name followed by " | "
  is_rule=0
  for known in $KNOWN_PACKAGES; do
    if [[ "$line" =~ ^${known}[[:space:]]+\| ]]; then
      is_rule=1
      break
    fi
  done
  [[ "$is_rule" -eq 0 ]] && continue

  IFS='|' read -r pkg imports importers <<< "$line"
  pkg="$(echo "$pkg" | xargs)"
  imports="$(echo "$imports" | xargs)"
  [[ -z "$pkg" ]] && continue
  eval "MAY_IMPORT_${pkg}=\"${imports}\""
done < "$SPEC"

# Check if an import is allowed
# Arguments: from_package to_package file
check_import() {
  local from_pkg="$1"
  local to_pkg="$2"
  local file="$3"
  local var="MAY_IMPORT_${from_pkg}"
  local allowed="${!var:-}"

  # Same package is always allowed
  [[ "$to_pkg" == "$from_pkg" ]] && return 0

  # If from_pkg is not in the spec, it has no defined boundaries — allow
  [[ -z "$allowed" ]] && return 0

  # Check if to_pkg is in the allowed list
  if [[ ",$allowed," == *",$to_pkg,"* ]]; then
    return 0
  else
    echo "VIOLATION: $file"
    echo "  $from_pkg/ imports '$to_pkg/' but $from_pkg/ may only import: $allowed"
    return 1
  fi
}

# Extract imports from a Haxe file
check_haxe_imports() {
  local file="$1"
  local pkg="$2"
  local rc=0

  while IFS= read -r imp; do
    local first
    first="$(echo "$imp" | sed -n 's/.*import[[:space:]]*\([a-zA-Z_][a-zA-Z0-9_]*\).*/\1/p')"
    [[ -z "$first" ]] && continue
    # Skip Haxe standard library imports
    case "$first" in
      sys|js|haxe|Type|Std) continue ;;
    esac
    check_import "$pkg" "$first" "$file" || rc=1
  done < <(grep -E '^[[:space:]]*import[[:space:]]+' "$file" 2>/dev/null)
  return $rc
}

# Extract imports from a Rust file
check_rust_imports() {
  local file="$1"
  local pkg="$2"
  local rc=0

  while IFS= read -r imp; do
    if [[ "$imp" =~ ^[[:space:]]*use[[:space:]]+crate:: ]]; then
      check_import "$pkg" "kernel" "$file" || rc=1
    fi
  done < <(grep -E '^[[:space:]]*use[[:space:]]+' "$file" 2>/dev/null)
  return $rc
}

# Extract imports from a TypeScript file
check_ts_imports() {
  local file="$1"
  local pkg="$2"
  local rc=0

  while IFS= read -r imp; do
    if [[ "$imp" =~ @valoric/([a-zA-Z_][a-zA-Z0-9_]*) ]]; then
      check_import "$pkg" "${BASH_REMATCH[1]}" "$file" || rc=1
    fi
    # Relative imports (./ or ../) are same-package, always allowed
  done < <(grep -E "from[[:space:]]*['\"]" "$file" 2>/dev/null)
  return $rc
}

# Read .boundariesignore (like .gitignore) for paths excluded from the gate
IGNORE_FILE="$ROOT/.boundariesignore"
IGNORE_PATHS=()
if [[ -f "$IGNORE_FILE" ]]; then
  while IFS= read -r ignore_line; do
    # Skip comments and blank lines
    [[ "$ignore_line" =~ ^[[:space:]]*# ]] && continue
    [[ -z "${ignore_line// /}" ]] && continue
    IGNORE_PATHS+=("$ROOT/$ignore_line")
  done < "$IGNORE_FILE"
fi

# Check if a file path matches any ignored path
is_ignored() {
  local file="$1"
  for ignore in "${IGNORE_PATHS[@]}"; do
    [[ "$file" == "$ignore"* ]] && return 0
  done
  return 1
}

# Walk all packages
violations=0

for pkg_dir in "$ROOT"/{kernel,gui,seam,lab,research}; do
  [[ -d "$pkg_dir" ]] || continue
  pkg="$(basename "$pkg_dir")"

  # Skip packages not in the boundary spec
  var="MAY_IMPORT_${pkg}"
  [[ -z "${!var+x}" ]] && continue

  while IFS= read -r -d '' file; do
    # Skip ignored paths
    is_ignored "$file" && continue
    case "$file" in
      *.hx)  check_haxe_imports "$file" "$pkg" || violations=$((violations + 1)) ;;
      *.rs)  check_rust_imports "$file" "$pkg" || violations=$((violations + 1)) ;;
      *.ts|*.tsx) check_ts_imports "$file" "$pkg" || violations=$((violations + 1)) ;;
    esac
  done < <(find "$pkg_dir" -type f \( -name "*.hx" -o -name "*.rs" -o -name "*.ts" -o -name "*.tsx" \) ! -path "*/node_modules/*" ! -path "*/target/*" ! -path "*/dist/*" -print0 2>/dev/null)
done

echo ""
if [[ $violations -gt 0 ]]; then
  echo "FAIL: $violations boundary violation(s) detected."
  echo "See specs/boundaries/spec.md for the boundary contract."
  exit 2
else
  echo "PASS: No boundary violations detected."
  echo "Packages checked: $(for pkg_dir in "$ROOT"/{kernel,gui,seam,lab,research}; do [[ -d "$pkg_dir" ]] && echo -n "$(basename "$pkg_dir") "; done)"
  exit 0
fi
