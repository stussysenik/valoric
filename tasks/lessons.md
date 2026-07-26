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
