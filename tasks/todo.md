# Overnight factory run — 2026-07-27 → 2026-07-28

Authority: D26 (user greenlit the whole spec corpus). Loop mode: `/loop` dynamic,
self-paced, re-armed per iteration. Terminal condition: queue below is drained or
fuel is exhausted; either way the morning board is `status.sh` + this file.

Standing laws the greenlight does NOT waive:
- Claude never commits or stages. The tree waits on the user.
- Live visual review is the user's instrument. Scan tests and face reviews are
  parked, never self-certified.
- A gate that passes only because a sentence exists is a defective gate.

## Phase 1 — Teacher (specs; no implementation code)

- [x] T1. Retarget `scale` from Nim to Haxe: tasks.md and spec bodies
      (`kernel/scale.nim` → `kernel/scale/Scale.hx`, `nim js` → `haxe` js/cpp
      targets, `verify_m13.sh` → the project's gate shape). D1 is agreed; the
      provisional banner comes off.
- [x] T2. Retarget `ship` from Nim to Haxe: `sync/wire.nim` → `sync/Wire.hx`,
      `valoricd.nim` → `sync/Valoricd.hx`, client likewise. Loopback-only law
      and the five NOT PROVEN lines survive verbatim.
- [x] T3. Supersede `edit` by `editor` (D27). Carry falsifier #5's 500-step p95
      harness into `editor` tasks — it is the one asset `edit` holds alone.
- [ ] T4. Draft `golem` change in full (D21 Cerebras seam): proposal, design,
      specs, tasks. Reconcile against `editor/specs/golem-seam` — one seam, not
      two.
- [ ] T5. Draft `data` design + specs + tasks (D18 aggregate type — the todos
      unlock, the single change that makes the named demo corpus representable).

## Phase 2 — Student (implementation, dependency order)

- [ ] S1. `workspace` (D24) — 31 tasks. Bottom rail, three purpose-built pages,
      device-frame presets, node-graph logic page, timeline, publish popover.
      Task 0 is already satisfied (D24 agreed); task 10 parks for the user.
- [ ] S2. `editor` (D25) — 31 tasks. Fractional indexing, property-grain ops,
      overlay selection, gesture undo, golem seam.
- [ ] S3. `scale` — 6 tasks, post-retarget.
- [ ] S4. `ship` — 8 tasks, post-retarget. Loopback complete; public hosting
      stays user-gated.
- [ ] S5. `data` — post-spec, if fuel remains.

## Parked for the user (cannot be closed by the loop)

- P1. `canvas` task 10 — live review of the rebuilt face.
- P2. D24 scan test — alignment lines, spacing, most-important-action legible in
      a screenshot without narration.
- P3. Commit review — waves 1–3 artifacts uncommitted.
- P4. D20 — chrome library escalation (second face failure already triggered it).
- P5. **The procedural gap** (user raised Inigo Quilez, "Coding a procedural
      brick tower"). `VALORIC.mdx` §2 and canon 13/21 claim SDF worlds, procgen
      and seeded determinism as the medium's payoff; no wave schedules a single
      line toward it, and `BkCanvas2d` is the only backend that exists. The
      strongest differentiator in the document is the least built. Decide
      whether it earns a change or stays a decade claim.

## Review

### Iteration 1 — 2026-07-27 (teacher)
Preflight `verify.sh` ALL GATES PASSED (waves 1-3), first render 40.6ms, Haxe 4.3.7.

- **T1 `scale` retargeted** to Haxe, `openspec validate --strict` green. Three
  stale facts corrected against the live `ds/tokens.json`, all recorded in
  `scale/NOTES.md` N3: radii are 2/4/6 not 4/8/12 (which made the spec's own
  `radius:6` refusal fixture assert a refusal that must not happen — it is an
  on-scale value now, changed to 5); colour vars emit `--semantic-<role>` not
  `--<role>`; type steps emit one `font:` shorthand, not three declarations
  from custom properties that never existed.
- **N2 raised for the user**: the type ladder is not monotonic — `larger(0)`
  returns step `1`, which is 12px against 13px. A derivation named `larger`
  that shrinks text is a signifier lying about its mechanism. Fork and
  recommendation in `scale/NOTES.md`; not acted on, it is D16 territory.
- **T2 `ship` retargeted** to Haxe, validate green. The retarget forced one
  scope admission the Nim spec hid: Haxe ships no HTTP server, so
  `sync/Http.hx` is now specified (~150-250 lines the garden math did not
  count). The "one pure seam" law also became enforceable — `Eval.renderPage`
  is now named and backed by a compile test, where before it was prose.
- **T3 `edit` superseded** by `editor` (D27). Falsifier #5's 500-step latency
  harness carried across as `editor` tasks 10.1-10.2, stop condition intact.
- Two user-supplied videos logged in `READINGS.md` with an explicit
  NOT-WATCHED caveat: Quantel/80s-CG confirms D24's page model by lineage;
  Quilez's procedural work exposes gap P5.
- **workspace 1.1 (tokens) closed** — the D24 token set (`workbench.rail`
  default/icon-only, `workbench.page.{design,logic,motion}.{toolbar,panel1,panel2}`,
  `workbench.frame.{phone,tablet,desktop}`, `workbench.timeline.{min,max}`,
  `modes` kept, `pages` absent) was already complete in baseline `3942d66`,
  shipped ahead of its checkbox. The unit verified rather than re-authored:
  `ds/verify_ds.sh` green on all three steps and the emission run left
  `ds/valoric.css` byte-unchanged. Carried forward as a standing rule — an
  unchecked box is not evidence of missing work; inspect the artifact first.
- **workspace 2.1 (bottom rail) closed** — the rail structure was already in
  baseline `3942d66`: `footer.rail` appended to `#wb` once and never rebuilt,
  three `PageKind` tabs plus `Publish` (the fourth control is a popover, not a
  page), `buildPage()` clearing only the workspace above it. What was missing
  was the proof, so the unit closed the gate rather than the code. Three checks
  added: `TestShell.carry()` drives all six session fields to non-default
  values and asserts each survives every page switch (previously only `sel`
  was checked); the in-page `swap` verdict now asserts the rail is the *same
  node* carrying its four controls while `workspace.innerHTML` differs across
  each transition; `audit.py` asserts the rail's four labels in order.
  `ui/verify_canvas.sh` ALL GATES PASSED, workspace 1307/0.
  Icon glyphs and the `workbench.rail` height binding belong to 2.2 — the
  closed box means the rail's structure holds, not that the rail is finished.
- **Record correction: `workspace_shell` counts.** The gate carried `1774/0`.
  This tree produces `1285/0` before this unit's 22 new asserts, and
  `git diff 3942d66 HEAD -- ui/ ds/` is empty with `TestShell.hx` untouched
  since the baseline commit — so `1774` was never reproducible here. The
  coverage the gate described is real and still green; only the number was
  wrong. Carried forward: re-measure any count before citing it.
- **workspace 2.2 (rail icons, icons-only mode) closed.** `PageKind` was
  already the page type, so this unit was the face of the rail and the token
  binding under it. `Shell.glyph()` returns one stroke-only SVG per rail
  control, keyed by that control's own label so the mark and the word can
  never name different things — no fill, no colour of its own, size from
  `--space-between-groups` and stroke from `--hairline-w`, so each icon
  inherits its control's four states instead of carrying a second palette.
  `ctl()` now builds every rail control as icon + `.word`. `words: Bool`
  joins the session state (carried by `go`/`select`/`resize`/`resizeR`,
  toggled by `label()`); a `contextmenu` listener flips it and `syncRail()`
  swaps the class on the *same node*, so collapsing the rail is never a
  rebuild — the 2.1 invariant survives. Heights come from the token pair:
  `.rail` → `var(--wb-rail)` (56), `.rail.icons` → `var(--wb-rail-icon-only)`
  (40).
  Proof: a fifth self-test verdict, `dense`, dispatches the right-click on the
  served page and *measures* both heights against `Tok.rail()`, so a
  stylesheet that drifts from the token set fails the gate rather than a
  screen. `audit.py` gained two structural checks — an icon inside every rail
  control, and both heights bound to the token vars — and both were run
  against a deliberately mutated DOM and failed by name, since a check that
  cannot fail proves nothing. `TestShell.rail()` covers the toggle, the glyph
  set, and the lattice/ordering of the two heights on every target.
  `ui/verify_canvas.sh` ALL GATES PASSED: workspace 1330/0, tokens 80/0,
  projection 248/0, first render 13.7 ms, lint clean over `ui/`.
  Face verdict remains the user's: the loop marks no visual gate passed.
- **Audit fragility found and fixed.** The 2.1 rail assertion read each
  button's first text run, which an icon silently emptied; the mode check
  counted every `.word` on the page, which the rail's fourth label would have
  broken. Both were rewritten to read the `.word` span per button and to scope
  the mode check to `nav.seg` — the assertions are unchanged in strength and
  no longer depend on a control having no icon.

### workspace 2.3 — per-page toolbars, panel toggles as labelled icons (2026-07-27T04:22)

- **The toolbar became the page's own.** `Shell.panes(p)` is the single table
  of the two side panels a page carries — Design and Motion `Layers` /
  `Inspector`, Logic `Palette` / `Inspector` — and the toolbar toggle, the
  panel title and the resize separator are three renderings of that one pair,
  so a page can never offer a toggle for a panel it does not have. Each
  toolbar binds its own height: `.top.design` → `var(--wb-page-design-toolbar)`
  and likewise logic and motion, which is what makes the `workbench.page`
  tokens real rather than merely emitted.
- **Toggles are the rail's control, not a second kind.** They are built by the
  same `ctl()` as the rail's buttons — icon plus `.word` — with `aria-pressed`
  carrying the panel's state, so the toolbar reads as one register with the
  rail instead of a row of text buttons.
- **Panel visibility moved into the page.** `St.leftOpen`/`rightOpen` became
  `lopen`/`ropen`, one entry per page, read through `shown()` and written
  through `show()`. Closing Layers on Design no longer reaches Logic. The five
  mutators collapsed onto one `dup()` literal, so a field added to `St` that a
  mutator would have dropped now fails to compile — the class of bug the
  seventh field (`words`) had to be tested for is gone by construction.
  Proof: a sixth self-test verdict, `keep`, drives the toggle on the served
  page across a Design → Logic → Design round trip and reads the computed
  transition and animation on `.pane` and `.top`, so the no-animation law is
  measured rather than asserted. `audit.py` gained the toolbar block (two
  labelled-icon toggles in order, an icon per control, an `aria-pressed` per
  toggle, `Publish` present), the three per-page height bindings and a `STILL`
  walk over `.top`/`.pane`/`.body`/`.rows`; all four new checks were run
  against a mutated DOM and failed by name. `ui/verify_canvas.sh` exit 0, zero
  FAIL lines, ALL GATES PASSED: workspace 1414/0, tokens 80/0, projection
  248/0, first render 14.6 ms, lint clean over `ui/`.
  Face verdict remains the user's: the loop marks no visual gate passed.
- **Two seams left open on purpose.** The Logic page's `Palette` stands with
  zero rows until task 4.1 fills it — a node list under a Palette title would
  be a lie, and an empty surface showing its real structure is the law. The
  frame preset stands only where a device frame is drawn; Logic gets it with
  its preview in section 4 rather than as a control that changes nothing.

### workspace 2.4 — panel half-height (2026-07-27T04:33)

- **A panel now has two heights, and which one is the page's own value.**
  `St` carries `lhalf`/`rhalf` beside `lopen`/`ropen` — one entry per page per
  side, read through `halved()` and written through `halve()`, copied by the
  single `dup()` literal, so the field could not have been dropped by a
  mutator without failing to compile. Halving Layers on Design leaves Logic
  and Motion at full height, and Design is still halved on the way back.
- **The toggle is the panel's own rendering of that value.** Built by `ctl()`,
  so it is the same labelled icon as a rail or toolbar control, standing at the
  top-right of the title row with `aria-pressed` reporting the height. The
  panel name moved into a `.pt` span: the inspector rewrites the word on
  selection and no longer takes the control with it.
- **Height is a state, not a rebuild.** `syncHalf()` moves one class on the
  panel and on the separator beside it — the rail's collapse law, applied to
  the panels — and one CSS rule takes both to half the body's height with
  `align-self: flex-start`. The separator now carries the side it divides
  (`.grip.l` / `.grip.r`) so it can follow; a separator standing where nothing
  meets would be the visible lie this avoids.
  Proof: a seventh self-test verdict, `low`, measures panel and separator
  straight after the click, so what it reads is the layout of that frame —
  full height equal to the body, then both at half of it, the toggle reading
  `true`, no transition or animation on either, Logic untouched, Design still
  halved on return, full height restored. `audit.py` gained the title-row
  block (one `Half` labelled icon per panel, an `aria-pressed` per toggle, a
  name per panel) and the rule check that the halved separator is named with
  the panel; all four were run against a mutated DOM and failed by name, and
  the served `low` verdict was shown to read `no` when the separator is
  dropped from the rule — the measurement is not vacuously true.
  `ui/verify_canvas.sh` exit 0, zero FAIL lines, ALL GATES PASSED: workspace
  1455/0, tokens 80/0, projection 248/0, first render 17.5 ms, lint clean.
  Face verdict remains the user's: the loop marks no visual gate passed.
- **Section 2 is closed.** Section 3 (Design page: Layers rows, device frame,
  preset) is the next unit, at task 3.1.

### workspace 3.1 — Layers panel (2026-07-27)

- The rows, their kinds and values, the `aria-current` styling and the toolbar
  toggle were already standing. The gap 3.1 names is the highlight: `buildPage`
  ended at `fill()`, which refreshed the rows and the inspector but never the
  marks, so every rebuild — panel closed and reopened, page left and returned
  to, a preset change — dropped `aria-current` and left the strip's `sel`/`cnt`
  behind while `st.sel` still held the node.
- `mark()` moved inside `fill()`, and the two call sites that carried it beside
  `fill()` (Reset, and the press path) dropped their copy. One refresh now, so a
  row list built fresh carries the selection it was built from.
- Served-page proof, verdict `rows`: the first row is clicked, then the mark is
  read back after each of the two rebuilds that throw the rows away — the panel
  toggled off and on, and Logic entered and left. `lit()` asserts exactly one
  marked row, that it is the row that was chosen, and that the strip names the
  same kind the row shows; `counted()` asserts a row per node against the
  strip's count, so the panel's walk and `Project.order` cannot disagree.
- `audit.py` adds four static checks over the dumped DOM: a row per node, each
  a named kind carrying its value, one marked row, and the strip's count and
  name agreeing with the rows. All four were run against a mutated DOM and
  failed by name (mark dropped, count changed, `.k` stripped, `sel` reworded).
- The fix is load-bearing, not decorative: with `mark()` taken back out of
  `fill()` the gate exits 1 — `selftest rows: no`, `0 marked`, `strip counts 0
  layers against 3 rows`. Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL
  lines: workspace 1455/0, tokens 80/0, projection 248/0, first render 17.8 ms,
  3 layer rows, lint clean. `openspec validate workspace --strict` is valid.
- Unit count is unchanged at 1455/0 — this unit's coverage is served-page and
  static-DOM, not new `TestShell` asserts. Next unit: 3.2, the device frame.

### 2026-07-27T04:46 — workspace 3.2 (device frame)

- The frame, its label and the canvas had shipped in baseline `3942d66`, so the
  unit closed the law, not the markup: the label stood *inside* `.device-frame`
  with a hairline under it, which put chrome inside the frame's boundary and
  left the running app a row short of the device it claimed to be — 1438×873
  drawn against a 1440×900 token.
- The label moved out into a `.stage` column above the frame. Inside the
  boundary there is now the app alone, at the size `workbench.frame.<preset>`
  names; the label is chrome standing above it, left-aligned, one row high.
- Served-page proof, verdict `frame`, taken on both pages that draw a frame:
  the frame's box against `frameSize()` (the token pair, never a literal), the
  label's bottom edge above the frame's top edge, the label reading the
  preset's own name, the canvas reaching the frame's inner edge on all four
  sides without crossing it, `overflow: hidden` computed on the clip, and the
  frame's area strictly greater than `.pane.l`, `.pane.r`, `.top`, `.rail` and
  `.bar` — dominance measured, not asserted.
- `audit.py` adds three static checks: `.stage` holds label, frame and canvas
  in that order; the label is a noun within the 32-character ceiling; the
  frame's inline size equals the entry for its own label in `ds/tokens.json` —
  the same token file the shell reads, so a frame drawn at a literal fails
  here. All three were run against a mutated DOM and failed by name.
- The fix is load-bearing: with the label appended back inside
  `.device-frame`, the served verdict reads `no` and the audit fails the law by
  name. Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL lines —
  workspace 1455/0, tokens 80/0, projection 248/0, first render 21.6 ms, lint
  clean over `ui/`.
- Raised for the user, not settled here: the spec scenario names a 1200×900
  desktop frame while `workbench.frame.desktop` is 1440×900. The token stands
  (gate-green from 1.1) and both checks read it. Next unit: 3.3, the device
  preset dropdown.

### workspace 3.3 — device preset dropdown (2026-07-27T04:54)

- The dropdown, its three devices and the Desktop default had shipped in
  baseline `3942d66`. The gap was underneath: the `onchange` wrote `st.frame`
  in place — the one session field with no mutator, off the `dup()` copy path,
  absent from the command registry, and unproven. The `frame` verdict reads
  `st.frame` for its expected box, so a swap that moved neither state nor DOM
  passed it.
- The swap is now `Shell.dev(s, key)` on the copy path, and the three devices
  are entries in `commands()`; the dropdown renders a named command instead of
  reimplementing it, so `run("Phone")` swaps the frame from any harness.
- `devs()` derives the option list and its Phone / Tablet / Desktop order from
  `ds/tokens.json` sorted by width — the ladder is derived, and a device added
  to the tokens stands in the dropdown with no list to keep in step.
  `audit.py`'s `ladder()` does the same in Python.
- A ninth self-test verdict, `dev`, runs the command for every device the
  tokens carry and after each asserts the state took the key, the dropdown
  reads it back over one option per token, and `framed()` holds — the box at
  that device's token pair under that device's name. It then crosses to Motion
  and back to show the preset is workspace state, not per page, and ends on
  Desktop, the value `start()` opens at.
- `audit.py` adds the preset block: one `select.ctl.cmd.dev` in the toolbar,
  its options exactly `ladder()`, exactly one chosen, and that device naming
  the same device as the frame's label. All three failed by name on a mutated
  DOM (class dropped, Phone option removed, `selected` moved to Tablet).
- The fix is load-bearing: with `dev()` returning the old key, `selftest dev`
  reads `no` while `selftest frame` stays `ok` — the exact gap it closes.
  Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL lines — workspace
  1455/0, tokens 80/0, projection 248/0, first render 20.2 ms, presets
  phone/tablet/desktop, lint clean over `ui/`.
- Still the user's to settle: the spec scenario names a 1200×900 desktop frame
  while `workbench.frame.desktop` is 1440×900. Next unit: 3.4, the Insert
  button with its popover.

### workspace 3.4 — Insert verb and its popover (2026-07-27T05:02)

- The verb is a named command: `Insert` is an entry in `commands()`, the
  toolbar control is a rendering of it, and `run("Insert")` opens the list
  from any harness. It stands on Design, the page that draws the artboard;
  Logic gets Run and Motion gets Play in section 4/5.
- The list is derived, not written. `parts()` speaks one sample per `NodeKind`
  constructor through `Say.kind`, so the offered words — `Column, Row, Label,
  Button, Field` — are the words the Layers rows carry, and a kind added to
  the IR with no sample fails the workspace test by name.
- One popover mechanism now, not Publish's: `popover(cls, verb, rows)` makes
  the box, hangs it from its control's near edge, and gives both verbs the
  same dismissal — the verb closes what it opened, another verb replaces it,
  Escape closes it, and `buildPage()` closes it. That last one was the real
  defect: a page switch used to tear the popover's node out of the DOM and
  leave `pop` pointing at it.
- Rows are named values, never controls. v0 reports what the artboard can
  hold; placing a part belongs to the editor change.
- An eleventh verdict, `part`, reads the rows back against `parts()` in order,
  presses the verb again to close, closes it with a dispatched Escape, crosses
  to Logic to find the popover gone and the verb absent, and returns to Design
  with the list standing for the static audit.
- `audit.py` gained the insert block: the named control, the popover under the
  toolbar, each row a single capitalised noun, no name twice, the row count
  equal to what the grammar can be spoken as (`sayable()` reads `enum
  NodeKind` and `enum Dir` from `kernel/ir/Ir.hx`), and every kind the
  document shows offered. All five failed by name on a mutated DOM.
- The fix is load-bearing: with `close()` taken back out of `buildPage()` the
  served verdict read `part: no` while `frame` and `dev` stayed `ok`.
  Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL lines — workspace
  1562/0, tokens 80/0, projection 248/0, first render 15.3 ms, lint clean over
  `ui/`. `openspec validate workspace --strict` valid. Next unit: 3.5, the
  Inspector panel with its toolbar toggle.

### workspace 3.5 — Inspector panel (2026-07-27)

- The rows, the creation fallback and the toolbar toggle were already standing;
  the panel's own name was not. `buildPage()` built the right pane with the
  creation's name as its title and `inspect()` rewrote it to the selected kind
  on every refresh — so the panel that `panes()`, its toolbar toggle and its
  separator all call `Inspector` never carried that word, while the subject was
  already reported by the status strip's `#sel`. The pane now takes `side[1]`
  as the left takes `side[0]`, and `inspect()` writes rows only.
- New served verdict `prop`: a press on the artboard where no part stands
  clears the selection and the rows fall back to `Say.app` (the creation — the
  panel is never blank); a layers row swaps them to `Say.rows` for that node,
  in order and by count; no `button`/`input`/`select`/`a` stands among the
  values; the Inspector toggle closes the panel and reopens it with the same
  rows; Logic shows the same rows under the same name, and Design again on
  return.
- `audit.py` gained the inspector block: the panel's word equals its toolbar
  toggle's label (derived from the DOM, not written in Python), a name and a
  value per row, every `.prop` well-formed, row names nouns within 32
  characters, and no control among the values. All five failed by name on a
  mutated DOM — including the malformed-row case, which the first version of
  the check let through silently.
- The fix is load-bearing, shown twice: with the title reverted to the
  creation's name the gate reads `prop: no` and `the inspector and its toggle
  name the panel differently: Counter, Inspector`; with `inspect()` always
  showing the creation it reads `prop: no` while `rows` and `frame` stay `ok`.
  Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL lines — workspace
  1562/0, tokens 80/0, projection 248/0, first render 21.6 ms, lint clean over
  `ui/`. `openspec validate workspace --strict` valid. Next unit: 4.1, the
  Logic page's Palette rows.

### workspace 4.1 — Logic Palette rows (2026-07-27)

- The Logic page's left panel had been named, toggleable, resizable and empty
  since 2.3, which left that unit's seam standing: `buildPage()` bound the rows
  block only when the left panel was `Layers`, so `Palette` stated nothing.
- Its rows are now `Shell.parts()` — the same derivation the Insert verb reads,
  so the two surfaces cannot name different vocabularies and a sample added to
  `Shell.samples` lands in both. Written once at build time by `cats(rows)`,
  never by `fill()`: the list is the algebra, and a refresh would pretend it
  varies with the selection.
- A row is a noun and nothing else (`div.cat` holding one `span.pk`), read-only
  by construction. Placing a part belongs to the editor change, through a named
  command — a row that acted here would be a second way to do it.
- `quiet()` and `pt()` now take the panel's side letter, so the left panel is
  measured by the two helpers the inspector is already measured by.
- New served verdict `cat`: on Logic the rows equal `parts()` in order and by
  count, the panel names itself from `panes(st.page)[0]`, no control stands
  among the rows; the toolbar toggle closes the panel and reopens it with the
  same rows; Design carries zero `.cat` anywhere; Logic carries them again on
  return, and the run ends on Design so the static audit reads the page it
  always has.
- `audit.py` gained a CSS check rather than a DOM one — the dump is the Design
  page, where the palette does not stand: the first rule naming `.cat` must
  also name `.node` and set `--wb-row`, so the palette cannot drift to metrics
  of its own. It failed by name on a mutated dump.
- The fix is load-bearing: with the `Palette` binding taken back out of
  `buildPage()` the gate exits non-zero with `selftest cat: no` while `part` and
  `prop` stay `ok`. Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL lines
  — workspace 1562/0, tokens 80/0, projection 248/0, first render 20.2 ms, lint
  clean over `ui/`. `openspec validate workspace --strict` valid. Next unit:
  4.2, the Logic node graph.

### workspace 4.2 — Logic node graph (2026-07-27)

- The seam 4.1 left by name: the Logic centre was a `.graph` div whose lattice
  was a CSS `radial-gradient`. Chrome was drawing content, and the lattice under
  the logic and the lattice under the app were two derivations of one picture.
- The region is now a canvas submitted to the same backend the artboard uses.
  `Project.flow(rt)` reads the logic as data — the values the document carries
  (named by `Say.thing`, read by `Eval.cellVal`), the parts that touch them, and
  one wire per relation whose direction comes off the grammar: an edge feeds a
  part, a press or a field writes a value. `Project.graph()` draws that on
  `Project.dots()`: values in the near column, parts in the far one, wires under
  the boxes with a mark at the receiving end, so direction is read from geometry
  rather than from a second colour.
- The empty state is structural by construction: with nothing to draw the scene
  is the lattice, and the region holds no word to remove.
- `Say.thing` and `Say.show` are public — the graph speaks the inspector's
  vocabulary, so the two surfaces cannot name one value two ways.
- `Golden.hx` emits the graph frame: the scene is byte-identical on eval, JS and
  C++ like the artboard's. The fixture was regenerated after reading the diff —
  additive only, zero lines removed.
- Proof, unit: `TestProject.logic()` — same document same bytes; drawing is not
  an edit; every value the document carries stands in the graph; every wire ends
  at a value and a part the document holds; a value is both written and read; an
  empty document draws zero words and a non-zero lattice. `plain()` now walks
  the graph's own words under the Face Law. Projection 248/0 → 284/0.
- Proof, served: a twelfth verdict, `wire` — one `canvas.gv` at the region's own
  box, named by the page it stands on, the largest region on the page, no word
  and no control inside it; gone on Design, back on return.
- `audit.py` gained two CSS checks (the dump is Design, where the graph does not
  stand): the `.graph` rule paints no surface of its own, and a drawn surface
  exists. Both failed by name on a mutated dump; the empty-state assert was
  proven failable by pushing a word into the scene.
- The fix is load-bearing: with the canvas taken back out of the region the gate
  exits non-zero with `selftest wire: no` while `cat`, `prop` and `part` stay
  `ok`. Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL lines — projection
  284/0, workspace 1562/0, tokens 80/0, first render 22.5 ms, golden frame
  identical on three targets. `openspec validate workspace --strict` valid. Next
  unit: 4.3, the Logic device preview frame.

## Review — workspace 4.3 (Logic device preview frame), 2026-07-27T13:51

- The Logic page now stands the running app under the logic it runs on. One
  builder, `screen(cls, w, h)`, makes the artboard and the preview: label above
  the boundary, `.device-frame`, `.cvwrap`, and **the same canvas node** in both.
  The app is one scene with one submit; a copy would be a second drawing that
  can disagree with the first.
- The frame loop lays the scene out at `frameSize(st.frame)` rather than at the
  box the canvas occupies. That is what makes a 307×192 frame *that device*
  instead of a second layout of the app: `Backend.resize` sets the backing store
  and CSS sizes the element, so the small box scales the raster. The artboard's
  numbers are unchanged — its box is the device. Hit-testing now reads a press in
  scene coordinates, so the preview is live and pressable too.
- Size is `peekSize()`: the new `workbench.preview` token (192, on the lattice)
  at the device's own proportion, which is what keeps the graph the page's
  dominant region — measured, not asserted.
- Collapse is the toolbar toggle: `Preview` is a named command, `eye()` its
  rendering, `peek` an eleventh session field on the `dup()` copy path. The
  task's alternative half-height button was deliberately not built and the
  choice is recorded in the task text, not silently narrowed. The frame preset
  now stands on Logic exactly when the preview does — the seam 2.3 left.
- Proof: served verdict `peek` (frame box, label, canvas identity, one canvas on
  the page, area under the graph's, preset reading the session, toggle away and
  back, device swap, and `framed()` on Design so the canvas came home);
  `TestShell.previews()` plus `carry()` for the field; two static checks in
  `audit.py`, all three failure modes named on a mutated dump.
- The fix is load-bearing: with the preview taken back out of `buildPage()` the
  gate exits non-zero with `selftest peek: no` while `wire`, `frame` and `cat`
  stay `ok`. Restored, `ui/verify_canvas.sh` exits 0 with zero FAIL — workspace
  1598/0, tokens 82/0, projection 284/0, first render 21.3 ms; `ds/verify_ds.sh`
  ALL GATES PASSED; `openspec validate workspace --strict` valid. Next unit: 4.4,
  the Run verb in the Logic toolbar.

## Batch 14 — seat C record (2026-08-01, PM/QA-attended, main)

Single-seat record session; the day's deliverable was the demo runbook.

| Unit | Verdict | Numbers |
|---|---|---|
| 1. Steel thread re-proven | PASS, no fix needed | `bash sync/verify_ship.sh` EXIT=0, **36 PASS / 0 FAIL** |
| 2. summon 6.1 relay fold | FOLD WRITTEN, **NOT TICKED** | gate `tasks/verify_layout.sh` red 4x, proven pre-existing at HEAD (throwaway worktree); reds name root `backend/` `run/` `MUST.md` `exe.sh` + stray untracked `--class-path/` (01:32) — outside seat C's write set |
| 3. clock task 7 | **TICKED** | spec half already done at HEAD (f87697e, Play+Timeline bullets point at `motion-clock`); corrected the residual understatement in `workspace/tasks.md` 5.5 NAMED LIMIT against ui/Project.hx:259/274/286/713 + ui/Shell.hx:426/433/2253 |
| 4. Demo runbook | WRITTEN | `DOCS/DEMO-2026-08-02.md` — 4 beats (sentence→sections; refusal by name; price edit; URL serves) each naming its gate + the NOT PROVEN golem-live-ask with its honest alternative (offline replay via transcripts; one served page with a key closes it) |
| 5. palette task 7 | **NOT TICKED** | gate is root `verify.sh` (user's instrument — launches Valoric.app); `ds/verify_ds.sh` exit 0 run as subsystem evidence; reason in palette/NOTES.md |

Open and reported, not mine to close: layout gate reds (see unit 2), the
stray `--class-path/` directory at the root, `DOCS/lint.sh`'s two
pre-existing FAILs (DECISIONS.md Q5 append-only; demo stale — bin/ built
by another seat). Nothing committed, nothing staged.
