# Proposal: WordPress division

One document, two homes. The IR already reaches the web target; this change
adds a second rendering — a valid WordPress theme — so a creator meets a user
where the user already is: inside WordPress. WordPress is the host, the IR is
the canonical structure. The same `App` emits the served page *and* a WP theme
a user can install.

This is the migration on-ramp, not a WordPress clone. v1 is generate-first: the
emitter runs locally, reads the repo's token store, and writes a theme
directory. Ingest (WP site → IR) is a later change. No WordPress credentials
are needed for v1 — emission is a pure function of the IR and the token store.

Module layout: `kernel/emit/targets/Wp.hx` (the target), one line added to
`kernel/emit/Registry.hx`, a gate `kernel/verify_wp.sh` and its test
`kernel/tests/TestWp.hx`.

## Why now

The register already lists five targets; a sixth is one line and one file and
touches no existing target. The web target is the proof that the IR carries a
whole app — the WP target proves the IR carries it *across ecosystems*. That
claim is what makes the product a migration tool instead of another static
generator.

## Migration framing (user direction)

Work with the ecosystem. Users on shaky WP installs get a typed, versioned,
re-generatable theme that stands inside their existing host. The IR holds the
structure; the WP theme is one rendering of it. Later, ingest folds an existing
WP site back into the IR and the user moves onto the suite without losing work.

## Scope

In: a static emitter that writes the five files WordPress requires
(`style.css`, `functions.php`, `header.php`, `footer.php`, `index.php`), the
theme header comment WordPress reads to list the theme, and the `:root` token
pack read from the repo's token store (single source with the web build).

Out (later changes): WP REST ingest, per-page templates, ACF block mapping,
deployment to a live host, WordPress app-password auth. None are needed to
emit a valid, installable theme from the IR.
