---
description: "Summarize session milestones into progress.md and prepare for context reset"
---

# Manual Summarization & Context Reset (`/summarize`)

Run `./tasks/progress.sh` to update the local progress ledger (`tasks/progress.md`) before resetting the chat history with `/clear`.

## Execution
1. Run `./tasks/progress.sh "$ARGUMENTS"`
2. Confirm `tasks/progress.md` contains the latest milestone notes.
3. Inform the user that context is safe in `tasks/progress.md` and recommend calling `/clear` to reset the context window.
