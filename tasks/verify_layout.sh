#!/bin/sh
# verify_layout.sh — the repository's own shape, gated.
#
# Every other gate proves a subsystem behaves. This one proves the tree stays
# organised: one language for the product, one language for orchestration, a
# fixed place for each category of file, and short imperative script names. A
# convention that is only written down is a convention that decays; this makes
# a stray language or a misfiled script exit non-zero.
#
# Prints what it did not prove. Run from anywhere; paths resolve to the root.
cd "$(dirname "$0")/.." || exit 1

FAIL=0
say() { printf '  FAIL  %s\n' "$1"; FAIL=1; }
ok()  { printf '  ok    %s\n' "$1"; }

echo "=== Layout Gate ==="

# 1 — Language set. Haxe builds the product, sh orchestrates. A new extension
# here is a new language in the stack and must be a decision, not a drive-by.
ALLOWED='hx sh md mdx json yaml html css txt ir out log kdl hxml py m'
bad=''
for f in $(git ls-files); do
  case "$f" in
    reference/*) continue ;;                 # pinned read-only, not ours
    .*) continue ;;                          # dotfiles: the suffix is the name
    *.*) e="${f##*.}" ;;
    *) continue ;;                           # extensionless: submodule pointers
  esac
  case " $ALLOWED " in *" $e "*) ;; *) bad="$bad $f" ;; esac
done
[ -z "$bad" ] && ok "language set: no tracked file outside the allowed extensions" \
              || say "unexpected language in the tree:$bad"

# 2 — Python is legacy, not policy. The list is the whole debt, by name.
# ui/tests/audit.py — 549 lines, three call sites in ui/verify_canvas.sh.
# Migration to Haxe is an open task; until then it is admitted here explicitly
# so the debt is counted rather than assumed. Untracked .py files are also
# caught — clutter does not become debt by being uncommitted.
PY_OK='ui/tests/audit.py'
for f in $(git ls-files '*.py'; git ls-files --others --exclude-standard '*.py'); do
  case " $PY_OK " in
    *" $f "*) ok "python exception (recorded): $f" ;;
    *) say "python outside the recorded exceptions: $f — port it to Haxe" ;;
  esac
done

# 2b — Objective-C is a boundary, not a language in the stack (D63). It exists
# only where Cocoa must be spoken to, and the gate is what keeps that true: an
# .m file anywhere but mac/ means the boundary has started to spread.
for f in $(git ls-files '*.m'; git ls-files --others --exclude-standard '*.m'); do
  case "$f" in
    mac/*) ok "platform boundary (D63): $f" ;;
    *) say "Objective-C outside mac/: $f — the boundary is mac/ only" ;;
  esac
done

# 3 — Root is two entry points and the files that must sit beside them.
# GEMINI.md and CLAUDE.md are agent-instruction files that must sit at root.
ROOT_OK='.gitignore .gitmodules CLAUDE.md GEMINI.md README.md build.hxml status.sh v verify.sh'
stray=''
for f in $(git ls-files | grep -v '/'); do
  case " $ROOT_OK " in
    *" $f "*) ;;
    *) stray="$stray $f" ;;
  esac
done
# Also catch untracked files at root — they are clutter until committed.
# Respect ROOT_OK: anything that would be allowed when tracked is also
# allowed untracked (e.g. GEMINI.md before its first commit).
for f in $(git ls-files --others --exclude-standard | grep -v '/'); do
  case " $ROOT_OK " in *" $f "*) continue ;; esac
  case "$f" in
    .*) ;;  # dotfiles are allowed untracked (editor swap, personal config)
    *) stray="$stray $f" ;;
  esac
done
[ -z "$stray" ] && ok "root: entry points only, no untracked clutter" \
                || say "root is entry points only; these belong elsewhere:$stray"

# 4 — Script names are short and imperative. A new name is added here on
# purpose, which is the point: the registry is the review.
NAME='^(verify(_[a-z0-9]+)?|lint|serve|run|night|dispatcher|timeline|status)\.sh$'
for f in $(git ls-files '*.sh'); do
  b=$(basename "$f")
  echo "$b" | grep -Eq "$NAME" || say "script name off convention: $f"
done
ok "script names: short, imperative, on the registry"

# 5 — A gate lives with the subsystem it proves, one level down.
for f in $(git ls-files '*verify_*.sh'); do
  case "$f" in
    */*/*) say "gate too deep — a gate sits beside its subsystem: $f" ;;
    */*) ;;
    *) say "gate at root — it belongs to its subsystem: $f" ;;
  esac
done
ok "gates: each beside the subsystem it proves"

# 6 — bin/ is build output. Anything tracked there is authored code in a
# directory that verify.sh is free to delete.
n=$(git ls-files 'bin/*' | wc -l | tr -d ' ')
[ "$n" = 0 ] && ok "bin/: generated only, nothing tracked" \
             || say "bin/ holds $n tracked file(s) — it is regenerable output"

# 7 — Haxe tools carry the type's capitalisation, per the naming convention.
for f in $(git ls-files 'tasks/*.hx'); do
  b=$(basename "$f" .hx)
  echo "$b" | grep -Eq '^[A-Z][A-Za-z0-9]*$' || say "tool class not PascalCase: $f"
done
ok "tasks/: tools are PascalCase Haxe"

echo
echo "NOT PROVEN by this gate: that any script does what its name says —"
echo "  naming and placement only. Behaviour is each subsystem's own gate."
exit $FAIL
