# ui/ — the GUI face / product surface (canvas · editor · projection)

OWNS:
The Resolve-style face, the retained-canvas projection, the editor's pure
document-to-document moves, and the drawing algebra. `ui/Main.hx` (`open`,
`empty`, `KEY`, `UNTITLED` — entry; the document is the ledger's, opened through
the kernel's two gates), `ui/Shell.hx` (`PageKind`, the one state machine,
command registry, menu table), `ui/Edit.hx` (`target`, `drop`, `move` — every
move a pure doc-to-doc transform; a drop is a reorder, no node carries a
coordinate), `ui/Project.hx` (`Hit`, `Lay`, `Wire`, `Flow` — geometry-without-
colour), `ui/Cam.hx` (`Cam`, `Z_MIN`/`Z_MAX`/`Z_ONE` — scene/screen split as one
value, pan in device pixels), `ui/Backend.hx` (`ColorRole`, `TypeRole`,
`RadiusRole`, `DrawCmd`, `Tok` — the closed drawing algebra; only `Tok` knows a
concrete number, so a Face Law change is a token edit), `ui/Tools.hx` (`Tool` =
`TSelect`/`TRect`/`TEllipse`/`TText`/`TFrame`/`TPen`, `name`, `key`, `fromKey`),
`ui/Hist.hx` (`Hist`, `Doc` — the history seam; the one writer of
`Ledger.commit`/`Ledger.state`/`Ops.applyOp`), `ui/Snap.hx` (`Snap`, `px`, `tol`),
`ui/PropKind.hx` (`PropKind`, `PropRow`), `ui/Dev.hx` (`Dev` — three readings of
one ledger, `state = fold(ledger)`), `ui/Log.hx` (`Log` — corpus of acts),
`ui/HarnessEdit.hx`. Tests in `ui/tests/`: `TestMain`, `TestCam`, `Golden`,
`TestBid`, `TestLog`, `TestStack`, `Audit`, `TestShell`, `TestHist`, `TestEdit`,
`TestSnap`, `TestClock`, `TestTok`, `TestProject`, `TestDev`, `Falsifier` +
`fixtures/`, `golden/`, `neg/`.

REFUSES:
- Will not draw a native control where the scale is closed — every pick is drawn
  on the token box; a native `select` brings the host's own type and is refused
  (proven in `verify_editor.sh`).
- Will not mutate a node coordinate in place — a drop means a reorder by
  fractional index; no node in the IR carries an (x,y).
- Will not let a writer bypass the one op path — `Ops.applyOp`,
  `Ledger.commit`, `Ledger.state` are sealed inside `ui/Hist.hx` (grep-proven in
  `verify_editor.sh`); `Dev` renders and navigates but writes no op.
- Will not certify first-render feel, visual quality, or Face Law look/feel —
  these are the live review, printed `NOT PROVEN`, never green-gated.
- Chrome is achromatic; the four crayons only mark state (Palette law), enforced
  by `ds/lint.sh` over `ui/`.

INTERFACE:
Neighbors import from `ui/Shell.hx` the `PageKind`, menu/command table and state
machine; from `ui/Edit.hx` `Edit.target`/`drop`; from `ui/Project.hx`
`Project.Hit`/`Lay`/`Flow`; from `ui/Cam.hx` `Cam`; from `ui/Backend.hx`
`Backend.DrawCmd`/`ColorRole`/`Tok`; from `ui/PropKind.hx` `PropKind`/`PropRow`;
from `ui/Hist.hx` `Hist`/`Doc`. The face is the consumer of `kernel.*`; the menu
bar is `ui.Shell`'s command table read across the JS boundary (`window.vlr.menu`
/`window.vlr.run`). Build: `haxe --resource ds/tokens.json@tokens --main ui.Main
--js bin/canvas.js`.

DONE-LIST:
Mechanically proven, with gates:
- `ui/verify_canvas.sh` — token law (`ds/lint.sh` over `ui/`), negative compile
  (`NegDraw`,`NegColor`), `TestTok`/`TestProject`/`TestShell`/`TestHist`/
  `TestEdit`/`TestLog`/`TestCam`/`TestSnap`/`TestClock`/`TestStack`/`TestBid`;
  the frame golden (`ui/tests/golden/frame.txt`) across interp/js/cpp; clock
  cell round-trip; section weld; served-page audit (`haxe --run ui.tests.Audit`);
  render/pan perf ablations.
- `ui/verify_editor.sh` — the golem/editor single-write-path greps; controls
  drawn never native; negative compile; the edit-harness corpus event path
  (`haxe --run ui.tests.Falsifier`); morph law.
- `ui/serve.sh` runs the workbench; review is `http://127.0.0.1:8011/bin/dom.html`
  (the user's instrument, never driven by the gate).
- `NOT PROVEN`: how the face looks or feels, first-render latency under a real
  browser loop, and live sync on device — these are the live review, named in the
  gate, never green.
