# Tasks: justify

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: nothing. Every task is
> kernel-side except task 7, which adds registry entries that the inspector
> reads without any `ui/` edit.

MATLAB law: one step → compile → run its test → inspect the state → next. Never
commit or stage in an attended session. If the spec is ambiguous, write the
question to `openspec/changes/justify/NOTES.md` and stop that task — never
improvise around it.

**Do not run root `verify.sh` mid-change.** `kernel/verify_ircore.sh` is the gate
for tasks 1–8; the root gate runs once, at task 9.

**The additive law is this change's hard constraint.** `parity.txt` may only
grow, and every committed golden under `kernel/tests/golden/emit/` must stay
byte-identical until task 8 adds new ones. If a golden changes, stop — the
`text` override has been implemented as a split instead of an override, which is
the one mistake this design exists to avoid.

- [ ] 1. `kernel/scale/Scale.hx` — the types. `enum Justify { JuStart; JuCenter;
      JuEnd; JuBetween; }`, the `justifies` array, `justifyName`/`readJustify`
      following `alignName`/`readAlign` verbatim. Three fields on `Style`:
      `justify: Option<Justify> = None`, `grow: Bool = false`,
      `text: Option<Align> = None`.
      Test: `haxe --class-path kernel --main tests.TestIr --interp` still 0;
      `readJustify` round-trips every member and returns `null` for a word
      outside the domain.

- [ ] 2. `kernel/scale/Scale.hx` — the emission, inside `paint`. `justify` →
      `justify-content:<flex-start|center|flex-end|space-between>`; `grow` when
      true → `flex-grow:1;min-width:0;min-height:0`; `text` → `text-align:<name>`
      pushed **after** the existing `align` emission so cascade order makes it
      win. The existing `align` branch is not touched.
      Test: a hand-built `Style` with all three set produces the three
      declarations in that order; a `Style` with none set produces the exact
      string it produced before this task — capture it before editing and diff.

- [ ] 3. `kernel/ir/Parse.hx` — reading. Three keys beside `case "align":` at
      `:875`. `justify` refuses on `NText`, `NButton`, `NInput`, `NImg`, `NGrid`
      and `NScreen` through the existing `g2` path, the grid message reading
      `a grid's columns are equal; justify belongs to stacks`. `grow` is legal on
      every kind. `text` is legal wherever `align` is.
      Test (red first): a document with `justify` on a grid refuses naming the
      path; the same document with the node changed to a stack is accepted.
      Watch the refusal print before writing the accept case.

- [ ] 4. `kernel/ir/Ser.hx` — writing, beside `:201`. `justify` and `text` written
      when `Some`; `grow` written **only when true**, so a document that sets it
      nowhere is byte-identical to the same document serialized before task 1.
      Test: round trip of a document setting all three is byte-identical across
      two serializations; the whole corpus serializes to bytes identical to
      `git stash`-free `HEAD` output.

- [ ] 5. `kernel/ir/Lisp.hx` — the forms, beside `:130`. `(justify between)`,
      `(grow on)`, `(text start)` in both directions.
      Test: every corpus document survives `Lisp` out-and-back byte-identically;
      a hand-written form with all three parses to the expected `Style`.

- [ ] 6. `kernel/ir/Ir.hx:1098` and `kernel/tests/TestEmit.hx:180` — the two
      `Style` copy sites carry the three new fields. `kernel/tests/Gen.hx:124` —
      the three fields set in random generation at `align`'s frequency.
      Test: the seeded-sequence gate over the IR still passes; a generated
      document that sets all three survives `Parse → Ser → Parse`. Grep proves
      exactly two copy sites exist — a third is a defect.

- [ ] 7. `kernel/scale/Scale.hx` — three `rows` entries (`Justify`, `Grow`,
      `Text`) in the shape the neighbours use, `set` returning `null` on an
      unreadable word. **No file under `ui/` is edited.** If a row does not reach
      the inspector, find the second reader of the registry and fix that.
      Test: `haxe -cp ui -cp kernel --main ui.tests.TestShell --interp` — the
      three rows are present for a selected stack, `Justify` offers exactly the
      five words, and choosing `between` appends one op reversed by one undo.

- [ ] 8. `kernel/corpus/sect/nav.json` — the archetype, with its provenance line
      (public convention only, D109): a horizontal stack, `justify: between`,
      `align: center`, a wordmark carrying `text: start`, and a nested stack of
      links. `kernel/corpus/sect/foot.json` — the body child gains `grow: true`.
      New goldens generated for both across all six targets; `parity.txt` grows
      and loses nothing.
      Test: both archetypes parse with no refusal and emit to six targets; the
      nav's HTML contains `justify-content:space-between` and `align-items:center`;
      `js == cpp` for both.

- [ ] 9. `kernel/verify_ircore.sh` — the legs, then land it. Assert: `justify`
      refused on a grid naming the path; `grow` inert-but-accepted outside a
      stack; a `grow`-free document serializing byte-identically to `HEAD`; the
      `text` override appearing after `align` in the emitted string; the six-target
      `js == cpp` on `sect/nav.json`. Each leg watched **red first** by deleting
      the line it proves.
      Then: paste the full gate output into `NOTES.md`, check these boxes, update
      `tasks/state.json`, append one `tasks/session.log` line carrying
      `tokens=<n> attempts=<n> units=<n>`. Run root `verify.sh` **once** and hand
      the served URL to the owner.

- [ ] 10. **USER GATE — live review.** The owner builds a navigation in the
      editor: select a row, set `Justify` to `between`, set `Align` to `center`,
      set the wordmark's `Text` to `start`, and publish. The judgment is whether
      composing a nav is now a matter of three inspector rows rather than
      impossible. Record the verdict and any veto in `NOTES.md`; the change is
      not implementation-complete without it.
