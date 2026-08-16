# lab/corpus/ — the corpus of creations

> Every generation and every conversation reveal is journaled here with its
> reward: gate result, named refusals, and the user's verdict.

## OWNS

- Creation records — generated documents with metadata
- Refusal records — named refusals (rule + path)
- Verdict records — user verdicts on generated output
- Reward signals — gate results, acceptance/rejection

## REFUSES

- Shipping to clients — the corpus is for learning, not product
- Unnamed refusals (a refusal without a rule name is a defect)

## INTERFACE

Exposes:
- `recordCreation(document)` — journal a generation
- `recordRefusal(rule, path)` — journal a refusal
- `queryVerdicts()` — read user verdicts

Consumes: all packages (the corpus observes everything)

## DONE-LIST

- [ ] Creation journal schema
- [ ] Refusal journal schema
- [ ] Verdict journal schema
- [ ] Query API
- [ ] Trend reporting (acceptance rate, refusal classes)

## LANGUAGE

TypeScript.
