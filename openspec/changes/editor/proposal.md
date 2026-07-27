# Wave 4 Proposal: Canvas Editor & Golem Seam (D21)

## 1. Problem
The workspace shell (D24) is live, but the canvas inside the device frame is currently a read-only projection. To build production apps, the user needs pointer-driven manipulation (selection, drag, property edits) and the LLM (Golem) needs a programmatic seam to propose mutations against the exact same API.

## 2. Editor Constraints (from READINGS)
*   **Scene Graph & Fractional Indexing:** Child order is managed via fractional indexing (Figma pattern) to avoid massive array reshuffles during drag-and-drop and enable CRDT convergence.
*   **Property-Grain Ops:** Edits are atomic per property, allowing last-writer-wins sync (Figma pattern).
*   **Undo/Redo:** A mark at gesture start makes a whole pointer gesture one undo (tldraw pattern). Undo->copy->redo must not change the document bytes.
*   **Overlay Canvas:** A static content canvas + separate interactive canvas (overlay) for selection UI, bounding boxes, and handles to avoid repainting the scene on every pointer move (Excalidraw pattern).
*   **Selection is Session State:** The selected nodes and camera live strictly in the workspace state (`ui.St`), never the document (tldraw pattern).

## 3. Golem Seam (D21)
*   **Agent-as-Proposer:** The Golem reads the model, inspects history, and dispatches ops (Foldkit pattern).
*   **Mutation Channel:** The Golem uses the exact same `applyOp` ledger mechanics as the pointer. It submits property-grain ops, not raw AST or text generation.
*   **Repair Seam:** The IR evaluator's existing repair mechanism catches invalid states and loops the Golem back to fix them before committing to the ledger.

## 4. Next Step
Does this shape align with your vision for the editor loop and AI seam? If you approve, I will explode this into the rigid `design.md` specs and `tasks.md` for the student implementation.
