# Boundary Spec v1.0

Machine-checked barrier contract. The barrier gate (scripts/check-boundaries.sh)
reads this file and fails CI on any out-of-bounds import. The rule and the gate
can never drift — both reference this table.

Format: PACKAGE | MAY_IMPORT (comma-separated) | MAY_BE_IMPORTED_BY (comma-separated)
A package MAY_IMPORT itself and anything to its left in the dependency chain.
gui/ may import kernel/ and gui/ (and sub-packages gui/point, gui/wire, etc.)
seam/ may import kernel/, gui/, and seam/
lab/ may import anything except research/
research/ may only import research/ — nothing production may import research/

kernel | kernel | gui,seam,lab
gui | kernel,gui | seam
seam | kernel,gui,seam | lab
lab | kernel,gui,seam,lab |
research | research |

Sub-package rules (inherit parent boundaries):
  gui/point  inherits gui
  gui/wire   inherits gui
  gui/motion inherits gui
  gui/command inherits gui
  gui/ds     inherits gui
  lab/factory inherits lab
  lab/gates  inherits lab
  lab/corpus inherits lab
  lab/lean4  inherits lab
  lab/emitters inherits lab
