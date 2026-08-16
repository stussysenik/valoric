# gui/point/ — the Point verb (Figma-class)

> Visual placement, layout, style. What a stranger sees first.

## OWNS

- Canvas rendering engine — paints the document to a 2D surface
- Property inspectors — what you point at, you can edit
- Palette tools — color, type, spacing selection
- Layout manipulation — drag, resize, align, distribute

## REFUSES

- Behavior wiring (belongs to wire/)
- Animation timing (belongs to motion/)
- Direct kernel internals
- Adapters

## INTERFACE

Exposes:
- `PointSurface` — the canvas surface API
- `InspectorPanel` — property inspection API
- `PaletteTool` — design tool API

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/ds` — design tokens
- `@valoric/command` — command registry

## DONE-LIST

- [ ] Canvas render from IR
- [ ] Inspector panels per node kind
- [ ] Drag/resize/align tools
- [ ] Style editing (color, type, spacing)
- [ ] Selection model

## LANGUAGE

Haxe.
