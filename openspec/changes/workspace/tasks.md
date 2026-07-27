# Tasks: workspace (D24 Resolve page model)

> **Task 0 was the gate on everything below it. It is satisfied: the user
> promoted D24 on 2026-07-27 ("D24 spec is unequivocally approved for the
> build phase"). Sections 1+ are implementable. A later veto reverts this
> change to contested the same turn.**
>
> The *shape* gate is closed; the *face* gate is not. No task below may be
> marked passed on visual grounds — the scan test is the user's instrument.

## 0. Visual gate (user)

- [x] 0.1 User reviews the D24 workspace shape (design.md wireframe,
      workspace-shell spec, canvas-projection delta) and promotes or
      vetoes D24 — PROMOTED 2026-07-27, see DOCS/DECISIONS.md D24

## 1. Tokens

- [x] 1.1 ADD `workbench.rail` (height, default and icon-only) ·
      `workbench.page.{design,logic,motion}.toolbar` · `workbench.page.{design,logic,motion}.{panel1,panel2}` ·
      `workbench.frame.{phone,tablet,desktop}` · `workbench.timeline.{min,max}`.
      `workbench.modes` kept; `workbench.pages` stays removed.
      `ds/verify_ds.sh` green — token set was already carried in baseline
      3942d66; verified present and gate-green 2026-07-27T03:59, emission
      left `ds/valoric.css` byte-unchanged

## 2. Shell

- [x] 2.1 Replace `ui/Shell.hx`: bottom rail with four labelled icon
      buttons, page-switch swaps full layout above the rail, session state
      preserved per page — structure had shipped in baseline `3942d66`
      (`footer.rail` appended to `#wb` once, three `PageKind` tabs +
      `Publish`, `buildPage()` rebuilds only the workspace above it). The
      unit closed the gate, not the code: `carry()` in `TestShell` proves
      `go()` carries all six session fields at non-default values across
      every page; the live `swap` verdict now proves the rail is the same
      node with its four controls while the region above it changes; the
      audit asserts the rail's four labels in order. Icon glyphs and the
      `workbench.rail` height binding are 2.2, not here. Gate 2026-07-27T04:05:
      `ui/verify_canvas.sh` ALL GATES PASSED, workspace 1307/0
- [x] 2.2 `PageKind` enum (`PDesign`, `PLogic`, `PMotion`); rail buttons
      as labelled icons (icons+labels default, right-click → icons-only);
      rail height via `workbench.rail` tokens — enum was already the page
      type from 2.1. Added: `Shell.glyph()` returns one stroke-only SVG per
      rail control keyed by the control's own label (no fill, no colour of
      its own, size and stroke from `--space-between-groups` /
      `--hairline-w`), `ctl()` builds every rail control as icon + `.word`;
      `words: Bool` joins the session state (seventh field, carried by
      `go`/`select`/`resize`/`resizeR`, toggled by `label()`); a
      `contextmenu` listener on the rail flips it and `syncRail()` swaps the
      class on the same node, so collapsing never rebuilds the rail.
      Heights: `.rail` → `var(--wb-rail)`, `.rail.icons` →
      `var(--wb-rail-icon-only)`. Gate 2026-07-27: `ui/verify_canvas.sh`
      ALL GATES PASSED — workspace 1330/0, tokens 80/0, first render 13.7ms;
      new `dense` self-test verdict measures both served rail heights
      against `Tok.rail()`; `audit.py` asserts an icon per rail control and
      both heights bound to the token vars, and both new checks were shown
      to fail on a mutated DOM
