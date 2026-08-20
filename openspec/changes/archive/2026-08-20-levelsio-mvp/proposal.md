# Proposal: Valoric Levelsio MVP — Generative Web Builder on Vercel

> **Decision:** D137 (Haxe is the product) + levelsio principle (ship one thing that makes money)

## Why

Valoric's kernel, evaluator, golem seam, and emit targets are built and gated. The stack works. What's missing is a **deployable product** that a stranger can use in 30 seconds without reading 270KB of state.json.

The current tree has a working `Valoricd` sync server, a `Build.hx` task that generates a page from a prompt, and a `Pub.hx` task that renders corpus sites. These are factory artifacts, not a product.

The product is: **type a sentence → get a live URL → edit text → done.**

## What Changes

A deployable Vercel app that exposes four endpoints:

| Route | What | Stack |
|-------|------|-------|
| `GET /` | Landing page — one prompt, one button | Static HTML |
| `POST /api/generate` | Prompt → IR → store → return creation URL | Haxe→JS serverless |
| `GET /api/sites` | List stored creations | Haxe→JS serverless |
| `GET /c/:id` | Serve a live, running page | Haxe→JS serverless |

The **hardest part** — cohesion between the canvas and the surrounding views — is solved by a single `Cohesion` layer that makes the canvas, inspector, layers, and code view all render from one folded state with one selection value.

## Non-Goals

- No visual editor (drag/drop) in MVP. Text editing only.
- No custom domains in MVP. `valoric.vercel.app/c/:id` is the URL.
- No auth in MVP. Store is a Vercel KV namespace, not per-user.
- No paid tier in MVP. Free hosted pages prove the substrate.
- No multi-page creations in MVP. One document per prompt.
- No Figma/Landing workspace. That's the DaVinci Resolve ambition — wave 5.

## Capabilities Delivered

1. A stranger lands on the page, types a description, gets a hosted URL in <30s.
2. The served page runs (counters work, buttons dispatch, inputs write cells).
3. The creator can edit text on the served page and the live URL updates.
4. The system refuses invalid LLM output by name, never serving a broken page.
5. Every served page is a folded ledger — undo, history, and provenance are structural.

## The Cohesion Principle (the hard part solved)

The canvas, inspector, layers panel, and code view are **four renderings of one state**. Not four components that sync. Not a scene graph plus a DOM. One folded `Rt`, one `Selection`, four pure render functions:

```
Rt (folded ledger) ──→ Canvas.render(rt)     → DOM
Rt (folded ledger) ──→ Inspector.render(rt)  → DOM
Rt (folded ledger) ──→ Layers.render(rt)     → DOM
Rt (folded ledger) ──→ Code.render(rt)       → DOM
```

A change in any view writes one event to the ledger. The fold re-runs. All four render functions re-run. No sync protocol. No observer pattern. No "update the other three views." Just fold and render.

This is D107 (the graph is a rendering, never a second source) applied to the whole UI. The IR is the only source. Every surface is a projection.
