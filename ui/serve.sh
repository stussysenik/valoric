#!/bin/bash
# Static dev server rooted at the repo: the workbench is one compiled page and
# a folder of files, with no build step between them.
cd "$(dirname "$0")/.." && exec python3 -m http.server "${1:-8011}"
