# Tasks: palette

> **Language: Haxe (D1 agreed).** Depends on: `kernel`, `typed-scale`.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/palette/NOTES.md` and stop that task — never improvise.

- [x] 1. `kernel/scale/Scale.hx` — the six tone enums and the `Paint` sum;
      `Style.bg`/`Style.fg` become `Option<Paint>`. Every existing `ColorRole`
      site compiles by wrapping in `PRole`. Test: the compiler refuses a tone
      its hue does not define (negative-compile fixture, like `NegColor`).
- [x] 2. `kernel/scale/Scale.hx` — `cssOf` emits `var(--<ramp-key>)` per paint;
      the ramp-key table is the single source for both emission and wire form.
      Test: every constructible paint emits a name `ds/valoric.css` defines,
      and every colour property the css defines is reachable from a paint —
      zero unmatched in either direction.
- [x] 3. `kernel/ir/Parse.hx` + `Ser.hx` — the closed colour-word set; refusal
      path-qualified at the node's `style.bg` / `style.fg`. Test: `blue-35`
      refused naming the word, a toned document round-trips byte-identically on
      `--interp`/`--js`/`--cpp`, and `counter.json`/`kitchen.json`/the parity
      golden re-serialize to their committed bytes.
- [x] 4. `ds/verify_ds.sh` — the tone tables agree with `ds/tokens.json` key for
      key, so adding a ramp key to the design system without widening the enum
      (or the reverse) fails the face gate.
- [x] 5. `ui/verify_canvas.sh` — the chrome-neutrality grep: `ui/` source names
      no non-`PRole` paint. Red/green: painting one chrome panel `PBlue(T40)`
      must fail the gate. Leg landed beside the token-law block, re-derived from
      `ds/lint.sh` leg (d); red proof planted `PBlue(Bl40)` in a scratch copy and
      watched the leg name the file and line, green proof watched it pass with
      only a comment naming the tone. Both outputs in NOTES.md.
- [x] 6. A colourful demo document in `kernel/corpus/` exercising the ramps
      across the existing five node kinds, with its own golden. This is the
      artefact the change exists for — it is what a person looks at to judge
      whether a creation reads as an app.
- [ ] 7. **Gate.** Re-run root `verify.sh`; paste output into NOTES.md with the
      `NOT PROVEN:` line for visual judgment, which stays the user's live review.
