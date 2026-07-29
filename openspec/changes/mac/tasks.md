# Tasks: mac

> **Language: Haxe + Objective-C at the platform boundary (D63).**
> Depends on: `canvas`.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never improvise around an ambiguous spec — write the question to `NOTES.md`
and stop that task.

- [x] 1. **D63 in the ledger and the layout gate.** Record the decision
      (Objective-C admitted at the platform boundary only; `run` added to the
      script registry) in `DOCS/DECISIONS.md`; admit `.m` under `mac/` only
      and the `run.sh` name in `tasks/verify_layout.sh`. Test: the layout gate
      passes, and an `.m` file placed outside `mac/` fails it.
- [x] 2. **`ui/Shell.hx` — menu on the registry.** Add one `menu` field per
      command entry and `Shell.menu()` returning the registry grouped in menu
      order. Expose the registry to the host as `window.vlr = {menu, run}`.
      Test (`ui/tests/TestShell.hx`): every command carries a menu; the
      grouped list holds every command exactly once; every menu title and
      item title obeys the string law already gated in the face.
- [x] 3. **`mac/Host.m` — window, web view, menu.** NSApplication with the
      standard window, a WKWebView loading `Contents/Resources/ui/index.html`
      by `file:` URL, and menus built from the registry after first load.
      Items dispatch by name. The application menu is About/Hide/Quit only.
- [x] 4. **`mac/run.sh` — build and open.** Compile the face, compile the
      host, generate `Info.plist`, assemble `bin/Valoric.app`, open it.
- [x] 5. **`mac/verify_mac.sh` — the gate**, wired into root `verify.sh`:
      clean build → bundle structure → `plutil -lint` → byte-identical
      resources → no absolute path escaping the bundle → menu derivation →
      launch, confirm alive, terminate. Prints the `NOT PROVEN:` lines.
- [x] 6. **Diagnostics.** `os_log` under `com.valoric.app` for launch, menu
      size, each command, and every refusal; the three blank-window paths
      (`didFailNavigation`, `didFailProvisionalNavigation`,
      `webViewWebContentProcessDidTerminate`) logged, the last reloaded once.
      `mac/run.sh --log` streams it. Gate step 7 asserts the run reached the
      system log.
- [x] 7. **The gate stops taking the review down.** `VALORIC_APP` selects the
      output path; the gate builds into `bin/gate/` and refuses any target
      outside it. Test: the full `verify.sh` runs with the app open and the
      app is still alive afterwards.
