#!/bin/bash
# Static dev server rooted at the repo. bin/ is generated-only, so the page's
# one artifact is compiled fresh before serving — a stale or missing build
# would review as a blank page.
cd "$(dirname "$0")/.." || exit 1
# The creations index is derived from kernel/corpus and kernel/golem/tape at
# serve time, so a document added to either directory reaches the page without
# an edit here. bin/ is generated-only, hence the build before the embed.
haxe -cp tasks --run Creations || exit 1
haxe --resource ds/tokens.json@tokens --resource kernel/tests/golden/counter.json@counter \
  --resource kernel/corpus/clock.json@clock --resource kernel/corpus/menu.json@menu \
  --resource bin/creations.json@creations \
  --main ui.Main --js bin/canvas.js || exit 1
exec python3 -m http.server "${1:-8011}"
