# mac/ — the macOS host (NSApplicationDelegate shell)

OWNS:
The Objective-C macOS host that wraps the emitted web surface in a native
window. `mac/Host.m` (`Host` — `NSApplicationDelegate`), `mac/run.sh` (boots
the host), `mac/verify_mac.sh` (the gate). Like `ios/`, the document model is
entirely `kernel.*`; the host is a shell.

REFUSES:
- Will not re-implement the document model in Objective-C — the IR, fold, and
  rendering are `kernel.*`; the host only hosts the window.
- Will not add a second command surface — the menu/command table is
  `ui.Shell`'s, read across the bridge.

INTERFACE:
Neighbors reach the surface through `kernel.eval.Web` embedded as `kernelrt`;
`mac/run.sh` boots the host, `mac/verify_mac.sh` is the gate. This is the one
car-part host wired into root `verify.sh`.

DONE-LIST:
Mechanically proven, with gates:
- `mac/verify_mac.sh` — the macOS host gate (the only host script wired into
  root `verify.sh`).
- `mac/run.sh` boots the host for a live run.
- `NOT PROVEN`: live render on a Mac, first-render latency, menu/command
  round-trip under a real event loop, and Face Law look/feel on macOS — these
  are the live review, named in the gate, never green.
