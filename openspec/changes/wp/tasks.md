# Tasks: wordpress-theme

> **Language: Haxe (D1 agreed).** Depends on: `emit`.
> Implementation in a fresh student session — never this one.
> Deadline: tomorrow morning (user direction 2026-08-12).

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage in an attended session. If the spec is ambiguous, write
the question to `openspec/changes/wp/NOTES.md` and stop that task — never
improvise around it.

Gate for every task below is `kernel/verify_wp.sh` unless named otherwise.
Never run root `verify.sh` mid-change: it launches `Valoric.app` on the owner's
screen. It runs once, at the end.

- [x] 1. `kernel/emit/targets/Wp.hx` — the WordPress target. Implements
      `kernel.emit.Target`. `tree()` returns the five theme files; `style()`
      emits the theme header comment plus the `:root` pack read from
      `ds/tokens.json` via `Site.css(Site.themed(…))`; `functions()` /
      `header()` / `footer()` / `index()` emit the PHP envelope; node seats
      copy `Html.hx`. A nav button renders as an anchor, other controls as "".
      Test: `kernel/tests/TestWp.hx` — five files, header above :root, token
      pack present, body mounted, byte-stable, nav link.

- [x] 2. `kernel/emit/Registry.hx` — register `new Wp()` as the last entry,
      after Vue, with the migration-on-ramp comment. Test: `TestEmit` stays
      green (Emit.hx names no target) and the register reports six targets.

- [x] 3. `kernel/verify_wp.sh` — subsystem gate running
      `haxe --class-path kernel --main tests.TestWp --interp`. chmod +x.
      Header comment: never the root verify.sh, which launches Valoric.app.
