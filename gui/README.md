# gui/ — the three verbs

> Point · Wire · Motion — three projections, one document. The surface the person operates.

## OWNS

- **point/** — Figma-class visual placement, layout, style
- **wire/** — Origami-class behavior, data flow, intent
- **motion/** — GSAP-class timing, transitions, interpolation
- **command/** — the universal Cmd+K command palette doorway
- **ds/** — design system tokens (consumed by all three verbs)

## REFUSES

- Direct kernel internals (consumes kernel ONLY through `@valoric/ir` types)
- Adapters, providers, I/O
- Persistence logic
- Any second definition of the document model

## INTERFACE

Exposes:
- `@valoric/point` — placement API (consumed by seam/web)
- `@valoric/wire` — binding API (consumed by seam/web)
- `@valoric/motion` — animation API (consumed by seam/web)
- `@valoric/command` — command registry (consumed by seam/cli)
- `@valoric/ds` — design tokens (consumed by seam/web)

Consumes:
- `@valoric/ir` — the IR types (read-only, never redefines)

## DONE-LIST

- [ ] point/ — canvas rendering, inspectors, palette
- [ ] wire/ — node graph, bindings, command registry
- [ ] motion/ — timeline, tween engine, easing
- [ ] command/ — Cmd+K palette
- [ ] ds/ — token emit, lint
- [ ] Barrier gate passing (no out-of-bounds imports)
- [ ] Hot reload across all three verbs

## LANGUAGE

Haxe.
