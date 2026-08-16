# gui/wire/ — the Wire verb (Origami-class)

> Behavior, data flow, intent. What makes it true.

## OWNS

- Node graph — the wiring surface (nodes, edges, data flow)
- Data bindings — state → view synchronization
- Command registry — the Cmd+K doorway (shared with command/)
- Intent dispatch — translates user actions into ops on the log

## REFUSES

- Visual rendering (belongs to point/)
- Animation curves (belongs to motion/)
- Direct kernel internals
- Adapters

## INTERFACE

Exposes:
- `WireGraph` — the node graph API
- `Binding` — data binding API
- `CommandRegistry` — command registration

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/ops` — the operation vocabulary
- `@valoric/fold` — the fold function
- `@valoric/ds` — design tokens

## DONE-LIST

- [ ] Node graph editor
- [ ] Data binding system
- [ ] Command registry integration
- [ ] Intent → op dispatch
- [ ] State → view synchronization

## LANGUAGE

Haxe.
