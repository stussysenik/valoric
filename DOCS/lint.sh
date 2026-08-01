#!/bin/sh
# DOCS/lint.sh — the body, linted like code.
#
# The four registers in DOCS/VALORIC.mdx are facts with lifetimes: direction
# (durable, teacher-authored), record (immutable once written), state (derived
# every run), demo (valid while the artifact is fresh). This lint enforces the
# lifetimes — an append-only entry that was rewritten, a number typed into a
# derived region, a status the evidence cannot hold, a dead link, a record
# nothing consults, a demo that rots. Every check fails with the file, the
# line and the rule; every check is proven red by a seeded violation before it
# is trusted green.
#
# sh orchestrates, Haxe computes (tasks/Body.hx): the derivation checks and the
# evidence fold run through `haxe -cp tasks --run Body`, ~0.1s, no build.
# Run from anywhere; paths resolve to the repository root.
cd "$(dirname "$0")/.." || exit 1

FAIL=0
say() { printf '  FAIL  %s\n' "$1"; FAIL=$((FAIL + 1)); }
ok()  { printf '  ok    %s\n' "$1"; }
np()  { printf '  NOT PROVEN: %s\n' "$1"; }

SRC=DOCS/VALORIC.mdx

dir_src()  { awk '/<!-- register:direction -->/{f=1;next}/<!-- \/register:direction -->/{f=0}f' "$SRC"; }
demo_src() { awk '/<!-- register:demo -->/{f=1;next}/<!-- \/register:demo -->/{f=0}f' "$SRC"; }

echo "=== Body Lint ==="

# 1 — Register uniqueness: a fact lives in exactly one register, once.
# Duplicate capabilities or demo nouns, a status word in the demo source, or
# a line the two authored registers share are each the drift this lint exists
# to catch.
dups=''
for name in $(dir_src | grep -E '^\| `[a-z0-9]+` \|' | sed -E 's/^\| `([a-z0-9]+)`.*/\1/' | sort | uniq -d); do
  line=$(grep -nF '| `'"$name"'` |' "$SRC" | head -1 | cut -d: -f1)
  dups="$dups $name(@$line)"
done
[ -z "$dups" ] && ok "register uniqueness: no capability named twice in direction" \
              || say "register uniqueness: capability twice in direction:$dups — one register, one row"

ndups=''
tmp=$(mktemp)
demo_src | grep -E '^\| ' | awk -F'|' '{print $2}' | sed 's/^ *//;s/ *$//' | sort | uniq -d > "$tmp"
while IFS= read -r noun; do
  line=$(grep -nF "| $noun |" "$SRC" | head -1 | cut -d: -f1)
  ndups="$ndups $noun(@$line)"
done < "$tmp"
rm -f "$tmp"

[ -z "$ndups" ] && ok "register uniqueness: no demo noun twice in demo" \
              || say "register uniqueness: demo noun twice:$ndups — one entry per artifact"

shared=''
tmp=$(mktemp)
dir_src | grep -E '^\| ' | sort -u > "$tmp"
while IFS= read -r l; do
  demo_src | grep -qF "$l" && shared="$shared [$l]"
done < "$tmp"
rm -f "$tmp"

[ -z "$shared" ] && ok "register uniqueness: no line shared between direction and demo" \
              || say "register uniqueness: line in two registers:$shared — direction owns it"

sline=$(demo_src | grep -niE '\bbuilt\b|\bspecced\b|\bopen\b' | head -1)
if [ -n "$sline" ]; then
  say "register uniqueness: demo source carries a status word (line $sline) — status belongs to direction"
else
  ok "register uniqueness: no status word in the demo source"
fi

