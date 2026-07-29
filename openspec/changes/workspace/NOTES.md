# workspace — notes

## N1 · Task 7.1 live review — FAIL (user, 2026-07-27)

Third face rejection (after D13, D15). The user's verdict, their words:

- "I still don't quite see how I could be making production apps in there"
- "the side bars should be collapsible too"
- "lean into DaVinci Resolve for like bottom and full pane change"
- "build it around the building of production apps and node-like logic"
- "build it around scanning it horizontally/vertically — whether the placement
  and spacing look consistent and understandable, what's the most important
  action and information"
- "right now this looks like an experimental interface, not somewhere I would
  design full apps"
- "I'm not sure what the actual app is… you need local built-in wireframes,
  canvas for mobile/iPads/desktop… the ultimate product is the ease-of-use…
  code is meaningless by itself"

## N2 · What the verdict overturns

- **design.md decision 1** (one swappable slot) — superseded by D24.

## N3 · What the verdict adds (new requirements, D24)

1. Bottom rail switches full-pane, purpose-built pages (Resolve model).
2. Side panels collapse/expand via labeled toolbar toggles; half-height
   toggle for each panel.
3. The canvas carries device frames — phone / tablet / desktop presets.
4. Built-in wireframe starters: a new creation begins from a pre-placed
   device frame, never a blank void.
5. Logic is a Fusion-class node-graph page (dominant region).
6. Acceptance includes a mechanical scan test before the live review:
   alignment, spacing, one dominant region per page, most important action
   identifiable.
7. Lean into common patterns — the class consensus layout, not invention.
   Onlook named a huge inspiration: reference face to study and re-derive
   in Haxe; never adopt its React code or edit-real-ASTs substrate.
8. Forking VS Code or rewriting it in Haxe would violate D1 (Haxe everywhere)
   for no benefit — VS Code's core is a text editor, irrelevant to a design
   tool. Its layout patterns (sidebar, bottom panel, tab grid) are studied
   and re-derived, same as Onlook.

## N4 · Status

- D24 respec drafted 2026-07-27: proposal, design.md (wireframe), workspace-
  shell spec, canvas-projection delta, tasks.md — all written to the D24
  Resolve page model.
- Three research agents finished (Resolve anatomy, device-frame canvases,
  Onlook anatomy); findings distilled into READINGS.md.
- READINGS.md has three new entries: DaVinci Resolve page model, Onlook
  visual editor anatomy, Device frames as production-app signifier.
- Tokens section of READINGS.md also expanded with the device frame
  synthesis entry.
- **Next: user reviews the D24 shape (design.md wireframe + specs), then
  a student session builds it.**

## N5 · Tasks 10.1–10.3 built, 10.4 ui-side (student, 2026-07-27)

Mechanism. `Shell.commands(p)` is the one registry table — pure, cross-target,
`{id, name}` rows with group rows derived from `pages`/`panes(p)`/`devs()`.
`run(cmd)` resolves in it (controls dispatch ids; titles remain resolvable for
the older served verdicts) and `perform(id)` holds the bodies, prefix-dispatched
for derived groups. `Shell.binds` is the binding table `{chord, cmd}`; `key()`
is its only reader. ⌘K raises `.pal`: one labelled input over `button.ctl.node`
rows, ranked by pure `score`/`sift`, Enter runs the first, Escape / outside
press / page rebuild close it. `Tok.margin(key)` carries the D40 ratio scale
(page 3u, panel 1u).

Constraint. The registry is per page: page-specific verbs (`insert`, `run`,
`preview`, `play`) do not resolve off their page — this turned the `undo`
verdict red (`run("Run")` on Design) and the verdict now uses `reset`.

Limits.
- Half, the rail label toggle and the grips stay direct manipulations —
  side- or magnitude-parameterized, not named commands; naming them is open.
- `workbench.margin.*` tokens are NOT in `ds/tokens.json` and nothing is
  emitted: the derivation belongs to `ds/Emit.hx` (outside ui/'s territory).
  Handoff: add `workbench.margin` (page 24, panel 8, ratio-derived from
  `space.unit`), emit `--wb-margin-*`, then point `Tok.margin` at the token
  group and bind `.center` padding to the emitted var. Until then the served
  `marg` verdict holds the computed padding to the ratio value, which equals
  `workbench.gutter` today.
- The scan test (8.x) does not exist; the margin criterion lives in the
  `marg` verdict until it does.

Gates. `ui/verify_canvas.sh` exit 0, ALL GATES PASSED — workspace 1960/0,
tokens 85/0, projection 284/0, first render 47.9 ms, 24 served verdicts ok
(`chord`, `pal`, `marg` new). Red/green: binding aimed at `page.wrong` fails
by name; unsorted `sift` fails the ranking test; both reverted green.
