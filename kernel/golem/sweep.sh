#!/bin/sh
# sweep.sh — many asks, live, recorded.
#
# The counterpart to run.sh at corpus scale: every line of kernel/golem/asks.txt
# is proposed once and its answer is written to kernel/golem/tape as a record
# holding the provider's envelope verbatim. That envelope replays offline
# through Wires.taped, so a refusal found here becomes a deterministic fixture
# without anyone re-typing bytes.
#
# Not part of verify.sh and never will be: it opens one socket per ask. It needs
# GOLEM_KEY. It writes nothing to the ledger.
#
#   GOLEM_KEY=... kernel/golem/sweep.sh [asks-file] [tape-dir]
#   GOLEM_PACE=25 seconds between asks — the provider quotas the sweep, and an
#   unpaced run measures the allowance rather than the model.
cd "$(dirname "$0")/../.." || exit 1

if [ -z "$GOLEM_KEY" ]; then
  echo "GOLEM_KEY unset — this script opens a socket and needs the provider key."
  exit 1
fi

haxe --class-path kernel --run tests.Sweep "$@"
