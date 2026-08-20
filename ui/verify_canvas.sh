#!/bin/bash
set -e

RES="--resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter --resource kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu --resource $PWD/bin/creations.json@creations"
RES_CLOCK="--resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter --resource kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu"
PORT="${CANVAS_PORT:-8117}"
REVIEW="${REVIEW_PORT:-8011}"
GOLDEN="ui/tests/golden/frame.txt"

# The gate never runs while the review port is bound: the live review is the
# user's instrument, and this script rebuilds the artifact under their eyes.
if lsof -nP -iTCP:"$REVIEW" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "REFUSED: the review port $REVIEW is bound — the gate waits for the review to end"
  exit 1
fi

# The gate's own port must be its server's, or every headless leg reads a page
# a stranger serves — a server whose owner can stop it mid-run, leaving the
# later legs connection-refused error pages. A bound canvas port is a foreign
# server, and a gate that runs against one is not measuring this tree.
if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "REFUSED: the canvas port $PORT is bound — no foreign server may serve the gate's legs"
  exit 1
fi

echo "========================================"
echo " canvas: Workbench Projection Gate"
echo "========================================"
echo

PASS=1
mkdir -p bin

run_test() {
  local name="$1" main="$2"
  echo "--- $name ---"
  if haxe $RES --main "$main" --interp 2>&1; then
    echo "PASS: $name"
  else
    echo "FAIL: $name"
    PASS=0
  fi
  echo
}

# An illegal state must be rejected by the compiler, not by a test.
neg_test() {
  local main="$1"
  if haxe $RES --main "ui.tests.neg.$main" --interp >/dev/null 2>&1; then
    echo "FAIL: ui.tests.neg.$main compiled — the algebra is not closed"
    PASS=0
  else
    echo "PASS: ui.tests.neg.$main refused by the type checker"
  fi
}

echo "--- token law (ds/lint.sh over ui/) ---"
if LINT_DIRS=ui bash ds/lint.sh > bin/lint_ui.txt 2>&1; then
  echo "PASS: no raw value in ui/"
else
  echo "FAIL: lint violations in ui/"
  grep -E ':[0-9]+:' bin/lint_ui.txt | head -10
  PASS=0
fi
# A lint that cannot fail proves nothing about the source it passed.
if LINT_DIRS=ui/tests/fixtures LINT_SKIP= bash ds/lint.sh > bin/lint_bad.txt 2>&1; then
  echo "FAIL: the dirty fixture passed the lint"
  PASS=0
else
  HEX=$(grep -c 'raw hex color literal' bin/lint_bad.txt || true)
  PX=$(grep -c 'not in token set' bin/lint_bad.txt || true)
  if [ "$HEX" -ge 1 ] && [ "$PX" -ge 1 ]; then
    echo "PASS: the dirty fixture fails, naming the hex and the off-lattice px"
  else
    echo "FAIL: the dirty fixture failed without naming both violations"
    PASS=0
  fi
fi

# Chrome marks state with a role; a creation wears a tone. The Paint sum keeps
# the two vocabularies apart by type, so the neutrality law is a grep for the
# six toned constructors in chrome source. Comments may name a tone — the
# exclusion is the one ds/lint.sh's mode-pack check uses at the file grain.
echo "--- chrome neutrality (ui/ names no toned paint) ---"
TONED=$(grep -rnE '\bP(Ink|Paper|Blue|Amber|Green|Red)\b' ui --include='*.hx' | grep -vE '^[^:]+:[0-9]+: *//' || true)
if [ -z "$TONED" ]; then
  echo "PASS: every paint named in ui/ is a PRole — the chrome is achromatic"
else
  echo "FAIL: ui/ names a toned paint; chrome marks state with a role, a creation wears a tone"
  echo "$TONED"
  PASS=0
fi
echo

# One page declaration drives the rail, the Page menu group and the ⌘n chords.
# A second array literal enumerating the pages is a second source of truth, so
# the gate counts them: exactly one is the law, two is the defect the grep names.
echo "--- single page declaration (one array literal enumerates the pages) ---"
PAGESETS=$(grep -rnE 'Array<PageKind>\s*=\s*\[P(Design|Logic|Motion)' ui --include='*.hx' || true)
N=$(echo "$PAGESETS" | grep -c 'Array<PageKind>' || true)
if [ "$N" -eq 1 ]; then
  echo "PASS: exactly one page declaration — $PAGESETS"
else
  echo "FAIL: $N page declarations (exactly one is the law)"
  echo "$PAGESETS"
  PASS=0
fi
echo

echo "--- negative compile ---"
neg_test "NegDraw"
neg_test "NegColor"
echo

run_test "token roles"  "ui.tests.TestTok"
run_test "projection"   "ui.tests.TestProject"
run_test "workspace"    "ui.tests.TestShell"
run_test "history"      "ui.tests.TestHist"
run_test "edit"         "ui.tests.TestEdit"
run_test "corpus"       "ui.tests.TestLog"
run_test "camera"       "ui.tests.TestCam"
run_test "wheel"        "ui.tests.TestWheel"
run_test "snap"         "ui.tests.TestSnap"
run_test "clock"        "ui.tests.TestClock"
run_test "stack"        "ui.tests.TestStack"
run_test "bid"          "ui.tests.TestBid"
run_test "interaction"  "ui.tests.TestInteraction"

