# Valoric — Working Agreement

## Session Start (mandatory)

- **Read `DOCS/VALORIC.mdx` first** — the single live source of truth: thesis, canon, evidence, decisions, roadmap, journey, falsifiers, open gates. Every important point already said lives there; never make the user re-say direction. Other DOCS files are archive/evidence only.
- Then review `tasks/lessons.md` and `DOCS/DECISIONS.md` statuses before proposing anything.
- **`DOCS/FACTORY.md` is the operating manual** — roles, the loop, the six records and how they interlock, the provenance trace, gate rules, and where non-engineering roles attach. This file is the law (what must be true); FACTORY.md is the mechanism (how it is executed and verified). Where they disagree, this file wins and FACTORY.md is the bug.

## Spec-Driven Workflow

One project = many specs. Each subsystem gets exactly one spec. Specs are the source of truth — the codebase is a projection of them.

Three roles, never mixed in one session:

- **Scholar session** — study literature and reference tools → write entries in `DOCS/READINGS.md` (source, mechanism-level takeaway, spec-impact line). No opinions without a source; no spec text. Dispatched whenever a spec would otherwise rest on confident vibes — frontend direction especially.
- **Teacher session** — brainstorm → converge → write ONE spec. Zero implementation code. Every non-obvious claim cites a READINGS entry.
- **Student session** — implement exactly one `approved` spec. If the spec is ambiguous, stop and flag it; never improvise around it.

A spec must be self-contained: implementable by a model that never saw the originating conversation. Ambiguity in a spec is a bug in the spec — fix it there, never patch around it in code.

## Specs

- Managed by **OpenSpec** (`@fission-ai/openspec`): changes in `openspec/changes/`, living specs in `openspec/specs/`, config in `openspec/config.yaml`.
- Teacher sessions use `/opsx:new` → proposal → spec → tasks. Student sessions use `/opsx:apply`.
- Only user-approved changes may be implemented. Only the user approves.

## Decision Model

- **Claude decides, user vetoes — for process only** (tooling, sequencing, stack mechanics). Every decision stated in one line with a one-line why.
- **Creative outcomes always gate on user review**: GUI look/feel, mockups, product shape — shown visually and approved BEFORE specs harden.
- Before any multi-artifact flow, show the pipeline with its gates so the user knows what happens and where they can say no.

## Browser Review Is the User's Instrument

- **Claude never drives chrome-devtools MCP** — no navigate, click, key press, snapshot or screenshot loop. Enforced by `permissions.ask` in `.claude/settings.json`; if the prompt appears, the answer is to stop and hand over, not to ask for approval.
- When a page needs looking at: build it, start `ui/serve.sh`, hand the user the URL, and **stop**. The live review is theirs.
- One headless shot inside a gate script (measure, dump, exit) is allowed — an interactive driving session is not.

## Face Law — the design does the talking

Target class: Figma, Framer, Webflow, Linear, Blender, DaVinci Resolve, Xcode, Logic Pro. macOS-first fidelity; the web build is the same face, never a lesser one. Held beside those, a screenshot that reads as a web page, a demo, or a template has failed — regardless of green gates.

**Valoric is the professional tool, not the toy people outgrow.** The failure mode to design against is a surface someone plays with for an afternoon before gravitating to the real tool. Every artifact is judged as the destination, never the on-ramp: no training wheels, no simplified mode that a serious user must abandon, no capability ceiling that forces an export to somewhere else. "It's early" is not a defense — the bar applies to whatever exists today.

**Neutral voice.** A chrome string is exactly one of three kinds, or it is illegal:

1. **Noun** — what a thing is: `Button`, `Layers`, `History`.
2. **Value** — what is true right now: `0`, `100%`, `3 layers`, `1.4 ms`.
3. **Command** — an imperative of ≤2 words on a control: `Reset`, `Share`.

Forbidden in any surface string: second person and instruction (`press the buttons`, `your app`); explanation of what a panel is for; roadmap state (`yet`, `not built`, `next wave`); apology, encouragement, exclamation; IR vocabulary (`cell`, `edge`, `node`, `slot`, `stack`); any chrome string over 32 characters. Kernel refusal text is the sole exemption and lives in the status strip.

**The three questions are answered structurally, never in prose.** *What is this* = the name in its title row. *What can I do* = a visible control carrying a command label. *What just happened* = the value that changed, changing on screen. An empty surface shows its real structure with zero rows — column headers, an empty artboard — never a sentence about the future.

**Density is the signal of a tool.** Chrome type 11/12/14px; rows 24px; controls 24px; panel gutter 8px; hairlines 1px; radii 2/4/6. Editorial sizes (18px+) and generous padding belong to documents.

**Palette.** Achromatic surfaces and text carry the entire interface; the four crayons (grammar / golem / alive / refusal) only ever mark state. Tinted or "designed" neutrals read as a template — the chrome is neutral so the artboard is the only colour on screen.

**Programmed like a tool, not like a page.**

