# Tasks: summon

Order is dependency order. Every task runs its subsystem gate only
(CLAUDE.md: never root `verify.sh` mid-change). Names below are the spec's;
the phase enum is suggested as `Bid { BNone; BWait(at: Int); BHold(app: App); }`
— `Bid` is sgrep-clean today (zero hits), and the final word is the
implementer's to confirm against the lexicon.

## 1. Kernel — creation keeps its fault

- [x] 1.1 Change `Golem.spawn`'s continuation to `Answer->Void`
      (`kernel/golem/Golem.hx:20-25`); `create` keeps its signature as the
      sync driver over it, collapsing `ANo` to `""`. Adjust `tests.TestWire`
      for the shape only.
      **Gate:** `kernel/verify_golem.sh` all legs green; one new TestWire
      assertion proven red first — a taped `WFault(Quota, m)` must reach the
      continuation as `ANo` with path `golem/cerebras/quota`, and did not
      before this task.

## 2. Sync — the relay

- [x] 2.1 `sync/Http.hx`: route `POST /v0/golem` (and `OPTIONS` answered with
      the loopback-origin allow headers). `sync/Valoricd.hx`: handler relays
      the body verbatim upstream via an injectable `Wire` (default
      `Wires.live(key)` with `key` read from `GOLEM_KEY` at startup), answers
      the upstream body verbatim; without `GOLEM_KEY`, answers the
      `Golem.answer` error shape naming the unset variable; a non-loopback
      `Origin` answers 403 before any upstream call.
      **Gate:** new `sync/tests` legs in `sync/verify_ship.sh`, all against a
      taped upstream: body-verbatim both ways with `Authorization: Bearer
      <canary>`; no-key fault names `GOLEM_KEY`; foreign origin 403 with zero
      upstream calls. Each leg proven red by mutation before trusted.
- [x] 2.2 Key-leak leg extended: run the relay tests with a canary key, then
      grep the store dir, gate work dir, `tasks/session.log`, the compiled ui
      js, and `bin/site` for the canary; an injected occurrence must fail.
      **Gate:** leg red on a planted canary, green clean, inside
      `sync/verify_ship.sh`.

## 3. UI — plumbing

- [x] 3.1 The phase value (`BNone | BWait | BHold`) in `Shell` state; the
      page's wire posts to the relay (`Wire` shape, no `Authorization`
      header); submit sends `Repair.readModel(rt.app)` + the typed text;
      answer drives `Repair.parseAsync` with `Golem.ask`; `RTrail` →
      `say(last)`, idle; `RApp` → `BHold`. Stale-answer guard: a continuation
      landing off-phase is discarded.
      **Gate:** `ui/tests` (TestShell pattern, taped wires): bound respected,
      fault renders `golem/cerebras/<fault>`, valid tape reaches `BHold` with
      ledger head and document untouched, stale answer changes nothing. Red
      first for the stale guard.
- [x] 3.2 `ui/Log.hx`: optional writer on `emit` (default `Human`).
      **Gate:** existing ui tests green; one new assertion — an event emitted
      with `Golem` round-trips through `Events` with writer `Golem`.

## 4. UI — surface

- [ ] 4.1 Registry: `golem` row (name `Golem`, every page) + `cmd+g` bind;
      rows derive from the phase — `golem` absent while `BWait`/`BHold`,
      `golem.keep`/`golem.drop` (names `Accept`/`Reject`) present only in
      `BHold`. Menu, palette, chord all fall out of the one entry.
      **Gate:** ui test asserting `commands()` per phase; audit finds every
      new chrome string lawful (noun/value/command, ≤32 chars).
- [ ] 4.2 The field: palette-shaped block in the toolbar, `aria-label`
      `Golem`, no placeholder, focus on open, Escape closes, Enter submits
      and closes.
      **Gate:** D68 leg — box-dump every chrome region, open the field, close
      it, dump again, byte-identical (the nav change's box-dump instrument).
- [ ] 4.3 The strip: `BWait` renders `golem <n.d>s` into `#note` per frame;
      `BHold` renders the value `golem` beside `Accept`/`Reject` controls in
      the same region; `say`/`hush` behaviour for faults unchanged.
      **Gate:** ui test: mid-wait `#note` value matches `^golem \d+\.\ds$`;
      box dump before submit equals mid-wait dump; controls in `BHold`
      dispatch (D44 — a rendered control acts).

## 5. UI — the fire flower

- [ ] 5.1 `Accept`: `Doc.morph(rt, app)` → `SOk` → `into(next, "golem")` with
      the `Struct` event carrying writer `Golem`; `SRefusal` → `say`,
      proposal stands. `Reject`: discard, idle. Emit `Accept`/`Reject`
      events, writer `Human`, `p = golem/cerebras`. A document step during
      `BHold` discards the proposal.
      **Gate:** ui tests, red first: accept appends exactly one version with
      one op; undo restores pre-accept canonical bytes and redo re-lands
      them; reject appends nothing and the corpus holds the `Reject` event;
      the corpus after accept holds `Accept`(Human) then `Struct`(Golem).
- [ ] 5.2 Sealed-path proof unchanged: the `verify_editor.sh` grep that pins
      `Ledger.commit`/`Ops.applyOp` to `ui/Hist.hx` still passes with the new
      code in the tree.
      **Gate:** `ui/verify_editor.sh` green; the grep leg proven still able
      to go red by a planted call.

## 6. Record

- [ ] 6.1 Fold the relay into the parked Q-golem-2 sitting text
      (`tasks/state.json`): the one live run now proves key → relay →
      provider → strip. Update `openspec/specs/` deltas on archive only.
      **Gate:** `tasks/verify_layout.sh` green; no new script names off the
      registry.
