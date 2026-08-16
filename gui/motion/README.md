# gui/motion/ — the Motion verb (GSAP-class)

> Timing, transitions, interpolation. What makes it feel alive.

## OWNS

- Animation timeline — scrub, play, pause, seek
- Tween engine — linear interpolation between states
- Easing functions — cubic-bezier, spring, custom curves
- Clock — the document's time source, a first-class cell in the IR

## REFUSES

- Visual rendering (belongs to point/)
- Behavior wiring (belongs to wire/)
- Direct kernel internals
- Adapters

## INTERFACE

Exposes:
- `MotionTimeline` — the timeline API
- `Tween` — tween creation and control
- `Easing` — easing function library

Consumes:
- `@valoric/ir` — the IR types (reads the clock cell)
- `@valoric/ops` — the operation vocabulary
- `@valoric/ds` — design tokens (motion durations)

## DONE-LIST

- [ ] Timeline scrubber
- [ ] Tween engine (linear interpolation)
- [ ] Easing library
- [ ] Clock integration with IR
- [ ] Motion curve editing

## LANGUAGE

Haxe.
