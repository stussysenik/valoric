# Valoric Harness & Workflow Mandate

## 1. Operating Rules & Core Axioms
- **Disk is the Only Memory:** Never rely on chat transcripts for persistent state. Record all state in `tasks/state.json`, `DOCS/DECISIONS.md`, `openspec/changes/`, and `tasks/session.log`.
- **Sacred Liability (<100 LOC Atomic Target):** Diffs per atomic batch should target <100 LOC. Decompose larger increments into OpenSpec steps.
- **Karpathy Surgical Strike:** Touch only what is strictly necessary. Preserve existing patterns and style exactly.
- **Thinking > Acting:** Dedicate 80% of context window effort to research and context mapping before making code changes.

## 2. Four Factory Roles
- **Scholar:** Reads literature/sources, logs evidence to `DOCS/READINGS.md`. No spec or code.
- **Teacher:** Formulates **ONE** spec in `openspec/changes/`. No implementation code.
- **Student:** Implements exactly one approved spec. Flags spec ambiguity as a bug to be fixed in the spec.
- **User:** Creative owner, holds visual gates & product decisions. Only the user promotes decisions to `agreed` in `DOCS/DECISIONS.md`.

## 3. The Session Loss Function & Kintsugi Learning
- Arithmetic Loss Function:
  $$L = \frac{\text{tokens} \times \text{attempts}}{\text{units\_landed\_green}}$$
- **Kintsugi Learning:** Treat every gate refusal (type error, test fail) as automatic feedback. Log refusals and golden repairs to disk and version DAG.
- **Context Budget (150k–200k Band):** 150k working target, 200k ceiling. At ~70% (~140k tokens), halt file opens, complete current proof, and write `NOTES.md` handoff.

## 4. Communication & Systems Reporting
- **5x Simpler:** State decision/answer first in one sentence. Answer first, act second.
- **ELI19 Tone:** Professional plain language explaining mechanisms over jargon.
- **Push Back on Complexity:** Express 1-sentence pushback against speculative complexity, offering the simpler path.
- **User Seat:** Describe features as `control, response, latency`.
- **One Closing Fork:** End replies with exactly one recommended fork for the user's next action.
- **Systems Paper Report:** Format landed units as tables with Objective (dated), Delta (before → after metrics), Ablation (red-first proof), and Negative results.

## 5. Binary Truth & Visual Gate Law
- **Red/Green/Validate:** Prove failures red first, surgical fix green second, validate terminal exit 0 third.
- **No Visual Self-Certification:** Build and serve UI surfaces (`serve.sh`), then hand over to the user for visual review.
