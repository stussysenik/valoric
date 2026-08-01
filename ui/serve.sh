#!/bin/bash
# Static dev server rooted at the repo. bin/ is generated-only, so the page's
# one artifact is compiled fresh before serving — a stale or missing build
# would review as a blank page.
cd "$(dirname "$0")/.." || exit 1
haxe --resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter \
  --resource kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu \
  --main ui.Main --js bin/canvas.js || exit 1
exec python3 -m http.server "${1:-8011}"