- [x] 2.3 Each page's toolbar with page-specific controls; panel toggles
      as labeled icons in the toolbar (e.g. `[]layers`, `[]inspect`);
      panels collapse/show without animation, toggle state preserved per page
      — `Shell.panes(p)` names the two side panels a page carries (Design and
      Motion: `Layers` / `Inspector`; Logic: `Palette` / `Inspector`), and the
      toolbar toggle, the panel title and the resize separator are three
      renderings of that one pair. Toggles are built by `ctl()`, so a toolbar
      control is the same labelled icon as a rail control, with `aria-pressed`
      carrying the panel's state. `St.leftOpen`/`rightOpen` became
      `lopen`/`ropen`, one entry per page, read through `shown()` and written
      through `show()`; all five mutators now amend a copy from one `dup()`
      literal, so a field added to `St` fails to compile rather than resetting
      on a page switch. Each toolbar binds its own height: `.top.design` →
      `var(--wb-page-design-toolbar)`, and likewise logic and motion.
      Proof: a sixth self-test verdict, `keep`, closes Layers on Design on the
      served page, proves Logic still stands with its own left panel, returns
      to Design to find it closed with the toggle reading `false`, and checks
      the computed transition/animation on `.pane` and `.top` — the no-animation
      law measured, not asserted. `audit.py` gained the toolbar block (two
      labelled-icon toggles in order, an icon per control, an `aria-pressed`
      per toggle, `Publish` present), the three per-page height bindings and a
      `STILL` walk over `.top`/`.pane`/`.body`/`.rows`; all four new checks
      were run against a mutated DOM and failed by name. `ui/verify_canvas.sh`
      exit 0, zero FAIL lines, ALL GATES PASSED — workspace 1414/0, tokens
      80/0, projection 248/0, first render 14.6 ms.
      Two deliberate seams: the Logic page's `Palette` stands with zero rows
      until 4.1 fills it (a node list under a Palette title would be a lie),
      and the frame preset stands only where a device frame is drawn — Logic
      gets it with its preview in section 4, never as a dead control
- [x] 2.4 Panel half-height toggle at top-right of each panel (Resolve
      model); toggling switches panel between its configured height and
      half that height; adjacent regions reflow within one frame —
      `St` carries `lhalf`/`rhalf` beside `lopen`/`ropen`, one entry per
      page, read through `halved()` and written through `halve()`, copied by
      the one `dup()` literal. The toggle is built by `ctl()`, so it is the
      same labelled icon as a rail or toolbar control, and it stands at the
      top-right of the panel's title row with `aria-pressed` carrying which
      of the two heights the panel is at. The panel name moved into a `.pt`
      span so the inspector rewrites the word without taking the control
      with it. `syncHalf()` moves one class on the panel and on the
      separator beside it — no rebuild, mirroring the rail's collapse — and
      one CSS rule takes both to half the body's height with
      `align-self: flex-start`; the separator carries the side it divides
      (`.grip.l` / `.grip.r`) so it can follow.
      Proof: a seventh self-test verdict, `low`, measures the panel and its
      separator straight after the click — full height equal to the body,
      then both at half of it (one pixel of browser rounding allowed), the
      toggle reading `true`, no transition or animation on either, Logic
      still full, Design still half on the way back, and the full height
      returned. `audit.py` gained the title-row block (one `Half` labelled
      icon per panel, an `aria-pressed` per toggle, a name per panel) and
      the rule check that the halved separator is named with the panel; all
      four were run against a mutated DOM and failed by name, and the served
      `low` verdict was shown to read `no` when the separator is dropped
      from the rule. Region anchors now end at the side letter, so a panel
      is the same region at either height. `ui/verify_canvas.sh` exit 0,
      zero FAIL lines, ALL GATES PASSED — workspace 1455/0, tokens 80/0,
      projection 248/0, first render 17.5 ms

## 3. Design page

- [x] 3.1 Layers panel (left): one row per node via `Say`, selection
      highlight, panel toggle in toolbar
