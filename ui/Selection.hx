package ui;

import kernel.ir.Ir;

// Selection — the closed set of selection states.
enum Selection {
  SNone;
  SNode(id: String);
}
