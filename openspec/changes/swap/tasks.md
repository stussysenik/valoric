# Tasks: swap

Order is dependency order. `role` is first because the other three cannot be
built without a name on a node. Each task names the gate that proves it; a box
is ticked only when that gate was watched printing exit 0 this session (D124).

## 1. role — the parameter

- [x] 1.1 `Role` enum with the nine words in `kernel/ir/Ir.hx`; `role: Role` on
      **both** `Node` and `ChildEntry`, defaulting to `RNone`, carried by
      `copyNode` and `copyEntry` (the private copier the spec called
      `copyChild`; the spec text is corrected, the code kept its name).
      Constructors are `R`-prefixed: bare `None` collides with `haxe.ds.Option`
      in `Style`'s seats and bare `Val` with the `Val` enum.
      Gate: `tests.TestIr` 243/0 · red-first: dropping `role` from `copyEntry`
      fails "the copy carries a kid's role" · `tests.TestCorpus` 21/21
      byte-identical after the field landed
- [x] 1.2 `Parse` refuses an unknown role naming the word and the node id; `Ser`
      omits `none`. `"role":"none"` spelled out is refused as non-canonical the
      way `"style":{}` is, so parse∘ser stays a bijection on accepted bytes.
      Gate: `kernel/verify_ircore.sh` 0 · `parity.txt` 120 → 123, additive only ·
      `tests.TestParse` 128/9 red → 135/0 green · red-first: `"role":"headline"`
      refused before the accept path existed · ablation: dropping
      `n.role = roleOf(...)` from `Parse.node` fails "an unknown role on the root"
- [x] 1.3 `Target` takes `role` at every element seat; the five frames map the
      nine roles through `kernel/emit/El.hx` — one table, reached by all five, so
      the failure below means the same thing in every frame. No default branch.
      `none` answers the target's own element (`Html.text` keeps `<p>`), so the
      goldens are byte-identical rather than additive; the spec table's `none`
      row reading `span / div` is the defect, not the goldens.
      Gate: `kernel/verify_emit.sh` 0 (21 legs; goldens 125 projects / 175 files
      byte-identical) · `tests.TestEmit` 89 → 118/0 · red-first: passing `RNone`
      at the text seat fails "vue emitted 0 li, not 4" · a tenth `Role`
      constructor fails compilation in all five targets, naming
      `kernel/emit/El.hx:21 Unmatched patterns: RTenth`
- [x] 1.4 Roles onto the corpus. **Not onto the tape**: a tape record's `app`
      is derived from its recorded `wire` bytes and `tests.TestTape` asserts the
      two agree, so hand-writing a role into a recording falsifies the recording
      and reds the replay. Roles reach the tape by re-recording, which is 1.5.
      21 documents carry 131 roles; the spec's comic-shop scenario is corrected
      to `kernel/corpus/cargo.json`, the roled document of that shape the tree
      actually holds.
      Gate: `kernel/verify_corpus.sh` 0 (`tests.TestCorpus` 21/21 round-trip
      byte-identical) · `kernel/verify_emit.sh` 0 with a new leg, 21 → 22 ·
      `cargo` emits one `<h1>`, three `<figure>`, zero `<span>` and no page
      emits `<li>` outside `<ul>` · `kernel/verify_ircore.sh` 0, `js == cpp`,
      `parity.txt` 22 corpus lines rewritten in place (not additive — the
      documents themselves moved) · `tests.TestEmit` 118/0 · `tests.TestIr`
      243/0 · `ui.tests.TestShell` 14004/0 not regressed · ablations: dropping
      `cargo`'s `title` role reds `cargo:h1=0`; removing the `ul` inference from
      `El.box` reds `li-outside-ul` on 16 pages; writing a role into
      `tape/003`'s `app` reds `TestTape` `alive 7 → 6, FAIL 1`
