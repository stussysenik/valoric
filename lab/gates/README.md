# lab/gates/ — the gate scripts

> A gate is a script that exits non-zero, not a sentence that says "done."

## OWNS

- Gate scripts — each exits non-zero on failure
- Gate runner — executes all gates, collects results
- Gate report — prints what was proven AND what was NOT PROVEN

## REFUSES

- Passing because a sentence exists (a defective gate)
- Certifying visual quality (the user's act)

## INTERFACE

Exposes:
- `runGates()` — execute all gates
- `report()` — print results with NOT PROVEN lines

Consumes: all packages (gates check the whole campus)

## DONE-LIST

- [ ] Gate runner script
- [ ] Barrier gate (boundary enforcement)
- [ ] Token gate (design system lint)
- [ ] IR grammar gate
- [ ] Convergence gate (replay invariant)
- [ ] Report format with NOT PROVEN lines

## LANGUAGE

TypeScript.
