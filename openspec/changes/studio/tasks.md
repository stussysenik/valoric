# Tasks: studio

> **Language: Haxe (D1 agreed 2026-07-26).** Depends on: `ledger`, `kernel`,
> `ship` (built, gate-green). Implementation in a fresh student session —
> never this one.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/studio/NOTES.md` and stop that task — never improvise
around it.

Scope note: these tasks are the **sync-owned half** of `studio`. Per-project
preview (`ui/`), hypertime fold-to-version, and `span` are argued out of
`specs/project-store/spec.md` by name and have no task here. Nothing below
closes any of `ship`'s seven `NOT PROVEN:` absences.

`sync/verify_ship.sh` is **extended**, never replaced: its 25 existing PASS
legs must still print, and its `NOT PROVEN:` block must still print unchanged.

- [x] 1. `sync/Step.hx` — the pure trail fold. `Step.trail(events): Array<Step>`
      folds events in ascending `i`: a `Writer.Golem` event whose kind is
      neither `Accept` nor `Reject` opens a step named by its own `i`; the next
      golem-written `Accept`/`Reject` closes it as `Done`/`Refused`. An orphan
      outcome and a second open step are each refused with a path-qualified
      reason naming the offending index (both indices, for the second-open
      case). `Step.open(events): Int` answers `-1` when the trail is settled.
      No file is written; no payload key is required. Pure — compiles on
      `--interp`, `--js` and `--cpp`.
      Test `sync/tests/TestStep.hx`: settled trail, interrupted tail, orphan
      outcome refused, two-open refused, human-only ledger empty.
      **Gate:** `haxe --class-path kernel --class-path . --main sync.tests.TestStep --interp`
      exits 0 with zero failures; `grep -c 'function trail' sync/Step.hx` and
      `grep -c 'Step.trail' sync/Store.hx` both non-zero.
      Landed 2026-07-31: `sync/Step.hx`, 68 lines — `enum StepState { Open; Done;
      Refused; }` and `class Step { i, state, out }`, `out` being the closing
      event's index or `-1`. The fold is one pass over a single `cur` slot, so
      "one attempt in flight" is structural rather than checked afterwards.
      **The proposal's estimate was wrong in the cheap direction**: no event
      family was added, because `Writer.Golem` with `EventKind.Accept`/`Reject`
      already exists and `kernel/tests/TestGolem.hx:185` already builds one.
      The step id is the opening event's index — derived, so no payload key is
      required and ledgers valid today stay valid. Falsified twice by name and
      restored: dropping the orphan guard (`if (cur == null) continue`) →
      20/0 became **18 passed, 2 failed**; dropping the second-open guard →
      **19 passed, 1 failed**. Gate: `TestStep` **20 passed, 0 failed**, exit 0
      on `--interp`, and 20/0 again on `--js` under node.

- [x] 2. `sync/Store.hx` — the project index. `Store.list(root): Array<Proj>`
      returns `{c, head, n}` ascending by `c` (UTF-8 byte order), reading each
      creation's stored `versions.jsonl` and `HEAD`. A directory holding no
      readable `ledger/versions.jsonl` is omitted, not refused and not listed
      empty. No manifest file is written. Reuses `Store.dir`, `Store.versionsOf`
      and `Store.head` — no second path derivation.
      Test in `sync/tests/TestStore.hx`: three creations seeded out of order
      list ascending; a stray directory is omitted; a headless creation lists
      with an empty head; two reads of an unchanged root are byte-identical.
      **Gate:** `grep -c 'function list' sync/Store.hx` non-zero (2) and
      `grep -c 'Store.list' sync/Valoricd.hx` non-zero (1); the store leg of
      `sync/verify_ship.sh` prints above 46 passed with zero failures.
      Landed 2026-07-31: `Store.list` sorts through an explicit `Store.bytewise`
      comparator rather than `Array.sort`'s unstated default, so the order is
      the spec's order on every target. The omission rule is one existence check
      on `versions.jsonl`, which makes a stray directory and a half-written
      creation the same case. `head` is read through a `try` so a creation
      mid-push (versions written, HEAD not yet) lists with `head: ""` instead of
      throwing and hiding the whole index. `Proj` is **not** a sixth wire record:
      the index is served the way `/v0/boundary` is, as a canonical `JsonValue`,
      so ship's closed five stay five — and `Proj.of` reads through `Wire.obj` /
      `Wire.str` / `Wire.num`, the helpers that already exist, so shapes are
      checked in one place. `head` is an omitted key when empty, never `""`.
      Falsified twice by name and restored: removing `ids.sort(bytewise)` →
      `FAIL: the index is ascending by c (got [bb,aa,cc])`, 62/0 became
      **60 passed, 2 failed**; serialising an empty head →
      `FAIL: an empty head is an omitted key`, **61 passed, 1 failed**.
      An `owner` key is refused (`unknown key`) — an owner field with no auth
      behind it is a lie the format would carry forever.
      Gate: store leg **62 passed, 0 failed** (was 46/0).

- [x] 3. `sync/Store.hx` — the resume query. `Store.steps(root, c)` and
      `Store.openStep(root, c)` read the creation's `events.jsonl` and answer
      through `Step.trail` — one fold, no second implementation. Under the
      existing `#if !js`.
      Test in `sync/tests/TestStore.hx`: a stored creation ending in an
      unclosed golem proposal names that index; a settled one answers `-1`.
      **Gate:** `grep -c 'openStep' sync/Store.hx` non-zero (1) and the store
      leg still zero failures.
      Landed 2026-07-31: two lines each over
      `kernel.events.Events.load(...).events`, both answering through
      `Step.trail` — one fold, no second implementation. The store adds no
      scheduler and no re-run, only the query, per the spec's closing clause:
      a scheduler before a second caller exists would be a subsystem ahead of
      the thing it serves. Counted in the 62/0 above; the two legs are
      `an interrupted generation is named by its opening index` (returns 3) and
      `a settled project has nothing to resume` (returns -1).

