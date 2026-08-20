# Proposal: Serve Error Propagation

> **Decision:** `Refusal` from parse/fold reaches the user as typed data, not `null` → "Not found".

## Why

Currently `Serve.hx` discards `Refusal` information:

```haxe
return switch Parse.parseApp(Canonical.serialize(snap.state)) {
  case PApp(app): Eval.init(app);
  case PRefusal(_): null;  // <-- the refusal (gate + path + msg) is thrown away
}
```

The user sees a generic "Not found" or 400 instead of the actual reason: `"G2Graph: root.kids[0].kids: cycle detected at node btn-1"`. This makes debugging impossible for users and hides real failures behind a generic mask.

## What Changes

1. `Serve.foldCreation` returns `Stepped` (already exists in `Eval.hx`) instead of `Null<Rt>`
2. `Serve.renderPage` returns `String` HTML for success, or renders the refusal text for failure
3. `Serve.handle` returns `{ok: true, html}` or `{ok: false, gate, path, msg}` — structured error
4. The landing page's generate flow surfaces refusal text to the user

## Non-Goals

- Changing the refusal format (it's already `Refusal { gate, path, msg }`)
- Adding new refusal types (just propagating existing ones)
- Fixing the root cause of refusals (that's the repair loop's job)

## Capabilities Delivered

1. A user whose creation fails to parse sees the actual refusal, not "Not found"
2. The API returns structured errors (`{ok: false, gate, path, msg}`) instead of generic 400
3. Debugging a corrupted creation takes seconds, not a dive into server logs