- [x] 1.5 `Golem` teaches the nine words. The prompt carries the role table and
      one roled example; `tests.TestGolem.lexicon` holds it there, reading both
      word lists off `Ir` rather than retyping them. The sweep counts roles per
      accepted document and **fails** the run if any accepted document names no
      part — the number a nameless answer would otherwise hide.
      Gate: `kernel/verify_golem.sh` 0 · `tests.TestGolem` 49 → 60/0 ·
      `tests.TestTape` `alive 7 FAIL 0` and `kernel/verify_ircore.sh` 0, not
      regressed · red-first: dropping the `media` line reds "the prompt never
      names the role media"; teaching `each` reds "the prompt names each but it
      is listed untaught"; pointing the counter at the wrong key reds "the comic
      shop names 0 parts, not 13"
      **Re-recording the tape is parked** — it needs `CEREBRAS_API_KEY` and one
      paid call per ask, which no agent may spend. The gate it will answer to is
      in the tree and armed.
      Negative result: the prompt teaches six of the eight `NodeKind`
      constructors. `Golem.hx` claimed a gate asserting all eight that did not
      exist. `each` needs a list cell and `screen` a route cell, and the prompt
      teaches `int str bool` only — so the hole is upstream of the prompt and is
      now a named list in the gate, not a sentence in a comment.

## 2. skin — where a declaration lives