- [x] 3.2 Canvas with device frame: frame renders the running app clipped
      to the frame boundary; frame label as chrome text above frame (noun
      ≤32 chars); frame is dominant region — the frame, its label and the
      canvas had shipped in baseline `3942d66`, but the label stood *inside*
      the frame with a hairline under it, so the boundary held chrome and the
      app's area was the device token minus a row. The label moved out into a
      `.stage` column above the frame; inside the boundary there is now the
      running app alone, at the size `workbench.frame.<preset>` names.
      Proof: an eighth self-test verdict, `frame`, measures the served page on
      both pages that draw a frame — the frame's box against `frameSize()`
      (token pair, not literals), the label's bottom edge above the frame's
      top, the label reading the preset's own name, the app reaching the
      frame's inner edge on every side without crossing it, `overflow: hidden`
      computed on the clip, and the frame's area greater than every other
      region's (`.pane.l`, `.pane.r`, `.top`, `.rail`, `.bar`) — dominance
      measured, not asserted. `audit.py` gained the stage block: label, frame
      and canvas in that order in one `.stage`, the label a noun within the
      32-character ceiling, and the frame's inline size equal to the entry for
      its own label in `ds/tokens.json` — the same token file the shell reads,
      so a frame drawn at a literal fails here. All three static checks were
      run against a mutated DOM and failed by name (`.stage` renamed: not
      drawn inside a device frame; width 1440→1200: not the size its token
      names; label `Widescreen`: names no device the tokens carry), and with
      the label put back inside the frame the served verdict read `no` and the
      audit failed the law by name. `ui/verify_canvas.sh` exit 0, zero FAIL
      lines, ALL GATES PASSED — workspace 1455/0, tokens 80/0, projection
      248/0, first render 21.6 ms.
      Carried to 3.3: the spec scenario names a 1200×900 desktop frame while
      `workbench.frame.desktop` is 1440×900. The token stands (it is gate-green
      from 1.1); the disagreement is the user's to settle
- [x] 3.3 Device preset dropdown in toolbar: Phone / Tablet / Desktop;
      selecting a preset swaps the frame size and label; new creation
      pre-places a Desktop frame (no zero-frame void) — the dropdown had
      shipped in baseline `3942d66`, but it wrote `st.frame` in place from its
      own `onchange`: the one session field with no mutator, off the `dup()`
      copy path, unreachable from the command registry, and unproven — the
      `frame` verdict reads `st.frame` for its expected box, so a swap that
      moved neither state nor DOM was invisible to it.
      The swap is now `Shell.dev(s, key)` on the copy path, and the three
      devices are entries in `commands()`, so the dropdown is a rendering of a
      named command rather than a second implementation of it. Both the
      dropdown's options and their order come from `devs()` — the token file's
      own devices, sorted by the width it gives them — so the Phone / Tablet /
      Desktop ladder is derived, and a device added to `ds/tokens.json` stands
      in the dropdown with no list to keep in step. Desktop remains `start()`'s
      value, so a new creation opens on a device.
      Proof: a ninth self-test verdict, `dev`, runs the command for every
      device the tokens carry and after each one asserts the state took the
      key, the dropdown reads it back over one option per token, and `framed()`
      holds — the frame's box at that device's token pair under that device's
      name. It then crosses to Motion and back to show the preset is session
      state, and returns to Desktop. `audit.py` gained the preset block: one
      `select.ctl.cmd.dev` in the toolbar, its options exactly `ladder()`, and
      exactly one chosen — checked in the stage block to name the same device
      as the frame's label. All three static checks failed by name on a mutated
      DOM (class dropped: `the toolbar carries no device preset`; Phone option
      removed: `does not name the devices the tokens carry, small to large`;
      `selected` moved to Tablet: `the preset and the frame name different
      devices: tablet, Desktop`). The fix was shown load-bearing: with `dev()`
      returning the old key the served verdict read `no` while `frame` stayed
      `ok`. `ui/verify_canvas.sh` exit 0, zero FAIL lines, ALL GATES PASSED —
      workspace 1455/0, tokens 80/0, projection 248/0, first render 20.2 ms.
      Still carried to the user: the spec scenario names a 1200×900 desktop
      frame while `workbench.frame.desktop` is 1440×900
