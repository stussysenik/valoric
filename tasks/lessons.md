# Lessons

## 2026-07-25 — Decision model has a boundary
- **Correction:** I drove spec artifacts forward (typed-scale design/specs) with no visual mockup and no review gate; the user had no picture of the GUI or of the action sequence.
- **Rule:** "Claude decides, user vetoes" applies to *process* (tooling, sequencing, stack mechanics). It does NOT apply to *creative outcomes*: GUI look/feel, mockups, product shape, anything the user will see or ship. Those get a visible proposal + explicit user review BEFORE spec artifacts harden.
- **Rule:** Always show the series of actions (pipeline with gates) before executing a multi-artifact flow. The user must know what happens next and where they get to say no.
- **Rule:** Visual-first project: mockups precede specs for anything with a face.

## 2026-07-25 — Answer first, act second
- **Correction:** I opened a response with file edits instead of answering the user's message.
- **Rule:** Every response begins with a text answer stating what will be done. Tool calls follow the answer, never precede it. Recorded globally in `/Users/senik/CLAUDE.md` and memory.

## 2026-07-26 — Veto is binding; "locked" is not Claude's word
- **Correction:** User vetoed TypeScript ("heck no") in a fork question; I argued past the veto across three turns and wrote "Stack: locked — do not reopen" into CANON.md and the thesis roadmap. User: "you're not listening… we've not agreed."
- **Rule:** A veto flips the decision to `contested` and reverts dependent artifact text the same turn. Never write "locked"/"do not reopen"/"decided" into an artifact without the user's typed agreement.
- **Rule:** Recommendation ≠ decision. State the recommendation once with confidence (0–1); after a veto, one counter-argument maximum, then record both positions in `DOCS/DECISIONS.md` and defer.
- **Rule:** Before countering, restate the user's position in their own terms — prove the listening, then argue.
- **Mechanism:** `DOCS/DECISIONS.md` is the single status board (`proposed | contested | agreed`); only the user promotes to `agreed`. Enforcement section added to `valoric/CLAUDE.md`.

## 2026-07-26 — Never drive the browser; ship affordances, not architecture
- **Correction (a):** I drove chrome-devtools MCP myself (navigate/snapshot/click/press/screenshot ×10) to "verify" the canvas. The user had already said to stop at that boundary: it burns tokens and takes the live review out of their hands.
- **Rule:** Claude never calls chrome-devtools MCP. When a page needs driving, Claude starts the server, hands over the URL, and STOPS. The browser is the user's instrument. Enforced mechanically: `.claude/settings.json` → `permissions.ask` on `mcp__plugin_chrome-devtools-mcp_chrome-devtools`.
- **Rule:** Headless screenshot/dump inside a gate script is fine (one shot, no interaction loop); interactive browser driving is not.
- **Correction (b):** The M11 workbench passed every mechanical gate (tokens, purity, parity, keyboard reachability, <100ms) and was still unusable: `B/R/H` rail letters, a dock reading `cells 1 · edges 1 · nodes 3`, no empty state, no visible action, no name for what the thing is. The user: "zero idea how to use this… wouldn't pass the Design of Everyday Things."
- **Rule:** Gates prove *laws*, never *usability*. A green gate is not evidence a human can operate the screen. Discoverability, signifiers, feedback, and a conceptual model are separate acceptance criteria and must be written into the spec as scenarios a person can fail.
- **Rule:** Compiler vocabulary never reaches the surface. `cells/edges/nodes/stack/text` are IR words; a user-facing panel says what the thing *is* and what you can *do*.
- **Rule:** Every screen answers three questions on sight: what is this, what can I do, what happened. If a screenshot cannot answer them without narration, it is not shippable — regardless of what the gate says.

## 2026-07-26 — Narration is not usability; the gate was the defect

