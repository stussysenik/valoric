# gui/ds/ — the design system

> Tokens are law. Every surface paints UI = f(theme, document). A hex literal,
> a px literal, or a color outside this set is a defect.

## OWNS

- Token definition — the closed token set (12 colors, 6 type sizes, 9 spacing, 5 radii, 5 motion)
- Token emit — compile tokens to CSS custom properties, JS objects, Haxe constants
- Token lint — enforce token-only usage, refuse literals
- Mode system — dark/light theme switching

## REFUSES

- Component logic (tokens are data, not behavior)
- Direct kernel internals (tokens are independent of the document model)

## INTERFACE

Exposes:
- `tokens.json` — the canonical token set
- `emitTokens()` — compile to target format
- `lintTokens()` — enforce token-only usage

Consumes: nothing external.

## DONE-LIST

- [ ] Token set (colors, type, spacing, radii, motion)
- [ ] CSS custom property emit
- [ ] JS object emit
- [ ] Haxe constant emit
- [ ] Token lint (refuse literals)
- [ ] Dark/light mode system

## LANGUAGE

Haxe (emit targets: CSS, JS, JSON).
