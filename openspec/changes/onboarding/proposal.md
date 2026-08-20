# Proposal: onboarding — the first run that makes you make

> Decision dependencies: **D40** (the intake is the front door) · **intake** change (0/12 built) · **project-gallery** (built).

## Why

First run today: blank canvas. No guidance, no template, no "make your first thing." A person opens Valoric, sees an empty white rectangle, and has to decide what to build. That's the hardest possible start — maximum freedom, zero momentum.

The best onboarding doesn't teach; it *produces*. Notion's first run drops you into a pre-filled page with a template. Figma's first run shows a template gallery. Linear's first run creates a demo project. In every case, the user's first minute ends with *something on screen that they didn't have to start from scratch to make.*

Valoric's onboarding is that, tuned to the three verbs: you open the app, you get a gallery with three starter templates pre-loaded (a hero section, a pricing page, a portfolio card). You click one. It opens. You point at the heading. You describe "make it about my dog." The golem rewrites it. You rewind a step. In 60 seconds you've used all three verbs and have something real. That's the first run.

## What Changes

- **First-run detection** — a local prefs flag (`onboarded: bool`). If false, the gallery shows the onboarding variant.
- **Starter templates pre-loaded** — three `.valoric` files created in the workspace on first run: "Starter — Hero", "Starter — Pricing", "Starter — Portfolio". These are real documents the user can edit, not demos.
- **A "make your first thing" CTA** above the gallery — a card that says "New from Template" and opens the template picker.
- **A 3-step prompt overlay** (dismissable) — three numbered steps: 1. Point, 2. Describe, 3. Rewind. Each step is a one-line explanation with an icon. Dismisses permanently after the user completes all three (detected: has the user used a tool, sent a prompt, and pressed undo?).
- **Onboarding completes** when the user has (a) opened or created a document, (b) used at least one tool, and (c) made at least one edit. The `onboarded` flag flips to true; subsequent launches skip the overlay.

## Capabilities

- `onboard.detect` — check the `onboarded` prefs flag
- `onboard.seed` — create the three starter templates in the workspace
- `onboard.track` — record onboarding milestones (opened doc, used tool, made edit)
- `onboard.complete` — flip the flag when all milestones hit

## Non-goals

- Multi-step wizard with progress dots and "skip" buttons (that's teaching, not producing).
- Account creation or signup (wave 2, behind `ship`).
- Video tutorials or tooltip tours (wave 2, if data shows users are stuck).
