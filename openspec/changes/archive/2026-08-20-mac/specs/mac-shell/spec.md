# Spec: mac-shell

> **Language: Haxe + Objective-C at the platform boundary (D63).**
> Depends on: `canvas`.

The host owns exactly three things: a window, a web view, and a menu bar. It
owns no application state, no drawing, and no command definitions. Everything
it puts on screen it read from the face or from the bundle.

Module layout: `mac/Host.m` (the host), `mac/run.sh` (build and open),
`mac/verify_mac.sh` (the gate). Build output is `bin/Valoric.app` — generated,
gitignored, deletable at any time without losing a source of truth.

## ADDED Requirements

### Requirement: The app is a bundle that runs offline
The build SHALL produce `bin/Valoric.app` containing `Contents/MacOS/Valoric`,
`Contents/Info.plist`, and the face's files under `Contents/Resources`. The
web view SHALL load the face by `file:` URL from inside the bundle, with read
access scoped to `Contents/Resources`. No process may bind a port, and the app
SHALL make no network request to display the face.

#### Scenario: Bundle is complete and self-contained
- **GIVEN** a clean tree with `bin/` deleted
- **WHEN** the build runs
- **THEN** the bundle exists with all three parts, its `Info.plist` lints,
  and no file inside the bundle names an absolute path outside it

#### Scenario: Resources are the face, byte for byte
- **GIVEN** the built bundle
- **WHEN** each bundled resource is compared to its source in the tree
- **THEN** every pair is byte-identical — the app hosts the reviewed face,
  never a copy that has drifted from it

### Requirement: The menu bar renders the command registry
Every entry in `ui.Shell`'s command registry SHALL carry a menu name, and the
host SHALL build its menus from that registry alone. An item's title is the
command's name, its key equivalent is the command's ⌘ key, and activating it
SHALL dispatch that command by name into the face. The host SHALL define no
command of its own beyond the macOS application menu (About, Hide, Quit).

#### Scenario: Registry and menu cannot diverge
- **GIVEN** the command registry
- **WHEN** a command is added, renamed, or given a shortcut
- **THEN** the menu changes with it and no host source is edited

#### Scenario: Menu names are legal chrome
- **GIVEN** every menu title and item title
- **THEN** each is a noun or a command of at most two words, at most 32
  characters, and matches the string law the face is already gated against

#### Scenario: Displayed means ready
- **GIVEN** the built menu bar
- **WHEN** any item is activated
- **THEN** it dispatches a registry command — no item renders that does not act

### Requirement: The window is macOS, not invented
The window SHALL use the standard title bar, close, minimise and zoom
controls, standard full-screen behaviour, and the system's own scroll and
keyboard handling. The host SHALL invent no window chrome, no custom title
bar, and no control that duplicates one the system provides.

#### Scenario: A ⌘ shortcut reaches the face
- **GIVEN** the running app
- **WHEN** a registry shortcut is pressed with the web view focused
- **THEN** the command runs exactly once — the menu and the face's own key
  handler do not both fire it

### Requirement: The host says what it does and why it refuses
The host SHALL write to the system's unified log under a single subsystem:
its launch, the size of the menu bar it built, each command it dispatched, and
every refusal. Dynamic values SHALL be logged as public — a redacted
diagnostic is not a diagnostic. `stderr` alone is insufficient because a
Finder launch discards it.

#### Scenario: A refusal leaves a trace
- **GIVEN** a bundle whose face exposes no command table
- **WHEN** the app is launched from the Finder
- **THEN** the refusal and its reason are readable in the system log

#### Scenario: A blank window is never silent
- **GIVEN** the running app
- **WHEN** navigation fails, or the web content process terminates
- **THEN** the host logs which of the three it was; a terminated content
  process is reloaded once and refuses on a second termination

### Requirement: A gate never mutates the artifact under review
The gate SHALL build into its own output path and SHALL refuse to run if its
target is the reviewed bundle. A gate that deletes, rebuilds, launches or
terminates the artifact a person has open is a defect in the gate.

#### Scenario: Reviewing survives verifying
- **GIVEN** the app open for review
- **WHEN** the full `verify.sh` runs
- **THEN** the reviewed app is still running and unmodified

### Requirement: The gate proves the artifact, not the intention
`mac/verify_mac.sh` SHALL build the bundle from scratch, assert its structure
and byte-identical resources, assert the menu derivation against the registry,
launch the built app, confirm it is alive and then terminate it. It SHALL
print what it did not prove.

#### Scenario: The gate refuses a broken bundle
- **GIVEN** a bundle with a missing resource or a malformed `Info.plist`
- **WHEN** the gate runs
- **THEN** it exits non-zero naming the missing part

#### Scenario: The gate names its blind spots
- **WHEN** the gate passes
- **THEN** it prints `NOT PROVEN:` lines for code signing, notarisation,
  distribution to another machine, and the face's appearance
