# lab/emitters/ — the emitter factory

> One IR, many projections. Emitters translate IR documents to target platforms.
> Switching a target never rewrites the document or discards the Haxe understanding.

## OWNS

- Web emitter — IR → HTML/CSS/JS
- iOS emitter — IR → Swift/SwiftUI (future)
- macOS emitter — IR → Swift/AppKit (future)
- Canvas emitter — IR → canvas.js (current)
- Future targets — Flutter, Android, WebGPU

## REFUSES

- Changing the IR (emitters are read-only projections)
- Shipping to clients directly (emitters are a lab tool)

## INTERFACE

Exposes:
- `emitWeb(document)` — emit to web
- `emitIOS(document)` — emit to iOS
- `emitMacOS(document)` — emit to macOS
- `emitCanvas(document)` — emit to canvas

Consumes:
- `@valoric/ir` — the IR types
- `@valoric/fold` — the fold function

## DONE-LIST

- [ ] Web emitter
- [ ] Canvas emitter (current Haxe → JS)
- [ ] iOS emitter
- [ ] macOS emitter
- [ ] Emitter test harness (byte-identical re-emit)

## LANGUAGE

TypeScript (emitter logic), target languages for output.
