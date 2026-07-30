# tandem — 2026-07-30

| Agent | Subsystem | Task | Contract | Gate |
|-------|-----------|------|----------|------|
| **A** | ui/ | place task 3 ✓ → clock task 4 (Play advances clock cell) | St.cam array (locked, satisfied) | ui/verify_canvas.sh |
| **B** | kernel/ | expr task 5 — gate 2 (exprTy, from-type, cycle check) | Ir types, Parse.exprTy (locked, satisfied by tasks 1-4) | bash tests/run_expr.sh |
| **C** | sync/ | ship task 7 — Client.hx (push/clone) | Valoricd.handle + Http.Req (locked, satisfied by tasks 1-6) | sync/verify_ship.sh |

**Contracts**: shared interfaces. A publishes Cam shape; B publishes Ir type additions; C publishes no new types (sync/ reads kernel, never writes to it). Locked means the interface is written and accepted. Satisfied means the implementation passes its narrow gate.

**Exclusions**: place + graft cannot run together (both edit ui/Shell.hx). graft is deferred until place lands.

**Next integration gate**: ui/verify_canvas.sh (A holds the surface).
