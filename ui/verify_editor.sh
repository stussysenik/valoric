#!/bin/bash
set -e

echo "========================================"
echo " editor: Canvas Editor Gate"
echo "========================================"
echo

PASS=1

# The page's self-test opens the menu and clock documents, so a bundle built
# without them throws on Resource.getString. Both builds below write the same
# bin/canvas.js the canvas gate reads; the resource set is stated once.
RES="--resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter --resource kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu --resource bin/creations.json@creations"

echo "--- golem seam: single write path ---"
# The editor and the golem share one mutation path: Ops.applyOp. Every
# writer — Human, Golem, Import — submits Op values through this same
# function. Ledger.commit (the version DAG writer) is allowed only inside
# ui/Hist.hx::Doc.step, which is the history seam. Any other use is a
# bypass of the one write entry point.
LEDG=$(grep -lE 'Ledger\.commit' ui/*.hx 2>/dev/null || true)
OTHER=$(echo "$LEDG" | grep -v 'ui/Hist.hx' || true)
if [ -z "$OTHER" ]; then
  echo "PASS: Ledger.commit is sealed in Hist.hx (the history seam)"
else
  echo "FAIL: Ledger.commit called outside the history seam:"
  echo "$OTHER"
  PASS=0
fi

# Every call to Ledger.state must also go through the history seam, so
# no surface reads a ledger state without going through the one undo path.
STATE=$(grep -lE 'Ledger\.state' ui/*.hx 2>/dev/null || true)
EXTRA=$(echo "$STATE" | grep -v 'ui/Hist.hx' || true)
if [ -z "$EXTRA" ]; then
  echo "PASS: Ledger.state is sealed in Hist.hx"
else
  echo "FAIL: Ledger.state called outside the history seam:"
  echo "$EXTRA"
  PASS=0
fi

# Ops.applyOp is the one IR-mutation entry point. It is called from
# Hist.hx (step/undo/redo). A third call site would mean a write path
# that bypasses the version DAG — only mount and land move rt.
AP=$(grep -rlE 'Ops\.applyOp' ui/*.hx 2>/dev/null || true)
UNEXP=$(echo "$AP" | grep -v 'ui/Hist.hx' || true)
if [ -z "$UNEXP" ]; then
  echo "PASS: Ops.applyOp is sealed in Hist.hx"
else
  echo "FAIL: Ops.applyOp called outside the history seam:"
  echo "$UNEXP"
  PASS=0
fi
echo

echo "--- the panel's controls are drawn, never native ---"
# A closed scale is a pick drawn on the token box like every other control. A
# native `select` brings the host's own type, pad and arrow and shrinks below
# its text in a flex row, so its box is the host's rather than its slot's —
# D68 rule 1, and the defect that put `esktop` in the toolbar. No surface may
# create one, and the harness that drives the panel must find a `button`: a
# harness still reaching for a `select` measures nothing and reports a p95 over
# the steps that happened to survive.
MADE=$(grep -nE 'createSelectElement|createElement\("select"\)|el\("select"' ui/*.hx 2>/dev/null || true)
if [ -z "$MADE" ]; then
  echo "PASS: no surface creates a native select"
else
  echo "FAIL: a native select is created — its box is the host's, not its slot's:"
  echo "$MADE"
  PASS=0
fi

DRIVEN=$(grep -nE 'tagName[^=]*==[[:space:]]*"select"|SelectElement|OptionElement' ui/HarnessEdit.hx 2>/dev/null || true)
if [ -z "$DRIVEN" ]; then
  echo "PASS: the falsifier harness drives the drawn pick, not a native select"
else
  echo "FAIL: the falsifier harness reaches for a native select that no panel draws:"
  echo "$DRIVEN"
  PASS=0
fi

# The two legs above only see a `select` named. Delete the tag assertion
# outright and both pass over a harness that would take any element the row
# holds — a select among them. So the assertion is asserted: `field` names
# `button`, or the legs above are measuring nothing.
NAMED=$(grep -cE 'tagName[^=]*==[[:space:]]*"button"' ui/HarnessEdit.hx || true)
if [ "$NAMED" -ge 1 ]; then
  echo "PASS: the harness names the drawn pick's tag ($NAMED assertion)"
else
  echo "FAIL: ui/HarnessEdit.hx: field() asserts no tag — a select would answer"
  PASS=0
fi
echo

echo "--- refusal surface: quiet, in the strip, never a window ---"
# A refusal is a sentence in the status strip. Nothing in the chrome opens a
# window over the work to tell one — no alert, no confirm, no dialog element.
MODAL=$(grep -nE '\balert\(|\bconfirm\(|showModal|<dialog' ui/*.hx ui/index.html 2>/dev/null || true)
if [ -z "$MODAL" ]; then
  echo "PASS: no modal exists — the strip is the only place a refusal is told"
else
  echo "FAIL: a refusal can open a window over the work:"
  echo "$MODAL"
  PASS=0
fi

# "error" is the word a tool uses about itself. A refusal names the value and
# the scale it is off, so the word never reaches a surface string. A sentence
# is a string carrying a space — `"error"` alone is a DOM event's name, which
# no one reads; comments are stripped first, so the law can be stated in one.
ERR=$(sed 's,//.*,,' ui/*.hx kernel/ir/*.hx kernel/eval/*.hx 2>/dev/null \
  | grep -nE '"[^"]*([Ee]rror[^"]* | [^"]*[Ee]rror)[^"]*"' || true)
if [ -z "$ERR" ]; then
  echo "PASS: no surface or refusal string carries the word error"
else
  echo "FAIL: the word error reaches a string:"
  echo "$ERR"
  PASS=0
fi

# Every edit the grammar declines is told. A branch that drops the refused
# document and returns without a sentence is silence the hand reads as a
# landed gesture — the defect 7.2 names.
QUIET=$(awk '/if \(doc == null\)/{n=NR; found=0;
  for (i=0;i<4;i++) { if ((getline line) > 0) { if (line ~ /say\(/) found=1 } }
  if (!found) print FILENAME ":" n ": refused document discarded without a sentence"}' ui/Shell.hx)
if [ -z "$QUIET" ]; then
  echo "PASS: every refused edit reaches the strip"
else
  echo "FAIL: $QUIET"
  PASS=0
fi

# The reject record's two writers are declared, so a refusal cannot be told
# without being kept and a verdict cannot pretend to be one: say() records a
# refused edit to the strip, drop() records the person's Reject verdict
# (summon 5.1, p = golem/<provider>). A third writer is a bypass.
REJ=$(grep -c 'Log.emit(Reject' ui/Shell.hx || true)
if [ "$REJ" -eq 2 ]; then
  echo "PASS: the reject record has its two declared writers (Shell.say, Shell.drop)"
else
  echo "FAIL: the reject record is written from $REJ places; the two declared are"
  echo "      Shell.say (a refused edit) and Shell.drop (the golem verdict):"
  echo "$REJ"
  PASS=0
fi
echo

echo "--- THE FALSIFIER: 500 edits, input to confirmed feedback (falsifier #5) ---"
# The thesis-bearing wall. The harness drives a 500-step session on a 53-node
# canvas and times each edit from the input that commits it to the frame that
# submitted the result. A measured failure here is a milestone, not a defect to
# tune away, so this leg reports the number it got and never a second one.
#
# It runs on a REAL clock: --virtual-time-budget skips the idle gap before the
# next frame, which is part of what a hand waits for, so every other gate's
# flag is wrong for this one. That costs the run its driver — the load event
# fires long before step 500 — so the harness reports by requesting a URL and
# the server's own log is the transcript.
FPORT="${FALSIFIER_PORT:-8119}"
REVIEW="${REVIEW_PORT:-8011}"
FLOG=bin/falsifier_srv.log
CHROME=""
for c in "google-chrome" "chromium" "chromium-browser"; do
  command -v "$c" >/dev/null 2>&1 && CHROME="$c" && break
done
[ -z "$CHROME" ] && [ -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ] \
  && CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

if lsof -nP -iTCP:"$REVIEW" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "NOT PROVEN: the falsifier — the review port $REVIEW is bound and this"
  echo "            leg overwrites the reviewed bundle."
elif [ -z "$CHROME" ]; then
  echo "NOT PROVEN: the falsifier — no headless Chromium on PATH."
else
  mkdir -p bin
  # The harness build stands in for the page, so the release bundle is restored
  # on the way out however this leg ends.
  rest() { haxe $RES --main ui.Main --js bin/canvas.js >/dev/null 2>&1; }
  if haxe $RES --main ui.Main --js bin/canvas.js -D editharness >/dev/null 2>&1; then
    : > "$FLOG"
    python3 -m http.server "$FPORT" > "$FLOG" 2>&1 &
    FSRV=$!
    FPROF=$(mktemp -d)
    trap 'kill $FSRV $FCHR 2>/dev/null || true; rm -rf "$FPROF" 2>/dev/null || true; rest' EXIT INT TERM
    sleep 1
    "$CHROME" --headless --disable-gpu --no-sandbox --window-size=1440,900 \
      --user-data-dir="$FPROF" "http://localhost:$FPORT/ui/index.html" \
      >/dev/null 2>&1 &
    FCHR=$!
    # The watchdog caps a stalled step at 16 frames, so a session that stalls
    # throughout still finishes well inside this wait.
    for _ in $(seq 1 180); do
      sleep 1
      if grep -q 'GET /FALSIFIER' "$FLOG" 2>/dev/null; then break; fi
    done
    kill $FCHR 2>/dev/null || true
    kill $FSRV 2>/dev/null || true
    wait $FSRV 2>/dev/null || true
    if haxe -cp . --run ui.tests.Falsifier "$FLOG"; then
      echo "PASS: the falsifier did not trigger — the workbench thesis stands"
    else
      echo "FAIL: read the two lines above verbatim; they are the measurement"
      PASS=0
    fi
    rm -rf "$FPROF" 2>/dev/null || true
    rest
    trap - EXIT INT TERM
  else
    echo "FAIL: the harness build did not compile"
    PASS=0
  fi
fi
echo

echo "=== NOT PROVEN gates ==="
echo "NOT PROVEN: a live golem provider (Cerebras, network IO) — Repair.hx"
echo "            tryProposal and readModel are typed and tested (kernel gate"
echo "            24/0), but no provider module exists (golem proposal, OQ1)."
echo "NOT PROVEN: the refused drop's sentence on screen — the harness's refusal"
echo "            steps are real drops nothing can hold, and their frames are"
echo "            timed, but the falsifier reads latency, not bytes; the strip"
echo "            text itself is the served bid verdict's and the hush selftest's."
echo "NOT PROVEN: the refusal step's sentence bytes — falsifier #5's refusal is"
echo "            the one gesture a hand can still make (a drop nothing can"
echo "            hold, released over open frame), and the strip sentence is"
echo "            what marks the frame the step is timed on, but the harness"
echo "            measures latency, never the text it was told."
echo "NOT PROVEN: multi-touch gestures — the pointer model is single-touch;"
echo "            two-finger pan/zoom is not implemented."
echo "NOT PROVEN: text-projection round-trip — the document has no text view;"
echo "            typed input on the stage is exercised by the Edit field path"
echo "            only, not by canvas text entry."
echo "NOT PROVEN: non-scripted input — the served verdicts drive the page"
echo "            through scripted pointer dispatch, not through real OS"
echo "            events or accessibility actions."
echo "NOT PROVEN: non-Chromium engines — the served page is validated in"
echo "            Chromium (DevTools protocol); Safari and Firefox layout and"
echo "            font metrics are not measured."
echo "NOT PROVEN: visual quality of the editor surface — the served page is"
echo "            the user's instrument."
echo

if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