- [x] 3.4 Insert button with popover (v0: list of part types) — the verb is a
      named command in `commands()`, so the toolbar control is a rendering of
      it and `run("Insert")` opens the list from any harness. The list is not
      written: `parts()` speaks one sample per `NodeKind` constructor through
      `Say.kind`, the same words the Layers rows carry, so `Column, Row,
      Label, Button, Field` is the algebra's own vocabulary and a kind added
      to the IR without a sample fails the workspace test by name.
      The popover became one mechanism instead of Publish's: `popover(cls,
      verb, rows)` makes the box, hangs it from its control's near edge
      (left-aligned in the left half of the toolbar, right-aligned past it),
      and gives both verbs the same dismissal — the verb closes what it
      opened, another verb replaces it, Escape closes it, and `buildPage()`
      closes it because a popover anchored to the toolbar cannot outlive the
      toolbar's rebuild. That last one was the real defect: before this unit
      a page switch tore the popover's node out of the DOM and left `pop`
      pointing at it, so the next Escape or press acted on a node off the
      page. Rows are named values, never controls — v0 reports what the
      artboard can hold; placing a part is the editor change.
      Proof: an eleventh self-test verdict, `part`, opens the list and reads
      its rows back against `parts()` in order, presses the verb again to
      close it, opens it and closes it with a dispatched Escape, then crosses
      to Logic — where the verb does not stand — and finds the popover gone,
      and returns to Design to open it standing for the static audit.
      `audit.py` gained the insert block: a `button.ctl.cmd.add` named
      `Insert`, a `.pop.ins` under the toolbar, each row a single capitalised
      noun within the ceiling, no name twice, the row count equal to what the
      grammar can be spoken as (`sayable()` reads `enum NodeKind` and `enum
      Dir` out of `kernel/ir/Ir.hx` — a directional kind is one part per
      direction), and every kind the document already shows offered by the
      list. All five checks failed by name on a mutated DOM (`add` class
      dropped: `the toolbar carries no insert verb`; popover renamed: `the
      insert verb offers no parts`; `Field` row removed: `names 4 parts
      against the 5 the grammar can be spoken as`; `Button` reworded to `Push
      it`: `an offered part is not a noun` + `a part the document holds is
      not offered`; `Button` duplicated as `Column`: `names a part twice`).
      The fix was shown load-bearing: with `close()` taken back out of
      `buildPage()` the served verdict read `part: no` while `frame` and
      `dev` stayed `ok`. `ui/verify_canvas.sh` exit 0, zero FAIL lines, ALL
      GATES PASSED — workspace 1562/0 (1455/0 before this unit's 107 new
      asserts), tokens 80/0, projection 248/0, first render 15.3 ms.
      `openspec validate workspace --strict` valid
- [x] 3.5 Inspector panel (right): read-only properties of selected node
      or creation fallback; panel toggle in toolbar — the rows, the fallback
      and the toolbar toggle had shipped; the panel's name had not. The right
      pane was built with the creation's name as its title and `inspect()`
      rewrote it to the selected kind on every refresh, so the panel that
      `panes()`, the toolbar toggle and the separator all call `Inspector`
      never carried that word, and the subject was stated twice (the title and
      the status strip's `#sel`). The pane now takes `side[1]` exactly as the
      left takes `side[0]`, and `inspect()` writes rows only. New served
      verdict `prop`: a press on the artboard where no part stands clears the
      selection and the rows fall back to `Say.app` (the creation, never a
      blank panel); clicking a layers row swaps them to `Say.rows` for that
      node, in order and by count; the panel holds no `button`/`input`/
      `select`/`a` among its values; the Inspector toggle closes the panel and
      reopens it with the same rows; Logic carries the same rows under the same
      name, and Design again on return. `audit.py` gained the inspector block:
      the panel's word equals its toolbar toggle's label (derived, not
      written), a name and a value per row, every `.prop` well-formed, row
      names nouns within 32 characters, no control among the values. Five
      static checks proven failable on a mutated DOM; the served verdict was
      shown load-bearing twice — with the title reverted to the creation's name
      (`prop: no` + `the inspector and its toggle name the panel differently`)
      and with `inspect()` always showing the creation (`prop: no` while
      `rows`/`frame` stayed ok). Gate 2026-07-27: `ui/verify_canvas.sh` exit 0,
      zero FAIL, ALL GATES PASSED — workspace 1562/0, tokens 80/0, projection
      248/0, first render 21.6ms; `openspec validate workspace --strict` valid

## 4. Logic page

- [x] 4.1 Palette panel (left): named node-category rows (nouns only),
      read-only v0
