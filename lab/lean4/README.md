# lab/lean4/ — the IR spec and convergence proof

> The IR's core — node kinds, edit events, validity, the fold — is stated as
> a Lean4 spec whose convergence theorem (fold independent of projection
> order) is proved and checked by the `lean` compiler.

## OWNS

- Lean4 IR specification — node kinds, events, validity rules
- Convergence theorem — `fold` is independent of projection order
- Proof checking — the `lean` compiler is the gate

## REFUSES

- Implementation code (this is specification only)
- Code that is not machine-checked by `lean`

## INTERFACE

Exposes:
- `Ir.lean` — the IR specification
- `Convergence.lean` — the convergence theorem and proof

Consumes: nothing external

## DONE-LIST

- [ ] Lean4 IR spec (node kinds, events, validity)
- [ ] Convergence theorem statement
- [ ] Convergence proof
- [ ] `lean` compiler check (CI gate)
- [ ] Extraction to Rust (if applicable)

## LANGUAGE

Lean4.
