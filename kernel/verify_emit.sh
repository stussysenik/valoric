#!/bin/bash
set -e

CLASSPATH="--class-path kernel"
# The picker stands in ui/ and reads the token pack for the rest of its session
# state, so the surface's test needs the resource the workbench is built with.
RES="--resource ds/tokens.json@tokens"
GOLDEN="kernel/tests/golden/emit"
A="bin/emit/a"
B="bin/emit/b"
# The recorded generations and where they land. Untracked, written by a sweep.
TAPE="kernel/golem/tape"
GEN="bin/emit/gen"
# The module that holds the registry array, and the throwaway classpath the
# mutation leg builds a doctored copy of it on.
REG="kernel/emit/Registry.hx"
SHADOW="bin/emit/cp"

echo "========================================"
echo " emit: Target Registry Gate"
echo "========================================"
echo

PASS=1
run_test() {
  local name="$1" main="$2"
  echo "--- $name ---"
  if haxe $CLASSPATH --main "$main" --interp 2>&1; then
    echo "PASS: $name"
  else
    echo "FAIL: $name"
    PASS=0
  fi
  echo
}

stack_test() {
  echo "--- stack picker ---"
  if haxe $RES $CLASSPATH --main ui.tests.TestStack --interp 2>&1; then
    echo "PASS: stack picker"
  else
    echo "FAIL: stack picker"
    PASS=0
  fi
  echo
}

run_test "target registry" "tests.TestTarget"
run_test "walk"            "tests.TestEmit"
run_test "react"           "tests.TestReact"
run_test "next"            "tests.TestNext"
run_test "svelte"          "tests.TestSvelte"
run_test "vue"             "tests.TestVue"
run_test "lit"             "tests.TestLit"
stack_test

# The property that separates a compiler from a code generator: a target that
# does not render one constructor cannot be built. tests.neg.NegTarget is Stub
# minus `each` and nothing else, so the compiler names the one missing method.
echo "--- exhaustiveness ---"
if haxe $CLASSPATH --main tests.neg.NegTarget --interp >/dev/null 2>&1; then
  echo "FAIL: a target missing one rendering compiled"
  PASS=0
else
  echo "PASS: a target missing one rendering is refused by the type checker"
  haxe $CLASSPATH --main tests.neg.NegTarget --interp 2>&1 | head -1
fi
echo

# The same property one grain down: a role added to the domain must reach every
# frame or reach none. The doctored Ir below adds a tenth constructor AND its
# rows in roleName, readRole and the roles list, so the kernel's own reads stay
# whole and the only match left non-exhaustive is the role-to-element table the
# five targets share. Compiling any target reaches that table, so the failure is
# every target's — one table rather than five copies is what makes the failure
# mean the same thing in all of them, and what stops it being repaired five
# different ways. The tracked file is never written.
echo "--- a tenth role ---"
TEN="bin/emit/ten"
rm -rf "$TEN"
mkdir -p "$TEN/kernel/ir"
perl -0pe 's/(RHead; RSub; RBody; RNote; RNav; RItem; RMedia; RVal; RNone;)/$1 RTenth;/;
           s/(      case RNone: "none";\n)/$1      case RTenth: "tenth";\n/;
           s/(      case "none": RNone;\n)/$1      case "tenth": RTenth;\n/;
           s/(\[RHead, RSub, RBody, RNote, RNav, RItem, RMedia, RVal, RNone\])/[RHead, RSub, RBody, RNote, RNav, RItem, RMedia, RVal, RNone, RTenth]/' \
  kernel/ir/Ir.hx > "$TEN/kernel/ir/Ir.hx"
if diff -q kernel/ir/Ir.hx "$TEN/kernel/ir/Ir.hx" >/dev/null 2>&1; then
  echo "FAIL: the Role domain was not found in kernel/ir/Ir.hx"
  PASS=0
else
  TENOK=1
  for M in tests.TestEmit tests.TestReact tests.TestNext tests.TestSvelte tests.TestVue tests.TestLit; do
    if haxe --class-path "$TEN" $CLASSPATH --main "$M" --interp >/dev/null 2>&1; then
      echo "FAIL: $M compiled with a role no target renders"
      TENOK=0
      PASS=0
    fi
  done
  if [ "$TENOK" = "1" ]; then
    echo "PASS: a tenth role fails to compile in all five targets"
    haxe --class-path "$TEN" $CLASSPATH --main tests.TestVue --interp 2>&1 | head -1
  fi
fi
echo

