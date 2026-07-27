#!/bin/sh
# status.sh — the three-horizon board.
#
# The board is derived, never stored: wave order, task counts, and the gates
# open to the user all come from tasks/Readme.hx, the same derivation that
# writes README.md's live regions. Two renderings of one value — a wave list
# written twice is a wave list that drifts, which is exactly what this script
# used to be.
cd "$(dirname "$0")" || exit 1
exec haxe -cp tasks --run Readme board
