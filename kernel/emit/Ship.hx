package kernel.emit;

import kernel.emit.Target.Unit;

// Where a project is served from, as a registry row — the third parameter of an
// emit, orthogonal to the frame it is written in and the skin its declarations
// live in. A row answers the project a host can serve: the frame's units, the
// skin's stylesheets, and whatever the host itself requires beside them.
//
// Deployment is therefore emission. There is no build script to keep in sync
// with the emitter, because there is no second pipeline: publishing a creation
// is emitting it with a ship row selected.
interface Ship {
  // The registry key: one lexicon word, lowercase, and the row's own. No name
  // is listed here — an interface that spells its rows is a second registry,
  // and a host's name is a fact about that host, so it lives in its file.
  function name(): String;

  // The whole project, given the frame and the units the frame and skin
  // already answered.
  //
  // The seat answers the list rather than an appendix to it. A host's entry
  // document has to *load* the units beside it, and the frame whose unit is
  // itself a document answers a body — so the entry is a rewrite of a unit for
  // one frame and a new unit for the others. A row that could only append could
  // not link a stylesheet, which is the whole of what `static` does.
  function project(t: Target, us: Array<Unit>): Array<Unit>;
}