- [x] 4.2 Node graph (center, dominant region): read-only node positions
      and wires; empty document shows structured grid (grid dots or guides);
      no sentence on empty state — the region had stood as a `.graph` div whose
      lattice was a CSS `radial-gradient`, so chrome was drawing content and the
      same lattice existed twice, once in the stylesheet and once in
      `Project.dots()`. It is now a canvas submitted to the backend the artboard
      uses: `Project.flow(rt)` reads the logic as data — the values the document
      carries (named by `Say.thing`, read by `Eval.cellVal`), the parts that
      touch them, and one wire per relation, its direction taken from the
      grammar (an edge feeds a part, a press or a field writes a value) — and
      `Project.graph()` draws it on the artboard's lattice: values in the near
      column, parts in the far one, wires under the boxes with the receiving end
      marked. Nothing is written: a document that carries nothing draws the
      lattice alone, which is the region's structure, not a sentence about it.
      The graph frame joined `Golden`, so the scene is byte-identical across
      eval, JS and C++ like the artboard's. Proof: `TestProject.logic()` — same
      document, same bytes; drawing is not an edit; every value and every wire
      endpoint belongs to the document; a value is both written and read; the
      empty document draws zero words and a non-zero lattice. `plain()` now
      walks the graph's own words under the Face Law. A twelfth served verdict,
      `wire`, measures the region: one `canvas.gv` at the region's own box,
      named by the page it stands on, the largest region on the page (`big()`
      generalised to a selector), no word and no control inside it, gone on
      Design, back on return. `audit.py` gained two static CSS checks — the
      `.graph` rule paints no surface of its own and a drawn surface exists —
      both failed by name on a mutated dump (`the logic region paints itself in
      chrome: background`; `the logic region holds no drawn surface`), and the
      empty-state assert was proven failable by drawing a word into the scene.
      The fix was shown load-bearing: with the canvas taken back out of the
      region the gate exits non-zero with `selftest wire: no` while `cat`,
      `prop` and `part` stay ok. Gate 2026-07-27: `ui/verify_canvas.sh` exit 0,
      zero FAIL, ALL GATES PASSED — projection 284/0 (248/0 before this unit's
      36 asserts), workspace 1562/0, tokens 80/0, first render 22.5 ms, golden
      frame identical on three targets; `openspec validate workspace --strict`
      valid
