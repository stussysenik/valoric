# workspace — notes

## N1 · Task 7.1 live review — FAIL (user, 2026-07-27)

Third face rejection (after D13, D15). The user's verdict, their words:

- "I still don't quite see how I could be making production apps in there"
- "the side bars should be collapsible too"
- "lean into DaVinci Resolve for like bottom and full pane change"
- "build it around the building of production apps and node-like logic"
- "build it around scanning it horizontally/vertically — whether the placement
  and spacing look consistent and understandable, what's the most important
  action and information"
- "right now this looks like an experimental interface, not somewhere I would
  design full apps"
- "I'm not sure what the actual app is… you need local built-in wireframes,
  canvas for mobile/iPads/desktop… the ultimate product is the ease-of-use…
  code is meaningless by itself"

## N2 · What the verdict overturns

- **design.md decision 1** (one swappable slot) — superseded by D24.

## N3 · What the verdict adds (new requirements, D24)

1. Bottom rail switches full-pane, purpose-built pages (Resolve model).
2. Side panels collapse/expand via labeled toolbar toggles; half-height
   toggle for each panel.
3. The canvas carries device frames — phone / tablet / desktop presets.
4. Built-in wireframe starters: a new creation begins from a pre-placed
   device frame, never a blank void.
5. Logic is a Fusion-class node-graph page (dominant region).
6. Acceptance includes a mechanical scan test before the live review:
   alignment, spacing, one dominant region per page, most important action
   identifiable.
7. Lean into common patterns — the class consensus layout, not invention.
   Onlook named a huge inspiration: reference face to study and re-derive
   in Haxe; never adopt its React code or edit-real-ASTs substrate.
8. Forking VS Code or rewriting it in Haxe would violate D1 (Haxe everywhere)
   for no benefit — VS Code's core is a text editor, irrelevant to a design
   tool. Its layout patterns (sidebar, bottom panel, tab grid) are studied
   and re-derived, same as Onlook.

## N4 · Status

- D24 respec drafted 2026-07-27: proposal, design.md (wireframe), workspace-
  shell spec, canvas-projection delta, tasks.md — all written to the D24
  Resolve page model.
- Three research agents finished (Resolve anatomy, device-frame canvases,
  Onlook anatomy); findings distilled into READINGS.md.
- READINGS.md has three new entries: DaVinci Resolve page model, Onlook
  visual editor anatomy, Device frames as production-app signifier.
- Tokens section of READINGS.md also expanded with the device frame
  synthesis entry.
- **Next: user reviews the D24 shape (design.md wireframe + specs), then
  a student session builds it.**
