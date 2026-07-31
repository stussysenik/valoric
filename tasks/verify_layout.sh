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

# FAIL counts, it does not flag: a leg decides whether it earned its summary
# line by comparing the count across its own loop, and a sticky 0/1 would read
# equal on a leg that failed after an earlier one already had.
FAIL=0
say() { printf '  FAIL  %s\n' "$1"; FAIL=$((FAIL + 1)); }
ok()  { printf '  ok    %s\n' "$1"; }

# The subject of this gate is the tree on disk, not the git index. Read from
# the index alone it reports in both directions at once: a file deleted but
# not yet committed still trips a rule, and a file that has never been added
# is invisible — which is how two gate scripts entered the tree without the
# placement rule ever seeing them. Tracked and untracked, existing only.
files() {
  { git ls-files "$@"; git ls-files --others --exclude-standard "$@"; } |
  while read -r f; do [ -e "$f" ] && echo "$f"; done
}

echo "=== Layout Gate ==="

# 1 — Language set. Haxe builds the product, sh orchestrates. A new extension
# here is a new language in the stack and must be a decision, not a drive-by.
ALLOWED='hx sh md mdx json yaml html css txt ir out log kdl hxml py m'
bad=''
for f in $(files); do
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

# 2 — Python is out of the tree (D31). ui/tests/audit.py was the one recorded
# exception, 702 lines of regex and JSON over a DOM dump; it is ui/tests/Audit.hx
# as of 2026-07-30, typechecked against the same Ir and Tok it audits, so a
# renamed token now fails to compile instead of drifting past the gate silently.
# The registry is empty and a new .py is a decision, not a commit. Untracked
# files are caught too — clutter does not become debt by being uncommitted.
PY_OK=''
py=''
for f in $(files '*.py'); do
  case " $PY_OK " in
    *" $f "*) ok "python exception (recorded): $f" ;;
    *) py="$py $f" ;;
  esac
done
[ -z "$py" ] && ok "no python in the tree: sh orchestrates, Haxe computes" \
             || say "python outside the recorded exceptions:$py — port it to Haxe"

# 2a — The same law, by invocation rather than by extension. Leg 2 reads file
# names, so a third language re-enters the tree the moment it is written
# inline: ds/verify_ds.sh computed a canonical round-trip over ds/tokens.json
# through `python3 -c` for as long as leg 2 has existed, and passed it every
# run. What is refused is an AUTHORED PROGRAM inline — `-c`, `-e`, or a
# heredoc into an interpreter. Running one is still orchestration: `python3 -m
# http.server` serves files and computes nothing, and `node bin/parity.js`
# runs the product's own js target.
inl=''
for f in $(files '*.sh'); do
  case "$f" in reference/*) continue ;; esac
  grep -Eq '(python3?|node|lua|ruby|perl)[[:space:]]+(-c|-e)([[:space:]]|$)' "$f" && inl="$inl $f"
  grep -Eq '(python3?|node|lua|ruby|perl)[[:space:]]+[^|&;]*<<' "$f" && inl="$inl $f"
done
[ -z "$inl" ] && ok "no inline program: an interpreter is run, never authored in" \
              || say "a third language is authored inside:$inl — move it to Haxe"

# 2b — Objective-C is a boundary, not a language in the stack (D63). It exists
# only where Cocoa must be spoken to, and the gate is what keeps that true: an
# .m file anywhere but mac/ means the boundary has started to spread.
for f in $(files '*.m'); do
  case "$f" in
    mac/*) ok "platform boundary (D63): $f" ;;
    *) say "Objective-C outside mac/: $f — the boundary is mac/ only" ;;
  esac
done

# 3 — Root is two entry points and the files that must sit beside them.
# AGENTS.md, CLAUDE.md and GEMINI.md are agent-instruction files: each is read
# by its harness from the root by name, so root is the only place they work.
# `v` is the front door (D92).
ROOT_OK='.gitignore .gitmodules AGENTS.md CLAUDE.md GEMINI.md README.md build.hxml status.sh v verify.sh'
stray=''
for f in $(files | grep -v '/'); do
  case " $ROOT_OK " in *" $f "*) continue ;; esac
  case "$f" in
    .*) ;;  # dotfiles are allowed at root: the suffix is the name
    *) stray="$stray $f" ;;
  esac
done
[ -z "$stray" ] && ok "root: entry points only, no untracked clutter" \
                || say "root is entry points only; these belong elsewhere:$stray"

# 4 — Script names are short and imperative. A new name is added here on
# purpose, which is the point: the registry is the review.
# A leg's summary is earned, not printed: `was` remembers the verdict before
# the loop so the line only reads ok when nothing failed inside it.
NAME='^(verify(_[a-z0-9]+)?|lint|serve|run|night|dispatcher|timeline|status)\.sh$'
was=$FAIL
for f in $(files '*.sh'); do
  b=$(basename "$f")
  echo "$b" | grep -Eq "$NAME" || say "script name off convention: $f"
done
[ "$was" = "$FAIL" ] && ok "script names: short, imperative, on the registry"

# 5 — A gate lives with the subsystem it proves, one level down.
was=$FAIL
for f in $(files '*verify_*.sh'); do
  case "$f" in
    */*/*) say "gate too deep — a gate sits beside its subsystem: $f" ;;
    */*) ;;
    *) say "gate at root — it belongs to its subsystem: $f" ;;
  esac
done
[ "$was" = "$FAIL" ] && ok "gates: each beside the subsystem it proves"

# 6 — bin/ is build output. Anything tracked there is authored code in a
# directory that verify.sh is free to delete.
n=$(git ls-files 'bin/*' | wc -l | tr -d ' ')
[ "$n" = 0 ] && ok "bin/: generated only, nothing tracked" \
             || say "bin/ holds $n tracked file(s) — it is regenerable output"

# 7 — Haxe tools carry the type's capitalisation, per the naming convention.
was=$FAIL
for f in $(files 'tasks/*.hx'); do
  b=$(basename "$f" .hx)
  echo "$b" | grep -Eq '^[A-Z][A-Za-z0-9]*$' || say "tool class not PascalCase: $f"
done
[ "$was" = "$FAIL" ] && ok "tasks/: tools are PascalCase Haxe"

echo
echo "NOT PROVEN by this gate: that any script does what its name says —"
echo "  naming and placement only. Behaviour is each subsystem's own gate."
[ "$FAIL" = 0 ] || exit 1
exit 0
