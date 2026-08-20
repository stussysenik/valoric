# Proposal: anim (keyframes, easing, springs)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`,
> `motion-clock`), `workspace` (the Motion page and the Timeline). Proposal +
> spec + tasks; no code until the user approves.

## Why

`motion-clock` shipped time as a value and recorded what it is not:

> Keyframes, easing, springs, and any authoring of motion over time. That
> vocabulary is gated on the queued motion scholar pass (motion.dev/GSAP typed
> easing) and no spec may cite it until distilled. ... Scrubbing, looping,
> playback rate, or a transport beyond start/stop.

The scholar pass is now satisfied — `reference/gsap` and `reference/motionone`
are pinned (the GSAP tween/timeline model and motion.dev's stateless spring are
the two reference implementations), and factory priority 3 is the animation
system. Three surfaces are affected:

- **`Play`** runs the clock, but a clock feeding a slot only ever shows the raw
  millisecond count. There is no way to say "this value eases from 0 to 100",
  so every animation is a straight count-up.
- **The Timeline** draws one row per motion-carrying node but the ruler is a
  passive read of the clock — you cannot scrub.
- **The inspector** shows no motion properties, because none exist.

D44: a Timeline that shows time but cannot act on it is the facade case.

## The finding: motion is a function of the clock, and the seam already exists

Checked in the code before proposing:

- `Eval.run` binds every clock edge in exactly one line —
  `rt.slots.set(seat(e.dst, e.slot), lam(e.fn, rt.cells.get(id)))`. Replacing the
  raw clock value with `Anim.sample(anim, clockMs)` at that one line is the
  entire eval change. No new entry point, no new dependency edge.
- `Project.moves/tracks/ruler` already list every node an edge sources from the
  clock. An animated edge sources from the clock, so it already shows in the
  Timeline and the inspector — no second list, no new node kind.
- `motion-clock`'s determinism law (`state = fold(ledger)`, deltas supplied by
  the caller, byte-identical across interp/js/cpp) holds unchanged, because a
  spring here is a *function of progress* (motion.dev's model), not a per-frame
  physics step. Sampling is pure, so replay is deterministic.

What is genuinely missing is one fact an edge cannot currently state: **how the
property moves between keyframes.** Everything else follows from cells, edges
and the clock the algebra already has.

So the change is: `EdgeData` gains one optional `anim`, `Anim.sample` is the
single pure function that maps clock-ms to a property value, the Timeline's
ruler becomes a scrubber, and `Ease` is a closed, total algebra.

## What Changes

- **`EdgeData.anim: Null<Anim>`** — optional, so every existing document
  round-trips byte-identically and the goldens do not regenerate. Valid only on
  clock-sourced edges.
- **`Anim` = ordered keyframes** `{t, v, ease}` sampled by `Anim.sample(anim,
  ms)`: hold the ends, otherwise eased integer lerp by the lower keyframe's
  easing; springs overshoot and are not clamped.
- **`Ease` is a closed enum** — `ELinear`, `EaseIn`, `EaseOut`, `EaseInOut`,
  `ESpring(stiffness, damping)`. `Ease.apply` is pure and total; the spring is
  the damped-harmonic closed form (settled to 1.0 at p=1.0), which is what makes
  it stateless and replayable.
- **One sampling branch in `Eval.run`** — animated clock edges feed the sampled
  value to the λ; plain clock edges are unchanged.
- **The Timeline ruler is a scrubber** — drag or arrow-key nudges write the
  clock cell through the existing pulse seam (coalesced like `Play`), so a
  person can scrub the animation back and forth.

## What This Change Does Not Do

Each is a named later thing; this change refuses rather than approximates it:

- **Animated geometry** (position/size/rotation/opacity). The slot model
  animates the string a node shows; driving the canvas transform from the clock
  needs a motion property on nodes and a per-frame canvas read — the lift
  `motion-clock` deferred. v0 animates text/label content (a counter that eases,
  text that morphs). Named in the spec's Bounds.
- **Keyframe authoring in the UI.** v0 authoring is golem/import; inspector
  authoring is the next change.
- **Looping, playback rate, or a transport beyond start/stop.**
- **Per-frame physics integration.** A spring is a function of progress, not a
  velocity accumulator — chosen specifically so replay stays deterministic.

## Capabilities

- `anim` — keyframes, easing, springs, and a scrubbable Timeline (delta spec
  in `specs/anim/`).

## Dependencies and blast radius

- **kernel** — one optional field on `EdgeData`, one key in `Ser`/`Parse`, one
  gate-2 check, one branch in `Eval.run`, one new module `Anim.hx`. Additive:
  absent field ⇒ current bytes, so all clock goldens are byte-identical after
  the change.
- **workspace** — the Timeline ruler becomes a scrubber; no new page, no new
  dock. The Motion page's existing rows already list animated nodes.
- **ledger** — nothing. Scrubbing writes ordinary clock-cell writes through the
  ordinary pulse path and coalesces by the ordinary rules.

## Open questions for the user

1. **Scope of v0 — content vs. geometry.** This proposal animates slot content
   (text/label) and names animated geometry as the next lift. That keeps the
   change additive to the slot model. Recommend content-v0, geometry-next. (0.85)
2. **Spring as function-of-progress vs. per-frame physics.** Modelling the
   spring as a damped-harmonic function of normalized progress (motion.dev) is
   what makes it stateless and replay-deterministic; a per-frame accumulator would
   break the determinism law. Recommend the function-of-progress model. (0.9)