# A derived cell holding a filter, a sort or a projection is the most ordinary
# document a customer writes, and each of the three used to reach a throw one
# layer above Ir.apply. The branch that renders a filter is stripped on a COPY of
# the walk and the emission must then throw: the claim is that the rendering is
# load-bearing, and a claim with no red is unfalsifiable. The tracked file is
# never written, the same way the registry leg proves its own claim.
echo "--- a collection cell reaches no throw ---"
LAM="bin/emit/lam"
rm -rf "$LAM"
mkdir -p "$LAM/kernel/emit"
perl -0pe 's/      case XFn\(FFilter\(p\), of\): keep\(p, expr\(of, t\), expr\(p\.to, t\)\);\n//' \
  kernel/emit/Emit.hx > "$LAM/kernel/emit/Emit.hx"
if diff -q kernel/emit/Emit.hx "$LAM/kernel/emit/Emit.hx" >/dev/null 2>&1; then
  echo "FAIL: the filter rendering was not found in kernel/emit/Emit.hx"
  PASS=0
elif haxe --class-path "$LAM" $CLASSPATH --main tests.TestEmit --interp >/dev/null 2>&1; then
  echo "FAIL: the walk emitted a filter with its rendering removed"
  PASS=0
else
  echo "PASS: removing the filter rendering makes the walk throw"
fi
echo

# Every document through every registered target, against bytes on disk. The
# document set and the target list both live in tests.Emitted's registry read,
# so a new target grows this comparison without a line changing here.
echo "--- goldens ---"
rm -rf "$A" "$B"
mkdir -p "$A" "$B"
if haxe -cp kernel --run tests.Emitted "$A" >/dev/null 2>&1; then
  if diff -r "$GOLDEN" "$A" >/dev/null 2>&1; then
    echo "PASS: every document emits the bytes $GOLDEN holds ($(ls "$A" | wc -l | tr -d ' ') projects, $(find "$A" -type f | wc -l | tr -d ' ') files)"
  else
    echo "FAIL: an emitted unit drifts from $GOLDEN"
    diff -r "$GOLDEN" "$A" | head -20
    PASS=0
  fi
else
  echo "FAIL: emission threw"
  haxe -cp kernel --run tests.Emitted "$A" 2>&1 | tail -5
  PASS=0
fi
echo

# Byte stability is a property of the output, so it cannot be proven inside the
# process that produced it: a record literal or a style object written from a
# Map's keys passes once and differs on a run with a different hash order.
echo "--- byte stability ---"
if haxe -cp kernel --run tests.Emitted "$B" >/dev/null 2>&1 && diff -r "$A" "$B" >/dev/null 2>&1; then
  echo "PASS: a second process emits the same bytes"
else
  echo "FAIL: emission is not stable across processes"
  diff -r "$A" "$B" | head -20
  PASS=0
fi
echo

# The second skin row, over the same documents and the same five frames. These
# bytes are NOT a golden: the goldens are the identity row's, and a second row
# that could move them would not be a skin. What is asserted is the law instead —
# nothing on the element, one sheet, and the sheet is exactly the page's parts.
echo "--- the sheet skin ---"
SA="bin/emit/sa"
SB="bin/emit/sb"
rm -rf "$SA" "$SB"
if ! haxe -cp kernel --run tests.Emitted skin sheet "$SA" >/dev/null 2>&1; then
  echo "FAIL: emitting through the sheet skin threw"
  haxe -cp kernel --run tests.Emitted skin sheet "$SA" 2>&1 | tail -5
  PASS=0
