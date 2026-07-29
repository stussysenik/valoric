#!/bin/bash
# verify_mac.sh — the shipped artifact, gated.
#
# The canvas gate proves the face. This one proves the thing a person can
# double-click: that the bundle is complete, that what it carries is the
# reviewed face byte for byte, that its menu bar is the command table rather
# than a second copy of it, and that it actually launches and stays up.
#
# Prints what it did not prove. Run from anywhere; paths resolve to the root.
cd "$(dirname "$0")/.." || exit 1

FAIL=0
say() { printf '  FAIL  %s\n' "$1"; FAIL=1; }
ok()  { printf '  ok    %s\n' "$1"; }

# The gate builds its own copy. `bin/Valoric.app` is the artifact a person has
# open for review, and a gate that deletes what is being reviewed — then
# launches and kills its own instance — takes the app down under them.
export VALORIC_APP=bin/gate/Valoric.app
APP=$VALORIC_APP
C=$APP/Contents
R=$C/Resources
EXE=$C/MacOS/Valoric

echo "=== Mac Gate ==="

# 0 — The gate may only delete its own output. This guard exists because the
# first version of this file did not have it: it deleted bin/Valoric.app and
# then launched and killed its own instance, so every run took down the app
# under review with no message anywhere.
case "$APP" in
  bin/gate/*) ;;
  *) echo "  FAIL  the gate would build over the reviewed app at $APP"; exit 1 ;;
esac

# 1 — Clean build. A bundle that only assembles on top of the last one is a
# bundle nobody can reproduce.
rm -rf "$APP"
if bash mac/run.sh --build >/dev/null 2>&1; then
  ok "clean build: the bundle assembles from an empty bin/"
else
  say "the bundle does not build from scratch"
  echo "  (nothing further can be proved)"
  exit 1
fi

# 2 — Structure. The three parts a .app is made of, and an executable that is
# actually machine code for this machine.
[ -x "$EXE" ] && ok "executable: $EXE" || say "no executable at $EXE"
file -b "$EXE" | grep -q 'Mach-O.*executable' \
  && ok "executable is a native Mach-O binary" \
  || say "the executable is not a Mach-O binary: $(file -b "$EXE")"

plutil -lint "$C/Info.plist" >/dev/null 2>&1 \
  && ok "Info.plist lints" || say "Info.plist is malformed"
for k in CFBundleName CFBundleExecutable CFBundleIdentifier CFBundlePackageType \
         CFBundleVersion NSPrincipalClass; do
  plutil -extract "$k" raw "$C/Info.plist" >/dev/null 2>&1 \
    || say "Info.plist is missing $k"
done
ok "Info.plist carries the keys the system reads"

# 3 — The bundle carries the reviewed face, not a drifted copy of it.
for pair in "ui/index.html:$R/ui/index.html" "ds/valoric.css:$R/ds/valoric.css" \
            "bin/canvas.js:$R/bin/canvas.js"; do
  src=${pair%%:*}; dst=${pair#*:}
  if [ ! -f "$dst" ]; then
    say "the bundle is missing $src"
  elif cmp -s "$src" "$dst"; then
    ok "resource is byte-identical to the tree: $src"
  else
    say "the bundled $src has drifted from the tree"
  fi
done

# 4 — Self-contained. A bundle naming a path outside itself runs only on the
# machine that built it, which is not a shipped artifact.
if grep -rlF "$(pwd)" "$APP" >/dev/null 2>&1; then
  say "the bundle names its build directory: $(grep -rlF "$(pwd)" "$APP" | tr '\n' ' ')"
else
  ok "self-contained: nothing inside the bundle names a path outside it"
fi

# 5 — The menu bar is the command table. The derivation is proved in Haxe,
# where the table lives; the host below proves it can read it.
out=$(haxe --resource ds/tokens.json@tokens \
           --resource kernel/tests/golden/counter.json@counter \
           --main ui.tests.TestShell --interp 2>&1 | tail -1)
case "$out" in
  *"0 failed") ok "menu derivation: $out" ;;
  *) say "the command table's own asserts fail: $out" ;;
esac

# 6 — It launches and stays up. This is also the only proof that the face
# exposed its command table: the host exits non-zero rather than draw a menu
# bar of its own, so an app still alive here is an app whose menus are real.
"$EXE" >/dev/null 2>&1 &
PID=$!
sleep 4
if kill -0 "$PID" 2>/dev/null; then
  ok "launch: the app is alive with its menu bar built from the table"
  kill "$PID" 2>/dev/null
  wait "$PID" 2>/dev/null
else
  say "the app exited on launch — the face exposed no command table"
fi

# 7 — The app can say what it is doing. A Finder launch has no stderr, so an
# app whose only diagnostic is stderr fails silently; this proves the unified
# log carries the run that just happened. `log` is a zsh builtin — absolute
# path, or a shell reads this line as its own.
diag=$(/usr/bin/log show --last 2m --info --style compact \
         --predicate 'subsystem == "com.valoric.app"' 2>/dev/null)
case "$diag" in
  *"menu bar:"*) ok "diagnostics: the run reached the system log" ;;
  *) say "the app logged nothing — a silent failure would leave no trace" ;;
esac

echo
echo "NOT PROVEN by this gate:"
echo "  code signing, notarisation, and the Gatekeeper path"
echo "  that the bundle runs on any machine but this one"
echo "  how the face looks or feels — that is the live review, not a gate"
echo "  that a menu item's command does the right thing — the face's own gate"
exit $FAIL
