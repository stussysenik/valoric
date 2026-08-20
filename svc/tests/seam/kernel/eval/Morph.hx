package kernel.eval;

// Poison module: the seam names Eval.renderPage and nothing else in kernel.eval.
// A sync module reaching for kernel.eval.Morph resolves here and fails to compile.
private class Sealed {}
