package kernel.eval;

// The façade the ship spec names: the one pure kernel seam a served creation is
// rendered through. Placed ahead of kernel/ on the classpath, so `sync` compiles
// against this Eval and against the real ledger, canonical, events and ops —
// which the wire records legitimately carry. Any other member of kernel.eval, or
// any type in kernel.ir, resolves to a poison module beside this one and fails
// to compile.
//
// The signature is copied from kernel/eval/Eval.hx and must track it: a seam
// that drifts here would let the check pass over a call the kernel refuses.
class Eval {
  public static function renderPage(stateBytes: String, ?tokens: String, ?theme: String,
                                    ?langJson: String, ?creation: String, ?screen: String,
                                    runtime: Bool = false): String {
    return "";
  }
}
