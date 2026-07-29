# NOTES: mac

## Closed 2026-07-28 — tasks 1–5, attended

Gate output is in `tasks/state.json` under `gates.mac_shell`.

### What the spec forced that the obvious build would have missed

The obvious build is a WKWebView in a window with a hand-written menu bar.
That passes a screenshot and fails the Face Law: the menu would be a second
definition of every command, free to drift from the rail the moment either
side changes. The spec's "the menu bar renders the command registry" made the
split unavoidable — `ui.Shell`'s registry is now a **pure `table()`** (name,
⌘ key, menu) above the `#if js` line and an `act(name)` binder below it. The
table is testable on `--interp`, which is why the derivation has 2018 asserts
behind it and the host has none of its own.

`act` throws on a table row it cannot bind. That is deliberate: the face's
zero-error assertion in the canvas gate already fails on a thrown exception,
so a command added to the table with no handler cannot reach a surface as a
dead control (D44).

### The refusal was falsified, not assumed

`window.vlr` was renamed in the bundled `canvas.js` and the executable run
directly: exit 1, `refused: the face exposed no command table`. This is what
makes gate step 6 (launch, stay alive) a proof of the bridge rather than a
proof that a window opened.

### Deliberately not built

- **No custom icon.** An icon is an asset decision. The generic icon is honest
  about what exists; a placeholder icon would not be.
- **No signing or notarisation.** They need a certificate and an Apple ID —
  money and identity, which are user gates, not defaults.
- **No `drawsBackground` KVC on the web view.** It is a private key and an
  `NSUnknownKeyException` at launch is a crash for a cosmetic gain the face
  already covers with its own background.
- **No second window, no tabs, no custom title bar.** The spec says the window
  is macOS's; every one of those would be invented chrome.

### Open

- **The app is one window over one golden document.** It hosts the face, and
  the face still opens the counter fixture compiled in as a resource. Opening
  a *project* is `studio`'s project store, not this change — the shell is
  ready for it and does not fake it.
- **`ui/index.html` is loaded from the bundle by `file:` URL.** If the face
  ever fetches anything at runtime, the read-access scope (Resources only) is
  the thing that will refuse it first. That is the intended failure direction.
