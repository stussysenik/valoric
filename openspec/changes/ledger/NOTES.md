
## Task 9 — version names become hashes (2026-07-29, student)

The red was worse than the task predicted. `Ledger.commit(head, ...)` set
`parents: [head]` unconditionally, so with an empty head the kernel's genesis
carried `parents: [""]` — not an empty list. The store's first read therefore
did not fail on a name mismatch at all; it failed earlier and harder:

    Uncaught exception versions: no root version — not a creation

A ledger this kernel wrote had no root, so no creation id could be derived from
it. Both defects are one fix: `commit(head, ops)` gives an empty head an empty
`parents`, and names the version by `vhash` — the record's canonical bytes with
`v` emptied, reusing `Version.toJson` so the recipe cannot drift from the shape.

`versions` went with `name`: it fed only `versions.length` for the counter
name, so the same argument the task makes for `name` retires it. The signature
is `commit(head, ops)`.

`Store.vhash` deleted; `Store.creation` and `Store.check` read `Ledger.vhash`.
No committed golden held a version name — versions exist only in scratch
ledgers under `kernel/bin/` and `bin/sync/` — so nothing needed regenerating.

`LEDGER-FORMAT.md` gained the sentence the red proved was missing: `parents` is
empty, never `[""]`.

Gates: dag 28/0 (was 24/0), store 37/0 (was 34/0), root `verify.sh` ALL GATES
PASSED across Layout, Rundown, Face, Ledger, Kernel, Scale, Canvas, Ship, Mac.
Red/green: restoring `parents: [head]` makes the ship gate fail on `store` with
the no-root refusal above.

`NOT PROVEN:` the round-trip push itself — `sync/verify_ship.sh` proves the
store accepts a kernel-written ledger in process, not over a socket. Ship task
8 owns that.
