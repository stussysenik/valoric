#!/bin/sh
# verify_golem.sh — the proposer seam, gated offline.
#
# The kernel already holds the judge; this proves the provider side cannot get
# around it. Every leg runs against a recorded transcript, so nothing here opens
# a socket: determinism and byte-golden discipline survive with no network and
# no key in the environment.
#
# Run from anywhere; paths resolve to the root.
cd "$(dirname "$0")/.." || exit 1

CP="--class-path kernel"
CANARY="zz-leak-canary-7f3a"
WORK="bin/golem"

# FAIL counts, it does not flag: a leg earns its summary line by comparing the
# count across its own loop, and a sticky 0/1 reads equal on a leg that fails
# after an earlier one already has.
FAIL=0
say() { printf '  FAIL  %s\n' "$1"; FAIL=$((FAIL + 1)); }
ok()  { printf '  ok    %s\n' "$1"; }

mkdir -p "$WORK"

echo "=== Golem Gate ==="

# 1 — The seam, with no network and no key. The suite counts provider calls at
# the wire, so the two-invocation bound and the identical-bytes stop are claims
# about calls made, not about calls inferred.
echo "--- offline suite ---"
OUT=$(env -u GOLEM_KEY haxe $CP --main tests.TestGolem --interp 2>&1)
GOT=$?
echo "$OUT" | tail -2 | sed 's/^/        /'
[ "$GOT" = 0 ] && ok "tests.TestGolem passes offline, key unset" \
               || say "tests.TestGolem exits $GOT"

# 2 — The repair policy is one policy. The sync driver's own suite must stay
# green after the extraction, which is what makes the refactor behaviour-
# preserving rather than merely compiling.
echo "--- repair policy unchanged ---"
OUT=$(haxe $CP --main tests.TestRepair --interp 2>&1)
GOT=$?
echo "$OUT" | tail -1 | sed 's/^/        /'
[ "$GOT" = 0 ] && ok "tests.TestRepair: the extracted policy changed no behaviour" \
               || say "tests.TestRepair exits $GOT"

# 3 — A provider is one branch. A dummy kind added to the closed enum must fail
# compilation, and it must fail only where the registry answers for a kind: an
# error anywhere else means a call site is switching on providers behind the
# registry's back.
echo "--- a new provider is one branch ---"
DUM="$WORK/dummy"
rm -rf "$DUM" && mkdir -p "$DUM/kernel/golem"
sed 's/^enum ProviderKind { Cerebras; }$/enum ProviderKind { Cerebras; Dummy; }/' \
  kernel/golem/Provider.hx > "$DUM/kernel/golem/Provider.hx"
if ! grep -q 'Dummy' "$DUM/kernel/golem/Provider.hx"; then
  say "the dummy overlay was not written — the enum's shape moved"
else
  OUT=$(haxe --class-path "$DUM" $CP --main tests.TestGolem --interp 2>&1)
  if echo "$OUT" | grep -q 'passed, 0 failed'; then
    say "a dummy ProviderKind branch compiled — the enum is not exhaustively switched"
  else
    STRAY=$(echo "$OUT" | grep -oE '[A-Za-z0-9_/.-]+\.hx:[0-9]+' \
            | grep -v 'golem/Provider.hx' | sort -u || true)
    [ -z "$STRAY" ] && ok "a dummy kind fails only at the registry's switches" \
                    || { say "a dummy kind reaches a call site outside the registry:"; \
                         echo "$STRAY" | sed 's/^/        /'; }
  fi
fi

# 4 — No provider named by string outside the registry. The endpoint and the
# pinned model id live in one file; anywhere else they are a special case.
echo "--- the registry is the only place a provider is named ---"
NAMED=$(grep -rniE 'cerebras' --include='*.hx' kernel ui sync ds tasks mac 2>/dev/null \
        | grep -v 'kernel/golem/Provider.hx' | grep -v 'kernel/tests/' || true)
if [ -z "$NAMED" ]; then
  ok "no .hx outside the registry names a provider"
else
  say "a provider is named outside the registry:"
  echo "$NAMED" | sed 's/^/        /'
fi

# 5 — One write path. A golem's accepted bytes reach state as an Op through
# Ops.applyOp and by no other route, so a proposal is indistinguishable from a
# hand's edit once it has passed the gates.
echo "--- one write path ---"
DIRECT=$(grep -rnE 'Ledger\.' --include='*.hx' kernel/golem || true)
[ -z "$DIRECT" ] && ok "kernel/golem calls no Ledger function" \
                 || { say "kernel/golem calls Ledger directly:"; echo "$DIRECT" | sed 's/^/        /'; }
