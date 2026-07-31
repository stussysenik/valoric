#!/bin/sh
# run.sh — exercise the live provider once, on purpose.
#
# Not part of verify.sh and never will be: every gate leg replays a recorded
# transcript, so the suite stays offline and deterministic. This is the opt-in
# counterpart — one real request, so a pinned model id and an endpoint can be
# checked against the provider rather than against a fixture.
#
# It needs GOLEM_KEY in the environment. It prints the bytes and the verdict; it
# writes nothing to the ledger, because a proposal reaches state only through the
# face's own accept path.
cd "$(dirname "$0")/../.." || exit 1

if [ -z "$GOLEM_KEY" ]; then
  echo "GOLEM_KEY unset — this script opens a socket and needs the provider key."
  exit 1
fi

PROMPT=${1:-"a counter with one button that adds one"}
echo "=== live ==="
echo "prompt: $PROMPT"
haxe --class-path kernel --run tests.LiveGolem "$PROMPT"
