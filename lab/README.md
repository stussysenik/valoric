# lab/ — the factory, the gates, the proof

> Generates product, proves specs, never ships to clients. The "Bell Labs."

## OWNS

- **factory/** — generation pipeline (brief → IR → projection)
- **gates/** — gate scripts (the mechanical half)
- **corpus/** — corpus of creations (the replay buffer)
- **lean4/** — Lean4 IR spec + convergence theorem
- **emitters/** — emitter factory (web, iOS, future targets)

## REFUSES

- Shipping to clients — lab produces code, it is not the product
- GUI code (lab is a producer, not a consumer of the GUI)

## INTERFACE

Exposes:
- `@valoric/factory` — generation pipeline
- `@valoric/gates` — gate runner
- `@valoric/corpus` — corpus queries

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/ledger` — the event log
- `@valoric/fold` — the fold function
- `@valoric/ops` — the operation vocabulary

## DONE-LIST

- [ ] factory/ — generation pipeline
- [ ] gates/ — gate scripts
- [ ] corpus/ — corpus of creations
- [ ] lean4/ — IR spec + convergence proof
- [ ] emitters/ — multi-target emitter factory
- [ ] Barrier gate passing

## LANGUAGE

TypeScript + Lean4.
