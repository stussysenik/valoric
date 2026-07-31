#!/bin/bash
set -e

RES="--resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter"
PORT="${CANVAS_PORT:-8117}"
REVIEW="${REVIEW_PORT:-8011}"
GOLDEN="ui/tests/golden/frame.txt"

# The gate never runs while the review port is bound: the live review is the
# user's instrument, and this script rebuilds the artifact under their eyes.
if lsof -nP -iTCP:"$REVIEW" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "REFUSED: the review port $REVIEW is bound — the gate waits for the review to end"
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

# The no-stack law: history is the version DAG, so the workbench holds no
# collection of undo entries and no second copy of the runtime to roll back to.
# The ledger's own storage (Hist.versions, Hist.ops) is the exemption, and it
# is named here so a new one cannot arrive unnamed.
echo "--- history is the ledger, not a stack ---"
CODE=$(grep -nE 'stack|undos|redos|snapshots|Array<Rt>|Array<Snapshot>' ui/*.hx | grep -vE '^[^:]+:[0-9]+: *//' || true)
STACK=$(echo "$CODE" | grep -vE 'NStack|"stack"' | grep -E '.' || true)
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

# Single mutation path: the editor writes through Ops.applyOp, not through a
# Ledger function directly. Ledger.commit belongs to the history seam only.
echo "--- single mutation path (golem seam) ---"
LEDGER=$(grep -rnE 'Ledger\.' ui/*.hx | grep -v 'ui/Hist.hx' | grep -vE '^[^:]+:[0-9]+: *//' || true)
if [ -z "$LEDGER" ]; then
  echo "PASS: no Ledger function is called outside the history seam"
else
  echo "FAIL: a Ledger function is called outside ui/Hist.hx:"
  echo "$LEDGER"
  PASS=0
fi
# The history seam itself uses Ledger.commit through the correct path.
HIST=$(grep -cE 'Ledger\.commit' ui/Hist.hx || true)
if [ "$HIST" -ge 1 ]; then
  echo "PASS: Hist.hx calls Ledger.commit (the one allowed caller)"
else
  echo "FAIL: Hist.hx does not call Ledger.commit"
fi
echo

# A verdict is witnessed, never asserted. put(id, ok) carries what the served
# page observed; a literal in that argument makes this gate report a law it
# never watched, and a claim listed in the audit with no put() at all makes it
# report a law nothing ran. Both read green, which is the one failure mode a
# gate cannot survive.
echo "--- a verdict is witnessed, never asserted ---"
CONST=$(grep -nE 'put\("[a-z]+", *(true|false)\)' ui/Shell.hx || true)
CLAIMED=$(awk '/static final VERDICTS = \[/{f=1;next} f&&/^  \];/{f=0} f' ui/tests/Audit.hx \
  | grep -oE 'id: "[a-z]+"' | sed 's/.*"\(.*\)"/\1/')
UNSERVED=""
for v in $CLAIMED; do
  grep -qE "put\(\"$v\"," ui/Shell.hx || UNSERVED="$UNSERVED $v"
done
if [ -z "$CONST" ] && [ -z "$UNSERVED" ]; then
  echo "PASS: all $(echo "$CLAIMED" | wc -l | tr -d ' ') claimed verdicts are computed on the served page"
else
  [ -n "$CONST" ] && echo "FAIL: a verdict is asserted rather than witnessed:" && echo "$CONST"
  [ -n "$UNSERVED" ] && echo "FAIL: the audit claims verdicts the page never puts:$UNSERVED"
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
sed -i '' \
  -e 's/enum BackendKind { BkCanvas2d; }/enum BackendKind { BkCanvas2d; BkDummy; }/' \
  -e 's/case BkCanvas2d: canvas2d(mount);/case BkCanvas2d, BkDummy: canvas2d(mount);/' \
  "$TMP/ui/Backend.hx"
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

  # Two loads, two purposes. The self-test runs on the main thread before the
  # first frame, so a ?selftest load measures the verdicts, not the product:
  # the bound is read from the page a person loads, the verdicts from the one
  # that tests itself.
  load() {
    "$CHROME" --headless --disable-gpu --no-sandbox --virtual-time-budget=4000 \
      --window-size=1280,800 --dump-dom "http://localhost:$PORT/ui/index.html$2" \
      > "$1" 2>/dev/null || true
  }

  load bin/dom_plain.html ""
  if haxe --run ui.tests.Audit fr bin/dom_plain.html; then
    echo "PASS: first render inside the bound on a plain load"
  else
    echo "FAIL: the served page did not meet the first-render bound"
    PASS=0
  fi

  load bin/dom.html "?selftest"
  if haxe --run ui.tests.Audit bin/dom.html; then
    echo "PASS: six regions, self-test verdicts clean, four states per control"
    echo "      class, every chrome control focusable"
  else
    echo "FAIL: the served page did not meet the DOM audit"
    PASS=0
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

  # The D68 compare is the audit's, not the page's: a post-navigation dump
  # whose geometry differs by one byte must be rejected naming the region,
  # and a dump the page never left must be rejected as absent.
  echo "--- the navigation geometry leg can fail (D68) ---"
  sed 's/data-now="\.top:/data-now=".top:9/' bin/dom.html > bin/dom_nav.html
  if haxe --run ui.tests.Audit bin/dom_nav.html > bin/navred.txt 2>&1; then
    echo "FAIL: a moved chrome box passed the navigation audit"
    PASS=0
  elif grep -q 'a chrome region moved on navigation: .top' bin/navred.txt; then
    echo "PASS: a one-byte geometry drift is rejected, naming the region"
  else
    echo "FAIL: the drifted dump failed without naming the moved region"
    PASS=0
  fi
  sed 's/ data-was="[^"]*"//' bin/dom.html > bin/dom_nonav.html
  if haxe --run ui.tests.Audit bin/dom_nonav.html > bin/navgone.txt 2>&1; then
    echo "FAIL: a page that never dumped its geometry passed the navigation audit"
    PASS=0
  elif grep -q 'no chrome geometry dump' bin/navgone.txt; then
    echo "PASS: a missing geometry dump is rejected by name"
  else
    echo "FAIL: the dumpless page failed for another reason"
    PASS=0
  fi

  # The same compare guards the panel walk's round trip and the inspector's
  # box (D68 rules 2 and 3): one drifted byte in either pair must be rejected
  # naming the region.
  echo "--- the space-conservation legs can fail (D68) ---"
  sed 's/data-ha="\.top:/data-ha=".top:9/' bin/dom.html > bin/dom_hold.html
  if haxe --run ui.tests.Audit bin/dom_hold.html > bin/holdred.txt 2>&1; then
    echo "FAIL: a region that never returned passed the panel-walk audit"
    PASS=0
  elif grep -q 'a chrome region did not return after the panel walk: .top' bin/holdred.txt; then
    echo "PASS: a one-byte drift across the panel walk is rejected, naming the region"
  else
    echo "FAIL: the drifted panel walk failed without naming the region"
    PASS=0
  fi
  sed 's/data-wa="\.pane\.l:/data-wa=".pane.l:9/' bin/dom.html > bin/dom_wide.html
  if haxe --run ui.tests.Audit bin/dom_wide.html > bin/widered.txt 2>&1; then
    echo "FAIL: an inspector box that followed its content passed the audit"
    PASS=0
  elif grep -q "the inspector's box moved with its content: .pane.l" bin/widered.txt; then
    echo "PASS: an inspector box moved by its content is rejected, naming the panel"
  else
    echo "FAIL: the widened inspector failed without naming the panel"
    PASS=0
  fi

  # The bound is real: a build that spends 150ms before its first frame must
  # be rejected by this same gate.
  echo "--- the 100ms bound can fail ---"
  if haxe $RES --main ui.Main --js bin/canvas.js -D slowrender >/dev/null 2>&1; then
    load bin/dom_slow.html ""
    if haxe --run ui.tests.Audit fr bin/dom_slow.html >/dev/null 2>&1; then
      echo "FAIL: a 150ms first render passed the 100ms gate"
      PASS=0
    else
      echo "PASS: an injected 150ms first render is rejected"
    fi
  else
    echo "NOT PROVEN: slowrender build unavailable"
  fi
  clean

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
echo "NOT PROVEN: pointer selection under a real font stack — hit regions are golden"
echo "            tested against the stub ruler, not the browser's text metrics."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
