# NOTES: studio

## N1 — the proposal's cost estimate was wrong, in the cheap direction (2026-07-31)

The proposal named its own riskiest claim: "adds **one event family** to the
ledger (step proposed / accepted / refused) and **one replay rule** … the
estimate is the claim most likely to be wrong and is the first thing the spec
must test."

Tested by reading `kernel/events/Event.hx` before writing a type. The family
**already exists**: `Writer.Golem`, `EventKind.Accept`, `EventKind.Reject`, and
`kernel/tests/TestGolem.hx:185` already constructs `Event(i, t, Golem, Accept, p)`.
Adding a second family would have put a kernel type beside the thing that
wanted it (D108) and created two representations of one fact.

Only the replay rule was missing, and a replay rule is a fold. `sync/Step.hx` is
68 lines and adds nothing to the kernel.

**The step id is the opening event's index, derived, not carried in a payload.**
This was a deliberate choice against the obvious one. Golem payloads on disk are
already of more than one shape — `kernel/tests/TestGolem.hx:205` stores a bare
`JsonValue.stringV(doc)` — so a required `p.step` key would have refused ledgers
that are valid today. A derived id costs one rule ("one attempt in flight per
creation") which single-user local operation already guarantees and which the
fold now refuses to violate silently.

## N2 — `Proj` is not a sixth wire record (2026-07-31)

`ship`'s spec requires the wire vocabulary be "a closed set of exactly five
record shapes". The index is a new response shape, so the obvious move would
have widened that set and contradicted a live requirement.

The seam that already existed: `GET /v0/boundary` is served as
`json(boundary())` — a canonical `JsonValue`, not a wire record. `/v0/projects`
follows it exactly. The closed five stay five, and `Proj.of` reads through
`Wire.obj` / `Wire.str` / `Wire.num` / `Wire.arr`, so shape checking still
happens in one place with the same path-qualified refusals.

An `owner` key is refused as `unknown key`. That is on purpose and it is
recorded here so a later session does not read it as an oversight: an owner
field with no auth behind it is a lie the format would carry forever, and
auth is a `NOT PROVEN:` line this change does not close.

## N3 — the derived 404 count did its job (2026-07-31)

Adding the route turned `sync/tests/TestHttp.hx` red on `404 body is exactly the
six pairs` before anything else ran. That is the leg working as designed, not a
defect: the literal was updated to the seven pairs the server actually serves.
The `TestServe` leg that reads `Http.ROUTES.length` needed no edit at all, and
the shell leg's message moved from `names the 6 it serves` to `names the 7` on
its own. Three renderings, one derivation.

## Gate output — `bash sync/verify_ship.sh`, exit 0, from a clean shell

```
--- wire ---     64 passed, 0 failed       PASS
--- store ---    62 passed, 0 failed       PASS
--- http ---     43 passed, 0 failed       PASS
--- serve ---    53 passed, 0 failed       PASS
--- client ---   30 passed, 0 failed       PASS
--- step ---     20 passed, 0 failed       PASS
--- layering ---
PASS: kernel/ names no sync module
PASS: Store.hx is the only writer of a stored ledger
--- the seam ---
PASS: sync.Valoricd builds against the kernel seam
PASS: sync.Client builds against the kernel seam
--- round trip ---
PASS: valoricd and valoric compile
PASS: seed names the creation by its genesis hash
PASS: push over the socket prints the URL it just made live
PASS: a re-push changes zero server bytes
PASS: round trip — push / serve / fetch
PASS: the server survives every route it answers
PASS: the boundary is served, integer-priced, float-free
PASS: an unknown route names the 7 it serves
PASS: clone events.jsonl is byte-identical to source
PASS: clone versions.jsonl is byte-identical to source
PASS: clone HEAD is byte-identical to source
PASS: the boundary is byte-stable across two starts
PASS: the project index is byte-stable across two starts
PASS: the index names the creation the push made live
PASS: the store holds ledgers only, no document beside them
--- the key leaks nowhere ---
PASS: the key appears in no stored ledger, gate artifact, served page or log line
PASS: an injected occurrence is found — the leak check is not vacuous
--- public bind refused ---
PASS: a public bind exits non-zero printing exactly the user gate

NOT PROVEN: concurrent connections, public hosting, auth/accounts,
            encryption at rest, multi-device concurrent push, payments,
            the live relay (every golem leg replays a recorded upstream).

ALL GATES PASSED
```

`EXIT=0`, **28 PASS, zero FAIL** (was 25 at `ship`'s close; +3 legs, and the
six unit suites moved 46→62, 41→43, 46→53, 24→30, plus step 20/0 new).
The seven `NOT PROVEN:` lines print unchanged — **`studio` closes none of them.**

## Open question — Q-STUDIO-1 (2026-07-31): does the trail want a golem *proposal* kind?

**Filed, not blocking.** Everything above is built and green regardless of the
answer; this only decides whether a later, richer trail is cheap or awkward.

The fold opens a step on "a golem-written event whose kind is neither `Accept`
nor `Reject`". Today that is `Struct` in practice. It works and it required no
kernel change, which is why it shipped. But it means the trail cannot tell a
golem *proposal* from a golem event that merely happened not to be an outcome —
if golem ever writes a `Key` or `Pointer` event for some other reason, the fold
would read it as opening an attempt.

Two ways out, and picking the wrong one wastes work:

1. **Leave it.** The rule is "golem writes only proposals and outcomes", which
   is true today and is enforceable by the golem seam rather than by the event
   algebra. Costs nothing now; costs a migration if it ever becomes false.
2. **A `Propose` constructor on `EventKind`.** Makes the trail exact. But it is
   a kernel type, it would ship beside the thing that wanted it (D108), and it
   would invalidate every ledger written before it — the ledger format is the
   top of the fidelity contract.

**Holder: the teacher, with the user.** Claude's read is (1) at 0.8 — a kernel
constructor for a distinction the golem seam can enforce is exactly the
withdrawal from the primitive account that Primitive Law asks to be argued.
**The one act that closes it:** a decision line in `DOCS/DECISIONS.md`. No agent
may promote it.

## N4 — independently re-verified, not self-reported (2026-07-31, seat C)

Every tick above was re-checked by a second `sync/` seat that did not write the
code, because a tick is a claim (D124) and this tree has confirmed concurrent
writers. What was re-run, not read:

- `bash sync/verify_ship.sh` → **exit 0, `ALL GATES PASSED`, 28 PASS / 0 FAIL**,
  legs wire 64/0 · store 62/0 · http 43/0 · serve 53/0 · client 30/0 · step 20/0.
  Every number matches the block above exactly. The seven `NOT PROVEN:` lines
  printed unchanged.
- Every per-task `Gate:` grep, run by hand: `function trail` 1 · `Step.trail`
  in `Store.hx` 1 · `function list` in `Store.hx` 2 · `Store.list` in
  `Valoricd.hx` 1 · `openStep` 1 · `v0/projects` in `Http.hx` 2 · `Projects` in
  `Valoricd.hx` 1 · `function list` in `Client.hx` 1 · `Client.list` in
  `TestClient.hx` 2. All match the counts written into `tasks.md`.
- The suites are non-vacuous **at the line level**, not by leg count: the
  ordering leg seeds `["cc","aa","bb"]` and asserts `aa,bb,cc`; the omission leg
  creates a real `notaproject` directory; the derivation leg asserts the root
  still holds `ledger` and nothing else; the resume leg appends a real
  `Golem`/`Struct` then `Golem`/`Accept` pair to `events.jsonl`. Each maps to a
  named scenario in `specs/project-store/spec.md`.

**One check attempted and abandoned, recorded so nobody re-spends on it.**
Re-running the red-first falsifications on a *shadow copy* of `sync/` — the
technique `kernel/verify_emit.sh` uses — does not work for this subsystem.
Haxe resolves `sync.Store` from the repo tree regardless of `--class-path`
order, so a deliberately broken shadow still compiled green. The falsifications
in `tasks.md` (62/0 → 60/0 on dropping `ids.sort`, → 61/0 on serialising an
empty head, 20/0 → 18/0 and 19/0 on dropping Step's two guards) therefore stand
on the writing session's report, **not** on this seat's re-run. Falsifying them
again requires mutating tracked files, which is repo-global and forbidden while
other sessions hold the tree (`tasks/tandem.md`).

## N5 — two `Gate:` lines were unsatisfiable as written, and were repaired (2026-07-31)

Recorded because it is a defect class, not a typo. Tasks 1 and 2 originally
gated on `grep -c 'Step.trail' sync/Step.hx` and `grep -c 'Store.list'
sync/Store.hx`. Both return **0 for any correct implementation** — a Haxe file
declares `function trail`, and only its *callers* write `Step.trail`. Task 4's
`grep -c 'v0/projects' sync/Valoricd.hx` is the same shape and is 0 for the
*better* implementation: the path literal lives once, in `Http.ROUTES`, and
`Valoricd` dispatches on the `Projects` constructor, which is exactly what a
closed route set is for. A second literal there would have been the defect.

All three now grep the definition and the call site separately, which is
strictly stronger than the original single-file check. This is a repair, not a
weakening (D93): no assertion was removed, and the substance is additionally
proven over a real socket by `the index names the creation the push made live`.
The general lesson for future `Gate:` lines — **a grep written before the code
encodes a guess about where the identifier will live**, and when the
implementation is better than the guess, the honest move is to fix the line and
say so, never to write the worse code that satisfies it.

## Next unit

**`studio`'s sync-owned half has no open task** — boxes 1–6 are ticked and the
gate that proves them printed `EXIT=0` this session.

What remains in `studio` is **not this seat's**, and both are argued out of
`specs/project-store/spec.md` by name rather than dropped:

- **`preview` (proposal item 2)** — per-project live preview is a scene graph
  per project, which lives in `ui/`. It needs its own spec, written against
  `ui/`, and its measured-frame-ceiling open question (proposal open question 2)
  answered before that spec claims "always available".
- **`span` (proposal item 4)** — an amendment to `golem`'s spec, once that spec
  exists.

So the next unit for a `sync/` seat is **not in `studio`**. Before touching this
subsystem again, read `openspec/changes/ship/NOTES.md`'s closing paragraph: `sync`
compiles only because two merged servers were collapsed into one, and if a future
merge brings back a second `Client.hx` or a second `--- round trip ---` block,
the union is the defect, not the file.

Carried forward unchanged from `ship`, still owed by someone who is not an agent:
the **DECIDE** on the 5b requirement's wording in
`openspec/changes/ship/specs/sync-deploy/spec.md`.
