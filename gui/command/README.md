# gui/command/ — the command palette

> Cmd+K is the universal doorway. Native GUI, web GUI, CLI, tests, and agents
> consume one command registry.

## OWNS

- Command registry — the single source of truth for every action
- Command palette UI — the Cmd+K surface
- Keybinding system — keyboard shortcuts
- Command history — recently used, frequently used

## REFUSES

- Business logic (commands dispatch intents, they don't contain rules)
- Direct kernel internals
- Adapters

## INTERFACE

Exposes:
- `CommandRegistry` — register, unregister, execute
- `CommandPalette` — the UI surface
- `Keybinding` — keyboard shortcut system

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/ops` — the operation vocabulary

## DONE-LIST

- [ ] Command registry
- [ ] Cmd+K palette UI
- [ ] Keybinding system
- [ ] Command history

## LANGUAGE

Haxe.
