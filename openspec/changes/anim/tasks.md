# Tasks: anim

> **Language: Haxe (D1 agreed).** Depends on: `kernel` (`ir-core`,
> `motion-clock`), `workspace`. Implementation in a fresh student session —
> never this one.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/anim/NOTES.md` and stop that task — never improvise around
it.

- [ ] 1. `kernel/ir/Anim.hx` — the data and the curves. `Ease` enum (`ELinear`,
      `EaseIn`, `EaseOut`, `EaseInOut`, `ESpring(stiffness, damping)`);
      `Ease.apply(e, p)` pure and total (the spring is the damped harmonic
      closed form, settled to `1.0` at `p == 1.0`); `Anim.sample(anim, ms)`
      returning `VInt` by the rules in the spec (hold-ends, eased integer
      lerp, no clamp). Unit: `Ease.apply` round-trips every easing; the spring
      overshoots mid-flight and settles to `1.0`; `sample` holds the first and
      last value and is not `50` at the linear midpoint of a non-linear ease.

- [ ] 2. `kernel/ir/Ir.hx` — `EdgeData.anim: Null<Anim>` (absent by default, so
      the additive-only law holds). `Anim` holds `keys: Array<{t, v, ease}>`.

- [ ] 3. `kernel/ir/Ser.hx` + `kernel/ir/Parse.hx` — the optional `anim` key on
      an edge, emitted iff present and accepted in the closed key set; `Ease`
      serializes to its constructor form and parses back. Test: a document with
      an `anim` round-trips byte-identically on `--interp`, `--js`, `--cpp`;
      `counter.json`, `kitchen.json` and the parity golden re-serialize with no
      `anim` key.

- [ ] 4. Gate 2 — refuse an `anim` on a non-clock edge, an `anim` with <2 keys,
      keys not strictly increasing, a non-`VInt` keyframe value, and a λ that
      does not accept `TInt`. Test: each refusal by path.

- [ ] 5. `kernel/eval/Eval.hx` — the sampling branch in `run`: when an edge
      sources the clock and carries an `anim`, feed `Anim.sample(anim,
      clockMs)` to the λ instead of the raw clock value. Test: the slot shows
      the sampled value (`"50"` at clock `500` for a `0->100/0->1000` linear
      ease), a plain clock edge is unchanged.

- [x] 6. `ui/Project.hx` + `ui/Shell.hx` — the scrubber. The Timeline ruler
      accepts a pointer drag (and arrow-key nudge) that writes the clock cell to
      the time under the cursor through the existing pulse seam; the ruler
      spans the max keyframe time (motion step when no `anim`). Test: a
      `ui.tests.TestAnim` (or a `scrub` leg in `TestClock`) drives the pointer
      handler and asserts the clock cell and the animated slot move together;
      scrub-then-play is three-target replay-deterministic.

- [x] 7. Gate — extend `ui/verify_canvas.sh` with an `anim` section: byte-
      identity of the clock goldens (no `anim` key), the five gate-2 refusals,
      the sampled-value leg, the spring-overshoot leg, the scrub leg, and the
      three-target replay of an animated document. Print the `NOT PROVEN:` line
      for animated geometry. Red/green: reverting task 5's sampling branch to
      the raw-clock behaviour must fail the sampled-value leg. Paste the full
      output into NOTES.md.
