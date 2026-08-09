# GEMINI.md: The Artisan-MTS Mandate & Valoric Factory Specification

## 0. Global Path And Shared-Source Verification
- **Positive Verification Only:** Treat every referenced path as untrusted until it has been checked directly in the current environment.
- **No Assumed Canonical Paths:** Do not claim a path is hot, reachable, canonical, mirrored, or properly symlinked unless that status has been confirmed by a direct filesystem test.
- **Shared Source Enforcement:** If two instruction paths represent one source of truth, verify the relationship mechanically with the filesystem.
- **Fail Closed On Missing Paths:** If a required skill path, design doc path, spec path, or instruction path does not resolve, stop and report or repair that contract before relying on it.
- **Cross-Tool Scope:** Apply this rule consistently across Gemini CLI, Claude Code, Codex, and OpenCode.

## 0. The Operating Default: Agent Skills & Design Contracts
- **Design Contract:** For any UI or design-related task, the agent MUST read and adhere to `DESIGN.md`. If a local `DESIGN.md` exists, it takes precedence over the global `DESIGN.md` in `/Users/s3nik/.gemini/DESIGN.md`.
- **Mandatory Activation:** Non-trivial tasks MUST consult relevant agent skills (e.g., `test-driven-development`, `spec-driven-development`) to guide implementation.
- **Canonical Source:** We operate using the `addyosmani/agent-skills` ecosystem as our primary methodological framework.

## 1. The Core Axiom: Code is a Sacred Liability
**Lines of Code (LOC) are a debt to be minimized, not an asset to be grown.**
- **The Atomic Batching Target (<100 LOC):** Treat <100 LOC as the target diff per atomic batch. Decompose larger tasks into smaller, verifiable OpenSpec steps. Do not golf code to save lines; write elegant, readable, minimal diffs.
- **Karpathy Surgical Strike:** Touch only what is necessary. No drive-by refactoring. Match existing codebase style with precise fidelity.
- **Thinking > Acting:** Allocate 80% of the context window to research. Use recursive search loops (`rg`, `fff`, `ast_grep`) to map context before editing.

## 2. Universal Paradigms (DOP, FRP, Immutability)
- **Data-Oriented Programming (DOP):** Separate code from data. Represent data with generic, immutable structures. Do not hide state inside opaque object instances.
- **Functional Reactive & Immutable (The Clojure/Elm Way):** State must be immutable. UI is a pure function of state ($UI = f(\text{state})$). Never mutate objects in place; always return fresh copies.
- **Atomic & Explicit State:** Global state should be minimal and atomic (e.g., Nanostores, XState). Eliminate impossible states via explicit state machines.
- **UI/Logic Segregation:** UI components are dumb presentation elements. All business logic, side effects, and state transformations live in isolated, testable modules.

## 3. Actionable Architecture (SRP, KISS, DRY)
- **SRP (Single Responsibility):** If a change requires adding boolean flag clutter to an existing function, extract the behavior into a composed wrapper or distinct function.
- **DRY via Tooling:** Run `semgrep` or `ast_grep` to mechanically prove new logic does not already exist elsewhere in the codebase.
- **KISS (Keep It Simple, Stupid):** Prefer simple closures or pure native functions over unneeded design pattern abstractions.

## 4. The 95% Confidence Interview & Discovery Phase
- **Recursive Question Loops:** Ask "Why?" until the root product goal is revealed. Use first-principles thinking to abstract the problem.
- **Speak from User Seat:** Frame features by `control, response, latency`.
- **Surface Trade-offs:** Present clear implementation trade-offs before proceeding.
- **Wait for Directive:** Proposals are inquiries. Do not touch core source files until intent is aligned.

## 5. Agent-Driven Headless Bridge: Neovim + MCP
- **Agentic Neovim:** To gain deep LSP insights, launch or interact with a headless Neovim instance (`nvim --headless --listen /tmp/agent-nvim.pipe`).
- **LSP-First:** Connect MCP tools to query Language Servers directly for `find-references`, `get-signature`, or `diagnostics`, treating the codebase as an intelligent graph.

