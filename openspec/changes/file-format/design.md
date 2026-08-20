# Design: file-format

## The file shape

A `.valoric` file is a single JSON object, canonicalized (RFC 8785) so two saves of the same document are byte-identical. Three top-level keys, no fourth:

```json
{
  "v": "1.0.0",
  "meta": { "name": "...", "created": 0, "saved": 0 },
  "doc": { "ir": { ... }, "ledger": [ ... ] }
}
```

| Key | Role |
|---|---|
| `v` | format version — `"1.0.0"` today. A loader that sees an unknown `v` refuses with the version it supports, not a silent misread. |
| `meta` | human-named identity + wall-clock timestamps. Displayed in the title bar, never parsed by the kernel. |
| `doc` | the document: `ir` is the current folded state, `ledger` is the full event history. Reopen replays the ledger to reconstruct history, then renders `ir`. |

The `doc` shape is exactly what `ship` will sync byte-for-byte — the local file *is* the sync payload. No conversion.

## Save

1. Canonicalize `doc` (deterministic key sort, no trailing whitespace).
2. Write to `<path>.tmp`.
3. Rename `<path>.tmp` → `<path>` (atomic on all three platforms).
4. Clear the dirty flag; update `meta.saved`.

A crash between steps 1-3 leaves the original file intact. A crash after step 4 is a clean close.

## Open

1. Read bytes from path.
2. Parse JSON; refuse if not valid JSON with the message `not a .valoric file`.
3. Validate `v`; refuse if unsupported with `requires Valoric <v>`.
4. Validate `doc.ir` through `Parse` (the same parser the canvas uses); refuse if the IR is malformed.
5. Fold `doc.ledger` through `Hist`; refuse if the ledger doesn't fold to `doc.ir` (corruption detector).
6. Replace the current document; set the file path; clear dirty.

Steps 4-5 mean **every file the shell opens is proven valid before it replaces the working document** — an invalid file never destroys what's on screen.

## Autosave

Every 30s while the dirty flag is set, write the current document to `<path>.autosave` using the same atomic save. On launch, if `<path>.autosave` exists and is newer than `<path>`, offer recover. The autosave is deleted on a clean close.

## File association (Tauri/macOS)

The Tauri `tauri.conf.json` declares `.valoric` as a supported file type. The macOS `Info.plist` declares it as a document type the app opens. Double-clicking a `.valoric` in Finder launches the app with that file path as the first argument; the shell's `boot()` reads argv for a path and opens it instead of a blank document.

## D55 (everything is a loadable)

The loader is one function in `kernel/` — `File.load(path): Result<Document, Refusal>` — that the shell calls. It is a loadable capability: the validation it runs is the same `Parse` + `Hist.fold` the kernel already exports. No new validation logic; existing gates reused.