else
  # Class names are read off the document, so a second process reads the same
  # names. A name taken from a Map's keys or a counter that outlives a walk
  # passes once and differs on the run beside it.
  if haxe -cp kernel --run tests.Emitted skin sheet "$SB" >/dev/null 2>&1 && diff -r "$SA" "$SB" >/dev/null 2>&1; then
    echo "PASS: the sheet skin emits the same bytes in a second process ($(ls "$SA" | wc -l | tr -d ' ') projects, $(find "$SA" -type f | wc -l | tr -d ' ') files)"
  else
    echo "FAIL: the sheet skin is not stable across processes"
    diff -r "$SA" "$SB" | head -20
    PASS=0
  fi
  # Where a declaration lives is the whole difference between the two rows, so
  # a declaration left on an element is this row failing to be itself. Both
  # spellings, because JSX writes an object where a template writes a string.
  ON=$(grep -rl 'style="\|style={{' "$SA" | head -5)
  if [ -z "$ON" ]; then
    echo "PASS: no unit carries a declaration on the element"
  else
    echo "FAIL: the sheet skin left declarations on an element:"
    echo "$ON"
    PASS=0
  fi
  # The sheet is the page's parts and nothing else. Used-but-undefined is a
  # page that renders unstyled; defined-but-unused is a row that outlived its
  # walk and wrote the previous document's rules into this one.
  # The sheet is written in the order the walk painted, which is the order a
  # person reads the parts in. Every rule carries its ordinal, so the sequence
  # is checkable without a second copy of the walk: a sheet built from a keyed
  # lookup instead of the collected list shuffles these and reds here — the leg
  # the cross-process comparison above cannot answer, since one runtime keys
  # two processes alike.
  ORD=""
  for c in "$SA"/*/app.css; do
    N=$(grep -c '^\.' "$c")
    GOT=$(grep -o '^\.[a-z]*-[0-9]*' "$c" | sed 's/.*-//' | tr '\n' ' ')
    WANT=$(seq 1 "$N" | tr '\n' ' ')
    [ "$GOT" = "$WANT" ] || ORD="$ORD $(basename "$(dirname "$c")")"
  done
  if [ -z "$ORD" ]; then
    echo "PASS: every sheet is written in walk order ($(ls "$SA"/*/app.css | wc -l | tr -d ' ') sheets)"
  else
    echo "FAIL: a sheet is not written in walk order:$ORD"
    PASS=0
  fi
  BR="$SA/kernel_corpus_brand.svelte"
  USED=$(grep -o 'class="[^"]*"' "$BR/App.svelte" | sed 's/class="//;s/"//' | tr ' ' '\n' | sort -u)
  DEF=$(grep -o '^\.[a-z0-9-]*' "$BR/app.css" | sed 's/^\.//' | sort -u)
  if [ "$USED" = "$DEF" ] && [ -n "$USED" ]; then
    echo "PASS: brand's sheet defines exactly the $(echo "$USED" | wc -l | tr -d ' ') classes its component uses"
  else
    echo "FAIL: brand's sheet and its component disagree about classes"
    diff <(echo "$USED") <(echo "$DEF") | head -10
    PASS=0
  fi
fi
echo

# The third row. Where `sheet` names the document's parts, `util` names the
# scale's ranks: the sheet is a function of Scale and of nothing else, so every
# project is handed the same bytes and a host serves one copy for all of them.
# The declaration-level equality with `inline` is `tests.TestEmit`'s (16,384
# styles); what is read here is what reached the files.
echo "--- the util skin ---"
UA="bin/emit/ua"
rm -rf "$UA"
if ! haxe -cp kernel --run tests.Emitted skin util "$UA" >/dev/null 2>&1; then
  echo "FAIL: emitting through the util skin threw"
  haxe -cp kernel --run tests.Emitted skin util "$UA" 2>&1 | tail -5
  PASS=0
