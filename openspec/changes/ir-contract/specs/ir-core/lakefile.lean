import Lake
open Lake DSL

package ir_core where
  -- The IR contract spec. `lake build IrCore` exiting 0 is the gate: a
  -- failing proof is a failing build. (Lake 5.0.0 does not support
  -- defaultTargets, so the target is named explicitly.)

lean_lib IrCore where
  -- The IR core: types, fold, validity, convergence theorem.
