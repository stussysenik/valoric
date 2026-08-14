# ios/ — the iOS host (WKWebView shell · native bridge)

OWNS:
The Objective-C host that wraps the emitted web surface in a `WKWebView`.
`ios/AppDelegate.h/.m` (the application delegate), `ios/HostViewController.h/.m`
(the view controller that owns the web view and the native bridge). The
JavaScript surface is `kernel.eval.Web` embedded as `kernelrt`; the host is a
thin shell around it. `ios/verify_ios.sh` is the gate.

REFUSES:
- Will not re-implement the document model in Objective-C — the IR, fold, and
  rendering are `kernel.*`; the host only hosts the web view and bridges.
- Will not add a second command surface — the menu/command table is
  `ui.Shell`'s, read across the bridge; the host does not define its own.

INTERFACE:
The host exposes `window.vlr.menu` / `window.vlr.run` to the embedded web
surface; the surface calls back through the `WKWebView` bridge. Build and gate
through `ios/verify_ios.sh`.

DONE-LIST:
Thinly gated:
- `ios/verify_ios.sh` — the iOS host gate.
- `NOT PROVEN`: live render on a device, first-render latency, bridge round-trip
  under a real touch loop, and Face Law look/feel on iOS — these are the live
  review, named in the gate, never green. This folder is gated by a single
  script; behavioral coverage is thinner than `ui/` or `kernel/`.
