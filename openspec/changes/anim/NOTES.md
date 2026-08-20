# anim — notes

## Parked adjacent directions (NOT this change)

Captured 2026-08-15 from direction given during the anim student session.
None of these are part of the approved `anim` spec (keyframes / easing / springs
on the clock edge + Timeline scrubber). They are recorded so a future teacher
session can pick them up without re-deriving them; they MUST NOT be implemented
in this change.

### 1. NURBS for HCI / GUI — nonlinear interpolation, "detailness"

The ask: geeks-out on the *invention thinking* behind NURBS as a model for GUI
motion and interaction detail, not just "a curve."

The substance: a NURBS curve is a piecewise-rational polynomial defined by
control points, a knot vector, and per-point weights. The property that matters
for HCI is **local control + continuity** — moving one control point reshapes
only the neighbourhood the knot vector leaves it influence over (unlike a
single high-degree Bézier, where every point drags the whole curve), while the
degree sets the continuity (C² for cubic) the eye reads as "smooth." For GUI
motion-easing this is exactly the gap the current `Ease` enum leaves open: right
now easing is a *fixed* function (linear / quad-in / spring) chosen per
keyframe. A NURBS-eased segment would let a designer *draw* the velocity curve
and get local, continuous, editable timing back — the thing After Effects'
graph editor and Figma's custom-bezier actually are, generalised. The "detail"
the direction names is that local-control property: fine adjustment at one
instant without wrecking the rest of the motion.

**Why it's parked:** the current `anim` deliberately ships the *smallest*
timing algebra (5 easings, one spring) so the clock→slot sampling seam is
proven deterministic across three targets first. Swapping the easing primitive
from an enum to a NURBS curve is a lift to the *data model* (`Key.ease` would
carry control points, not a constructor) and belongs in its own change — after
the scrubber and the three-target replay leg land, so the determinism harness
already exists to prove a NURBS sampler byte-replays.

### 2. three.js + Blender MCP as a web target

The ask: bring a three.js + Blender MCP path to the web as a target "quite
soon."

The substance: the IR already compiles to multiple targets (the DaVinci-Resolve
ambition in VALORIC.mdx — "Figma + Framer + Rive + Origami in one tool"). A
three.js target would render IR nodes as a WebGL scene; a Blender MCP target
would author/round-trip geometry. This is the "web + 3D" row of
`Target.registry()`, i.e. a *new compiler backend*, not a UI feature.

**Why it's parked:** `Target.registry()` is the mechanism, and adding a row
means the IR has to describe 3D scene structure (transform hierarchy, materials,
camera) it does not yet carry. That is a kernel-lift preceded by a Scholar pass
on three.js's scene graph and Blender's MCP surface. Recording it here so the
"web target" thread is traceable to a product direction without derailing the
timing-algebra change that is actually approved.

## Session log

- 2026-08-15: kernel-side anim (tasks 1–5) landed and verified — TestAnim 14/14,
  TestAnimSmoke 15/15, interp≡cpp≡js determinism on the spring overshoot. Now on
  task 6 (Timeline scrubber).
- 2026-08-15: task 6 (Timeline scrubber) landed — `Project.span`, `Shell.scrubTo`,
  ruler wired into `drag()`, TestClock scrub leg 121/0, scrub-then-play trace
  byte-identical across interp/js/cpp (`50 52 53 55 56 60 61 63 68 70 71 72
  74`). Task 7 (gate) in progress.
- 2026-08-15: task 7 (gate) landed. `ui/verify_canvas.sh` extended with an `anim`
  section + an animated-geometry `NOT PROVEN` line. Full section output:

```
--- anim: golden byte-identity, refusals, sampled value, spring overshoot ---
14 passed, 0 failed        (TestAnim: goldens, 5 gate-2 refusals, sampled-value, spring)
15 passed, 0 failed        (TestAnimSmoke: every Ease pure/total, spring curve)
PASS: anim kernel (goldens, refusals, sampled value, spring overshoot)
PASS: anim easing curves

--- anim: sampled value is the anim, not the raw clock (falsified) ---
FAIL: animated slot shows sampled value 50 at clock 500, got 500
13 passed, 1 failed        (reverting the sampling branch fails the sampled-value leg)
PASS: raw-clock revert is rejected, naming the sampled value

--- anim: three-target replay of an animated document ---
PASS: cpp is byte-identical to interp over the animated replay
PASS: js is byte-identical to cpp (animated replay)

--- interp replay output ---
--- anim replay: linear 0->100/0->1000 ---
0 2 3 5 7 10 11 13 18 20 21 22 24
--- anim replay: spring(180,12) 0->100/0->1000 ---
0 2 8 17 28 53 65 77 105 111 115 117 119

NOT PROVEN: animated geometry — this change animates the clock-to-slot value
            (text); position, size, rotation and opacity animation on nodes is
            not built.
```

  The red/green leg proves the sampled-value assertion is load-bearing: deading
  the `if (e.anim != null)` branch in `Eval.hx` makes the slot read the raw
  clock ("500") instead of the sampled value ("50"), and the test fails naming
  exactly that. Three-target replay is byte-identical (linear + spring traces
  above); the spring trace peaks at 119 (>100) confirming the overshoot samples
  deterministically. All seven tasks of the `anim` change are now complete.