- [x] 4.3 Device preview frame (collapsible): small device frame showing
      running app, live update, collapsible via toolbar toggle or half-height
      button — the Logic page now stands the running app under the logic it runs
      on. One frame builder, `screen(cls, w, h)`, serves the artboard and the
      preview: label above the boundary, device frame, `.cvwrap`, and *the same
      canvas node* in both, so the app is one scene with one submit rather than
      a second drawing of it. The scene is laid out at the device the preset
      names instead of at the box the canvas occupies, which is what makes the
      small frame that device rather than a second layout of the app — the
      artboard's numbers are unchanged (its box is the device) and hit-testing
      now reads a press in the scene's coordinates, so the preview is live and
      pressable at any box size. The frame's size is `peekSize()`: the new
      `workbench.preview` height token with the device's own proportion, so the
      graph keeps the page's area. Collapse is the toolbar toggle — `Preview` is
      a named command in `commands()` and the toggle is its rendering, `peek` an
      eleventh session field on the `dup()` copy path; the task's alternative
      half-height button is deliberately not built, the toggle being the one that
      is reachable from every harness. The frame preset now stands on Logic
      exactly when the preview does, closing the seam 2.3 left. Proof:
      `TestShell.previews()` — one height for every preset, the device's
      proportion within a hundredth, an area under the device's own, the value
      the workspace opens at, the value taken away, and the word inside the
      chrome the Face Law walks; `carry()` gained the field. A thirteenth served
      verdict, `peek`, measures the region on Logic: the frame at
      `peekSize(st.frame)`, the label carrying the device's name, the canvas
      inside it *identical to* the artboard's node with exactly one on the page,
      its area under the graph's, the graph still the page's largest region, and
      the preset reading the session's device. It then takes the preview away
      with `run("Preview")` (frame and preset both gone), brings it back, swaps
      the device to Phone and back, and crosses to Design where no preview
      stands and `framed()` holds — the canvas came home. `audit.py` gained two
      static checks: the `.stage.peek` rule carries the gap above the preview and
      no paint or height of its own (its paint is the device frame's), and the
      emitted stylesheet carries `--wb-preview` at the value `ds/tokens.json`
      names. All three failure modes were proven by name on a mutated dump (`the
      device preview stands apart from the device frame: background` / `: height`;
      `no rule places the device preview`; `the preview height is not the 192px
      the tokens name`). The fix was shown load-bearing: with the preview taken
      back out of `buildPage()` the gate exits non-zero with `selftest peek: no`
      while `wire`, `frame` and `cat` stay ok. Gate 2026-07-27: `ui/verify_canvas.sh`
      exit 0, zero FAIL, ALL GATES PASSED — workspace 1598/0 (1562/0 before this
      unit's 36 asserts), tokens 82/0, projection 284/0, first render 21.3 ms;
      `ds/verify_ds.sh` ALL GATES PASSED (canonical tokens, deterministic
      emission, lint); `openspec validate workspace --strict` valid
- [ ] 4.4 Run ▶ button in toolbar: re-evaluates from genesis (v0: re-evaluates
      the projection)
- [ ] 4.5 Inspector panel (right): read-only properties, same component as
      Design page inspector

## 5. Motion page

- [ ] 5.1 Layers panel (left): same component as Design page layers panel
- [ ] 5.2 Canvas with device frame (center, dominant region): identical
      rendering to Design page canvas
- [ ] 5.3 Timeline panel (bottom, resizable): time ruler with real time
      values; one track row per motion-carrying node; zero motion nodes
      shows ruler + track column header + zero rows (structure, no sentence);
      panel resizable between `workbench.timeline.min` and `.max`
- [ ] 5.4 Play ▶ button in toolbar: advances evaluation time (v0: toggles
      time advance on each frame; no scrubber interaction beyond start/stop)
- [ ] 5.5 Inspector panel (right): read-only motion properties, same
      component pattern

## 6. Publish

- [ ] 6.1 `Publish` verb in every page's toolbar (trailing edge) AND in
      the bottom rail (trailing edge) — two homes, one command
- [ ] 6.2 Anchored popover from either home: three URL-grade rows (view,
      remix, app); v0 offers `Copy link` on view-grade row only; remaining
      grades show name + em-dash value (structure, no roadmap sentence)
- [ ] 6.3 Escape/click-away dismissal, no modal

## 7. Selection and affordance

- [ ] 7.1 Selection bound across all pages off the single session value;
      selecting on any page updates highlights on every page
- [ ] 7.2 Four interaction states (rest/hover/pressed/focused) for every
      control class, token-resolved; audit fails naming any control class
      missing a state

## 8. Scan test

- [ ] 8.1 Mechanical scan test per page at 1440×900: alignment
      (horizontal/vertical edges align within 1px), spacing (gutters
      consistent = `unit` token), one dominant region per page (area check),
      most important action identifiable (Design: frame dropdown or Insert;
      Logic: node graph or Run; Motion: Play or timeline)
- [ ] 8.2 Scan test runs as part of the workspace gate; any failure prints
      `SCAN FAIL` with page and criterion; all pass prints `SCAN OK` per page

## 9. Gate

- [ ] 9.1 Retarget `ui/tests/audit.py` + shell tests: bottom-rail switcher,
      page-swap layout stability, per-page toolbar controls, panel toggle
      show/hide, device frame presence, frame label Face Law, node graph
      empty structure, timeline ruler + zero tracks, publish from toolbar
      and rail, four-state CSS audit, Face Law string law, <100ms first
      render, scan test
- [ ] 9.2 Gate prints `NOT PROVEN:` for visual quality (live review) and
      the four kid-bar scenarios; never runs while the review port is bound;
      root `verify.sh` sources it green

## 10. Live review (user)

- [ ] 10.1 Serve, hand the URL over, stop — the user's live review verdict
      lands in NOTES.md; gate re-runs after the review, results into
      `tasks/state.json`