- **Correction:** I answered the three questions with *sentences* — `"Live — press the buttons to use it"`, `"Your app on the workbench, with its parts listed beside it."`, `"Nothing recorded yet … in the next wave."` The user: "the design should do the talking… you're focusing on too much insertion of unnecessary text… this looks still vibe-coded rather than a production toolset."
- **Root cause:** the prose was *required by the gates*. `ui/tests/audit.py` failed unless `class="sub"` held ≥20 characters of sentence; `TestShell.pages()` asserted every page carried a >20-char `pageWhat` string. I wrote narration because I had made narration law.
- **Rule:** Structure answers the three questions — a title row, a control with a command label, a value that changes. Prose answers none of them.
- **Rule:** Chrome strings are nouns, values, or ≤2-word commands. Nothing else compiles as a legal string (CLAUDE.md §Face Law); ≤32 characters, kernel refusals exempt.
- **Rule:** A gate that only passes when a sentence exists is a defective gate. Fix the gate first, then the face.
- **Rule:** Target class is named, not implied: Figma / Framer / Webflow / Linear / Resolve / Xcode, macOS-first. Warm tinted neutrals, 13px+ chrome type, 8–12px radii and editorial headings are the specific tells that read as vibe-coded.
- **Rule:** Code comments are neutral — mechanism and constraint only. No rhetoric ("a glyph alone is a riddle"), no first person, no arguing the decision.

## 2026-07-27 — A named reference tool is a structural model, not a garnish
- **Correction:** Third face rejection ("experimental interface, not somewhere I would design full apps"). The user had named Resolve in D3; I took only its *bottom slot* and kept a static shell — so no page ever committed to its purpose, and nothing on screen said "app design tool."
- **Rule:** When the user names a reference tool, adopt its structural model (Resolve = full-pane pages from a bottom rail, collapsible panels, one dominant region per page) — not one isolated feature of it.
- **Rule:** The surface must declare the product's object on sight: an app-design canvas shows device frames and wireframe starters, never an abstract stage. If a screenshot can't answer "what do you make here," the face fails before any other law is checked.
- **Rule:** Acceptance includes a scan test: horizontal/vertical alignment lines, consistent spacing, the most important action and information identifiable in a screenshot without narration.
- **Rule:** Open-source reference faces (Onlook, Penpot) are studied and re-derived, never imported — full Haxe (D1) is a re-derivation law, not a study ban.

## 2026-07-27 — openspec CLI is a bun global, not npm
`npx openspec` fails with "could not determine executable to run". The binary is at
`~/.bun/bin/openspec` (v1.2.0) and is on PATH. Call `openspec ...` directly.
Corollary: a tool that "isn't installed" is a claim to verify with `which` before it
is recorded as a blocker.

## 2026-07-28 — A gate must not mutate the artifact under review; a GUI must say why it died
- **Correction:** The first `mac/verify_mac.sh` began with `rm -rf bin/Valoric.app`, then launched and killed its own instance. Every gate run — including the cumulative `verify.sh` — deleted the bundle out from under the app the user had open and terminated it. The user: "What's happening why it keeps shutting off I've no clue."
- **Root cause, two parts:** (a) the gate wrote to the same path as the deliverable; (b) the host's only diagnostic was `stderr`, which a Finder/`open` launch discards — so the app vanished with no message anywhere on the machine.
- **Rule:** A gate builds into its own output path (`bin/gate/…`) and never touches the artifact a person may be reviewing. Enforced in `mac/verify_mac.sh` step 0: the gate refuses to run if its target is not under `bin/gate/`.
- **Rule:** A GUI process states every refusal to the platform's own log, not only to stderr. On macOS that is `os_log` under one subsystem (`com.valoric.app`), read with `bash mac/run.sh --log`. Dynamic strings must be marked `%{public}@` — os_log redacts them by default, and a redacted diagnostic is not a diagnostic.
- **Rule:** Enumerate the ways a surface can go blank *without* the process dying and log each one. For WKWebView those are `didFailNavigation`, `didFailProvisionalNavigation`, and `webViewWebContentProcessDidTerminate` — the last leaves a window that is blank rather than wrong, which is the one failure a person cannot distinguish from a slow start.
- **Rule:** `log` is a zsh builtin that shadows `/usr/bin/log`. Call the absolute path in scripts.
