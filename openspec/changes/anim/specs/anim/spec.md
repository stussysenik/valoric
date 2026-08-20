# Spec: anim (keyframes, easing, springs)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `kernel` (`ir-core`,
> `motion-clock`), `workspace` (`workspace-shell`, the Motion page and the
> Timeline).

Time is already a value the document names (`motion-clock`). What is missing is
a value that *describes motion over time*: a function from the clock to a
property value. This change adds that function — keyframes, easing, and springs
— as data on the clock edge, samples it in the single place edges bind to slots,
and makes the Timeline scrubbable. The canvas still renders slot values, so v0
animates the string a text/label node shows (a counter that eases, text that
morphs between keyframes). Animated *geometry* is the next lift and is named in
Bounds.

Module layout: `kernel/ir/Anim.hx` (the data, the easing curves, the sampler),
`kernel/ir/Ir.hx` (one optional field on `EdgeData`), `kernel/ir/Ser.hx` /
`Parse.hx` (one optional key, one gate-2 check), `kernel/eval/Eval.hx` (one
sampling branch in `run`), `ui/Project.hx` (the scrub-channel the Timeline
reads), `ui/Shell.hx` (the scrubber).

## ADDED Requirements

### Requirement: An edge names its motion or has none
`EdgeData` SHALL carry `anim: Null<Anim>`. An edge with no `anim` binds its slot
exactly as it did before this change. `Anim` SHALL hold an ordered, non-empty
list of keyframes and is valid only when the edge sources the document's clock
cell — animation is a function of the document's time, so an `anim` on any other
edge is refused by gate 2.

#### Scenario: Existing documents are byte-identical
- **GIVEN** `counter.json`, `kitchen.json`, the parity golden, and every fixture
  that names a clock but no `anim`
- **WHEN** each is parsed and re-serialized after this change
- **THEN** the bytes are identical to the committed fixtures and no `anim` key
  appears

#### Scenario: An anim on a non-clock edge is refused
- **GIVEN** an edge whose `src` is a plain data cell and whose `anim` is set
- **THEN** gate 2 refuses with the edge's path and the document does not parse

#### Scenario: An anim with <2 keys or out-of-order keys is refused
- **GIVEN** an `anim` whose `keys` has one entry, or whose times are not strictly
  increasing
- **THEN** gate 2 refuses with the `anim` path and the document does not parse

### Requirement: An anim samples a value at a clock time
`Anim.sample(anim, ms)` SHALL return the value the animated property holds at
`ms`, as `VInt`: the keyframe value at or before `ms` when `ms` is at or past the
last keyframe, the first keyframe's value when `ms` is at or before the first, and
otherwise the interpolation between the surrounding keyframes by the lower
keyframe's easing. Interpolation is integer lerp; a spring or overshooting easing
MAY carry the value outside the two keyframes' range, which is correct spring
behaviour and is not clamped.

#### Scenario: Sampling before the first keyframe holds the first value
- **GIVEN** an `anim` whose first keyframe is at `t: 1000`
- **WHEN** sampled at `ms == 0`
- **THEN** the result equals the first keyframe's value

#### Scenario: Sampling interpolates by the lower keyframe's easing
- **GIVEN** an `anim` with keyframes `{t:0, v:0}` and `{t:1000, v:100}` and a
  non-linear easing on the first
- **WHEN** sampled at `ms == 500`
- **THEN** the result is not `50` (the linear midpoint) and equals the eased
  lerp applied at progress `0.5`

#### Scenario: A spring overshoots
- **GIVEN** an `anim` whose easing is `ESpring` and whose keyframes go `0 -> 100`
- **WHEN** sampled at the mid-progress where the spring peaks
- **THEN** the result is strictly greater than `100`

### Requirement: The animated value binds the slot
When an edge sources the clock and carries an `anim`, `Eval.run` SHALL feed
`Anim.sample(anim, clockMs)` to the edge's λ instead of the raw clock value, so
the slot shows the animated value. An edge with no `anim` binds the raw clock
value exactly as before. The λ's input type is `TInt` (clock cells are `TInt`),
so every keyframe value is `VInt` and gate 2 refuses any non-`VInt` keyframe
value or any λ that does not accept `TInt`.