# 2 — Append-only records: the record register's sources are immutable once
# written. A removed line must be retained verbatim by a superseding entry in
# the same hunk (the tree's stated convention for closing questions); anything
# else is a rewrite, naming the file and the line.
for f in DOCS/DECISIONS.md DOCS/READINGS.md tasks/session.log tasks/lessons.md; do
  [ -f "$f" ] || { np "append-only: $f absent — cannot compare against HEAD"; continue; }
  out=$(git diff --unified=0 HEAD -- "$f" 2>/dev/null | awk '
    /^\+/ && !/^\+\+\+/ { a[na++] = substr($0,2) }
    /^-/ && !/^---/ { r[nr++] = substr($0,2) }
    END {
      for (j=0; j<nr; j++) {
        r2 = r[j]
        n = index(r[j], "|")
        if (n > 0) { n2 = index(substr(r[j], n+1), "|"); if (n2 > 0) r2 = substr(r[j], n + n2 + 1) }
        hit = 0
        for (i=0; i<na; i++) if (index(a[i], r2) > 0) hit = 1
        if (!hit) print r[j]
      }
    }')
  if [ -n "$out" ]; then
    first=$(printf '%s\n' "$out" | head -1)
    say "append-only: $f — an entry was changed or deleted, not appended: $first"
  else
    ok "append-only: $f holds only additions against HEAD"
  fi
done

# 3 — Derived is never authored. The authored sources carry no numerals (a
# count is derived, a date belongs to the record register); the derived
# regions must equal the derivation, so a hand-typed figure is a staleness
# failure naming the region and the line.
aline=$(dir_src | grep -n '[0-9]' | head -1)
if [ -n "$aline" ]; then
  say "authored numerals: direction source line $aline carries a digit — counts are derived"
else
  ok "authored numerals: no digit in the direction source"
fi
aline=$(demo_src | awk -F'|' '{print $2 "|" $3 "|" $4 "|" $5}' | grep -n '[0-9]' | head -1)
if [ -n "$aline" ]; then
  say "authored numerals: demo source (line $aline) carries a digit in a non-URL column — build dates are derived"
else
  ok "authored numerals: no digit in the demo source outside URLs"
fi
# One invocation serves two rules: `stale:` lines are the derived-regions
# check, `fold:` lines are the evidence fold. `--check` runs both internally,
# so the lint never pays for a second Haxe startup.
out=$(haxe -cp tasks --run Body --check 2>&1)
rc=$?
tmp=$(mktemp)
printf '%s\n' "$out" | grep -E '^stale:|^  (on disk|derived)' > "$tmp"
saw=0
while IFS= read -r l; do say "derived regions: $l"; saw=1; done < "$tmp"
rm -f "$tmp"
if [ "$saw" = 1 ]; then
  say "derived regions: a region or SALES.md drifted from the derivation (run: haxe -cp tasks --run Body)"
elif [ "$rc" != 0 ]; then
  say "derived regions: Body --check exit $rc"
else
  ok "derived regions equal the derivation — no authored number or status on disk"
fi

# 4 — The body carries no roadmap state in direction: what a capability IS,
# never when it arrives. The status field is the sanctioned way to say the
# same thing.
wline=$(dir_src | grep -niwE 'yet|soon|coming' | head -1)
wline2=$(dir_src | grep -niE 'next wave|not built' | head -1)
if [ -n "$wline" ] || [ -n "$wline2" ]; then
  w=${wline:-$wline2}
  word=$(printf '%s\n' "$w" | grep -oiE 'yet|soon|coming|next wave|not built' | head -1)
  say "roadmap words: direction source line $w — the word '$word' names an arrival, not a capability"
else
  ok "roadmap words: no forward-looking word in direction"
fi

# 5 — Link resolution: every link in the body resolves, per the
# path-verification law. A relative link must exist; an external URL is
# reachability's business and is reported NOT PROVEN, never assumed.
bad=0
for target in $(grep -oE '\[[^]]*\]\([^)]*\)' "$SRC" | sed -E 's/.*\]\(([^)]*)\)/\1/'); do
  case "$target" in
    http://*|https://*)
      np "link resolution: external URL not checked by this lint: $target" ;;
    \#*)
      a=$(printf '%s' "$target" | sed 's/^#//')
      grep -qiE "^#+[[:space:]]+$a([[:space:]]|$)" "$SRC" || { say "link resolution: $SRC — anchor $target does not resolve"; bad=1; } ;;
    *)
      [ -e "$target" ] || { say "link resolution: $SRC — $target does not exist"; bad=1; } ;;
  esac
done
[ "$bad" = 0 ] && ok "link resolution: every relative link resolves"