WRITES=$(grep -rnoE '\b(Ops|Ledger|Store)\.[a-zA-Z]+' --include='*.hx' kernel/golem | sort -u || true)
[ -z "$WRITES" ] && ok "kernel/golem references no ledger-writing symbol at all" \
                 || { say "kernel/golem names a writer:"; echo "$WRITES" | sed 's/^/        /'; }

# 6 — Failure is a refusal, never an exception. The boundary is the one place a
# thrown value could escape into the loop, so nothing in it throws.
echo "--- no exception escapes the boundary ---"
THROWN=$(grep -rn '\bthrow\b' --include='*.hx' kernel/golem | grep -vE ':[[:space:]]*//' || true)
[ -z "$THROWN" ] && ok "kernel/golem throws nothing" \
                 || { say "the boundary throws:"; echo "$THROWN" | sed 's/^/        /'; }

# 7 — The key is session state. It reaches the request header and nothing else:
# not a document, not a ledger event, not a refusal message, not a log line.
# The suite writes those artifacts with the key configured; this greps them.
echo "--- the key never leaves session state ---"
GOLEM_KEY="$CANARY" haxe $CP --main tests.TestGolem --interp >/dev/null 2>&1 \
  || say "the suite does not run with a key configured"
LEAKED=$(grep -l "$CANARY" "$WORK"/doc.json "$WORK"/events.log "$WORK"/refusals.txt tasks/session.log 2>/dev/null || true)
[ -z "$LEAKED" ] && ok "the key appears in no document, event, refusal or log line" \
                 || { say "the key leaked into:"; echo "$LEAKED" | sed 's/^/        /'; }

# The same grep must be able to find the key, or the leg above proves nothing.
cp "$WORK/doc.json" "$WORK/spiked.json" && printf '%s\n' "$CANARY" >> "$WORK/spiked.json"
if grep -q "$CANARY" "$WORK/spiked.json"; then
  ok "an injected occurrence is found — the leak check is not vacuous"
else
  say "an injected key was not found: the leak check cannot fail"
fi
rm -f "$WORK/spiked.json"

# 8 — When a wire answers, not what it answers. A browser client answers on a
# later turn, so the drivers that read their result inside the call cannot be fed
# by one. The suite holds a continuation back and drives both shapes through it.
echo "--- a wire may answer later ---"
OUT=$(haxe $CP --main tests.TestWire --interp 2>&1)
GOT=$?
echo "$OUT" | tail -1 | sed 's/^/        /'
[ "$GOT" = 0 ] && ok "tests.TestWire: spawn and ask survive a deferred answer" \
               || say "tests.TestWire exits $GOT"

# 9 — The face's target has a client. A wire the browser cannot build is not a
# wire, so this compiles the seam to js and reads the output: the request object
# must be in it and the no-client fault must not. Compiling is not the claim —
# the dead branch compiles too, which is why both greps are here.
#
# The overlay classpath goes LAST: haxe searches the most recently added path
# first, so an overlay named before `kernel` is silently ignored and its
# mutation reads green.
echo "--- the face's target has a client ---"
JS="$WORK/wire.js"
if haxe $CP --main tests.TestWire --js "$JS" >/dev/null 2>&1; then
  HAS=$(grep -c 'XMLHttpRequest' "$JS" || true)
  DEAD=$(grep -c 'no client on this target' "$JS" || true)
  if [ "$HAS" -gt 0 ] && [ "$DEAD" = 0 ]; then
    ok "the js build carries a request client and no no-client fault"
  else
    say "the js build has no client (request objects: $HAS, no-client faults: $DEAD)"
  fi
else
  say "the seam does not compile to js — the face's target cannot hold it"
fi

echo
echo "NOT PROVEN by this gate:"
echo "  the live provider — every leg replays a recorded transcript. kernel/golem/run.sh"
echo "  exercises Cerebras for real and needs GOLEM_KEY; it is not part of verify.sh."
echo "  proposal quality — whether a golem's bytes are a good document is bench's"
echo "  subject, not this gate's. This proves only that bad bytes cannot get in."
echo "  a real request from a browser — the js client is proven to compile and to"
echo "  carry a request object, never to have completed a call. Only a served page"
echo "  with a key can close that, and no gate leg may open a socket."
echo "  which fault name a completed non-2xx earns — haxe.Http reports a status"
echo "  error with no body, so sys calls it Net, while XHR delivers the body and"
echo "  the provider's own error object makes it Quota. Both refuse and neither"
echo "  yields bytes; naming them alike needs a socket to measure."

if [ "$FAIL" = 0 ]; then
  echo "ALL GATES PASSED"
  exit 0
fi
echo "SOME GATES FAILED"
exit 1
