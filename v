#!/bin/sh
# One front door for every script on the registry (CLAUDE.md §Tooling & Layout).
# This file routes and does nothing else: no data structures, no parsing, no
# derivation. A verb that needs the tree's own numbers calls a Haxe tool, so
# the number stays typechecked and has exactly one home.
#
# The verb set is closed. Adding one is a registry decision, like a script name.
set -e
cd "$(dirname "$0")"

sub() {
  case "$1" in
    ir)    exec kernel/verify_ircore.sh ;;
    emit)  exec kernel/verify_emit.sh ;;
    ui)    exec ui/verify_canvas.sh ;;
    ship)  exec sync/verify_ship.sh ;;
    ds)    exec ds/verify_ds.sh ;;
    gol)   exec golem/verify_golem.sh ;;
    range) exec kernel/verify_range.sh ;;
    scale) exec kernel/verify_scale.sh ;;
    m10)   exec kernel/verify_m10.sh ;;
    *)     echo "test: ir emit ui ship ds gol range scale m10"; exit 2 ;;
  esac
}

case "${1:-board}" in
  board) exec ./status.sh ;;
  next)  exec tasks/dispatcher.sh ;;
  log)   exec tasks/timeline.sh ;;
  web)   exec ui/serve.sh "${2:-8011}" ;;
  app)   exec mac/run.sh ;;
  build) exec haxe -cp tasks --run Build "${2:-A small business landing page}" ;;
  test)  sub "${2:-}" ;;
  lint)  exec ds/lint.sh ;;
  pin)   exec haxe -cp tasks --run Pin ;;
  gate)  echo "root gate: launches Valoric.app"; exec ./verify.sh ;;
  help|*) echo "v board next log web app build test lint pin gate"; exit 0 ;;
esac
