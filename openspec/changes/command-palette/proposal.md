# Proposal: command-palette — Alfred-class keyboard control

> Decision dependencies: **D38** (the registry has a keyboard-first palette) · **gui-refine** (built).

## Why

D38 says the registry has a keyboard-first palette. Today it doesn't — every action requires the mouse: click the tool, click the panel, click the button. A power user who can type faster than they can click is forced to slow down. The command palette is the fix: `⌘K`, type a few characters, Enter, done. No mouse.

This is the single biggest velocity surface for the three verbs. Point: "select tool rectangle." Describe: "prompt make the heading larger." Rewind: "undo 3." All of it from one box. Notion, Figma, VS Code, Linear — every tool a person lives in has this. Valoric without it is a tool that fights the keyboard instead of using it.

## What Changes

- **A command palette** triggered by `⌘K` (and `/` when the canvas is focused). A search input at the top of a dropdown overlay; results filter as you type.
- **Commands are registered, not hardcoded** — each module registers its commands (`edit` registers "Select All", "Delete Node"; `file` registers "Save", "Open"; `instr` registers "Toggle IR Inspector"). The palette queries the registry.
- **Categories** in results: File, Edit, View, Instruments, Generation. Each result shows the command name, its shortcut (if any), and a short description.
- **Fuzzy match** on command name and description (subsequence match, not substring — "sv" matches "Save File").
- **Recent commands** surface at the top when the query is empty (last 5 used).
- **Dangerous commands** (delete, discard changes) require a second Enter or show a confirm line.

## Capabilities

- `palette.open` / `palette.close` — show/hide the palette
- `palette.register(category, name, shortcut, desc, run)` — modules register commands
- `palette.query(text)` — fuzzy-filter registered commands
- `palette.run(cmd)` — execute a command

## Non-goops

- AI-powered natural-language command (wave 2 — that's `golem` adjacent).
- Command search across document content (wave 2).
