# The Factory

How Valoric is built. Read this to operate the system, audit it, or pick it up cold.

`CLAUDE.md` is the law — what must be true. This file is the mechanism — how the law
is executed and how to verify it was. Where the two disagree, `CLAUDE.md` wins and this
file is the bug.

## The one-paragraph version

Valoric is built by a loop of four roles working from disk, not from memory. A **scholar**
reads sources and writes evidence. A **teacher** turns evidence into one spec. A **student**
implements exactly one approved spec. The **user** holds every creative and one-way-door
decision and is the only one who promotes a decision to `agreed`. Each pass writes its
result to disk before it ends, so the next pass — human or agent, hours or weeks later —
resumes from files alone. Nothing important lives in a conversation.

## The records

Six files carry the whole story. Each answers a different question, and they interlock —
that interlock is the provenance system.

| Record | Answers | Written by |
|---|---|---|
| `DOCS/VALORIC.mdx` | What are we building and why | teacher, from user direction |
| `DOCS/DECISIONS.md` | Who decided what, when, at what confidence | any role; **only the user** promotes to `agreed` |
| `DOCS/READINGS.md` | What evidence a claim rests on | scholar |
| `openspec/changes/*/` | What exactly gets built | teacher |
| `tasks/state.json` | Where the build stands right now | every pass |
| `tasks/session.log` | What happened, in order | every pass |

Plus git: one commit per completed unit, and the diff is the proof.

### The trace

Any line of code answers "why do you exist?" by walking backwards:

```
line of code
  → the task in openspec/changes/<change>/tasks.md that required it
  → the requirement in that change's spec/
  → the proposal that framed it
  → the DECISIONS.md entry the proposal cites
  → the READINGS.md entry that decision rests on
  → the source itself
```

And forwards, from any commit:

```
git show <sha> -- tasks/session.log     → the one-line narrative of that commit
git log -S"<phrase>" -- tasks/session.log → the commit that phrase describes
```

Every commit contains exactly one new `session.log` line. That is what makes the mapping
bidirectional and total: narrative → diff and diff → narrative, with no index to maintain
and nothing that can drift out of sync.

**A claim with no reachable source is a defect**, not a style problem. `READINGS.md`
entries carry an explicit caveat line when the source was not actually consumed — see the
`VIDEO NOT WATCHED` entries. An honest gap is a record; a confident gap is a lie.

## The roles

Never mixed in one session. Mixing them is how specs acquire implementation bias and
implementations acquire scope.

**Scholar** — reads literature and reference tools, writes `READINGS.md` entries: source,
mechanism-level takeaway, spec-impact line. No opinions without a source. No spec text.
Dispatched whenever a spec would otherwise rest on confident vibes.

**Teacher** — brainstorm → converge → write ONE spec. Zero implementation code. Every
non-obvious claim cites a `READINGS.md` entry. Output is a change under
`openspec/changes/`: proposal, spec deltas, tasks.

**Student** — implements exactly one approved spec. If the spec is ambiguous, stop and
flag it. Never improvise around a spec — ambiguity is a bug in the spec, fixed there.

**User** — holds product shape, GUI look and feel, pricing, brand, legal, and every
one-way door. Promotes decisions to `agreed`. Runs the live visual review. Merges.

### The crew seats

Within any role, three agents may share one change (see `CLAUDE.md` → Crew
Protocol). The seats compose with the roles, they do not replace them:

| Seat | Role it most often fills | Owns |
|------|--------------------------|------|
| **A** — Architect | teacher / scholar | the spec interpretation, the task split, the ledger |
| **B** — Executor | student | the code and the test that proves it |
| **C** — Auditor | scholar (verification) | the gate report, the NOT PROVEN list |

The protocol is the same three seats in every lane — only the work product
differs. Token handoff caps (A→B 500, B→A 1000, C→A 500, A→supervisor 200)
bound every handoff; a cap that needs three screens is a unit that must be split,
not a message that must be longer. The supervisor reads `tasks.md` and the gate
output, never the transcript. B and C never talk to each other — A is the hub.

## The loop

### Unattended (overnight)

```sh
git checkout -b night/$(date +%F)
MODEL=opus UNITS=40 tasks/night.sh
```

One headless process per unit — fresh context every time, disk is the only memory.
`tasks/loop.md` is the contract each unit reads first. The runner stops on: blocked
state, two consecutive units with no commit, two consecutive failures, or `UNITS`.

Cost controls: `MAX_USD` caps spend per unit (API billing; ignored on a subscription
plan, where the constraint is rate limits instead). `MODEL` selects the tier — teacher
and scholar units earn the top model, mechanical student units usually do not.

The runner refuses to start outside a `night/*` branch. `main` is never written to by
the loop, nothing is pushed, and merging stays the user's act.

### Attended

`CLAUDE.md` applies unchanged, including *Claude never commits or stages files*. The
loop's commit permission is scoped to unattended runs only (D26, amended).

### Reading the result

```sh
tasks/dispatcher.sh   # what's next
status.sh             # the full horizon
timeline.sh           # the whole story
git log --oneline main..HEAD
```

## Gates

A gate is a script that exits non-zero, not a sentence that says "done". `verify.sh`
runs the cumulative suite; each change carries its own. Results are recorded in
`state.json.gates` with the number that proved them.

Two rules that keep gates honest:

- **A gate that only passes because a sentence exists is a defective gate.** Fix the
  gate before the surface.