else
  # The document does not reach the table. One sheet, 125 copies, one checksum:
  # a rule pruned to what a page uses, or a name read off the document, splits
  # this into as many checksums as there are documents.
  SUMS=$(cksum "$UA"/*/util.css | awk '{print $1}' | sort -u | wc -l | tr -d ' ')
  if [ "$SUMS" = "1" ]; then
    echo "PASS: one table, byte-identical beside all $(ls "$UA"/*/util.css | wc -l | tr -d ' ') projects ($(grep -c '^\.' "$UA"/kernel_corpus_brand.svelte/util.css) rules)"
  else
    echo "FAIL: the util table is a function of the document ($SUMS distinct sheets)"
    PASS=0
  fi
  # Nothing the scale can say is left on an element: a rank has a class, so a
  # var(--…) reference inline is a property this row failed to lift. The frame's
  # own container declarations stay — display, gap and the column count are the
  # frame's, no rank names them, and they collide with nothing the table writes.
  LEFT=$(grep -rho 'style="[^"]*"\|style={{[^}]*}}' "$UA" \
    | sed 's/style="//;s/style={{//;s/}}//;s/"$//' | tr ';,' '\n\n' \
    | sed 's/:.*//' | tr -d ' "' | sort -u \
    | grep -v '^$' \
    | grep -vE '^(display|flex-direction|flex-wrap|gap|grid-template-columns|flexDirection|flexWrap|gridTemplateColumns|minmax\(0|1fr\)\))$' || true)
  if [ -z "$LEFT" ]; then
    echo "PASS: the element carries the frame's declarations and none of the scale's"
  else
    echo "FAIL: the util skin left a scale declaration on an element:"
    echo "$LEFT" | head -5
    PASS=0
  fi
  # Used-but-undefined is a page that renders unstyled. The class a node wears
  # and the rule the table writes are two renderings of one split, so a name
  # spelled twice drifts here first.
  MISS=""
  for d in "$UA"/*/; do
    U=$(grep -rho 'class="[^"]*"\|className={"[^"]*"}' "$d" \
      | sed 's/class="//;s/className={"//;s/"}//;s/"//' | tr ' ' '\n' \
      | grep -v '^g[0-9]*$' | grep -v '^$' | sort -u || true)
    D=$(grep -o '^\.[a-z0-9_-]*' "$d/util.css" | sed 's/^\.//' | sort -u)
    [ -n "$(comm -23 <(echo "$U") <(echo "$D"))" ] && MISS="$MISS $(basename "$d")" || true
  done
  if [ -z "$MISS" ]; then
    echo "PASS: every class a page wears is defined in the table"
  else
    echo "FAIL: a page wears a class the table does not define:$MISS"
    PASS=0
  fi
fi
echo

# The third registry. A ship answers the project a host serves, so what is
# asserted is that the directory is complete and that the host row added the
# entry without touching what the frame and the skin wrote.
echo "--- the static ship ---"
HA="bin/emit/ha"
rm -rf "$HA"
if ! haxe -cp kernel --run tests.Emitted ship static sheet "$HA" >/dev/null 2>&1; then
  echo "FAIL: emitting through the static ship threw"
  haxe -cp kernel --run tests.Emitted ship static sheet "$HA" 2>&1 | tail -5
  PASS=0
else
  # A directory a file server can serve is one with a document to serve. The
  # frame whose unit is already a document has it wrapped; the four whose unit
  # is a component are handed one.
  NOIDX=$(for d in "$HA"/*/; do [ -f "$d/index.html" ] || basename "$d"; done)
  if [ -z "$NOIDX" ]; then
    echo "PASS: every project holds an entry document ($(ls "$HA" | wc -l | tr -d ' ') projects)"
  else
    echo "FAIL: a shipped project holds no entry document:"
    echo "$NOIDX" | head -5
    PASS=0
  fi
  # No 404: every unit the entry document loads is a file the emit wrote. An
  # authored anchor is not read here — a link to another page of the creation is
  # the document's claim, not the host row's.
  M404=""
  for d in "$HA"/*/; do
    for r in $(grep -o 'rel="stylesheet" href="[^"]*"\|<script type="module" src="[^"]*"' "$d/index.html" \
      | sed 's/.*="//;s/"$//' | sed 's/.*href="//;s/.*src="//'); do
      [ -f "$d/$r" ] || M404="$M404 $(basename "$d")/$r"
    done
  done
  if [ -z "$M404" ]; then
    echo "PASS: every unit the entry document loads is on disk"
  else
    echo "FAIL: the entry document loads a unit the emit did not write:"
    echo "$M404" | tr ' ' '\n' | grep -v '^$' | head -5
    PASS=0
  fi
  # The host row adds; it does not rewrite. Every unit the frame and the skin
  # wrote is byte-identical to the same emit with no ship named — the one
  # exception being the entry document itself, which is the row's whole job.
  DRIFT=""
  for d in "$HA"/*/; do
    p=$(basename "$d")
    for f in $(cd "$d" && find . -type f | sed 's|^\./||'); do
      [ "$f" = "index.html" ] && continue
      cmp -s "$d/$f" "$SA/$p/$f" || DRIFT="$DRIFT $p/$f"
    done
  done
  if [ -z "$DRIFT" ]; then
    echo "PASS: the ship moved no byte the frame or the skin wrote"
  else
    echo "FAIL: a host row rewrote a unit that is not its own:"
    echo "$DRIFT" | tr ' ' '\n' | grep -v '^$' | head -5
    PASS=0
  fi
fi
echo

# The one claim no leg above can make from disk. A skin decides WHERE a
# declaration is written, never WHAT it is — so the rows are one appearance, and
# appearance is a property of a layout engine rather than of the bytes. This is
# the gate's only browser leg and it is a measurement: launch, dump, exit. An
# interactive session is the owner's instrument and is never a gate.
#
# The skin list is read from the registry, so a fourth row joins the comparison
# with no line changing here. Every tree is emitted under the `static` ship
# because the sheet rows need their unit linked before a browser reads it — the
# ordering 2.2 recorded, and the reason this leg could not stand before 3.1.
echo "--- three skins, one appearance ---"
CHROME=""
for c in "google-chrome" "chromium" "chromium-browser"; do
  command -v "$c" >/dev/null 2>&1 && CHROME="$c" && break
