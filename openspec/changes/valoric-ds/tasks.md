# Tasks: valoric-ds

MATLAB law: one step → run → inspect → next. Never commit or stage. Ambiguity
goes to `openspec/changes/valoric-ds/NOTES.md`, never improvised around.

- [ ] 1. `ds/tokens.json` — all sets from the spec, canonical form. Verify by
      parse/re-serialize byte identity (tiny Nim check or `python3 -c`).
- [ ] 2. `ds/emit.nim` — tokens → `ds/valoric.css`, deterministic. Run twice,
      diff empty; visually inspect the CSS against the spec's value tables.
- [ ] 3. `ds/lint.sh` — the three mechanical rules, data-driven value set,
      `NOT PROVEN:` lines. Test: planted-violation fixture fails with
      file:line; clean repo passes.
- [ ] 4. `ds/verify_ds.sh` — emission stability + canonical round-trip +
      lint. (Root `verify.sh` is owned by m10; do not create it.)
- [ ] 5. Run `ds/verify_ds.sh` from a clean shell; paste output including
      `NOT PROVEN:` lines into NOTES.md.