# 6 — Orphaned records: a file under DOCS/ or tasks/ the body neither folds
# nor renders is a record nothing consults, and a record nothing consults goes
# stale unseen. Every such file must be reachable from VALORIC.mdx by name.
orphans=''
for f in DOCS/* tasks/*; do
  [ -f "$f" ] || continue
  b=$(basename "$f")
  grep -qF "$b" "$SRC" || orphans="$orphans $f"
done
[ -z "$orphans" ] && ok "orphaned records: every file under DOCS/ and tasks/ is folded or rendered" \
              || say "orphaned records:$orphans — the body neither folds nor renders them"

# 7 — Demo register (task 5): a demo is listed only when its artifact is
# present, fresh against the source it is built from, and reachable from a
# served build. With no bin/ the demo checks report NOT PROVEN rather than
# failing — the lint stays cheap and honest on a buildless tree.
if [ ! -d bin ]; then
  np "demo register: bin/ absent — artifact presence, freshness and URL reachability not provable"
else
  tmp=$(mktemp)
  demo_src | grep -E '^\| ' | grep -vF '| Noun |' | awk -F'|' '{print $2 "|" $3 "|" $4 "|" $5 "|" $6}' > "$tmp"
  while IFS='|' read -r noun proves art from url; do
    noun=$(printf '%s' "$noun" | sed 's/^ *//;s/ *$//')
    art=$(printf '%s' "$art" | sed 's/^ *//;s/ *$//')
    from=$(printf '%s' "$from" | sed 's/^ *//;s/ *$//')
    url=$(printf '%s' "$url" | sed 's/^ *//;s/ *$//')
    [ -z "$noun" ] && continue
    if [ ! -e "$art" ]; then
      say "demo: $noun — artifact missing: $art"
      continue
    fi
    newest=0
    for g in $from; do
      for m in $g; do
        [ -e "$m" ] || continue
        mt=$(stat -f %m "$m" 2>/dev/null || stat -c %Y "$m" 2>/dev/null)
        [ -n "$mt" ] && [ "$mt" -gt "$newest" ] && newest=$mt
      done
    done
    if [ "$newest" -gt 0 ]; then
      art_mt=$(stat -f %m "$art" 2>/dev/null || stat -c %Y "$art" 2>/dev/null)
      if [ -n "$art_mt" ] && [ "$art_mt" -lt "$newest" ]; then
        say "demo: $noun — stale: artifact $(date -r "$art_mt" '+%Y-%m-%d %H:%M') older than source $(date -r "$newest" '+%Y-%m-%d %H:%M') — rebuild or unlist"
      else
        ok "demo: $noun — artifact present and fresh"
      fi
    else
      np "demo: $noun — no source matched From globs ($from); freshness not provable"
    fi
    code=$(curl -s -o /dev/null -m 2 -w '%{http_code}' "$url" 2>/dev/null)
    rc=$?
    if [ "$code" = 200 ]; then
      ok "demo: $noun — URL reachable: $url"
    elif [ "$rc" != 0 ]; then
      np "demo: $noun — URL not reachable now ($url): no server up, so unreachability is not judged"
    else
      say "demo: $noun — URL answers $code: a dead link must not ship: $url"
    fi
  done < "$tmp"
  rm -f "$tmp"
fi

# 8 — The evidence fold (tasks 3 and 8): the derivation that once reported
# `scale 0/6` with its code built cannot report that shape again — a passing
# gate record prefixing a capability with zero ticked tasks fails the fold —
# and an open question must carry the sitting that closes it. The fold runs
# inside `Body --check` above; this leg classifies its `fold:` lines.
if ! printf '%s\n' "$out" | grep -q '^fold:'; then
  ok "evidence fold: no passing gate record reads zero ticked tasks; every open question carries a closing act"
else
  tmp=$(mktemp)
  printf '%s\n' "$out" | grep -E '^fold:' > "$tmp"
  while IFS= read -r l; do say "evidence fold: $l"; done < "$tmp"
  rm -f "$tmp"
  say "evidence fold: the stale-scale shape or an unfiled open question"
fi

echo
echo "NOT PROVEN by this lint: that the statuses on the board are the ones a"
echo "  person would give — the evidence check prints what it could not hold,"
echo "  and the board remains a rendering, never a verdict."
[ "$FAIL" = 0 ] || exit 1
exit 0