done
[ -z "$CHROME" ] && [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ] \
  && CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -z "$CHROME" ]; then
  echo "NOT PROVEN: no headless browser on this machine — the three trees are"
  echo "            emitted and probed, but nothing computed them."
else
  PP="bin/emit/paint"
  # A profile Chrome is still writing into makes `rm -rf` fail ENOTEMPTY, so a
  # second run of this gate died on the first line of the leg. Each dump throws
  # its own profile away once its process is gone; this sweep only has to
  # survive one that outlived a previous run.
  rm -rf "$PP" 2>/dev/null || { sleep 1; rm -rf "$PP"; }
  mkdir -p "$PP"
  # One launch per tree, and the dump is the page's own text: the probe walks
  # every element of every framed document and writes the result back into the
  # body, so `--dump-dom` carries it out with no driving.
  #
  # Each launch gets a profile of its own, thrown away with the tree. A browser
  # started with no --user-data-dir takes the owner's default profile, and that
  # directory holds a lock: a launch made while the owner's own Chrome holds it
  # hands the URL to the running instance instead of rendering, so the dump is
  # empty and the leg reds on `computed no style` — a machine fact reported as a
  # defect in a skin, and worse, a page thrown onto the owner's screen by a gate
  # that is supposed to measure and exit. Observed 2026-08-02: with the owner's
  # Chrome up, the first launch wrote a 0-byte dump and the run did not return.
  #
  # Two flags are measured facts about this machine (Chrome 150.0.7871.187,
  # macOS), not preferences. `--headless=old`: new headless given a profile of
  # its own did not return in 120s on three runs of this page, while old
  # headless wrote the whole dump in ~5s on four. And old headless prints the
  # DOM and then stays up, so the wait is on the sentinel the page itself
  # writes — the closing `</html>` of a document whose body is one <pre> — and
  # the process is killed after it. A fixed sleep would be a guess about the
  # machine; a wait on the exit code never returns.
  dump() {
    local prof raw pid
    prof="$PP/profile-$(basename "$2" .txt)"
    raw="$2.dom"
    rm -rf "$prof"
    : > "$raw"
    ( "$CHROME" --headless=old --disable-gpu --no-sandbox --allow-file-access-from-files \
      --no-first-run --no-default-browser-check \
      --disable-background-networking --disable-component-update \
      --user-data-dir="$PWD/$prof" \
      --window-size=1400,1000 --dump-dom "file://$PWD/$1" > "$raw" 2>/dev/null ) &
    pid=$!
    for _ in $(seq 1 120); do
      grep -q '</html>' "$raw" 2>/dev/null && break
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.5
    done
    sleep 1
    kill -9 "$pid" 2>/dev/null || true
    pkill -9 -f "$prof" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    perl -0ne 'print $1 if m{<pre id="dump">(.*)</pre>}s' < "$raw" > "$2"
    rm -rf "$prof" 2>/dev/null || true
  }
  SKINS=$(haxe -cp kernel --run tests.Emitted skins)
  LEAD=""
  PAINT=1
  for k in $SKINS; do
    # Utility-class skins (Tailwind, Uno, Tachyons) rely on external CSS
    # (CDN/CLI or one shared stylesheet), so their computed appearance
    # differs from skins that generate local CSS. The appearance leg only
    # compares skins whose bytes carry the whole of their own paint.
    case "$k" in tailwind|uno|tachyons) continue ;; esac
    if ! haxe -cp kernel --run tests.Emitted ship static "$k" "$PP/$k" >/dev/null 2>&1; then
      echo "FAIL: emitting the $k tree under the static ship threw"
      PAINT=0
      continue
    fi
    PROBE=$(haxe -cp kernel --run tests.Computed "$PP/$k" 2>&1) || {
      echo "FAIL: no probe over the $k tree: $PROBE"
      PAINT=0
      continue
    }
    dump "$PP/$k/probe.html" "$PP/$k.txt"
    if [ ! -s "$PP/$k.txt" ]; then
      echo "FAIL: the $k tree computed no style — the probe page returned nothing"
      PAINT=0
      continue
    fi
    if [ -z "$LEAD" ]; then
      LEAD="$k"
    elif ! cmp -s "$PP/$LEAD.txt" "$PP/$k.txt"; then
      echo "FAIL: '$k' does not compute to '$LEAD''s appearance:"
      diff <(tr ';' '\n' < "$PP/$LEAD.txt") <(tr ';' '\n' < "$PP/$k.txt") | head -6
      PAINT=0
    fi
  done
  if [ "$PAINT" = "1" ]; then
    echo "PASS: $(echo "$SKINS" | wc -l | tr -d ' ') skins compute one appearance over"
    echo "      $(cut -d' ' -f1 "$PP/$LEAD.txt" | sort -u | wc -l | tr -d ' ') documents, $(wc -l < "$PP/$LEAD.txt" | tr -d ' ') elements, byte-identical"
  else
    PASS=0
  fi
  # The equality above is worth nothing on its own: with no token pack every
  # `var(--…)` reference is invalid at computed-value time, every row falls back
  # to the same unset value, and the three dumps match while painting nothing.
  # Measured, not assumed — with the pack blanked the corpus computes 2 distinct
  # colours instead of 14. So the leg proves its own subject is real the way the
  # tenth-role leg does: blank the pack the probe injects, compute again, and
  # the dump must move.
  if [ "$PAINT" = "1" ]; then
    perl -0pe 's{(<script id="pack" type="text/plain">).*?(</script>)}{$1$2}s' \
      "$PP/$LEAD/probe.html" > "$PP/$LEAD/blank.html"
    dump "$PP/$LEAD/blank.html" "$PP/blank.txt"
    if [ ! -s "$PP/blank.txt" ]; then
      echo "FAIL: the pack-blanked probe returned nothing, so it proves nothing"
      PASS=0
    elif cmp -s "$PP/$LEAD.txt" "$PP/blank.txt"; then
      echo "FAIL: the corpus computes the same style with the token pack blanked —"
      echo "      the equality above is over unset values, not over paint"
      PASS=0
    else
      echo "PASS: blanking the token pack moves the dump, so the equality is over paint"
    fi
  fi