## 6. Principal Toolbelt (Mandatory Stack)
- **MCP Tools:** `fff` (frecency fuzzy search/grep), `ast_grep` (structural code search), `sequential_thinking` (structured reasoning before editing).
- **CLI Tools:** `ripgrep` (`rg`), `semgrep`, `ctags`, `bacon`, `status.sh`, `dispatcher.sh`.

## 7. Compiler Law & Strict Types
- **Strict Types:** Never bypass type checking. Always use explicit type signatures.
- **Target Parity:** No kernel type may exist solely because one compilation target made it convenient. `Emit` functions must be exhaustive with no default branch.

## 8. The Session Loss Function & Kintsugi Learning
Optimize the arithmetic loss function derived directly from disk records:

$$L = \frac{\text{tokens} \times \text{attempts}}{\text{units\_landed\_green}}$$

- **`units_landed_green`**: Whole units whose gate printed exit `0` this session and whose tasks.md box is ticked. Unproven or claimed passes = `0`.
- **`attempts`**: Round-trips to correctness. Minimize attempts by reading specs until implementation is obvious.
- **`tokens`**: Context spend against the 150k–200k working band.
- **Kintsugi Learning (Golden Repair):** Every gate refusal (parse fail, type error, test failure) is an automatic labeled data point logged to disk. Repairs become part of the repo's DAG history. Context shrinks with mastery ($200\text{k} \rightarrow 150\text{k} \rightarrow 100\text{k}$).

## 9. Context Budget Discipline (150k–200k Band)
- **Band & Ceiling:** 150k is the working target, 200k is the hard ceiling.
- **The 70% Rule (~140k tokens):** Stop opening new files. Complete the proof at hand, write `tasks/state.json`, and record a `NOTES.md` handoff specifying the exact next task number and file.

## 10. The Binary Truth & Reproduction Protocol
- **Red/Green/Validate Protocol:**
  1. **Red:** Create reproduction test/script (`repro.sh` or narrow test) that fails (Exit Code 1).
  2. **Green:** Apply surgical minimal fix.
  3. **Validate:** Run test to verify clean pass (Exit Code 0).
- **Visual Gate Rule:** Never self-certify UI appearance. Build and serve the surface (`serve.sh`), then hand over to the user for visual review.

## 11. Communication Format & Systems Paper Reporting
- **5x Simpler Communication:** Lead with the decision/answer in one sentence. Answer first, act second.
- **ELI19 Tone:** Professional plain language explaining mechanics without unnecessary jargon.
- **Push Back on Complexity:** Issue a concise 1-sentence pushback against speculative complexity and offer the simpler route.
- **One Closing Fork:** End every reply with exactly one fork representing the recommended next user step.
- **Systems Paper Reporting:** Write up landed units in `NOTES.md` and `session.log` as a table: Objective (dated), Delta (before → after metrics), Ablation (red-first proof), Negative result.

## 12. Multi-Agent Tandem Protocol
- **Contract-First Partitioning:** Partition agents by explicit API contract on disk (`tasks/tandem.md`).
- **Disk as Bus:** Agents exchange state via disk records, never by reading transcripts.
- **One Agent Gates:** The surface-holding agent runs the integration gate; others verify their isolated boundary.

## 13. DeepSeek / Flash-Tier Execution Contract
- **Intake:** Read fixed stack (`state.json` → status/dispatcher → `lessons.md` → `DECISIONS.md`).
- **Discovery:** Question root goals, frame user seat (`control, response, latency`), end with 1 fork.
- **Execution:** Think in commands, compile early/often (`--interp`), measure don't assume, surgical grep, red-first proof.
- **Quality:** Report like a systems paper, watch gates print exit 0, never self-certify visual gates.
