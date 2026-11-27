# Valoric

A derived task record feeds three renderings of the same project state.

**Reviewed 2026-11-27** · 2026-07-26 → 2026-11-16 · 109 commits

- **What it is** — Haxe workbench with a web canvas, macOS app, iOS target, Chrome extension builder, and generated artifacts.
- **Focus** — Stops one recorded number from becoming three lists that quietly disagree.
- **Learning outcome** — Drive the canvas from a derived task model and verify renders through one cumulative gate.
- **Innovation** — `tasks/Readme.hx` derives the README regions, the status board, and the rundown check from one source; a stale count is a defect, not a doc nit.
- **Build** — 113 days, 109 commits

## Screenshots / evidence

No captured visual surface — only extension icons and vendored example images exist; no canvas screenshot was captured.

## Run

```bash
pnpm dev
mac/run.sh
./verify.sh
```

iOS builds from `ios/` in Xcode.
