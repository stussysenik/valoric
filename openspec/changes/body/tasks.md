# Tasks: body

> **Language: Haxe + sh (D1 agreed 2026-07-26; tooling law).** Depends on: `ship`.

MATLAB law: one step → run its check → inspect → next. Never commit or stage.
If the spec is ambiguous, write the question to
`openspec/changes/body/NOTES.md` and stop that task — never improvise around it.

- [ ] 1. `tasks/Body.hx` — read the existing records (`state.json`,
      `session.log`, `DECISIONS.md`, `READINGS.md`, `openspec/changes/*`,
      gate results) and compute the four registers as one typed value. No
      writing yet; print the value and inspect it against `status.sh`.
- [ ] 2. `DOCS/VALORIC.mdx` — typed regions for the four registers, in the
      `README.md` live-region idiom. `Body.hx --write` fills the derived ones;
      `--check` asserts the body on disk equals the derivation. Run both;
      inspect the diff on a deliberately stale region.
- [ ] 3. Capability status derived from evidence — gate script named, gate
      result on record, tasks complete. Assert every current capability lands
      on the status the board already shows, and that a capability with no
      change folder cannot hold anything but `open`.
- [ ] 4. `DOCS/lint.sh` — register uniqueness, append-only records, authored
      numerals, forbidden roadmap words, link resolution, orphaned records.
      Each check fails with the file, the line, and the rule. Prove each by
      making it go red against a seeded violation, then green.
- [ ] 5. Demo register — entry shape, artifact presence, freshness against
      source mtime, URL reachability from a served build. Absent `bin/`
      reports `NOT PROVEN:` rather than failing (spec: the lint is cheap).
- [ ] 6. Three renderings — `status.sh` board, README live regions,
      `DOCS/SALES.md`. Assert the sales rendering contains no capability whose
      status is not `built`, and that no list is authored twice.
- [ ] 7. Wire `DOCS/lint.sh` into root `verify.sh`; confirm the two-second
      budget on a cold shell; paste the timing and any `NOT PROVEN:` lines
      into NOTES.md.
- [ ] 8. Fold the stale board bug found 2026-07-29 — `scale` reads 0/6 with
      its code built — into task 3's evidence check, so the derivation that
      reported it cannot report it again.
