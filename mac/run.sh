#!/bin/bash
# run.sh — build bin/Valoric.app and open it.
#
# The bundle is output, never a source of truth: it is deleted and rebuilt on
# every run, and every file inside it is copied or generated from the tree.
# `--build` stops after assembling, which is what the gate calls.
# `--log` reads what the running app is saying instead of building anything: a
# Finder launch has no stderr, so this is the only way to watch it work or see
# why it refused.
set -e
cd "$(dirname "$0")/.." || exit 1

if [ "$1" = "--log" ]; then
  # Absolute path: `log` is also a zsh builtin, which shadows this one.
  exec /usr/bin/log stream --predicate 'subsystem == "com.valoric.app"' --level info --style compact
fi

# Where the bundle lands. The gate overrides this so that proving the build
# never deletes the app someone is reviewing.
APP=${VALORIC_APP:-bin/Valoric.app}
C=$APP/Contents
R=$C/Resources

rm -rf "$APP"
mkdir -p "$C/MacOS" "$R/ui" "$R/ds" "$R/bin"

# The face is compiled fresh — a stale bundle would ship a face nobody reviewed.
# All four resources: Shell.selfTest opens the menu document, so a short set
# leaves Resource.getString("menu") null and every verdict blank. bin/ is shared,
# so a short build here poisons the canvas gate for whoever runs it next.
haxe --resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter \
  --resource kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu \
  --main ui.Main --js bin/canvas.js

# The three files the face is made of, in the same relative shape, so the
# page's own hrefs resolve inside the bundle with nothing rewritten.
cp ui/index.html "$R/ui/index.html"
cp ds/valoric.css "$R/ds/valoric.css"
cp bin/canvas.js "$R/bin/canvas.js"

clang -fobjc-arc -O2 -Wall -Werror \
  -framework Cocoa -framework WebKit \
  -o "$C/MacOS/Valoric" mac/Host.m

# Info.plist is derived, never authored. The build number is the commit count —
# the tree's own progress meter — so no version is invented here.
BUILD=$(git rev-list --count HEAD)
cat > "$C/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Valoric</string>
  <key>CFBundleDisplayName</key><string>Valoric</string>
  <key>CFBundleExecutable</key><string>Valoric</string>
  <key>CFBundleIdentifier</key><string>com.valoric.app</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST

if [ "$1" = "--build" ]; then
  echo "built $APP (build $BUILD)"
  exit 0
fi

exec open "$APP"