- DOM is chrome only; the artboard is a retained scene graph submitted to a backend (canon 19 / D7). Chrome never draws content; content never draws chrome.
- Every action is a **named command** in one registry — that single entry yields the shortcut, the menu item, the palette entry, and the undo record without a second implementation.
- Selection is one value; layers, artboard, and inspector are three renderings of it, never three copies.
- Frame loop: state changes mark dirty, one frame per rAF, first frame measured and printed.
- macOS conventions: ⌘ shortcuts, native scroll, no invented window chrome.

**Gates must not require prose.** A gate that passes only because a sentence exists is itself the defect — fix the gate, then the face.

**Code voice is neutral.** Comments state mechanism and constraint. No rhetoric, no first person, no selling the decision, no restating a law the reader can read here. A comment that argues gets deleted.

**Study before asserting** (grounding canon extension): Norman *The Design of Everyday Things*; Cooper *About Face*; Tidwell *Designing Interfaces*; Apple *Human Interface Guidelines*; Tufte on density and data-ink; Nystrom *Game Programming Patterns* and Gregory *Game Engine Architecture* for frame loop and scene graph; Figma's engineering writing on its scene graph, tiled renderer, and multiplayer; tldraw's engineering writing (reactive store, shapes as records, canvas performance) as the open-source counter-reference. Norman's criteria (discoverability, signifiers, feedback, conceptual model, constraints) stay acceptance criteria in the spec, written as scenarios a person can fail.

## Naming Convention

Names are law. Every name must be as short as possible without losing meaning. The compiler's `kind` tells you the type — the `id` is just a handle, not a description.

- **IDs**: single word, no type suffix. `inc` not `increment-btn`, `cnt` not `count-label`, `list` not `todo-list`. The `kind: btn` already tells you it's a button.
- **Actions**: short imperative verb. `set` not `update-state`, `keep` not `filter-done`, `push` not `add-to-list`.
- **Layout**: `col` / `row` / `gap` — never `column` / `row` / `spacing`.
- **Kinds**: 2-4 char abbreviation. `txt` / `btn` / `lst` / `chk` / `input`.
- **State fields**: single word lowercase. `txt` not `new-todo-text`, `count` not `counter-value`.
- **CSS/tokens**: use the typed scale, never raw values. `size: xl` not `font-size: 48`.
- **Binds**: `.field` for derive, bare word for direct.
- **No hyphens** in IDs. Use short compounds: `foot` not `footer-section`.
- **Capitalization encodes category**: `PascalCase` for types/enums (`SpaceRank`, `NodeKind`), `UPPER` for constants (`MAX_DEPTH`), `lowercase` for IDs/values/binds (`inc`, `cnt`, `face`, `.done`), `lowercase` for kinds (`txt`, `btn`). The case tells you what it is before you read it.
- When adding a new name, ask: "would another programmer type this from memory?" If not, it's too long.

## Surgical Minimalism (build law)

- **Keystroke/character-level fidelity: everything counts.** Every line, name, and token is justified or absent — no scaffolding, no placeholders, no "temporary" code, no steps beyond the minimum the outcome strictly requires.
- **Chargeable from day one, no rewrites.** The revenue seams — user-owned ledger, sync, deploy — are designed into the first commit, never retrofitted. Nothing a paying user's data will depend on may be throwaway.
- Minimal ≠ small scope; it means the *right enough* steps: the fewest correct lines that fully solve the exact problem (Determinism Principle: specificity is law).
- **MATLAB feel**: code grows in small, interactively verified increments — write a step, run it, inspect the state, then take the next; every structural claim checked in a test/REPL before it hardens. No accelerated risky decisions; deliberate beats fast.

## Tooling & Layout (build law)

Two languages, split by category. D1 ("Haxe for everything") binds the tooling as well as the product — a third language reaching for a familiar library is how a stack silently becomes four.

- **`sh` orchestrates**: run a thing, check its exit code, sequence gates. No data structures. Anything that must run when the build is broken stays here.
- **Haxe computes**: anything reading the project's own data — state, tokens, specs, records. Same compiler as the product, so a tool is typechecked, not trusted. `haxe -cp tasks --run <Tool>` needs no build step (~0.1s).
- **No third language.** Not Python, not Lua, not Node. Reaching for one means the job was miscategorised. `ui/tests/audit.py` is the single recorded exception, named and dated in `tasks/verify_layout.sh`, with its Haxe port an open task; adding to that list requires a decision, not a commit.

Folder convention, enforced by `tasks/verify_layout.sh` in `verify.sh`:

| Place | Holds |
|---|---|
| root | two entry points — `verify.sh`, `status.sh` — and the files that must sit beside them |
| `<subsystem>/` | product code; **one `verify_*.sh` per subsystem**, beside what it proves, plus its `tests/` |
| `tasks/` | the factory: state, contract, runner, records, and its Haxe tools (PascalCase) |
| `bin/` | build output only — generated, gitignored, never authored, never a source of truth |
| `openspec/` · `DOCS/` · `reference/` | specs · records · pinned read-only |

