# lab/factory/ — the generation pipeline

> brief → IR → projection → target. The factory synthesizes documents from
> briefs, proves them against the IR, and emits to targets.

## OWNS

- Brief parsing — natural language → structured intent
- IR generation — intent → IR document
- Projection — IR → target surface (point/wire/motion)
- Target emission — surface → runnable code

## REFUSES

- Shipping to clients — the factory produces code, it is not the product
- GUI code

## INTERFACE

Exposes:
- `generate(brief)` — generate a document from a brief
- `prove(document)` — verify the document against the IR spec

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/ops` — the operation vocabulary

## DONE-LIST

- [ ] Brief parser
- [ ] IR generator
- [ ] Projection to point/wire/motion
- [ ] Target emission
- [ ] Generation gates (grammar-valid, component count, deterministic)

## LANGUAGE

TypeScript.
