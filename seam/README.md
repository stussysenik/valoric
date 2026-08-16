# seam/ — the replaceable integration layer

> How the document reaches the outside world. Swappable, never load-bearing.

## OWNS

- **web/** — DOM renderer, SSR, WASM bridge (the web projection)
- **cli/** — headless document operations
- **mcp/** — MCP server for AI tool integration
- **notion/** — Notion reference-client migration procedure
- **providers/** — provider bridges (auth, storage, AI)

## REFUSES

- GUI code (belongs to gui/)
- Kernel internals (consumes kernel ONLY through @valoric/ir)
- Any second definition of the document model

## INTERFACE

Exposes:
- `@valoric/web` — web adapter (DOM, SSR, WASM)
- `@valoric/cli` — CLI tooling
- `@valoric/mcp` — MCP server

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/ledger` — the event log
- `@valoric/fold` — the fold function
- `@valoric/point`, `@valoric/wire`, `@valoric/motion` — compiled GUI output

## DONE-LIST

- [ ] web/ — DOM renderer, SSR, WASM bridge
- [ ] cli/ — headless operations
- [ ] mcp/ — MCP server
- [ ] notion/ — migration procedure
- [ ] providers/ — auth, storage, AI bridges
- [ ] Barrier gate passing

## LANGUAGE

TypeScript (strict).
