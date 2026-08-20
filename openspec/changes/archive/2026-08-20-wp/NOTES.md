# NOTES: wordpress-theme

## Status (2026-08-12) — LANDED

All tasks green. `TestWp` 21/21 · `TestEmit` 145/145 · emitted output inspected.
Deliverables this session:

- `kernel/emit/targets/Wp.hx` — the WordPress target (static emitter).
- `kernel/emit/Registry.hx` — `Wp` registered as the sixth target.
- `kernel/tests/TestWp.hx` — the gate (21 assertions).
- `kernel/verify_wp.sh` — subsystem gate.
- `openspec/changes/wp/` — proposal, spec, tasks, NOTES.
- `DOCS/DECISIONS.md` — D138 (WordPress division).
- `kernel/corpus/sect/wp.json` — WP corpus archetype.

## Defect found and fixed

First dump showed a **double `:root {`** and stray brace in `style.css`. Root
cause: `Site.css()` already returns the `:root { … }` block (with the retina
media query); `Wp.style()` wrapped it in a second `:root { … }`. Fixed by
passing `Site.css()` output through directly — the target must not re-derive
the pack (spec requirement). Re-dump confirmed a single, well-formed block.

## Migration framing

v1 is generate-first, runs locally — no WordPress credentials needed.
`.env.local` holds no WP key and needs none for this tier. Ingest (WP site →
IR), per-page templates, ACF mapping, deploy-to-host are later changes; none
block a valid, installable theme today.

## Next unit

- Surface the WP theme in the picker/preview so a user can emit and download
  it from the workbench (wiring, not a new target).
- WordPress ingest organ (brownfield) — the load-bearing half of the
  migration on-ramp, and the thing that turns the theme from a generator into
  a migration path.