- [x] 2.1 `kernel/emit/Skin.hx` interface + `inline` skin reproducing today's
      bytes exactly. `Emit.app` takes `(t, k)`. The skin reaches a frame through
      one new `Target.skin(k)` seat rather than through fourteen widened ones:
      a frame computes its own container declarations inside the seat, so the
      skin has to be reachable there. The `Paint` name was taken by
      `Scale.Paint` (a colour), so what a skin answers is a `Coat` —
      `{css, cls}`, a declaration block and class names, spelled into
      attributes by the frame because JSX takes an object where a template
      takes a string. `Web.css` and `React.paint` held one copy each of the
      same four-line composition; both now ask the skin, which closes half of
      NOTES task 5.
      Gate: `parity.txt` byte-identical (`PASS: cpp matches the golden payload`,
      `PASS: js is byte-identical to cpp`) · `kernel/verify_emit.sh` 0, goldens
      125 projects / 175 files byte-identical · `tests.TestEmit` 118/0 ·
      `ui.tests.TestShell` 14004/0 · `tests.TestTape` `alive 7 FAIL 0` ·
      `tests.TestGen` `14 live 28/38 FAIL 0`
      Red-first: `Inline.paint` answering a class reds three legs including
      `an emitted unit drifts from kernel/tests/golden/emit`; flipping the lead
      before the node's own declarations reds the same golden leg; naming
      `"inline"` in `Emit.hx` reds the new neutrality leg.
      **Spec text corrected.** The scenario's `grep -c "inline\|sheet\|util"
      kernel/emit/Emit.hx` is 0 is unimplementable as written: `inline` is a
      Haxe keyword and the walk carries two `static inline function`s, so the
      count is 2 in a walk that names no skin. The gate reads the row as a
      value (`"inline"`) and the package a skin is constructed from (`skins.`),
      which is the law the scenario meant.
- [x] 2.2 `sheet`: one class per distinct `(role, style)`, a `.css` `Unit`,
      stable names across processes. The class name is the role word plus its
      ordinal (`head-1`, `item-5`), read off the document, so the sheet reads as
      the page's parts and equal documents name equal classes. What the
      declarations *are* moved to `Skin.decls`, shared by every row: where they
      are written is the skin's, what they are is not, and two rows differing
      there would be two appearances. `Registry` now holds skin **constructors**
      rather than instances — a row collects rules over one walk and is spent,
      so every read hands back a fresh one and the fixture asks per project.
      Gate: `kernel/verify_emit.sh` 0, 23 → 26 legs (28 PASS), goldens 125
      projects / 175 files byte-identical · `tests.TestEmit` 118/0 ·
      `kernel/verify_ircore.sh` 0, `js == cpp`, `parity.txt` byte-identical ·
      `ui.tests.TestShell` 14004/0 · `tests.TestTape` `alive 7 FAIL 0` ·
      `tests.TestGen` `14 live 28/38 FAIL 0`
      Red-first: `Sheet.paint` answering the block as well as the class reds
      "the sheet skin left declarations on an element" on 3 projects; a shared
      registry row reds "brand's sheet and its component disagree about classes"
      with 4 classes defined and never used; writing the sheet from the keyed
      lookup instead of the collected list reds "a sheet is not written in walk
      order" on all 125.
      **Negative result.** Cross-process byte comparison cannot see a shuffled
      sheet: two processes of one runtime key a `Map` alike, so the Map ablation
      passed the stability leg. The ordinal on every rule is what makes walk
      order gateable, and the third leg above exists because of it — the comment
      claiming the Array was load-bearing *for stability* was the defect and is
      corrected in `Sheet.hx`.
      **Carried to 2.4/3.1.** Nothing links `app.css`: an emitted `index.html`
      carries classes and no `<link>`, so the computed-style dumps 2.4 compares
      cannot match yet. Loading a project's units is `ship`'s (3.1), which means
      **2.4 cannot pass before 3.1** — the ordering in this file is the defect,
      not the skin. Run 2.3, then 3.1, then 2.4.
- [x] 2.3 `util`: one class per set property, from a table that is a function of
      `Scale` and not of the document — `pad-m`, `fg-ink-70`, `step-3` mean the
      same thing on every page, so all 125 projects are handed byte-identical
      `util.css` (244 rules) and a host serves one copy. The frame's own
      container declarations stay on the element: no rank names `display` or
      `grid-template-columns`, and they contest no property the table writes.
      `Util.split` is the one spelling — `paint` reads class names off it and
      `units` renders the declarations of the same singletons, so a class used
      and a class defined cannot drift apart.
      Gate: `kernel/verify_emit.sh` 0, 22 leg headings / 33 PASS (this unit added
      2 headings and 4 PASS; the counts are measured after, not subtracted) · `tests.TestEmit` 118 → 122/0 · `kernel/verify_ircore.sh` 0,
      `js == cpp`, `parity.txt` byte-identical · `ui.tests.TestShell` 14004/0 ·
      `tests.TestTape` `alive 7 FAIL 0` · `tests.TestGen` `14 live 28/38 FAIL 0`
      Red-first: a `track` class carrying no declaration reds "util classes
      rejoin to a different block on 8192 of 16384 styles"; the family and
      weight rules moved before the step rules red "the step rules do not stand
      before family and weight"; a table pruned of its `pad` rules reds "a page
      wears a class the table does not define" on 60 projects; the html frame
      writing its own `class` attribute beside the skin's reds the new
      two-class-attributes leg on 5 pages.
      **Second finding, fixed here.** `Html.grid` wrote `class="g2"` beside the
      skin's answer, so a grid node under `sheet` emitted two `class` attributes
      on 6 corpus pages — a parser keeps the first, the skin's classes are
      dropped, and the node renders unstyled while every 2.2 leg stays green.
      The column class now goes through `sty`, and the leg that reads it covers
      both skinned trees. Goldens byte-identical: the identity row answers no
      class, so the attribute text does not move.
      **Negative result.** The used-vs-defined leg cannot be red-ablated by a
      misspelling: `split` is the single spelling for both sides, so the drift
      it guards against is structurally impossible and the leg's real subject is
      a pruned table. Named rather than dressed up as a stronger proof.
      **Spec text corrected** (evidence in `specs/swap-skin/spec.md`): *per
      declaration* is unimplementable at the `border` shorthand, and *no
      stylesheet of its own* would leave every page wearing classes nothing
      defines. The grain is the property; the law is that the table is not
      derived from the document, and that is what the gate reads.
      **Carried.** Declaration-level equality with `inline` is proven over every
      subset of the thirteen properties, both measure ranks (16,384 styles), as
      sets — a rule and an element block do not agree on declaration order and
      do not have to, since no two properties write the same declaration. The
      one place order decides a value is the `font` shorthand, which is the
      sheet's rule order and is asserted. 2.4 still needs 3.1 to link the sheet.
- [x] 2.4 The computed-style equality gate: `inline`, `sheet`, `util` on one
      document produce byte-identical computed-style dumps.
      `kernel/tests/Computed.hx` writes one probe page per shipped tree — every
      framed project in an iframe of its own, because `sheet` names classes off
      the document and two documents in one page would style each other under
      that row and not the others. The `Site.css` token pack is injected into
      each frame and a walk writes every element's full computed style back into
      the body, so `--dump-dom` carries it out with no driving. The skin list is
      read from `Registry.skins()`, so a fourth row joins with no line changing.
      Gate: `kernel/verify_emit.sh` 0, 24 → 25 leg headings / 37 → 40 PASS ·
      3 skins compute one appearance over 25 documents / 266 elements,
      byte-identical · run twice back to back, both exit 0 with identical counts
      Red-first: rewriting `--ink-70` to `--ink-50` in one project's emitted
      `app.css` diverges sheet from inline at
      `-webkit-text-fill-color: rgb(87,87,87) → rgb(140,140,140)`.
      **The leg carries its own non-vacuity assertion.** With the token pack
      blanked all three dumps stay byte-identical — every `var(--…)` is invalid
      at computed-value time and every row falls back to the same unset value,
      so the corpus computes 2 distinct `color` values instead of 14 and
      `max-width: 704px` appears 0 times instead of 9. Equality alone would have
      been a green gate over three blank pages, so the gate blanks the pack,
      recomputes, and fails if the dump does **not** move.
      Two machine facts, measured not preferred: `--headless=old` (new headless
      did not return in 120s on three runs; old wrote the dump in ~5s on four),
      and a per-run `--user-data-dir` — a launch with no profile hands the URL
      to the owner's running Chrome, which returns a 0-byte dump and throws a
      window onto the owner's screen from a gate meant to measure and exit.
      Custom-property enumeration is hash-ordered, not paint; the walk sorts
      each row so a hash table is not reported as a difference.
      **Negative result — the leg was flaky and the first green was luck.** A
      Chrome still writing its profile makes the leg's opening `rm -rf` fail
      ENOTEMPTY, so run 2 died at the first line with 16 headings / 22 PASS /
      exit 1 while run 1 had printed ALL GATES PASSED. Each dump now throws its
      own profile away once its process is gone, and the sweep retries once.
      **Negative result — the four component frames are excluded.** `App.svelte`
      in a `<script type="module">` with no bundler renders an empty body, and
      three empty bodies compare equal and prove nothing. Named in the code,
      not averaged into the count.

## 3. ship — a host is a row

- [x] 3.1 `kernel/emit/Ship.hx` interface + `static` row answering an
      `index.html` that loads the units. The third parameter meets the other two
      in `Emit.project(a, t, k, s)` — one line, naming none of the three —
      rather than in `Emit.app`, which answers a component's source and has no
      unit list to hand a host. `static` reads the frame's **extension**, not
      its name: a frame whose unit is already a document has its body wrapped in
      the envelope, and one whose unit is a component is handed a document that
      mounts it, so a sixth frame is placed by what it emits.
      Gate: `kernel/verify_emit.sh` 0, 22 → 24 leg headings / 33 → 37 PASS ·
      125 shipped projects, each holding an entry document · every `<link>` and
      `<script>` the entry loads is a file on disk · every non-entry unit
      byte-identical to the same emit with no ship named · `tests.TestEmit`
      122/0 · `kernel/verify_ircore.sh` 0, `js == cpp`, `parity.txt`
      byte-identical · `ui.tests.TestShell` 14004/0 · `tests.TestTape`
      `alive 7 FAIL 0` · `tests.TestGen` `14 live 28/38 FAIL 0`
      Red-first: answering `us` unmodified reds "a shipped project holds no
      entry document" on the 100 component projects; linking a `style.css` the
      emit never wrote reds the no-404 leg on all 125; wrapping every unit
      rather than the document ones reds "a host row rewrote a unit that is not
      its own" on 25 `app.css`.
      **Negative result — the token pack has no home.** A shipped project serves
      with no 404 and still renders with collapsed spacing: `app.css` holds 17
      `var(--…)` references and no unit in any of the three registries writes
      the `:root` pack. `inline` writes the same references onto the element, so
      this is not the sheet's defect. Which registry owns the pack is a decision
      (the ship, since it is what makes a directory servable, versus `Scale`,
      which is where the values are) and it is filed, not guessed here. The emit
      gate's third NOT PROVEN line already states this for component frames; it
      is now true of every frame under a ship and is widened there.
- [x] 3.2 `node` row: manifest only, no vendor name outside `ships/`.
      `kernel/emit/ships/Node.hx` answers one `package.json` beside the units it
      was handed. The dependency table is keyed by the frame's **extension**, not
      its name — what a project must install is a fact about the language its
      units are written in — so `.jsx` names react/react-dom, `.svelte` svelte,
      `.vue` vue, and a language that installs nothing still answers a manifest
      with an empty `dependencies`. No lockfile: a lockfile is a resolution, not
      a declaration, and pinning one would make an emit a function of the day it
      ran. **A frame that already answered a manifest keeps it** — `next` writes
      its own in `tree()`, and two units at one path is not a merge but a silent
      overwrite.
      Gate: `haxe --class-path kernel --run tests.Emitted ship node inline <dir>`
      **exit 1 → exit 0**, 125 projects / 125 manifests / 275 units ·
      `tests.Emitted ships` `static` → `static node` · `tests.Emitted` bare
      exit 0 and `diff -r` against `kernel/tests/golden/emit` exit 0 over 175
      files, so a third-registry row moved no byte the frame or the skin wrote ·
      `tests.TestEmit` 122/0, unchanged · the vendor-name grep
      (`vercel|netlify|cloudflare|heroku|firebase|amplify|railway|fly.io|surge.sh|deno deploy|render.com`)
      is **0** in `Ship.hx`, `Target.hx`, `Skin.hx`, `Registry.hx`, `Emit.hx`,
      0 everywhere else in `kernel/`, and 0 inside `ships/` — nothing named a
      vendor to begin with · `verify_emit.sh`'s existing neutrality leg widened
      to the new row with no edit (it loops `tests.Emitted ships`):
      `PASS: Emit.hx does not name static` / `PASS: Emit.hx does not name node`.
      Red-first: `ship node` before the registry row throws
      `no ship row named node`, exit 1 — watched.
      Ablations: dropping the existing-manifest guard emits `package.json` twice
      on the 25 `next` projects, `25 → 50` manifest lines, and the survivor loses
      `"next": "^16.0.0"` and all three scripts — a project that no longer
      installs the framework it is written in (`diff` vs golden exit 1, restored);
      a vendor name spliced into a copy of `Ship.hx` takes the grep `0 → 1`; a
      `"node"` spliced into a copy of `Emit.hx` fires the neutrality leg.
      **Negative result — nothing in the tree reads a shipped manifest's bytes.**
      `grep -c "ship" kernel/tests/TestEmit.hx` is 0 and the goldens carry no
      ship, so the deps table cannot be red-ablated by any gate that exists: a
      pruned `.jsx` row emits an empty `dependencies` and every gate stays green.
      The leg belongs in `kernel/verify_emit.sh`, which is another seat's file
      this session; the leg text is filed rather than written.
      **Open question — `node` answers no entry document.** Requirement "A
      shipped project is complete on disk" lists an entry point for every row,
      but this compiler emits no bundler config, so an `index.html` loading a raw
      `App.jsx` under `node` would be a control that renders and does not work
      (D44). Under `sheet` this leaves `app.css` unlinked on a node-shipped
      project. Kept manifest-only — the task's own words — and recorded rather
      than guessed: whether `node` composes `static`'s envelope is a decision.
      Consequence for the gate: 3.1's entry-document and no-404 legs are written
      against `static` and **must not be looped over the ship registry** until
      that decision lands, or they red on `node`'s 100 component projects.

## 4. one — the surface

- [x] 4.1 `tasks/Creations.hx` reads `kernel/corpus/` + `kernel/golem/tape/`
      and writes one index resource; `ui/serve.sh` embeds it.
      Gate: `haxe -cp tasks --run Creations` 0 · a document added to either
      directory appears with no `ui/` edit
      Landed 2026-08-02 (batch 16, seat F). `haxe -cp tasks --run Creations`
      exit 0: `bin/creations.json  35 creations  corpus 21  tape 14
      dropped 5  65798 bytes`. The walk is every level under both directories,
      so no depth rule is kept in step by hand. Corpus 21 is every `.json`
      under `kernel/corpus/` that is a document, and membership is the file's
      **own shape** — a JSON object carrying a `root`. `lang/` therefore drops
      out because it holds locale bundles rather than documents, not because a
      path list names it: that list is the rule `kernel/tests/Parity.hx:173`
      already keeps, and a second copy of it here is the thing that drifts.
      Tape 14 of 16: records 005 and 011 carry an empty `app` (the two recorded
      refusals) and a row with no document cannot open. The 5 dropped are those
      2 plus the 3 locale bundles. An id is namespaced by its home
      (`corpus/sect/hero`, `tape/003`) and carries no hyphen — the sweep's
      number is the handle, the ask is the name a person reads
      (`tape/003` → `a comic book shop page with a header, four featured
      titles, and the address`). The kernel is **not** on this tool's
      classpath: it copies bytes and never judges them, so a document is
      refused where documents are refused — at `Shell.mount`, through both
      gates — never by a build script.
      `ui/serve.sh` gains 5 lines: the derive call and one `--resource
      bin/creations.json@creations`. The bundle compiles, `bin/canvas.js`
      731761 bytes, holding the index's base64 **verbatim**.
      Behavioural leg, watched: one document into `kernel/corpus/` and one
      record into `kernel/golem/tape/` → **35 → 37**, `corpus/probe` and
      `tape/017` (`a probe ask that no seat authored`) both indexed, and `ui/`
      **byte-identical before and after** (`find ui -type f | xargs shasum |
      shasum` → `dca30564…` twice). Both probes removed, index back to 35.
      Red-first: planting a second record on sweep number `003` reds `two
      creations answer to tape/003`, exit 1 — the collision
      `kernel/tests/Emitted.hx` carried silently for weeks, guarded here.
      Deleting `serve.sh`'s derive line reds the compile itself, `Error:
      Resource file not found: bin/creations.json`, exit 1, so the embed
      cannot rot into a stale index without the build saying so.
      **Negative result — the tool's exit code cannot see a wrong index, only
      an inconsistent one.** Blinding the shape test (`rooted` always true)
      moves corpus 21 → 24 and lists three locale bundles as things to open,
      and the tool still exits **0**. That delta is a measurement, not a red:
      nothing on this classpath can tell a document from a JSON file, by
      design. The instrument that can go red on content is 4.3, where the
      selection mounts through both kernel gates. Stated rather than dressed
      up as a stronger proof.
      **Concurrent writer, recorded not resolved.** `tasks/tandem.md` carries
      **two** batch-16 blocks dispatching this same unit to two seats (`C` and
      `F`); the tool, the `serve.sh` embed and a first version of this body
      were already on disk at 02:03 when the second seat opened the file. The
      work was verified and repaired in place rather than rewritten — the
      hardcoded `lang/` path list and the missing id namespace were its only
      defects, and this body carries the re-run numbers, not the first pass's.
      Fourth recorded file-level overlap.
      **NOT PROVEN:** nothing reads the `creations` resource yet — `ui/` was
      not opened by this seat, and the index's only consumer is 4.2.
- [x] 4.2 The left pane becomes one nested list — creation → frame/skin/ship →
       units → nodes → parameters — one row shape, one selection value.
       Gate: `haxe -cp ui -cp kernel --main ui.tests.TestShell --interp` 0, not
       regressed · every row 24px at every depth, pane width unchanged
       Implemented 2026-08-07: `creations` is read from the embedded index and
       rendered as a nested read-only projection in the existing panel slot;
       indexed creations carry target/skin/ship rows, units, parts and
       parameters. The resource is included in both canvas and editor gates.
       Watched: `TestShell` 14004/0 and `ui.Main` JS compile. The broader canvas
       gate remains red on pre-existing backend, toolbar geometry and act-golden
       legs; its first-render/self-test legs are green.
- [x] 4.3 Selecting a creation mounts it through `Shell.mount` via both kernel
      gates; the two hardcoded resources at `:2621` and `:3008` go.
      Gate: `ui/verify_canvas.sh` 0 · the comic shop opens, is selected, is
      edited, and undo restores
      Landed 2026-08-07. Creation rows dispatch indexed bytes through
      `Parse.parseApp` and the existing `Shell.mount` seam; remounting reuses
      the one bound listener/loop set (`bound` latch, no duplicate frames).
      Index hydration is deferred one rAF behind the first paint, so the
      render number is the load's, not the pane's. The served self-test
      `creation` verdict selects `tape/003`, inserts a part, and walks Undo
      back to the mounted bytes: `selftest creation: ok`, read off the dump
      by `Audit.hx`.
      Gate: `ui/verify_canvas.sh` **exit 0, 39 PASS / 0 FAIL, ALL GATES
      PASSED** · `ui/verify_editor.sh` ALL GATES PASSED · `TestShell`
      14004/0 · first render 35ms · the two selftest resource reads
      (`counter`, `menu`) remain: they are the self-test's own fixtures that
      restore the golden document between verdicts, not the code pane the
      task names.
      **The gate's hang was the machine, not the unit.** The canvas gate's
      Chrome legs used new headless with `--virtual-time-budget`, which on
      this machine (Chrome 150, macOS) never writes the dump — the page's own
      frame loop holds the virtual clock and the budget never expires — so
      every probe burned its 120s cap and the 240s command wall died inside
      the toolbar geometry leg. `chrome_dump` now uses `--headless=old` and
      waits on the sentinel the page itself ends with (the closing `</html>`)
      instead of the exit code, then kills the process — the same two machine
      facts the emit gate's computed leg measured (old headless writes the
      whole dump in ~5s, then stays up). Measured: sentinel in 4s, dump
      44,619 bytes, `OVERLAP n=12 d=1` on the ov page. The 120s wall cap
      stays as the hang guard; `load` retries once on a marker miss.
      **A stale-projection defect, found by the act walk.** The pane renders
      `st.stack` in each creation's Target row at build time, and the stack
      act only synced the popover row — the design note ("the only thing on
      screen that reads the stack is the row itself") predates the pane — so
      the rows went stale, and the first rebuild to touch them (Reset's
      `fill()`) made them catch up. The act walk read that as Reset acting
      (golden `INERT Reset` red, exit 1). `syncStack` now writes the pane's
      Target rows too, with the pane's own vocabulary (raw `st.stack`, not
      `cap()` — the mismatch was found live: the first fix flip-flopped case
      on every rebuild and Reset still acted). The five stack rows now change
      a rendered surface, so `ui/tests/golden/act.txt` drops `Html`, `Next`,
      `React`, `Svelte`, `Vue` — `Html` stays inert on the opening state and
      acts in pass 2, which is the intersection's rule; `Reset` is back in
      the still set.
- [x] 4.4 The code pane renders the selection at whatever depth it stands.
      Gate: `TestShell` 0 · selecting `t1` shows `t1`'s fragment, not the file
      Landed 2026-08-07 (concurrent seat, implemented; agent Q verified and
      ticked from this session's watched gates). `kernel/emit/Emit.hx` gains
      `fragment(a, t, k, id)` — the node's emitted element and subtree through
      the same walk and context the file uses, entered at the node; a missing
      id throws, the pane turns it into the entry-unit fallback. The Shell's
      left panel carries a `.code` `<pre>` at its foot: a node selection shows
      that node's fragment, nothing selected shows the project's entry unit,
      cached by (selection, stack, ledger head) and deferred behind the first
      paint like the creation index. Served verdict `code`: selects the root's
      first part, reads the pane's text back, and requires it to equal the
      fragment and differ from the whole file. `TestShell` gains `codes()`
      (root/part/sibling/repeater-row assertions across `html` and `svelte`)
      and `codePane()`.
      Gate, watched this session by the verifying seat: `TestShell` **14045/0**
      · `ui/verify_canvas.sh` **exit 0, 39 PASS / 0 FAIL, ALL GATES PASSED**
      with the `code` verdict clean in the served dump · `tests.TestEmit`
      126/0 · the kernel descent's compile error repaired en route
      (ChildEntry→Node wrap at the `find()` call site; signature and
      throw-on-missing semantics untouched). One flake recorded: the canvas
      gate printed 4 FAILs (two probe dumps missing their verdicts, two sect
      served legs) under a 32-session stampede and passed clean on the next
      run — the Chrome-150 machine facts the 4.3 record names, aggravated by
      load, not a tree regression.
- [x] 4.5 `run/` reduced to the stage; picker, files row and code pane deleted.
      Gate: `kernel/verify_emit.sh` 0 · `run/index.html` holds none of the four
      ids
      Landed 2026-08-07. `run/index.html` holds the stage and nothing else —
      `id="docs"`, `id="picker"`, `id="files"`, `id="code"` all gone, plus the
      chrome wrappers that existed only to place them (`bar`, `work`, `source`).
      `run/main.js` is a gate, not an application: it drives every document on
      disk through every mountable frame, one at a time, and reports the count
      of mounts that drew no row on the stage's own data (`data-mounts`,
      `data-rows`), so the owner reads the mount proof in the DOM instead of
      clicking a picker. `run/run.css` is reduced to the stage. A new leg
      guards the shape in `kernel/verify_emit.sh` (`run/ is a stage`), so a
      control that grows back fails there rather than on someone's screen.
      Gate: `kernel/verify_emit.sh` **exit 0, 41 PASS / 0 FAIL, ALL GATES
      PASSED** (the leg reads the file live: `PASS: run/ is a stage — none of
      docs/picker/files/code, the stage stands`) · `npm run build` in `run/`
      exit 0, 8.9s, every module the globs name compiled · headless mount
      proof: the stage draws `data-rows="3"` and the drive progresses through
      the registry.
      NOT PROVEN: a completed drive in one headless pass — dynamic module
      loading does not advance the virtual clock, so the 39×4 mounts overrun
      the budget; the drive completes under a real clock and its full run is
      Q-emit-1, the owner's review, never a gate.
      **Addendum (agent Q, same session).** This unit was landed twice: a
      concurrent seat reduced `run/` in parallel (04:22-04:26) while this
      seat's kernel leg was landing — fifth recorded file-level overlap; the
      files on disk are the concurrent seat's, and the gate text above was
      re-watched against them (`verify_emit.sh` exit 0, ALL GATES PASSED,
      twice). Two live-drive findings on the `data-mounts` instrument, from a
      CDP drive of the built page: (1) **`cargo`, `clock`, `feed` and `menu`
      mount with 0 spans in every frame** — a control-only page legitimately
      emits no span-seated text node, so "drew no row" reports valid mounts
      as failures; the metric must count stage children (or the frame's own
      element) rather than spans. (2) Under a real clock the sweep ran
      ~0.6s per mount and stalled past `menu` in three of four runs with no
      console exception; a full-drive gate needs the canvas sentinel-and-kill
      pattern with `data-mounts` as the sentinel, not `--dump-dom` or a
      virtual budget.
      **Kernel repair en route (shared with 4.4):** `Emit.fragment`'s descent
      failed to compile under the 4.4 seat's rewrite — `find()` was handed a
      `ChildEntry` where a `Node` was typed; the entry is wrapped as
      `{k, id, style, role}` at the call site, matching the seat's design.
      `tests.TestEmit` 126/0, `TestShell` 14045/0 after the fix; the settled
      signature and its throw-on-missing semantics untouched.
- [ ] 4.6 Final: root `verify.sh` once, at the end.
      Gate: exit 0 — **the only root run of this change** (CLAUDE.md)

## Parked to a sitting (D69)

- **DEVICE** — `GOLEM_KEY=$CEREBRAS_API_KEY kernel/golem/sweep.sh` re-records
  the 16-ask tape through the roled prompt. One paid call per ask plus repair
  rounds, 25s apart. The run exits non-zero if any accepted document names no
  part, so the sweep is self-judging: green means the nine words landed and
  `tests.TestTape` replays roled documents offline from then on.
- **REVIEW** — the one list, the density at depth, and the emitted page's look
  are the user's eyes on a served surface. No self-grading (D93).
- **DECIDE** — a sixth `frame` row (Angular was named in direction 2026-08-01)
  is a registry decision, not a task. It is not opened by this change: a row
  added beside the machinery that wanted it is the failure D108 names.