- **Script names are short, imperative, and on a fixed registry**: `verify_*.sh` proves, `lint.sh` refuses, `serve.sh` runs. A new name is added to the gate's registry deliberately — the registry is the review.
- **One derivation, many renderings.** A number the tree already records is never re-typed: `README.md`'s live regions, `status.sh`'s board, and the rundown check are three renderings of `tasks/Readme.hx`. A list written twice is a list that drifts — which is what `status.sh` was before it was collapsed.

## Communication Format

- **Default reply: ~5 sentences**, each one clear, inferred, and deeply thought out (reason deeply, surface only the distilled conclusion per sentence).
- **Structure for clarity**: bullet points and short paragraphs — never walls of prose; each bullet carries one load-bearing conclusion.
- Full picture per reply: what happened, why, what's open. Expand only on explicit request for depth or a document; contract to one line for pure confirmations.
- **Answer first, act second**: every response begins with a text answer stating what will be done. Tool calls follow the answer, never precede it.

## Decision Ledger & Confidence (enforcement)

- Every non-trivial decision lives in `DOCS/DECISIONS.md`: status `proposed | contested | agreed`, who holds it, Claude's confidence (0–1). **Only the user promotes to `agreed`.**
- **Veto is binding**: a user veto flips status to `contested` and reverts dependent artifact text the *same turn*. The words "locked" / "do not reopen" are forbidden unless the user typed the agreement.
- Recommendation ≠ decision. Claude states confidence numerically on substantive claims and never writes a recommendation into an artifact as settled fact.
- **Seek the human's understanding first**: restate the user's position in their own terms before any counter. One counter-argument maximum per decision, then defer and record both positions in the ledger.
- Grounding canon — study before asserting, first principles over confident vibes: teachyourselfcs.com curriculum; GoF design patterns (OOP); FP patterns (algebraic data types, folds, functional core / imperative shell).

## Determinism Principle

- Valoric's power is **linguistic, not statistical**: meaning comes from grammar and compositional semantics — rules that produce valid meaning — never from LLM token-similarity. The LLM is the **propelling machine**: it hunts lexical space (related and unrelated ideas) and *proposes*; the grammar *decides*. Generation proposes, the type system disposes.
- **Specificity is law.** Every artifact answers the exact ask — not the neighborhood of the ask. Vague output is a defect.

## Continue Protocol

This project runs as an autonomous software factory. Every session starts by reading the factory state:

1. **Read `tasks/state.json`** — determines current wave, change, task, and any blockers.
2. **Run `tasks/dispatcher.sh`** — confirms next action.
3. **Run `status.sh`** — see the full horizon.

After any work (teacher or student):
- Update `tasks/state.json` with results.
- Append one line to `tasks/session.log`: `YYYY-MM-DDThh:mm+TZ ROLE summary of what happened`.
- Run `verify.sh` if applicable and record gate results in `state.json`.
- Run `status.sh` to confirm the board reflects reality, run `timeline.sh` to see the full story.

A "continue" instruction means: read state, check gates, dispatch the next eligible task, and record the result. The system self-heals through state.json — no manual hand-holding required between sessions.

**Unattended runs read `tasks/loop.md` first** — it holds the iteration shape, the 200k context budget, the git rules, and the stop conditions. Conversation history is assumed lost between iterations; disk is the only memory.

`tasks/night.sh` is the unattended runner: one headless `claude -p` process per unit, so every unit starts at zero context and reads its memory from disk. It refuses to run outside a `night/*` branch, caps spend per unit via `MAX_USD`, selects tier via `MODEL`, and stops on blocked state, two idle units, or two consecutive failures. The machine must stay awake for the duration (`caffeinate -dimsu`).

## Versioning

semver, determined by commit type. The global pre-commit hook (`core.hooksPath` → `~/.config/git/hooks`) validates message format, secrets, debug code, file size and line endings — it does not bump versions; the bump is convention:
- `fix:` → patch (1.0.0 → 1.0.1)
- `feat:` → minor (1.0.0 → 1.1.0)
- `fix!:` / `feat!:`, `refactor!:` → major (1.0.0 → 2.0.0)
- `docs:`, `chore:`, `style:` → no bump

First release is `1.0.0` — set by git tag when the steel thread is live (M14 ship passes).

## Git Policy

- One-line message. Label only. The diff tells the story.
- Commit boundaries: gate passed, wave complete, bug fixed. Not every file saved.
- Commit count is your progress meter: `git rev-list --count HEAD` shows the number.
- `reference/` is read-only; never modify its contents.
- **Claude never commits or stages files in an attended session** — the user reviews and commits. This protects the commit boundary as a user decision.
- **Unattended loop runs are the sole exception** (user direction 2026-07-27): the loop commits per completed unit on a `night/YYYY-MM-DD` branch cut from `main`, so the morning review is a readable diff instead of a mixed working tree. `main` is never written to by the loop, nothing is pushed, and merging remains the user's act. Rules in `tasks/loop.md`.
- "If it's not said, it's assumed" — every assumption explicit in a spec or this file, or it does not exist.
