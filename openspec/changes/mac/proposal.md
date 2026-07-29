# Proposal: mac (the first shipped artifact)

> **Language: Haxe + Objective-C at the platform boundary (D63).**
> Depends on: `canvas` (the face it hosts).

## Why

D34 ("macOS application first") is `proposed` and no change owns it. The face
exists, is gate-green, and is reachable only by starting a Python server and
typing a localhost URL into a browser. That is not a shipped artifact: it has
no dock presence, no menu bar, no ⌘Q, nothing a person can double-click. Held
beside Figma or Resolve — the register D15 fixes — a URL in a browser tab reads
as a web page, which is precisely the failure the Face Law names.

D34 also fixes the mechanism and its trap: "native app" read as *rebuild the
chrome natively* would discard the entire D24 face and stall the review loop.
The chrome is DOM by canon 19. So the Mac app is a **thin native host** for the
face that already exists, and the artboard's renderer stays the swappable slot
(D7) so a Metal-class backend can land inside the app later without touching
chrome.

## What Changes

- **`mac/Host.m`** — an NSApplication hosting the existing face in a WKWebView
  loaded from the bundle by `file:` URL. No server, no network, no localhost.
- **The native menu bar is a rendering of the command registry**, never a
  second implementation. `ui/Shell.hx` gains one field (`menu`) per registry
  entry and exposes the registry to the host; the host builds NSMenuItems from
  it and dispatches back by name. A command that exists in the rail exists in
  the menu with its ⌘ shortcut, by construction.
- **`bin/Valoric.app`** — a real bundle: `Info.plist`, executable, and the
  face's three files as resources. Generated output, never authored, never
  tracked.
- **`mac/run.sh`** builds and opens it; **`mac/verify_mac.sh`** proves it.

## What This Change Does Not Do

- No code signing, notarisation, DMG, or distribution — a bundle that runs on
  this machine is the whole deliverable. Shipping to other machines is a
  user-gated decision (certificate, Apple ID, money), not a default.
- No iOS or Android host. D57 keeps day-one mobile as the web runtime.
- No native chrome. Every pixel inside the window is the existing DOM face.
- No custom icon. An icon is an asset decision, not a shell mechanism.
