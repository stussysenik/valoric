#!/bin/bash
# Dev server. The product is Haxe-to-JS: the kernel compiles to bin/canvas.js
# and bin/dom.html runs it. Vite is the dev server and live-reload bus — it
# does not compile Haxe (the vite.config.js plugin does, on start and on every
# source change). This script is the seam: it guarantees node_modules is
# present, then hands off to Vite. The old python http.server path is gone — it
# served stale bytes with no reload, which is the bug this replaces.
cd "$(dirname "$0")/.." || exit 1
if [ ! -d node_modules ]; then npm install; fi
exec npx vite --port "${1:-8011}" --host 127.0.0.1