# The no-stack law: history is the version DAG, so the workbench holds no
# collection of undo entries and no second copy of the runtime to roll back to.
# The ledger's own storage (Hist.versions, Hist.ops) is the exemption, and it
# is named here so a new one cannot arrive unnamed.
# The words are the undo concept, never the bare word "stack": "stack" names
# the emit-target registry (stacks(), st.stack) in this codebase, a different
# concept that has nothing to do with undo history.
echo "--- history is the ledger, not a stack ---"
CODE=$(grep -nE 'undos|redos|snapshots|undoStack|redoStack|snapshotStack|Array<Rt>|Array<Snapshot>|Array<Undo>|Array<Redo>' ui/*.hx | grep -vE '^[^:]+:[0-9]+: *//' || true)
STACK=$(echo "$CODE" | grep -E '.' || true)
LEDG=$(grep -cE 'Array<Op>|Array<Version>' ui/Hist.hx || true)
OTHER=$(grep -lE 'Array<Op>|Array<Version>' ui/*.hx | grep -v 'ui/Hist.hx' || true)
if [ -z "$STACK" ] && [ -z "$OTHER" ] && [ "$LEDG" -ge 2 ]; then
  echo "PASS: no undo stack exists; the two op collections are the ledger's own"
else
  echo "FAIL: a history collection exists outside the ledger"
  [ -n "$STACK" ] && echo "$STACK"
  [ -n "$OTHER" ] && echo "  op storage outside Hist.hx: $OTHER"
  PASS=0
fi

# One pointer contract: both canvases are picked by the same handler, so the
# graph cannot answer a press differently from the artboard. A canvas that
# binds its own handler is the D40 defect this refuses.
echo "--- one handler, two canvases ---"
OWN=$(grep -cE '^\s+(cv|gcv)\.onpointer' ui/Shell.hx || true)
ONE=$(grep -cE '^\s+p\.c\.onpointerdown' ui/Shell.hx || true)
BOUND=$(grep -cE '^\s+pick\(\{c: ' ui/Shell.hx || true)
PIC=$(grep -cE 'gcv\.setAttribute\("role", "img"\)' ui/Shell.hx || true)
if [ "$OWN" -eq 0 ] && [ "$ONE" -eq 1 ] && [ "$BOUND" -eq 2 ] && [ "$PIC" -eq 0 ]; then
  echo "PASS: one press handler serves both canvases; the graph is no longer a picture"
else
  echo "FAIL: canvas handlers own=$OWN shared=$ONE bound=$BOUND role-img=$PIC"
  PASS=0
fi
echo

# One mapping between client pixels and the scene. The region origin is read in
# exactly one place, inside Cam, so a hit, an overlay and a ruler cannot disagree
# about where the scene starts. A second reader is a second mapping the moment
# the camera gains a pan term, and it already has one.
echo "--- one region-origin read ---"
RECT=$(grep -c 'getBoundingClientRect' ui/*.hx ui/tests/*.hx | grep -v ':0$' || true)
CAMR=$(grep -c 'getBoundingClientRect' ui/Cam.hx || true)
TOTL=$(grep -o 'getBoundingClientRect' ui/*.hx ui/tests/*.hx | wc -l | tr -d ' ')
if [ "$TOTL" -eq 1 ] && [ "$CAMR" -eq 1 ]; then
  echo "PASS: getBoundingClientRect appears exactly once, inside ui/Cam.hx"
else
  echo "FAIL: $TOTL region reads, $CAMR of them in Cam.hx"
  echo "$RECT"
  PASS=0
fi
echo

# Single write path: the runtime moves in exactly one place, so no surface can
# change the document without leaving a version behind.
SEAM=$(grep -cE '^\s+rt = ' ui/Shell.hx || true)
if [ "$SEAM" -le 2 ]; then
  echo "PASS: the runtime moves through one seam ($SEAM assignments: mount, land)"
else
  echo "FAIL: $SEAM runtime assignments — a write path bypasses the ledger"
  grep -nE '^\s+rt = ' ui/Shell.hx
  PASS=0
fi
echo

# The projection is pure, so the same document must produce the same bytes on
# every target — a canvas that drifts between targets cannot be replayed.
echo "--- golden frame: three targets, one byte sequence ---"
if haxe $RES --main ui.tests.Golden --interp > bin/frame_eval.txt 2>&1; then
  if diff -q "$GOLDEN" bin/frame_eval.txt >/dev/null; then
    echo "PASS: eval matches the committed golden frame"
  else
    echo "FAIL: eval drifts from $GOLDEN"
    diff "$GOLDEN" bin/frame_eval.txt | head -10
    PASS=0
  fi
  if command -v node >/dev/null 2>&1; then
    haxe $RES --main ui.tests.Golden --js bin/frame.js >/dev/null 2>&1
    node bin/frame.js > bin/frame_js.txt
    if diff -q bin/frame_eval.txt bin/frame_js.txt >/dev/null; then
      echo "PASS: js is byte-identical to eval"
    else
      echo "FAIL: js drifts from eval"
      diff bin/frame_eval.txt bin/frame_js.txt | head -10
      PASS=0
    fi
  else
    echo "NOT PROVEN: js frame parity — node not available"
  fi
  if haxe $RES --main ui.tests.Golden --cpp bin/frame_cpp >/dev/null 2>&1; then
    ./bin/frame_cpp/Golden > bin/frame_cpp.txt
    if diff -q bin/frame_eval.txt bin/frame_cpp.txt >/dev/null; then
      echo "PASS: cpp is byte-identical to eval"
    else
      echo "FAIL: cpp drifts from eval"
      diff bin/frame_eval.txt bin/frame_cpp.txt | head -10
      PASS=0
    fi
  else
    echo "NOT PROVEN: cpp frame parity — hxcpp build unavailable"
  fi
else
  echo "FAIL: the golden payload did not build"
  PASS=0
fi
echo

# Canon 13's decade bet: a new renderer is a registry entry, never a rewrite.
# Proven by patching a dummy backend into a throwaway copy of the tree and
# rebuilding the shell and the projection untouched — no residue in the repo.
echo "--- closed extension (dummy backend) ---"
TMP=$(mktemp -d)
cp -R ui "$TMP/ui"
ln -s "$PWD/kernel" "$TMP/kernel"
ln -s "$PWD/ds" "$TMP/ds"
sed -i '' -e 's/enum BackendKind { BkCanvas2d; }/enum BackendKind { BkCanvas2d; BkDummy; }/' \
  -e '/^      case BkCanvas2d: canvas2d(mount);$/a\
      case BkDummy: canvas2d(mount);' "$TMP/ui/Backend.hx"
if (cd "$TMP" && haxe $RES --main ui.Main --js /dev/null >/dev/null 2>&1); then
  # and Shell.hx / Project.hx must be byte-identical to the ones in the repo
  if diff -q ui/Shell.hx "$TMP/ui/Shell.hx" >/dev/null && diff -q ui/Project.hx "$TMP/ui/Project.hx" >/dev/null; then
    echo "PASS: a new BackendKind compiles with Shell.hx and Project.hx untouched"
  else
    echo "FAIL: the dummy backend required edits outside the registry"
    PASS=0
  fi
else
  echo "FAIL: adding a BackendKind member broke the build outside the registry"
  PASS=0
fi
rm -rf "$TMP"
echo

# clock
#
# A run writes the clock cell and nothing else. `ui.tests.TestClock` asserts
# that above; this proves the assertion can fail, by reverting the advance to
# the every-TInt behaviour it replaced inside a throwaway copy of the tree. No
# residue in the repo. The kernel half of this capability — the two gate-2
# refusals, the fixture byte-identity and the no-timer grep — is gated where it
# lives, in kernel/verify_ircore.sh, and is not restated here: a list written
# twice is a list that drifts.
echo "--- clock: only the clock moves (falsified) ---"
TMP=$(mktemp -d)
cp -R ui "$TMP/ui"
ln -s "$PWD/kernel" "$TMP/kernel"
ln -s "$PWD/ds" "$TMP/ds"
sed -i '' -e 's|return Eval.pulse(r, \[{cell: id, val: VInt(cur + ms)}\]);|var ds = [{cell: id, val: VInt(cur + ms)}]; for (c in r.app.cells) if (c.id != id) switch Eval.cellVal(r, c.id) { case VInt(n): ds.push({cell: c.id, val: VInt(n + ms)}); case _: {} }; return Eval.pulse(r, ds);|' "$TMP/ui/Shell.hx"
RED="$PWD/bin/clock_red.txt"
if ! grep -q 'for (c in r.app.cells) if (c.id != id)' "$TMP/ui/Shell.hx"; then
  echo "FAIL: the advance seam moved — the every-TInt revert did not apply"
  PASS=0
elif (cd "$TMP" && haxe $RES_CLOCK --main ui.tests.TestClock --interp > "$RED" 2>&1); then
  echo "FAIL: an advance that writes every TInt cell passed the clock test"
  PASS=0
elif grep -q 'a run moved "count"' "$RED"; then
  echo "PASS: the every-TInt revert is rejected, naming the cell that moved"
else
  echo "FAIL: the revert failed without naming the cell a run must not move"
  head -5 "$RED"
  PASS=0
fi
rm -rf "$TMP"
echo

# The same document walked through the same recorded deltas on all three
# targets. The kernel that builds the page is the kernel that serves it, so a
# clock whose bytes drift between eval, node and C++ is a page that cannot be
# replayed — the same law kernel/verify_ircore.sh holds over serialization,
# here held over a run. `ui.tests.TestClock` prints without Sys for exactly
# this reason.
echo "--- clock: three-target replay ---"
if haxe $RES_CLOCK --main ui.tests.TestClock --cpp bin/clock_cpp >/dev/null 2>&1; then
  ./bin/clock_cpp/TestClock > bin/clock_cpp.txt 2>&1
  haxe $RES_CLOCK --main ui.tests.TestClock --interp > bin/clock_interp.txt 2>&1
  if diff -q bin/clock_interp.txt bin/clock_cpp.txt >/dev/null; then
    echo "PASS: cpp is byte-identical to interp over the recorded delta sequence"
  else
    echo "FAIL: the clock replay drifts between cpp and interp"
    diff bin/clock_interp.txt bin/clock_cpp.txt | head -10
    PASS=0
  fi
  if command -v node >/dev/null 2>&1; then
    if haxe $RES_CLOCK --main ui.tests.TestClock --js bin/clock.js >/dev/null 2>&1; then
      node bin/clock.js > bin/clock_js.txt 2>&1
      if diff -q bin/clock_cpp.txt bin/clock_js.txt >/dev/null; then
        echo "PASS: js is byte-identical to cpp (12-delta replay, canonical state)"
      else
        echo "FAIL: the clock replay drifts between js and cpp"
        diff bin/clock_cpp.txt bin/clock_js.txt | head -10
        PASS=0
      fi
    else
      echo "FAIL: ui.tests.TestClock does not build on js"
      PASS=0
    fi
  else
    echo "NOT PROVEN: js clock replay — node not available"
  fi
else
  echo "FAIL: ui.tests.TestClock does not build on cpp"
  PASS=0
fi
echo

# anim
#
# Keyframes, easing and springs on the clock edge. The kernel half — the
# additive-only golden byte-identity, the five gate-2 refusals, the sampled-
# value leg and the spring-overshoot leg — is asserted by kernel/tests/TestAnim,
# run here with the kernel on the classpath (the canvas gate's cwd is ui/). The
# easing curves themselves are TestAnimSmoke. The scrub leg is the `scrub` leg
# of ui.tests.TestClock, run as "clock" above. The three-target replay of an
# animated document is TestAnimThree, printed without Sys so eval, node and C++
# can be diffed.
echo "--- anim: golden byte-identity, refusals, sampled value, spring overshoot ---"
if haxe -cp kernel --main tests.TestAnim --interp > bin/anim.txt 2>&1; then
  echo "PASS: anim kernel (goldens, refusals, sampled value, spring overshoot)"
else
  echo "FAIL: anim kernel"
  PASS=0
fi
if haxe -cp kernel --main tests.TestAnimSmoke --interp > bin/anim_smoke.txt 2>&1; then
  echo "PASS: anim easing curves"
else
  echo "FAIL: anim easing curves"
  PASS=0
fi
echo

# Falsified: reverting task 5's sampling branch to raw-clock behaviour must fail
# the sampled-value leg — proving the assertion is load-bearing and the anim is
# what feeds the slot, not the raw millisecond count. Done in a throwaway copy
# of the kernel; no residue in the repo.
echo "--- anim: sampled value is the anim, not the raw clock (falsified) ---"
TMP=$(mktemp -d)
cp -R kernel "$TMP/kernel"
# Revert the sampling branch: the `if` is dead, so a clock edge with an anim now
# binds the raw cell value and the slot reads "500" at clock 500, not the
# sampled "50".
sed -i '' 's|if (e.anim != null) {|if (false) {|' "$TMP/kernel/eval/Eval.hx"
RED="$PWD/bin/anim_red.txt"
if ! grep -q 'if (false)' "$TMP/kernel/eval/Eval.hx"; then
  echo "FAIL: the sampling branch moved — the revert did not apply"
  PASS=0
elif (cd "$TMP" && haxe -cp kernel --main tests.TestAnim --interp > "$RED" 2>&1); then
  echo "FAIL: raw-clock binding passed the anim test"
  PASS=0
elif grep -q 'sampled value 50 at clock 500' "$RED"; then
  echo "PASS: raw-clock revert is rejected, naming the sampled value"
else
  echo "FAIL: the revert failed without naming the sampled value"
  head -5 "$RED"
  PASS=0
fi
rm -rf "$TMP"
echo

echo "--- anim: three-target replay of an animated document ---"
if haxe -cp kernel --main tests.TestAnimThree --cpp bin/anim_cpp >/dev/null 2>&1; then
  ./bin/anim_cpp/TestAnimThree > bin/anim_cpp.txt 2>&1
  haxe -cp kernel --main tests.TestAnimThree --interp > bin/anim_interp.txt 2>&1
  if diff -q bin/anim_interp.txt bin/anim_cpp.txt >/dev/null; then
    echo "PASS: cpp is byte-identical to interp over the animated replay"
  else
    echo "FAIL: the animated replay drifts between cpp and interp"
    diff bin/anim_interp.txt bin/anim_cpp.txt | head -10
    PASS=0
  fi
  if command -v node >/dev/null 2>&1; then
    if haxe -cp kernel --main tests.TestAnimThree --js bin/anim.js >/dev/null 2>&1; then
      node bin/anim.js > bin/anim_js.txt 2>&1
      if diff -q bin/anim_cpp.txt bin/anim_js.txt >/dev/null; then
        echo "PASS: js is byte-identical to cpp (animated replay)"
      else
        echo "FAIL: the animated replay drifts between js and cpp"
        diff bin/anim_cpp.txt bin/anim_js.txt | head -10
        PASS=0
      fi
    else
      echo "FAIL: TestAnimThree does not build on js"
      PASS=0
    fi
  else
    echo "NOT PROVEN: js animated replay — node not available"
  fi
else
  echo "FAIL: TestAnimThree does not build on cpp"
  PASS=0
fi
echo

# sect
#
# The golem loop's three phases, by their controls. The idle phase's controls
# are the registry rows the acting walk drives; the waiting phase renders a
# value and no control; the holding phase's two controls stand in the strip,
# outside the acting walk's region, bound to the same `run` seam the rows go
# through. Every control the page raises is a `ctl cmd` button carrying a
# dispatch to the seam — the strip's pair to run(), the popover's rows to
# their acts — so the count below is the whole set, and a control that
# rendered with nothing behind it would be a button the set does not name.
echo "--- sect: every phase's control dispatches to the seam ---"
STRIP=$(grep -c 'for (n in \["Accept", "Reject"\]) {' ui/Shell.hx || true)
RUNB=$(grep -c 'b.onclick = function(e) { e.stopPropagation(); run(n); };' ui/Shell.hx || true)
CTLS=$(grep -c 'el("button", "ctl cmd")' ui/Shell.hx || true)
ACTB=$(grep -c 'b.onclick = function(_) grab();' ui/Shell.hx || true)
COPYB=$(grep -c 'b.onclick = function(_) copy();' ui/Shell.hx || true)
if [ "$STRIP" -eq 1 ] && [ "$RUNB" -eq 1 ] && [ "$CTLS" -eq 3 ] && [ "$ACTB" -eq 1 ] && [ "$COPYB" -eq 1 ]; then
  echo "PASS: the strip raises the holding phase's pair (Accept, Reject), each bound"
  echo "      to run(); the waiting phase renders a value, no control; and the"
  echo "      popover's two rows dispatch to their acts"
else
  echo "FAIL: a control exists without its dispatch to the seam"
  echo "  strip loop: $STRIP  run-bound: $RUNB  ctl cmd buttons: $CTLS  acts: $ACTB/$COPYB"
  PASS=0
fi
echo

echo "--- page build ---"
if haxe $RES --main ui.Main --js bin/canvas.js 2>&1; then
  echo "PASS: ui.Main compiles to one static artifact ($(wc -c < bin/canvas.js) bytes)"
else
  echo "FAIL: the page did not build"
  PASS=0
fi
echo

# The 100ms law is measured on the served page, not asserted in a comment.
echo "--- first render, console, accessible projection (headless) ---"
CHROME=""
for c in "google-chrome" "chromium" "chromium-browser"; do
  command -v "$c" >/dev/null 2>&1 && CHROME="$c" && break
done
[ -z "$CHROME" ] && [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ] \
  && CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

if [ -n "$CHROME" ]; then
  # The slowrender leg below overwrites the served bundle with a build that
  # deliberately blows the bound. Restoring it sequentially is not enough: an
  # interrupt between the two leaves that build as the reviewable artifact, so
  # the restore is bound to the exit path.
  clean() { haxe $RES --main ui.Main --js bin/canvas.js >/dev/null 2>&1; }

  python3 -m http.server "$PORT" >/dev/null 2>&1 &
  SRV=$!
  trap 'kill $SRV 2>/dev/null || true; clean' EXIT INT TERM
  sleep 1

  # One headless invocation, sentinel-capped. Two machine facts, measured the
  # way the emit gate's computed leg measured them (Chrome 150, macOS): new
  # headless with a virtual time budget never writes the dump — the page's own
  # frame loop holds the virtual clock and the budget never expires — while
  # `--headless=old` writes the whole DOM in ~5s and then stays up. So the wait
  # is on the sentinel the page itself ends with — the closing `</html>` — never
  # on the exit code, and the process is killed after it. The wall cap stays:
  # a dump that never arrives is a hang, not a slower page, and `load` retries
  # once on a miss, the way the emit gate's computed leg does.
  chrome_dump() {
    local out="$1" url="$2"; shift 2
    local profile="$PWD/bin/chrome-profile-$$" cpid i
    rm -rf "$profile"
    : > "$out"
    "$CHROME" --headless=old --disable-gpu --no-sandbox --no-first-run \
      --no-default-browser-check --disable-background-networking \
      --user-data-dir="$profile" "$@" --dump-dom "$url" > "$out" 2>/dev/null &
    cpid=$!
    i=0
    while kill -0 "$cpid" 2>/dev/null && [ "$i" -lt 120 ]; do
      grep -q '</html>' "$out" 2>/dev/null && break
      i=$((i + 1)); sleep 1
    done
    kill "$cpid" 2>/dev/null || true
    pkill -9 -f "$profile" 2>/dev/null || true
    wait "$cpid" 2>/dev/null || true
    rm -rf "$profile" 2>/dev/null || true
    [ -s "$out" ] && grep -q '</html>' "$out"
  }

  # A run cut by the cap is a run that may not have painted. The caller names
  # the marker its dump must carry; a dump without it is retried once.
  load() {
    local out="$1" marker="$2" url="$3"; shift 3
    chrome_dump "$out" "$url" "$@" || true
    if [ ! -s "$out" ] || ! grep -q "$marker" "$out"; then
      chrome_dump "$out" "$url" "$@" || true
    fi
  }

  # The selftest's last verdict is `band`, so a dump serialized mid-flight —
  # the budget expired while the harness was still driving — carries no band
  # and is retried once. The budget itself is generous for the same reason:
  # the harness finishes inside it instead of being serialized mid-work.
  load bin/dom.html 'id="band"' "http://localhost:$PORT/ui/index.html?selftest" \
    --virtual-time-budget=20000 --timeout=60000 --window-size=1280,800
  if haxe --run ui.tests.Audit bin/dom.html && haxe --run ui.tests.Audit fr bin/dom.html; then
    echo "PASS: first render inside the bound, six regions, self-test verdicts clean,"
    echo "      four states per control class, every chrome control focusable"
  else
    echo "FAIL: the served page did not meet the bound / the DOM audit"
    PASS=0
  fi

  # D68 rule 1: a box is sized by its slot, never by what stands in it. No
  # interp test can see a DOM box, so the toolbar's geometry is read off the
  # served page — every `.top` child renders at least its content's width,
  # auto-sized ones at exactly it, and no two of them intersecting. The
  # measuring script is generated here rather than shipped in ui/index.html:
  # the page under test carries no instrument of its own.
  cat > bin/ov_probe.js <<'PROBE'
<script>
addEventListener("load", function(){ setTimeout(ovMeasure, 400); });
function ovMeasure(){
  var out = document.createElement("pre"); out.id = "ov";
  var bar = document.querySelector(".top");
  if (!bar) { out.textContent = "OVERLAP none: no .top region"; document.body.appendChild(out); return; }
  function nm(e){ var c = (e.getAttribute("class")||"").split(" ").filter(Boolean).join("."); return e.tagName.toLowerCase() + (c ? "."+c : ""); }
  var ks = [];
  for (var i=0;i<bar.children.length;i++){ var r = bar.children[i].getBoundingClientRect(); if (r.width>0 && r.height>0) ks.push(bar.children[i]); }
  var host = document.createElement("div");
  // visibility:hidden still lays out, so the host measures without an
  // off-lattice offset the token lint would refuse.
  host.style.cssText = "position:absolute;visibility:hidden;top:0;display:flex;align-items:center;";
  document.body.appendChild(host);
  var lines = [], bad = [], dials = 0;
  ks.forEach(function(e){
    var r = e.getBoundingClientRect();
    var c = e.cloneNode(true);
    c.style.flex = "none"; c.style.width = "max-content"; c.style.marginLeft = "0"; c.style.marginRight = "0";
    host.appendChild(c);
    var iw = c.getBoundingClientRect().width;
    var w0 = parseFloat(e.style.width);
    lines.push(nm(e)+" x="+r.x.toFixed(1)+" w="+r.width.toFixed(1)+" fit="+iw.toFixed(1));
    if (isFinite(w0) && w0 > 0) {
      // A pick declares its own box — the widest word its scale can hold
      // (D68.1) — so the box is compared to the declaration, never to the
      // value standing in it, which is narrower by design. Three ways the
      // declaration can lie: the slot does not hold the word, the flex row
      // squeezed the box below its slot, or a growable neighbour stretched
      // it past the slot.
      dials++;
      if (r.width + 0.5 < iw) bad.push("SHRUNK "+nm(e)+" w="+r.width.toFixed(1)+" under fit "+iw.toFixed(1));
      if (r.width + 0.5 < w0) bad.push("SHRUNK "+nm(e)+" w="+r.width.toFixed(1)+" under slot "+w0.toFixed(1));
      if (r.width - 0.5 > w0) bad.push("STRETCHED "+nm(e)+" w="+r.width.toFixed(1)+" over slot "+w0.toFixed(1));
    } else {
      // A command takes no declared box: it is sized by its content, and a
      // neighbour that stretches or squeezes it is the bar's defect.
      if (r.width + 0.5 < iw) bad.push("SHRUNK "+nm(e)+" w="+r.width.toFixed(1)+" under fit "+iw.toFixed(1));
      if (r.width - 0.5 > iw) bad.push("STRETCHED "+nm(e)+" w="+r.width.toFixed(1)+" over fit "+iw.toFixed(1));
    }
  });
  host.remove();
  for (var i=0;i<ks.length;i++) for (var j=i+1;j<ks.length;j++){
    var a=ks[i].getBoundingClientRect(), b=ks[j].getBoundingClientRect();
    if (a.left < b.right-0.5 && b.left < a.right-0.5 && a.top < b.bottom-0.5 && b.top < a.bottom-0.5)
      bad.push("INTERSECT "+nm(ks[i])+" x "+nm(ks[j]));
  }
  out.textContent = "OVERLAP n="+ks.length+" d="+dials+"\n"+lines.join("\n")+"\n"+(bad.length ? bad.join("\n") : "OVERLAP ok");
  document.body.appendChild(out);
}
</script>
PROBE
  cat ui/index.html bin/ov_probe.js > bin/ov.html

  ov_read() {
    local raw="$1" page="$2"
    load "$raw" '<pre id="ov">' "http://localhost:$PORT/bin/$page" \
      --virtual-time-budget=20000 --timeout=60000 --window-size=1440,900
    tr -d '\r' < "$raw" | sed -n '/<pre id="ov">/,/<\/pre>/p' \
      | sed -e 's|.*<pre id="ov">||' -e 's|</pre>.*||'
  }

  echo "--- toolbar geometry at 1440 (no shrink, no stretch, no overlap) ---"
  ov_read bin/ov_raw.txt ov.html > bin/ov.txt
  OVN=$(sed -n 's/^OVERLAP n=\([0-9]*\) d=\([0-9]*\)$/\1/p' bin/ov.txt)
  OVD=$(sed -n 's/^OVERLAP n=\([0-9]*\) d=\([0-9]*\)$/\2/p' bin/ov.txt)
  if [ "${OVN:-0}" -ge 8 ] && [ "${OVD:-0}" -ge 1 ] && grep -q '^OVERLAP ok$' bin/ov.txt; then
    echo "PASS: $OVN toolbar controls, $OVD a pick standing at its declared box,"
    echo "      none shrinking, none stretching, none intersecting"
  else
    echo "FAIL: a toolbar control does not hold its slot (n=${OVN:-0}, d=${OVD:-0})"
    grep -E '^(SHRUNK|STRETCHED|INTERSECT|OVERLAP none)' bin/ov.txt | head -6
    PASS=0
  fi

  # The measure is real: a pick whose declared box is smaller than its widest
  # content must be rejected by this same leg. The dial's width expression is
  # under-sized in a throwaway copy of the artifact — no rebuild, no residue.
  # The revert is asserted to have applied, so an emit change cannot turn this
  # ablation into a no-op that passes.
  echo "--- the toolbar geometry measure can fail ---"
  sed 's|b.style.width = w + "px"|b.style.width = (w - 8) + "px"|' bin/canvas.js > bin/canvas_ov.js
  if cmp -s bin/canvas.js bin/canvas_ov.js; then
    echo "FAIL: the under-size revert did not apply — the ablation is decorative"
    PASS=0
  else
    sed 's|\.\./bin/canvas\.js|../bin/canvas_ov.js|' bin/ov.html > bin/ov_red.html
    ov_read bin/ov_red_raw.txt ov_red.html > bin/ov_red.txt
    if grep -q '^OVERLAP ok$' bin/ov_red.txt; then
      echo "FAIL: a pick undersized below its widest content passed the geometry measure"
      PASS=0
    elif grep -q '^SHRUNK ' bin/ov_red.txt; then
      echo "PASS: $(grep -m1 '^SHRUNK' bin/ov_red.txt) is rejected"
    else
      echo "FAIL: the under-sized pick failed without naming the shrunk control"
      head -3 bin/ov_red.txt
      PASS=0
    fi
  fi

  # The four-state walk is real: a fixture missing one state must be rejected
  # and named by this same audit.
  echo "--- the four-state audit can fail ---"
  if haxe --run ui.tests.Audit css ui/tests/fixtures/badcss.html > bin/badcss.txt 2>&1; then
    echo "FAIL: a control class missing :hover passed the state walk"
    PASS=0
  elif grep -q 'cmd is missing :hover' bin/badcss.txt; then
    echo "PASS: the fixture fails, naming the class and the missing state"
  else
    echo "FAIL: the fixture failed without naming the missing state"
    PASS=0
  fi

  # The bound is real: a build that spends 150ms before its first frame must
  # be rejected by this same gate. The timing is read from the page's own
  # first-render value (the `fr` mode), never from the structure audit, which
  # has nothing to say about milliseconds.
  echo "--- the 100ms bound can fail ---"
  # The injected delay is a busy spin on performance.now(), which the virtual
  # time budget fast-forwards: a budget-only dump can serialize the page before
  # the spin has cost a real millisecond and report a fast render over a slow
  # build. The real-clock `--timeout` bounds the dump instead, so the spin's
  # real cost lands in the strip (measured: 166-192ms) and the audit reads it.
  if haxe $RES --main ui.Main --js bin/canvas.js -D slowrender >/dev/null 2>&1; then
    load bin/dom_slow.html 'id="band"' "http://localhost:$PORT/ui/index.html?selftest" \
      --virtual-time-budget=20000 --timeout=30000 --window-size=1280,800
    if haxe --run ui.tests.Audit fr bin/dom_slow.html >/dev/null 2>&1; then
      echo "FAIL: a 150ms first render passed the 100ms gate"
      PASS=0
    else
      echo "PASS: an injected 150ms first render is rejected"
    fi
  else
    echo "NOT PROVEN: slowrender build unavailable"
  fi

  # The frame bound on a pan is real too: a build whose frames spend 30ms must
  # be rejected by this same gate. Read from the page's own p99 over 200
  # scripted steps (the `pan` mode), never from the structure audit, which has
  # nothing to say about milliseconds.
  echo "--- the pan frame bound can fail ---"
  # The pan walk scripts 200 steps, each settling on a timer the virtual clock
  # fast-forwards — but the injected 30ms spin is a busy wait on
  # performance.now(), which virtual time does not slow. The real-clock
  # `--timeout` bounds the run the same way the slowrender leg's does.
  if haxe $RES --main ui.Main --js bin/canvas.js -D slowpan >/dev/null 2>&1; then
    load bin/dom_slowpan.html 'id="band"' "http://localhost:$PORT/ui/index.html?selftest" \
      --virtual-time-budget=20000 --timeout=60000 --window-size=1280,800
    if haxe --run ui.tests.Audit pan bin/dom_slowpan.html >/dev/null 2>&1; then
      echo "FAIL: a 30ms pan frame passed the frame bound"
      PASS=0
    else
      echo "PASS: an injected 30ms pan frame is rejected"
    fi
  else
    echo "NOT PROVEN: slowpan build unavailable"
  fi
  clean

  # The acting-control gate. Carrying a handler is not the claim: every control
  # is driven and asserted to have *changed the surface* — the workspace and the
  # status strip, which is where a document change and a session change both
  # come out. The list is read from the page's own registry at runtime
  # (`window.vlr.menu()`, which is `Shell.menu(st.bid)`), never typed here: a
  # name written twice is a name that drifts, and a hardcoded list goes red the
  # moment the registry it copies is renamed.
  #
  # Two passes. A row inert from the opening state is driven again after the
  # whole registry has acted, because a row like Redo has nothing to do to an
  # untouched ledger and that is not a dead control. What survives both passes
  # is inert by construction, and those rows are the golden — a new one is a
  # red naming it.
  #
  # A rendered control that is not a registry row must change the surface when
  # clicked, or it is chrome with no command bound and is named as dead.
  echo "--- acting controls (registry-derived, driven, surface compared) ---"
  DRIVER=$(cat <<'JS'
<script>
(function () {
  var out = [], names = [], inert = [], list = [], i = 0, pass = 1, waits = 0;
  function snap() {
    var wb = document.getElementById("wb");
    if (wb == null) return "";
    // The camera's own rendering is not a row's act: the zoom value, the
    // canvas's size and transform and the ruler's tick numbers are written by
    // the page's own frame loop, so whichever row's settle window catches that
    // frame would read a change it did not make. A style attribute cannot be
    // stripped from the DOM for this — innerHTML re-serializes the CSSOM the
    // moment a property is set — so the camera's markup is canonicalized away
    // in the string: the canvas and the ruler bands are named without their
    // attributes, the tick numbers are removed. The rows that move the camera
    // stand in the still set by the walk's own settling rule, so the surface
    // the walk compares is the structure, never the camera's picture of it.
    var s = wb.innerHTML;
    s = s.replace(/<span class="zv"[^>]*>[^<]*<\/span>/g, "");
    s = s.replace(/<canvas [^>]*>/g, "<canvas>");
    s = s.replace(/<div class="rul [hv]"[^>]*>/g, '<div class="rul">');
    s = s.replace(/<span class="tk"[^>]*>[^<]*<\/span>/g, "");
    return s;
  }
  // The palette and the popover hang from the toolbar, inside the workspace's
  // own box, so their open/close is chrome whose lifetime is the page's build
  // lifecycle — a row that happens to trigger a rebuild would remove another
  // row's chrome and read as that row's act. The row that raised them is the
  // one that is judged by them; every later row reads the page without them.
  function chrome() {
    var wb = document.getElementById("wb");
    if (wb == null) return;
    var ov = wb.querySelectorAll(".pal, .pop");
    for (var k = 0; k < ov.length; k++) ov[k].remove();
  }
  // The settle between an act and its reading. A chained requestAnimationFrame
  // is the right instrument and does not work here: under a virtual time budget
  // the compositor services the page's own loop but not a frame requested from
  // inside a frame callback, so an rAF-chained walk stops on its first row. A
  // timer advances with virtual time, so the walk runs; what it cannot see is
  // the repaint the page's own loop owes, which is why the camera acts sit in
  // the golden's still set rather than in the acting set.
  function frame(fn) { setTimeout(fn, 50); }
  // The report node is written from the first step, not at the end: a walk that
  // dies mid-list must leave the row it died on in the dump. It sits outside
  // the two regions `snap` reads, so it never enters its own comparison.
  function say(l) {
    out.push(l);
    var pre = document.getElementById("walk");
    if (pre == null) {
      pre = document.createElement("pre");
      pre.id = "walk";
      document.body.appendChild(pre);
    }
    pre.textContent = out.join("\n");
  }
  function begin() {
    if (!window.vlr) {
      if (++waits > 200) return say("NOSEAM window.vlr never appeared");
      return setTimeout(begin, 30);
    }
    var m = JSON.parse(window.vlr.menu());
    for (var a = 0; a < m.length; a++)
      for (var b = 0; b < m[a].items.length; b++) names.push(m[a].items[b].name);
    say("ROWS " + names.length);
    list = names; step();
  }
  function step() {
    if (i >= list.length) { turn(); return; }
    var n = list[i], was = snap(), threw = null;
    try { window.vlr.run(n); } catch (e) { threw = String((e && e.message) || e); }
    frame(function () {
      if (threw !== null) say("THREW " + n + " :: " + threw);
      else if (snap() !== was) { if (pass === 2) say("LATE " + n); }
      else if (pass === 1) inert.push(n);
      else say("INERT " + n);
      chrome();
      i++; step();
    });
  }
  function turn() {
    if (pass === 1) { pass = 2; i = 0; list = inert; step(); return; }
    clicks();
  }
  // Every control the page draws that is not a registry row. It has to change
  // the surface when pressed; a row of the registry was already driven above.
  function clicks() {
    var seen = {}, labels = [];
    for (var k = 0; k < names.length; k++) seen[names[k]] = 1;
    var els = document.querySelectorAll("#wb button[aria-label], #wb select[aria-label]");
    for (var j = 0; j < els.length; j++) {
      var l = els[j].getAttribute("aria-label");
      if (!seen[l]) { seen[l] = 1; labels.push(l); }
    }
    say("DRAWN " + labels.length);
    press(labels, 0);
  }
  function press(labels, j) {
    if (j >= labels.length) return done();
    var el = document.querySelector('#wb button[aria-label="' + labels[j] + '"], #wb select[aria-label="' + labels[j] + '"]');
    if (el == null) { say("GONE " + labels[j]); return press(labels, j + 1); }
    var was = snap();
    try { el.click(); } catch (e) { say("THREW " + labels[j] + " :: " + e); }
    frame(function () {
      if (snap() === was) say("DEAD " + labels[j]);
      press(labels, j + 1);
    });
  }
  function done() { say("END"); }
  say("BOOT");
  begin();
})();
</script>
JS
)
  cp ui/index.html bin/act.html
  printf '%s\n' "$DRIVER" >> bin/act.html
  # Red-first: a dead control planted in the generated page only. ui/Shell.hx is
  # never touched by this gate — the plant proves the leg can fail without
  # editing the file it judges.
  if [ -n "$ACT_PLANT" ]; then
    printf '%s\n' '<script>setInterval(function(){var t=document.querySelector("#wb .top");if(t&&!t.querySelector("[aria-label=Plant]")){var b=document.createElement("button");b.className="ctl cmd";b.setAttribute("aria-label","Plant");t.appendChild(b);}},20);</script>' >> bin/act.html
  fi

  # The walk runs twice and the two still sets are intersected. A control that
  # is still in one run and acting in the next is telling the gate about the
  # order it was driven in, not about itself; a control with nothing behind it
  # is still in every run and survives the intersection. Asserting on one run
  # makes the golden a coin toss, which is a gate reporting its own noise.
  for R in 1 2; do
    # The walk settles on virtual-time timers but each act's rebuild is real
    # work, so a budget-only run can outlive every wall cap on a slow machine
    # without ever dumping. The real-clock `--timeout` bounds the dump; a walk
    # cut mid-list fails below for lack of an END line, which is the honest
    # verdict for a run that never finished.
    load bin/act_dom$R.html '<pre id="walk">' "http://localhost:$PORT/bin/act.html" \
      --virtual-time-budget=40000 --timeout=90000 --window-size=1280,800
    # The walk is read out of the DOM it wrote. A run that died mid-walk carries
    # no END line and is refused below.
    sed -n '/<pre id="walk">/,/<\/pre>/p' bin/act_dom$R.html \
      | sed 's/.*<pre id="walk">//; s|</pre>.*||' | tr -d '\r' > bin/act_walk$R.txt
    grep '^INERT \|^DEAD ' bin/act_walk$R.txt | sort > bin/act_still$R.txt || true
  done
  cp bin/act_dom2.html bin/act_dom.html
  cp bin/act_walk2.txt bin/act_walk.txt
  if ! grep -q '^END$' bin/act_walk1.txt || ! grep -q '^END$' bin/act_walk.txt; then
    echo "FAIL: the control walk never finished — no verdict to read"
    head -5 bin/act_walk.txt
    PASS=0
  else
    ROWS=$(grep '^ROWS ' bin/act_walk.txt | awk '{print $2}')
    DRAWN=$(grep '^DRAWN ' bin/act_walk.txt | awk '{print $2}')
    THREW=$(grep -c '^THREW ' bin/act_walk.txt || true)
    if [ "$THREW" -gt 0 ]; then
      echo "FAIL: a registry row is on the table with no act:"
      grep '^THREW ' bin/act_walk.txt
      PASS=0
    fi
    # The inert rows and the dead controls are the golden. Everything else in
    # the walk is a name, and names move; these two sets are the claim.
    comm -12 bin/act_still1.txt bin/act_still2.txt > bin/act_still.txt
    if diff -u ui/tests/golden/act.txt bin/act_still.txt > bin/act_diff.txt; then
      echo "PASS: $ROWS registry rows driven and $DRAWN drawn controls pressed;"
      echo "      every one changed the surface except the recorded still set"
      echo "      ($(wc -l < bin/act_still.txt | tr -d ' ') rows, ui/tests/golden/act.txt)"
    else
      echo "FAIL: a control changed nothing that the golden does not already name"
      cat bin/act_diff.txt
      PASS=0
    fi
  fi
  echo "NOT PROVEN: the repaint a camera act owes — the walk settles on a timer,"
  echo "            and a frame requested from inside a frame callback is not"
  echo "            serviced under a virtual time budget. Those rows stand in the"
  echo "            still set with their reason, not in the acting set."
  echo "NOT PROVEN: multi-touch — the walk carries one pointer and calls click()."
  echo "NOT PROVEN: non-Chromium engines — one headless build drives this walk."
  echo "NOT PROVEN: whether a control that acted acted *rightly* — the walk reads"
  echo "            that the surface moved, never that it moved well. Face is the"
  echo "            owner's live review."
  echo

  # sect: the holding phase, served. The acting walk drives the rows the idle
  # phase offers; the strip's pair is driven by the in-page bid verdict, which
  # presses both real buttons and reads what the ledger did. The witness can
  # die — a planted dead Accept, on a copy of the bundle, no rebuild — and the
  # verdict must fall, named by its law.
  echo "--- sect: the holding phase's verdict can die (dead Accept, served) ---"
  sed 's|^\t\t\tui_Shell.run(n);$|void 0;|' bin/canvas.js > bin/canvas_sectred.js
  if cmp -s bin/canvas.js bin/canvas_sectred.js; then
    echo "FAIL: the dead-Accept plant did not apply — the ablation is decorative"
    PASS=0
  else
    sed 's|\.\./bin/canvas\.js|../bin/canvas_sectred.js|' ui/index.html > bin/sect_red.html
    load bin/sect_red_dom.html 'id="bid"' "http://localhost:$PORT/bin/sect_red.html?selftest" \
      --virtual-time-budget=20000 --window-size=1280,800
    # The audit's failure sentence is also what an empty page reports — a
    # dead server reads as a dump with no bid verdict, and the audit then
    # fails on every law, this one included. The marker is the witness: no
    # `bid` verdict in the dump means the page never ran, and a verdict the
    # page did not deliver proves nothing.
    if ! grep -q 'id="bid"' bin/sect_red_dom.html; then
      echo "FAIL: the dead-Accept page never loaded — no bid verdict to read"
      PASS=0
    elif haxe --run ui.tests.Audit bin/sect_red_dom.html > bin/sect_red_audit.txt 2>&1; then
      echo "FAIL: a dead Accept passed the bid verdict"
      PASS=0
    elif grep -q 'did not prove: a candidate stands beside Accept and Reject' bin/sect_red_audit.txt; then
      echo "PASS: the planted dead Accept is rejected, naming the bid law"
    else
      echo "FAIL: the dead Accept was rejected without naming the bid law"
      head -3 bin/sect_red_audit.txt
      PASS=0
    fi
  fi

  # A document of one section renders a frame and serves. The page opens the
  # ledger slot — the same path a person's saved work takes — so the gate
  # primes that slot with the section's own bytes, served as the page would
  # store them. The frame renders the section, the structure panel lists its
  # parts by their ids, the status count agrees with the panel's walk, and
  # the strip holds no sentence: no refusal, no wait, no proposal.
  echo "--- sect: a document of one section renders a frame and serves ---"
  {
    printf '%s\n' '<script type="application/json" id="sectdoc">'
    cat kernel/corpus/sect/hero.json
    printf '%s\n' '</script>'
    printf '%s\n' '<script>localStorage.setItem("vlr.doc", document.getElementById("sectdoc").textContent);</script>'
  } > bin/sect_prime.html
  awk 'NR==FNR { prime = prime $0 ORS; next } /<script src="\.\.\/bin\/canvas\.js"><\/script>/ { printf "%s", prime } { print }' \
    bin/sect_prime.html ui/index.html > bin/sect_serve.html
  load bin/sect_serve_dom.html 'class="cvwrap"' "http://localhost:$PORT/bin/sect_serve.html" \
    --virtual-time-budget=20000 --window-size=1280,800
  NODE=$(grep -o 'class="ctl node"' bin/sect_serve_dom.html | wc -l | tr -d ' ')
  CNT=$(grep -o '<b id="cnt">[0-9]*</b>' bin/sect_serve_dom.html | grep -o '[0-9]*' || true)
  IDS=0
  for id in hero head lede mark; do
    [ "$(grep -o "data-id=\"$id\"" bin/sect_serve_dom.html | wc -l | tr -d ' ')" -eq 1 ] || IDS=1
  done
  if grep -q '<span id="note"></span>' bin/sect_serve_dom.html \
     && [ "$(grep -c 'class="cvwrap"' bin/sect_serve_dom.html)" -ge 1 ] \
     && [ "$(grep -c 'class="device-frame"' bin/sect_serve_dom.html)" -ge 1 ] \
     && [ "$NODE" -eq 4 ] && [ "$CNT" = "$NODE" ] && [ "$IDS" -eq 0 ]; then
    echo "PASS: hero.json opens from the ledger slot into a rendered frame —"
    echo "      $CNT parts in the structure panel, the count in agreement, and"
    echo "      the strip holds no sentence"
  else
    echo "FAIL: a one-section document did not render and serve (strip/cvwrap/parts/count)"
    PASS=0
  fi

  # The serve leg can fail: bytes the kernel refuses must not render. The
  # refusal stands where the frame would, on the page primed with truncated
  # section bytes — the corpus file itself is never touched.
  echo "--- sect: a refused section does not render (truncated, served) ---"
  {
    printf '%s\n' '<script type="application/json" id="sectdoc">'
    head -c 60 kernel/corpus/sect/hero.json
    printf '%s\n' '</script>'
    printf '%s\n' '<script>localStorage.setItem("vlr.doc", document.getElementById("sectdoc").textContent);</script>'
  } > bin/sect_prime_red.html
  awk 'NR==FNR { prime = prime $0 ORS; next } /<script src="\.\.\/bin\/canvas\.js"><\/script>/ { printf "%s", prime } { print }' \
    bin/sect_prime_red.html ui/index.html > bin/sect_refused.html
  load bin/sect_refused_dom.html 'refused before it could be drawn' \
    "http://localhost:$PORT/bin/sect_refused.html" \
    --virtual-time-budget=20000 --window-size=1280,800
  if grep -q 'refused before it could be drawn' bin/sect_refused_dom.html; then
    echo "PASS: the truncated section is refused, naming the kernel's sentence"
  else
    echo "FAIL: a refused section did not stand refused (sentence missing or frame shown)"
    PASS=0
  fi

  kill $SRV 2>/dev/null || true
  wait $SRV 2>/dev/null || true
  trap - EXIT INT TERM
else
  echo "NOT PROVEN: first-render <100ms and the DOM focusability audit — no headless"
  echo "            browser on PATH. Serve ui/serve.sh, read the status bar, and"
  echo "            paste the number into openspec/changes/canvas/NOTES.md."
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: visual quality — the user's live review is the gate; no automated"
echo "            check can stand in for it."
echo "NOT PROVEN: kid-operability — the live-review script a person can fail:"
echo "            name the thing on sight"
echo "            switch a mode without instruction"
echo "            press the button and see the number move"
echo "            copy the link"
echo "NOT PROVEN: the clipboard itself — the copy act's status value is proven by the"
echo "            self-test; the pasteboard contents are checked live by hand."
echo "NOT PROVEN: real pointer gestures — presses, mode clicks and the popover are"
echo "            exercised by the in-page self-test, not by a human pointer."
echo "NOT PROVEN: the full keyboard walk beyond the DOM audit — tab order, focus"
echo "            ring visibility and arrow traversal are verified live by hand."
echo "NOT PROVEN: text projection — the document has no text view yet (M-later)."
echo "NOT PROVEN: typing into an input on the stage — the evaluator supports edit,"
echo "            the canvas has no text entry yet (golden document has no input)."
echo "NOT PROVEN: non-Canvas2D backends — the interface is the deliverable, and"
echo "            BkCanvas2d is its only implementation."
echo "NOT PROVEN: first render under a slow disk or a large document (measured on"
echo "            the golden counter, one machine; the headless profile is fresh,"
echo "            so each measurement is a cold first visit)."
echo "NOT PROVEN: the geometry of every region but the toolbar — the box measure"
echo "            reads .top's children at one width (1440); the panels, the rail"
echo "            and the status strip are unmeasured."
echo "NOT PROVEN: the toolbar's geometry at any other viewport — one width is"
echo "            measured, so a break that only appears narrow is unseen."
echo "NOT PROVEN: multi-touch pinch — the headless load carries one pointer, so the"
echo "            two-finger zoom is driven live by hand."
echo "NOT PROVEN: trackpad momentum — the scripted pan dispatches discrete moves; the"
echo "            inertia a trackpad adds after the fingers lift is the owner's to feel."
echo "NOT PROVEN: non-Chromium engines — the camera is measured on one headless"
echo "            Chromium; WebKit and Gecko are unmeasured."
echo "NOT PROVEN: whether the viewport reads as the target class — the camera's numbers"
echo "            are gated, its feel is the owner's live review (task 12)."
echo "NOT PROVEN: frame-exact clock replay — the advance is proven over a recorded"
echo "            delta sequence, not against a browser's real rAF cadence."
echo "NOT PROVEN: pointer selection under a real font stack — hit regions are golden"
echo "            tested against the stub ruler, not the browser's text metrics."
echo "NOT PROVEN: animated geometry — this change animates the clock-to-slot value"
echo "            (text); position, size, rotation and opacity animation on nodes is"
echo "            not built."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
