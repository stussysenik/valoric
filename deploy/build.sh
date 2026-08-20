#!/bin/bash
# Build the Vercel deployment.
#
# Local:  compiles the Haxe kernel to JS, assembles dist/, syncs functions.
# Vercel: haxe is absent on build machines, so the committed artifacts are
#         reassembled — dist/ from public/, functions already in api/.
#
# The compile embeds three resources the runtime needs:
#   ds/tokens.json@tokens       — the design tokens (Site.themed)
#   deploy/public/editor.html@editor — the editor template (Serve.renderEditor)
#   bin/kernel.js@kernelrt      — the evaluator that makes served pages run

set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUTPUT="deploy/dist"

if command -v haxe >/dev/null 2>&1; then
  echo "→ Compiling Haxe kernel to JS…"

  # The browser runtime the served pages embed (kernel/eval/Web.hx).
  if [ ! -f bin/kernel.js ]; then
    haxe --class-path kernel --main kernel.eval.Web --js bin/kernel.js 2>&1
  fi

  # The product module — four bridges over one store (Site.hx).
  haxe -cp kernel -cp sync -cp ui -cp deploy/api \
    --resource ds/tokens.json@tokens \
    --resource deploy/public/editor.html@editor \
    --resource bin/kernel.js@kernelrt \
    -js api/index-haxe.js Site -dce full 2>&1

  # The editor's cohesion layer — four views, one fold (Cohesion.hx).
  haxe -cp kernel -cp sync -cp ui \
    -js deploy/public/cohesion.js -main Cohesion -dce full 2>&1
else
  echo "→ haxe not found — using committed JS artifacts"
fi

echo "→ Assembling $OUTPUT/…"
rm -rf "$OUTPUT"
mkdir -p "$OUTPUT" "$OUTPUT/api"
cp deploy/public/index.html deploy/public/style.css deploy/public/app.js \
  deploy/public/sites.html deploy/public/editor.html deploy/public/cohesion.js \
  "$OUTPUT/"
# The four bridges live in one wrapper (one store spans all instances).
cp api/index.js api/index-haxe.js "$OUTPUT/api/"

echo "→ Build complete."
echo ""
echo "Local dev: vercel dev"
echo "Deploy:    vercel deploy --prod"