- **Gates print what they did *not* prove.** A green gate with an unproven claim beside
  it is worth more than a green gate that implies more than it tested. See
  `ledger_fold` — passing, with `structural sharing NOT PROVEN` recorded alongside.

### The ledger rule

A change's `tasks.md` checkboxes MUST be ticked in the **same commit** that lands
the corresponding work (see `CLAUDE.md` → Ledger Rule). A tick is a claim — grep
the identifier the task's **Gate:** line names before building on any box you did
not personally watch print; `0` means the box is fiction, and the correct first act
is to un-tick it with the evidence inline, not to work around it. The same rule
binds *writing* a tick: tick only what you just saw a gate print exit 0.

### The ranked tiebreaker

When two legal implementations compete, the decision is settled by rank, not
weight — a lower term never outranks a higher one (see `CLAUDE.md` → Loss
Function):

1. **Portability** — one IR, every target row.
2. **Atomicity** — small, reversible, provable alone.
3. **Compile speed** — the edit→result loop is throughput.
4. **GPU-bound animation** — motion on the compositor, ≤5ms pulse is law.

A design that improves term 3 by regressing term 1 is rejected without a vote.
Record the ranking applied in `DECISIONS.md` so the next session does not
re-litigate it.

### The queue and the sittings

`state.json` carries two lists and they are not the same kind of thing (D69).

- **`next`** is the work queue: only units an agent can actually close. A session reads it, takes one, and ends. It is never a place to leave a question.
- **`parked`** is what is open to the user, filed by **sitting** — the one occasion that can close it. `DEVICE` (the built binary on the user's machine), `REVIEW` (eyes on a served surface), `DECIDE` (a `DECISIONS.md` promotion), `SCHOLAR` (sources a human must consume). `status.sh` groups `OPEN GATES` by sitting, so the user sits down once and clears a column rather than context-switching per change.

The registry is closed; a fifth sitting is added by decision, like a script name. `tasks/Readme.hx` prints `MISFILED` when a USER item turns up in `next` — the defect is named on the board rather than left to be read as work.

A verdict is written down once, with its date, and re-read by the next session. Re-deriving a settled verdict is how a queue turns into a stream of questions.

**No visual gate is ever self-certified.** The face is judged by the user looking at it.
An agent may build the surface, serve it, and stop — never assert that it looks right.

## Where the other roles attach

The factory is engineering-complete and deliberately empty elsewhere. Each role below
has a home and a trigger; none has speculative content, because a playbook written
before its subject exists is the scaffolding `CLAUDE.md` forbids.

| Role | Home | Unlocked when |
|---|---|---|
| Product designer / interaction | `openspec/changes/*/design.md` — **active** | now; D24 is the live example |
| Design system | `ds/tokens.json`, `ds/Emit.hx`, `ds/verify_ds.sh` — **active** | now; the token scale is law and gated |
| Design research | `DOCS/READINGS.md` — **active** | now; scholar passes feed specs |
| AI / chat surface | sidebar ML chat over the studio — **active** | now; React implementations are read for inspiration, re-derived in vanilla Haxe (D1), never imported |
| Explorer agents | agents that simulate real-life product scenarios and full-app needs to stress-test creations — **active** | now; the studio ships nothing an explorer broke |
| Forward-deployed / solutions | `DOCS/` | first external user runs the tool on their own work |
| Growth | `DOCS/` | the shareable-URL seam ships and there is a funnel to measure |
| Sales / GTM | `DOCS/` | pricing is `agreed` and there is something chargeable |

The engineering roles are not listed separately because the four factory roles already
cover them: scholar is research, teacher is design and architecture, student is
implementation, and the gates are the review.

## Standing bars

- **Professional tool, not a hobbyist toy.** Valoric is the destination, never the thing
  people outgrow. "It's early" is not a defense — the bar applies to what exists today.
- **Face Law** (`CLAUDE.md`) governs every surface string, density value, and palette
  choice. Held beside Figma, Resolve, or Linear, a screenshot that reads as a web page
  has failed regardless of green gates.
- **Surgical minimalism.** Every line justified or absent. No placeholders, no
  "temporary" code, no steps beyond what the outcome strictly requires.
- **Determinism.** Meaning comes from grammar and compositional semantics. The LLM
  proposes; the type system disposes.

## Failure modes this system is built against

| Failure | The mechanism that prevents it |
|---|---|
| Work lost when a session ends or compacts | Every unit is resumable from disk alone |
| A decision quietly reversed | `DECISIONS.md` status + binding veto, user-only promotion |
| A confident claim with no source | `READINGS.md` citation requirement + explicit caveat lines |
| A spec that only its author can implement | Specs must be self-contained; ambiguity is a spec bug |
| A green board that doesn't match reality | `status.sh` reads `state.json`; gates print their own gaps |
| A 200-file diff nobody can review | One commit per unit, one `session.log` line per commit |
| An agent asserting the face looks right | No visual gate is self-certifiable |
| A queue that grows into a stream of questions | `next` holds only agent-workable units; `MISFILED` names the leak |
| The same verdict re-derived every session | Verdicts written to disk with a date and re-read, never recomputed |
| Work stuck at 90% because only the user can close it | Archived implementation-complete, proof routed to a sitting |
| Chrome that moves under the cursor as values arrive | Space is conserved (D68) — geometry from the slot, gated by box dump |
