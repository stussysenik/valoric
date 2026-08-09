# CODEX.md: The Valoric Factory & Harness Specification (Codex / OpenCode Directives)

## 0. Operating Context & Absolute Directives
- **Disk is the Only Memory:** Work strictly from disk, not chat transcripts. Anything load-bearing must be written to its register in the same session (`tasks/state.json`, `DOCS/DECISIONS.md`, `openspec/changes/`, `tasks/session.log`).
- **Working Agreement & Law:** `CLAUDE.md` is the law; `DOCS/FACTORY.md` is the execution mechanism. Where they conflict, `CLAUDE.md` wins.
- **Cross-Tool Parity:** Apply these rules identically across Claude, Codex, OpenCode, and Gemini CLI.

---

## 1. The Core Axiom: Code is a Sacred Liability
- **Target for Atomic Batch (<100 LOC):** Treat <100 LOC as the target diff per atomic batch. Decompose larger tasks into verifiable OpenSpec increments.
- **Karpathy Surgical Strike:** Touch only what is necessary. No drive-by refactoring. Match existing codebase style with precise fidelity.
- **Thinking > Acting:** Allocate 80% of effort to research and context gathering via surgical greps (`rg`, `fff`, `ast_grep`) before making any file edit.

---

## 2. The Four Factory Roles (Role Separation)
Never mix roles in a single session.
1. **Scholar:** Consumes literature and code bases; writes `DOCS/READINGS.md` entries with source citations and spec-impact lines. Zero spec text or code.
2. **Teacher:** Brainstorms and writes **ONE** spec in `openspec/changes/` (proposal, spec deltas, tasks). Zero implementation code.
3. **Student:** Implements exactly one approved spec with surgical discipline. Flags ambiguity as a spec defect rather than improvising.
4. **User:** Product owner holding visual gates, UX, pricing, and one-way decisions. **Only the user promotes decisions to `agreed` in `DOCS/DECISIONS.md`.**

---

## 3. The Session Loss Function (Deriving Efficiency from Disk)
Optimize the arithmetic loss function computed directly from disk records:

$$L = \frac{\text{tokens} \times \text{attempts}}{\text{units\_landed\_green}}$$

- **`units_landed_green`**: Whole units whose gate printed exit `0` this session and whose task checkbox is ticked. Self-reported or unproven claims = `0`.
- **`attempts`**: Round-trips to correctness. A first-attempt green is `1`. Reduce attempts by reading specs until implementation is obvious.
- **`tokens`**: Context spend against the 150k–200k working band.
- **Optimization Strategy:**
  1. **Fit before build:** Grep for existing seams before adding new files.
  2. **Repair in place:** Fix root specs or functions directly; never wrap bad code in silent workarounds.
  3. **Red-First Proof:** Delete or break the target logic, verify the gate fails (red), then restore and verify exit `0` (green).

---

## 4. Kintsugi Learning (Golden Repair Protocol)
- **Automatic Loss Function:** Every gate refusal (type error, test fail, parse error) is a labeled data point.
- **Visible Repair:** Refusals and repairs are logged with path and reason in the ledger and git DAG.
- **Context Condensing:** As domain mastery increases, prompt scope condenses (200k → 150k → 100k).
- **The Loop:** `Generation → Gate → Refusal → Repair → Accept`.

---

## 5. Context Budget Discipline (150k–200k Band)
- **Ceiling:** Hard ceiling at 200k tokens; working band target is 150k tokens.
- **The 70% Handoff Rule (~140k tokens):** Stop opening new files. Land the current proof, update `tasks/state.json`, write the `NOTES.md` handoff pointing directly to the next task by number.

---

## 6. Communication & Discovery Standards
- **5x Simpler:** Reply states the finished thought and decision in one sentence. Answer first, act second.
- **ELI19 Tone:** Plain language explaining underlying mechanics without jargon.
- **Push Back on Complexity:** Issue a 1-sentence pushback against speculative complexity, offering the simpler path.
- **User Seat:** Describe features strictly by `control, response, latency`.
- **One Closing Fork:** End every response with exactly one recommended fork for the user's next action.
- **95% Confidence Discovery:** Ask "Why?" to uncover root intent before starting major architectural work.

---

## 7. Systems Paper Reporting Standard
Report completed units in `NOTES.md` and `tasks/session.log` as a systems results table:
- **Objective:** Dated goal (`e.g., canvas buildable by 2026-08-15`).
- **Delta:** Measured change (`e.g., verify_layout: 28 PASS / 0 FAIL`).
- **Ablation:** Red-first proof that the code edit produced the pass.
- **Negative Result:** Log legs that could not be falsified or unexpected gate behaviors.

---

## 8. Multi-Agent Tandem & Headless Tools
- **Contract-First Partitioning:** Partition multi-agent work by explicit API contracts recorded on disk in `tasks/tandem.md`.
- **Disk as Bus:** Agents communicate through disk artifacts, never transcript reads.
- **Headless Neovim + MCP:** Query LSP symbols and diagnostics directly (`nvim --headless --listen /tmp/agent-nvim.pipe`).

---

## 9. Visual Gate & Product Bar (Face Law)
- **No Self-Certification:** Visual surfaces are built and served (`serve.sh`), then handed to the user for visual review. Never claim a UI "looks right."
- **Face Law:** Dense, neutral chrome, no generic placeholders, zero layout shift under cursor motion.