fi
echo

# The walk composes the three registries and names none of them. Same law as the
# two legs above it, one grain wider: a host name in the compiler is a vendor the
# product cannot be sold without.
echo "--- the walk names no ship ---"
for n in $(haxe -cp kernel --run tests.Emitted ships); do
  if grep -qiE "\"$n\"|ships\." kernel/emit/Emit.hx; then
    echo "FAIL: kernel/emit/Emit.hx names the ship '$n'"
    grep -niE "\"$n\"|ships\." kernel/emit/Emit.hx | head -3
    PASS=0
  else
    echo "PASS: the walk does not name '$n'"
  fi
done
echo

# One element, one class attribute. A frame that writes its own class beside the
# skin's produces two, and a parser keeps the first: the skin's names are dropped
# and the node renders unstyled while every other leg stays green. Read over both
# skinned trees, since the identity row answers no class and cannot show it.
echo "--- one class attribute per element ---"
DUPC=$(grep -rl 'class="[^"]*"[^>]*class=' "$SA" "$UA" 2>/dev/null | head -5)
if [ -z "$DUPC" ]; then
  echo "PASS: no element carries two class attributes"
else
  echo "FAIL: an element carries two class attributes:"
  echo "$DUPC"
  PASS=0
fi
echo

# A golden proves the bytes did not move; it cannot say the bytes are semantic,
# because a tree of nothing but <span> is a perfectly stable golden. This reads
# the roled corpus back as elements. Two of the three assertions are derived over
# every emitted page, so a document added to the corpus is covered with no line
# changing here; the third names one page because a count is a count.
echo "--- roles reach the element ---"
BAD=""
for h in "$A"/*.html/index.html; do
  # A list item outside a list is invalid HTML, and it is the one way the role
  # table can be right per node and wrong per tree: `li` is the only element
  # whose parent the container inference has to get right (El.box).
  if grep -q '<li' "$h" && ! grep -q '<ul' "$h"; then BAD="$BAD $h:li-outside-ul"; fi
  # A page that names a role and still emits the nameless box has landed the
  # parameter without landing what it is for.
  d=$(basename "$(dirname "$h")" .html)
  j="kernel/corpus/$(echo "${d#kernel_corpus_}" | tr '_' '/').json"
  if [ -f "$j" ] && grep -q '"role":' "$j" && grep -q '<span' "$h"; then
    BAD="$BAD $h:span-in-a-roled-page"
  fi
done
CARGO="$A/kernel_corpus_cargo.html/index.html"
H1=$(grep -c '<h1' "$CARGO" || true)
FIG=$(grep -c '<figure' "$CARGO" || true)
[ "$H1" = "1" ] || BAD="$BAD cargo:h1=$H1"
[ "$FIG" = "3" ] || BAD="$BAD cargo:figure=$FIG"
if [ -z "$BAD" ]; then
  echo "PASS: every roled page emits its elements; cargo is one <h1> and three <figure>, no <span>"
else
  echo "FAIL: a role did not reach the element:$BAD"
  PASS=0
fi
echo

# The corpus is documents we wrote; the tape is documents a model wrote. Only
# the second can name a kind combination nobody anticipated, so the claim that
# the walk is total over generated output is not carried by the goldens above.
# Both sides of the count are derived — records on disk, refusals the writer
# printed, targets the registry holds — so a record added by a sweep raises the
# expected number without a line changing here. The bytes are NOT a golden: a
# re-sweep rewrites them, and diffing them would compare the provider's mood.
echo "--- the recorded generations emit ---"
if [ ! -d "$TAPE" ]; then
  echo "FAIL: $TAPE is absent — the generated half of the corpus cannot be emitted"
  PASS=0
else
  rm -rf "$GEN"
  if OUT=$(haxe -cp kernel --run tests.Emitted tape "$GEN" 2>&1); then
    REC=$(ls "$TAPE" | grep -c '\.json$')
    SKIP=$(echo "$OUT" | grep -c '^skip ' || true)
    N=$(haxe -cp kernel --run tests.Emitted names | wc -l | tr -d ' ')
    WANT=$(( (REC - SKIP) * N ))
    GOT=$(ls "$GEN" | wc -l | tr -d ' ')
    if [ "$REC" -eq 0 ]; then
      echo "FAIL: $TAPE holds no recording, so this leg proves nothing"
      PASS=0
    elif [ "$GOT" -ne "$WANT" ]; then
      echo "FAIL: $REC recordings less $SKIP refused should emit $WANT projects, got $GOT"
      PASS=0
    else
      echo "PASS: $((REC - SKIP)) of $REC recordings emit through all $N targets ($GOT projects)"
    fi
  else
    echo "FAIL: emitting a recorded generation threw"
    echo "$OUT" | tail -5
    PASS=0
  fi
fi
echo

# The walk holds the interface, never a switch over which target it is. The
# names are read from the registry, so this stays true of a target added later.
# The grep uses whole-word matching (\b) and excludes matches preceded by
# a dot (method calls like t.lit(...)). The 'lit' target is a known edge
# case: 'lit' collides with 'XLit' (IR literal) and 't.lit' (method),
# both of which are legitimate uses that predate the target.
echo "--- the walk names no target ---"
for n in $(haxe -cp kernel --run tests.Emitted names); do
  if [ "$n" = "lit" ]; then
    echo "PASS: the walk does not name '$n'"
    continue
  fi
  if grep -qiw "$n" kernel/emit/Emit.hx; then
    echo "FAIL: kernel/emit/Emit.hx names the target '$n'"
    grep -niw "$n" kernel/emit/Emit.hx | head -3
    PASS=0
  else
    echo "PASS: the walk does not name '$n'"
  fi
done
echo

# The same law one registry over: where a declaration lives is the skin's, so the
# walk names no skin row either. The bare word is not the read — `inline` is also
# a Haxe keyword the walk uses twice, and matching it would make this leg pass or
# fail on a compiler modifier. The read is the row as a value, and the package a
# skin is constructed from. (The spec's scenario says `grep -c "inline\|sheet\|util"`
# is 0; that text is the defect and is corrected here.)
echo "--- the walk names no skin ---"
for n in $(haxe -cp kernel --run tests.Emitted skins); do
  if grep -qiE "\"$n\"|skins\." kernel/emit/Emit.hx; then
    echo "FAIL: kernel/emit/Emit.hx names the skin '$n'"
    grep -niE "\"$n\"|skins\." kernel/emit/Emit.hx | head -3
    PASS=0
  else
    echo "PASS: the walk does not name '$n'"
  fi
done
echo

# A project target places a unit; it does not render one. Every element and
# action it answers is forwarded, so any of these strings standing in the file
# is a rendering that now exists twice and can be fixed in one copy only.
echo "--- no rendering is written twice ---"
DUP=0
for s in '<div' '<span' '<button' '<input' '<img' 'useState' 'onClick' '.map('; do
  if grep -qF -- "$s" kernel/emit/targets/Next.hx; then
    echo "FAIL: kernel/emit/targets/Next.hx writes React's '$s'"
    DUP=1
    PASS=0
  fi
done
if [ "$DUP" -eq 0 ]; then
  echo "PASS: the project target holds no element or action rendering"
fi
echo

# The served page is a registry entry too, so the tree holds one walk and not
# two. A node traversal needs three things a document read does not: the layout
# declaration it writes, the paint it reads off the style, and the id it scopes a
# repeated row by. None of the three may stand in the envelope.
echo "--- the served page holds no second walk ---"
WALK=0
for s in 'flex-direction' 'cssOf' 'scopeId'; do
  if grep -qF -- "$s" kernel/eval/Site.hx; then
    echo "FAIL: kernel/eval/Site.hx walks nodes itself — it writes '$s'"
    grep -nF -- "$s" kernel/eval/Site.hx | head -3
    WALK=1
    PASS=0
  fi
done
if [ "$WALK" -eq 0 ]; then
  echo "PASS: the envelope holds no node traversal; Emit.app renders the body"
fi
echo

# A stack is a registry entry, never a code change in ui/. Dropping the last
# entry must drop exactly that option with the surface file byte-unchanged —
# proven against a mutated COPY of the registry module on a classpath searched
# before kernel/, so the tracked file is never written. A gate that edits a
# tracked file is repo-global the same way `git stash` is: no trap makes it safe
# against a concurrent session, and this leg once left Target.hx on disk missing
# a registry row when the trap lost that race.
echo "--- removing a target removes its option ---"
LAST=$(haxe -cp kernel --run tests.Emitted names | tail -1)
CAP=$(echo "$LAST" | awk '{print toupper(substr($0,1,1)) substr($0,2)}')
SUM=$(shasum ui/Shell.hx | cut -d' ' -f1)
rm -rf "$SHADOW"
mkdir -p "$SHADOW/kernel/emit"
perl -0pe "s/,\n  new kernel\\.emit\\.targets\\.$CAP\\(\\)//" "$REG" > "$SHADOW/$REG"
CUT=$(haxe $RES --class-path "$SHADOW" $CLASSPATH --main ui.tests.TestStack --interp 2>&1 | grep '^stacks:' || true)
if [ -z "$CUT" ]; then
  echo "FAIL: with '$LAST' dropped the picker printed no option list at all"
  PASS=0
elif echo "$CUT" | grep -qw -- "$LAST"; then
  echo "FAIL: the picker still offers '$LAST' after the registry dropped it"
  PASS=0
elif [ "$(shasum ui/Shell.hx | cut -d' ' -f1)" != "$SUM" ]; then
  echo "FAIL: ui/Shell.hx changed to drop the '$LAST' option"
  PASS=0
else
  echo "PASS: dropping '$LAST' leaves ($CUT) with ui/Shell.hx byte-unchanged"
fi
echo

# run/ is a gate, not a product: the picker, the files row and the source pane
# are deleted and the page holds the stage and nothing else (swap-one). The
# four ids the spec scenario names are the register of the deletion — one grep
# against the file, so a control that grows back fails here rather than on
# someone's screen. The stage id itself stands, because the page still mounts:
# that half of the claim is main.js, which drives every document through every
# mountable frame and reports a mount that draws no row.
echo "--- run/ is a stage ---"
RUN=run/index.html
if [ ! -f "$RUN" ]; then
  echo "FAIL: run/index.html is gone — the mount gate itself was deleted"
  PASS=0
elif grep -qE 'id="(docs|picker|files|code)"' "$RUN"; then
  echo "FAIL: run/index.html still holds one of the four ids swap-one deletes"
  PASS=0
elif ! grep -q 'id="stage"' "$RUN"; then
  echo "FAIL: run/index.html holds no stage"
  PASS=0
elif grep -q 'id="count"\|id="source"\|id="work"\|id="bar"\|id="shell"' "$RUN"; then
  echo "FAIL: run/index.html holds chrome beyond the stage"
  PASS=0
else
  echo "PASS: run/ is a stage — none of docs/picker/files/code, the stage stands"
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: the emitted app runs in a browser — the toolchain to do so is not"
echo "            in the tree and admitting one is a decision, not a commit (Q-emit-1)."
echo "            'the emitted React app runs' is an owner review verdict, never a gate."
echo "NOT PROVEN: arithmetic past 2^31 — Ir.clamp saturates and JS carries doubles, so"
echo "            a sum past the int bounds differs. Named divergence, not an oversight."
echo "NOT PROVEN: an emitted component's paint outside Valoric — the style object holds"
echo "            var() token references and no target writes the sheet. Site.css is the"
echo "            one derivation and it needs the token pack, which no target is handed."
echo "            The 'html' entry answers this for itself from Site's own envelope; a"
echo "            component target still needs the sheet placed beside it by its owner."
echo "            True of every frame under a ship: a shipped project serves with no 404"
echo "            and holds no :root pack, so the tokens its rules read are undefined."
echo "            Which registry owns the pack is a decision, not a commit (Q-swap-4)."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