#### Scenario: The slot shows the sampled value, not the raw clock
- **GIVEN** a document whose clock is at `500` and whose text node is animated
  `0 -> 100` over `0 -> 1000` with linear easing
- **WHEN** the frame is evaluated
- **THEN** the node's `SText` slot equals `"50"`, not `"500"`

#### Scenario: A non-animated clock edge is unchanged
- **GIVEN** a document with two clock edges, one with an `anim` and one without
- **WHEN** the clock advances
- **THEN** the animated edge's slot follows its keyframes and the plain edge's
  slot still shows the raw clock value

### Requirement: Easing and springs are a closed, total algebra
`Ease` SHALL be a closed enum: `ELinear`, `EaseIn`, `EaseOut`, `EaseInOut`,
`ESpring(stiffness: Float, damping: Float)`. `Ease.apply(e, p)` SHALL be a pure
function of normalized progress `p` in `[0,1]` returning the eased progress,
total over the enum, and deterministic — no wall clock, no accumulated velocity.
A spring is modelled as a damped harmonic oscillator sampled over normalized
progress (motion.dev's model), so it is stateless and replayable, not a
per-frame physics step.

#### Scenario: Every easing is deterministic
- **GIVEN** any `ease` and any `p`
- **WHEN** `Ease.apply` is called twice
- **THEN** the results are byte-identical

#### Scenario: A spring settles to the target
- **GIVEN** `ESpring` at `p == 1.0`
- **WHEN** `Ease.apply` is evaluated
- **THEN** the result equals `1.0` (settled, no residual oscillation)

### Requirement: The Timeline is scrubbable
The Timeline's ruler SHALL accept a pointer drag (and arrow-key nudge) that sets
the document's clock cell to the time under the cursor, so a person can scrub
back and forth through the animation. The ruler spans the animation's duration
(the maximum keyframe time of any `anim` in the document; the motion step when
none). Scrubbing writes the clock cell through the existing pulse seam and is
coalesced by the existing ledger rules, exactly like `Play`. The ruler's leading
mark continues to read the clock cell's value.

#### Scenario: Dragging the ruler scrubs the clock
- **GIVEN** a playing document whose animation runs `0 -> 2000`
- **WHEN** the pointer drags to the quarter point of the ruler
- **THEN** the clock cell reads approximately `500` and the animated slot shows
  the value keyframed at `500`

#### Scenario: Scrubbing leaves the animation deterministic
- **GIVEN** a document scrubbed to `750`, then played
- **WHEN** the same deltas are replayed from there
- **THEN** the sampled values match a fresh scrub to `750` followed by the same
  deltas, on `--interp`, `--js`, and `--cpp`

### Requirement: Animation is replay-deterministic across targets
Advancing an animated document through a recorded sequence of deltas SHALL yield
byte-identical canonical states on `--interp`, `--js`, and `--cpp`, because
sampling is a pure function of the clock and the clock advances by supplied
deltas. The determinism leg is asserted the same way `motion-clock`'s is.

#### Scenario: Three-target replay of an animation
- **GIVEN** a document with an `anim` and a recorded delta sequence
- **WHEN** replayed on the three targets
- **THEN** every sampled state is byte-identical across them

## Bounds

`NOT PROVEN:` animated *geometry* (position, size, rotation, opacity). The slot
model animates the string a node shows; driving the canvas's rendered transform
from the clock needs a motion property on nodes and a canvas that reads it per
frame — the lift the `motion-clock` spec deferred and this change deliberately
does not take. Named so it is a known bound, not a discovered one.

Out of scope by the proposal, and a gate failure if any appears: authoring
keyframes in the inspector (adding/editing keyframes via the UI — golem/import
is the v0 authoring path), looping, playback rate, a second clock, and
per-frame physics integration.