- [x] 4. `sync/Http.hx` + `sync/Valoricd.hx` — `GET /v0/projects`. One row in
      `Http.ROUTES`, one `Route` constructor, one handler that serves
      `Store.list` as canonical JSON through `kernel/canonical/Canonical.hx` —
      integers only, keys sorted, no sentinels. The 404 route count stays
      derived from `Http.ROUTES`.
      Test in `sync/tests/TestHttp.hx` and `sync/tests/TestServe.hx`: the route
      parses; an empty store serves the canonical empty list; a two-creation
      store serves both ascending; the 404 body names the new route.
      **Gate:** `grep -c 'v0/projects' sync/Http.hx` = 2 and
      `grep -c 'Projects' sync/Valoricd.hx` = 1; http and serve legs above 41
      and 46 with zero failures.
      Landed 2026-07-31: one `Projects` constructor, one `ROUTES` row, and the
      handler is `case Projects: json(Proj.json(Store.list(store)))` — the same
      shape `Boundary` already had, taking the store root as an argument and
      touching no socket, which is why `TestServe` exercises it with no port.
      **The derived 404 count caught the change before a human did**: `TestHttp`
      went red on `404 body is exactly the six pairs` the moment the route
      joined `Http.ROUTES`, which is the leg working as designed — the literal
      was updated to the seven pairs the server actually serves, and the derived
      leg in `TestServe` (`Http.ROUTES.length`) needed no edit at all.
      Gate: http **43 passed, 0 failed** (was 41/0), serve **53 passed, 0
      failed** (was 46/0), including `an empty store serves the canonical empty
      list` (`[]`) and `no entry carries an empty-head sentinel`.

- [x] 5. `sync/Client.hx` — `valoric list --to <server>`. Fetches the index over
      the existing `Client.Call` seam (transport is an argument, so it is
      provable with no port) and returns the index; the CLI shell prints one
      line per project: `c`, head, version count. An empty index prints nothing
      and exits zero.
      Test in `sync/tests/TestClient.hx`: two projects come back ascending; an
      empty server yields an empty list; the call reaches `Valoricd.handle`.
      **Gate:** `grep -c 'function list' sync/Client.hx` = 1 and
      `grep -c 'Client.list' sync/tests/TestClient.hx` = 2; client leg above 24
      with zero failures.
      Landed 2026-07-31: `Client.list(call)` returns `Array<Proj>` and the CLI
      shell does the printing, so the protocol is proven without capturing
      stdout — the same handle/main split `push` and `clone` already use. The
      usage line gains `valoric list [--to host:port]`, and `list` is the one
      subcommand that does not require `--c`. Gate: client **30 passed, 0
      failed** (was 24/0), including `an empty server lists nothing and does not
      throw` against a fresh empty root.

- [x] 6. **Extend `sync/verify_ship.sh`** — add `--- studio ---` legs after the
      existing ones: `TestStep` runs; the served index is byte-stable across two
      daemon starts (the same shape as the existing boundary leg). The 25
      existing PASS legs and the `NOT PROVEN:` block print unchanged. Run from a
      clean shell; paste the full gate output into NOTES.md.
      **Gate:** `bash sync/verify_ship.sh` exits 0, prints `ALL GATES PASSED`,
      PASS count above 25 with zero FAIL.
      Landed 2026-07-31: three legs added and nothing replaced — `run_test
      "step"`, plus `the project index is byte-stable across two starts` (the
      index fetched from two separate daemon starts against an unchanged store
      and string-compared, the same shape the boundary leg already had) and
      `the index names the creation the push made live` (the index must contain
      the `$C` the seed derived, so a byte-stable empty list cannot pass it).
      The existing `an unknown route names the N it serves` leg moved from 6 to
      7 **on its own**, because it reads `Http.ROUTES` rather than a literal.
      Gate: `bash sync/verify_ship.sh` → **EXIT=0, ALL GATES PASSED, 28 PASS,
      zero FAIL** (was 25) — wire 64/0, store 62/0, http 43/0, serve 53/0,
      client 30/0, step 20/0. The seven `NOT PROVEN:` lines print unchanged;
      `studio` closes none of them. Full output in NOTES.md.
