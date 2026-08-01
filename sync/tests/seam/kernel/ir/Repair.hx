package kernel.ir;

// Poison module: no sync module may name kernel.ir. A reference resolves here
// and fails to compile, which is the requirement stated as a compile error.
private class Sealed {}
