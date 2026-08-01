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

## 2026-07-30 — A verdict read from a pipeline is the wrong command's verdict
- **Correction:** Two legs of the new `kernel/verify_golem.sh` ran `haxe … --interp 2>&1 | tail -2` inside `if`. That tests the **pipeline's** status, which is `tail`'s, so both printed `ok` over a suite exiting 1. Found only by falsifying the bound (`at.tries == 2` → `3`): 3 assertions failed, 4 more failed in the sibling suite, and the gate still said `ok` twice and exited 0.
- **Root cause:** the same defect class as the carry lesson (an unconditional summary printed beside its own failure), one layer down. It is not about `FAIL` flags — it is that **the status of a pipeline belongs to its last command**, and the last command in a gate leg is almost always the pretty-printer.
- **Rule:** A leg that wants both output and a verdict captures the output first (`OUT=$(cmd 2>&1); GOT=$?`), prints `$OUT`, then branches on `$GOT`. Never `if cmd | tail`.
- **Rule:** Every new gate leg is falsified before it is trusted — and the falsification must be of the *subject*, not of the leg's own grep. Breaking the bound is what exposed this; breaking the grep would not have.
- **Rule:** `[ -f <gate> ]` around a gate leg makes a missing gate silently green. A gate that is absent is a gate that failed: the `else` branch sets `PASS=0` and says so. (Already nearly stranded the editor gate when its file moved.)
- **Recurrence (agent B, same hour, independently):** the first draft of `kernel/verify_morph.sh` wrote its editor leg as `if haxe … | tail -1; then` — the identical defect, in a gate written by a different agent that had not yet read this entry. Two agents produced it in one hour; with the `verify_layout.sh` unconditional-`ok` fix that is four instances of the class in two days. Treat `| tail` inside an `if` as a syntax error, not a style note: the reflex to pretty-print a suite's last line is what generates it, so the capture-then-branch form is the only form that should ever be typed.

## 2026-07-30 — Prove absence with a tool you have proven speaks
- **Correction (agent B, recorded in `openspec/changes/golem/NOTES.md`):** two "is another session in this file" checks used `find -newermt`, which on this machine is `bfs`, not GNU find. `bfs` rejects relative timestamps: it printed a parse error and exited **0** with empty output — indistinguishable from "nobody is here." Both checks were fiction; `kernel/golem/` was under active construction at that moment.
- **Rule:** A silent-empty result from an unfamiliar tool must be proven to *mean* absence before it is read as absence — run it once against a case you know is present.
- **Rule:** `find -mmin -<n>` is the working recency instrument in this repo. `-newermt` is not.

## 2026-07-31 — The last classpath wins, and a dead branch compiles
- **Correction (agent D, Q-golem-3):** a falsification of the new js-client leg read **green**. The overlay was written to `bin/golem/red/tests/TestWire.hx` and passed as `--class-path $RED --class-path kernel`; `haxe` searches the **most recently added** path first, so `kernel` won and the mutated file was never compiled. The mutation was real, the diff confirmed it, and the suite still said `8 passed, 0 failed`.
- **Rule:** in an overlay falsification the overlay classpath goes **last**. Verify it took: a mutation that changes nothing is indistinguishable from a law that holds, which is the same shape as the constant-verdict defect.
- **Rule:** a package path is resolved from the **classpath root**, not from the repo root. `package tests;` under `--class-path kernel` lives at `kernel/tests/`, so an overlay of it goes at `<overlay>/tests/`, not `<overlay>/kernel/tests/`. Putting it at the mirrored tree path yields a class nobody imports and a silent green.
- **Correction, same unit:** the first draft of the js leg trusted the compile's exit code. The `#else` branch — the one that answers *"no client on this target"* — compiles just as cleanly as the client does, so `haxe --js` succeeding proves only that the file is syntactically valid on that target, never that the capability is in it.
- **Rule:** when a leg's subject is a **conditional-compilation branch**, assert on the emitted output, not on the compiler's verdict. Grep the artifact for the thing that must be there *and* for the fallback that must not.
- **Re-found independently 2026-07-31 (batch 6, seat A), which is the finding.** A `ui/` seat lost two falsification plants to this exact defect — `-cp shadow -cp .` compiles the tracked file, because the implicit cwd sits ahead of `-cp` the same way the last `--class-path` won above. The rule was already on this page and did not reach the seat. **A lesson nobody reads is a lesson that costs full price twice**: the dispatch prompt must name the trap, or the page is a diary rather than an instrument.
- **Finding, not a correction:** a wire that answers on a later turn cannot feed a driver that reads its result inside the call. `Golem.create` returned `""` under an async wire — and because "no bytes" is already a legitimate refusal, the failure wore a correct answer's clothes. Whenever a seam is made async on one target, audit every caller that reads a continuation's *effect* rather than its *argument*; those are silent, not loud.

## 2026-07-31 — A law gated by file extension is a law with a heredoc-shaped hole
- **Correction (agent B):** `tasks/verify_layout.sh` leg 2 has printed *"no python in the tree: sh orchestrates, Haxe computes"* on every run while `ds/verify_ds.sh` spawned `python3 -c` to compute a canonical round-trip over `ds/tokens.json`. The leg scans **file names** for `*.py`, so a third language re-enters the moment it is written inline. The registry was empty and the law read satisfied — the same shape as a constant verdict, one indirection out: the gate's *subject* was narrower than its *claim*.
- **Rule:** when a law is about a language, gate the **invocation**, not the extension. Refuse an authored program passed inline (`-c`, `-e`, a heredoc into an interpreter); keep allowing an interpreter that is merely *run* — `python3 -m http.server` computes nothing, `node bin/parity.js` runs the product's own js target. Both distinctions are in the tree today and the leg is green with them present.
- **Finding:** `ds/tokens.json` cannot be held to `kernel/canonical`. That serializer refuses a float (ledger v0 has no float type) and the pack holds `hairline.retina: 0.5`, a device ratio that is a real number and not a ledger value. The first port of the check reused the product's serializer and went red on the *token file*, not on a bug. The two forms agree on key order, separators and escaping and differ only on the value space each domain admits — recorded at the head of `ds/Canon.hx` so the next reader does not re-derive it as a defect.
