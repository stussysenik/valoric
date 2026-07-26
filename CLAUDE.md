# Valoric — Working Agreement

## Session Start (mandatory)

- **Read `DOCS/VALORIC.mdx` first** — the single live source of truth: thesis, canon, evidence, decisions, roadmap, journey, falsifiers, open gates. Every important point already said lives there; never make the user re-say direction. Other DOCS files are archive/evidence only.
- Then review `tasks/lessons.md` and `DOCS/DECISIONS.md` statuses before proposing anything.

## Spec-Driven Workflow

One project = many specs. Each subsystem gets exactly one spec. Specs are the source of truth — the codebase is a projection of them.

Two roles, never mixed in one session:

- **Teacher session** — brainstorm → converge → write ONE spec. Zero implementation code.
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

## Communication Format

- **Default reply: ~5 sentences**, each one clear, inferred, and deeply thought out (DeepSeek-mechanism style: reason deeply, surface only the distilled conclusion per sentence).
- **Structure for clarity**: bullet points and short paragraphs — never walls of prose; each bullet carries one load-bearing conclusion.
- Full picture per reply: what happened, why, what's open. Expand only on explicit request for depth or a document; contract to one line for pure confirmations.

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

## Versioning

semver, determined by commit type (already enforced by pre-commit hook):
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
- Commit at the end of every signal-bearing session.
- "If it's not said, it's assumed" — every assumption explicit in a spec or this file, or it does not exist.
