# Tasks: serve

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (Eval.fold, the
> gates), `emit` (`Html` target, `Inline`/`Sheet` skins, `El`), `intake` (lands
> documents here). Read before starting:
> `openspec/changes/serve/specs/serve/spec.md` (the law),
> `openspec/changes/serve/proposal.md` (the why), `kernel/eval/Site.hx` (the
> envelope that changes), `kernel/emit/targets/Html.hx` (the renderer that
> changes), `CLAUDE.md` § Face Law.

MATLAB law: one step → compile → run its test → inspect the state → next. Never
commit or stage in an attended session. If the spec is ambiguous, write the
question to `openspec/changes/serve/NOTES.md` and stop that task — never
improvise around it.

**Do not run root `verify.sh` mid-change.** `kernel/verify_serve.sh` is the
gate here; the root gate runs once, at task 9.

- [ ] 1. `kernel/eval/Serve.hx` — the pure export. `Serve.export(app): String`
      returns one self-contained HTML string (tokens + frame inlined, no
      runtime). Reuses `Site.html` with `runtime = false`; does not duplicate
      the render path. Test `kernel/tests/TestServe.hx` under `--interp`: a
      fixture set of three documents, each export is valid HTML, self-contained
      (no `src=`/`href=` on http), and byte-identical across two calls.

- [ ] 2. Drop the CDN dependency in `Site.html` — remove the Tachyons `<link>`
      (Site.hx:154). The token pack + `frame()` + `runtimeCss()` are the only
      styles. Test: a served runtime page renders controls with the token
      surface roles and carries no external `<link>`.

- [ ] 3. SEO metadata in `Site.html` — `<title>`, `<meta name="description">`,
      Open Graph (title/description/type/url), canonical `<link>`, and a JSON-LD
      block derived from the document's real content. A document with no `head`
      role is refused with the role named. Test: a fixture with headline
      "Ramen Bar" emits title "Ramen Bar" and OG `og:title` "Ramen Bar"; a
      headless fixture is refused by name.

- [ ] 4. a11y skeleton in `Site.html` + `Html.hx` — `lang` attribute, a skip
      link, landmark regions from roles (`head`/`nav`/`body` →
      `<header>`/`<nav>`/`<main>`), and exactly one `<h1>`. Test: a fixture with
      head+nav+body emits the three landmarks and one `<h1>`; a fixture with two
      `head` nodes at page level is refused.

- [ ] 5. Roles→semantic HTML + required alt in `Html.hx` — `head` → `<h1>`
      (page) / `<h2>` (section), `media` → `<figure>` (+ `<figcaption>` when
      authored), `nav` → `<nav>`, `body` → `<p>`. An img with empty `alt` is
      refused with its id named. Test: a fixture with a `media` node emits
      `<figure>`; an img-with-empty-alt fixture is refused by id.

- [ ] 6. Full control state set in `runtimeCss` — idle, `:hover`, `:active`,
      `:focus-visible`, `:disabled` for every interactive control, from the
      token surface roles. `prefers-reduced-motion: reduce` collapses the
      build-up and all transitions to none. Test: the CSS string carries all
      five states and the reduced-motion block; a parse of the served page
      confirms no animation applies under the reduce query.

- [ ] 7. Runtime microinteractions in `Web.hx` — a press gives immediate visual
      feedback (the `:active` state within ≤100ms); a screen transition animates
      rather than snaps; focus moves to the region that changed. Test:
      `kernel/tests/TestWeb.hx`: a press updates the DOM within one frame; a
      screen change moves focus to the new region's first focusable.

- [ ] 8. `kernel/verify_serve.sh` — the gate. Serves a held-out fixture set of
      at least five documents and asserts per page: self-containment, valid
      HTML, a11y landmarks, SEO metadata, reduced-motion path, and the
      inline-CSS budget. Prints served / refused / median-size. Every leg run
      red-first against the pre-fix state.

- [ ] 9. Records and the root gate. Check every verified-and-wired box, write
      `openspec/changes/serve/NOTES.md` (what landed, what the gate proved,
      what it printed as `NOT PROVEN`, the next task by number), update
      `tasks/state.json`, append one `tasks/session.log` line with
      `$(date "+%Y-%m-%dT%H:%M%z")`, then run root `verify.sh` once.
