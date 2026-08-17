# Self-Verifying Render Pipeline

## Why

The renderer produces a white screen on localhost and nobody knows why. The gap between "what the code's state says should render" and "what's actually painted" is where silent bugs live. Current debugging is manual eyeballing — slow, unreliable, ungated. A renderer that cannot prove itself correct is an unfinished renderer (D106, instrument-first).

This change makes the renderer self-verifying: after every paint in dev mode, it checks that the rendered output matches the kernel IR state. Silent failures become loud, located, and instant.

## What Changes

- New `verify/` directory: the self-verifying pipeline in Haxe
- `Verify.hx` (~120 LOC): three checks (non-empty, node count, region match) run post-paint
- `Overlay.hx` (~40 LOC): on failure, paints expected wireframe over actual canvas
- `sanity.hx` (~15 LOC): entry-point diagnostic for the white-screen failure today
- Renderer instrumented: `Verify.paint(canvas, ir, renderFn)` wraps every frame in dev
- Kernel IR is the contract: no duplicate spec, the IR nodes ARE the expected render

## Capabilities

1. White screen detected in <1ms (single pixel readback)
2. Missing elements reported with expected id + bounds
3. Wrong-position elements flagged with expected vs actual region
4. Debug overlay shows expected wireframe over actual canvas (visual diff)
5. Production cost: zero (checks compile out behind `#if dev`)
6. All checks derive from kernel IR — no separate contract to maintain

## Non-Goals

- No visual regression screenshot diffing (brittle, slow)
- No unit tests for render functions (wrong layer — this is runtime verification)
- No import of external verify libraries (re-derived in Haxe, D1)
- No DOM-based verification (canvas target only; DOM renderer not yet built)

## Decision Dependencies

- D106: instrument-first — the instrument that makes a subsystem observable is part of that subsystem. The verifier IS the renderer's instrument.
- D105: totality of preview — every intermediate state compiles AND renders a frame. Verify proves the render matched.
- D44: displayed = ready — a white screen is the violation of this law made visible.
- D45: one statechart — verify failure is a state in the renderer's state machine, not an exception.
- D1: never import — verify is re-derived in Haxe, no npm dependency.
