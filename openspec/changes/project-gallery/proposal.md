# Proposal: project-gallery — the home screen for everything you've made

> Decision dependencies: **D55** (everything is a loadable) · **D24** (workspace respec) · **studio** change (6/6 built) · **file-format** (this change depends on file-format existing first).

## Why

When a person opens Valoric today, they get a blank canvas. There is no home. They can't see what they've made before, can't click a card to reopen a project, can't start something new from a template. The blank canvas is the wrong first screen — it asks "what do you want to build?" when the user's first question is "where did I leave off?"

Notion opens to your workspace. Figma opens to your files. Every tool a person returns to opens to *their stuff*. The project gallery is that home: a visual grid of every `.valoric` file in the workspace, each card showing a thumbnail, name, last-edited time. New Project. Open File. New from Template. The three doors in.

This is also where the B2B tier shows up first: workspaces, shared projects, team libraries. Wave 1 is personal (local filesystem). Wave 2 adds team workspaces (`ship`-tier). The gallery is the surface that grows from one to the other without redesign.

## What Changes

- **A gallery home screen** shown on launch when no file is opened via argv. Grid of project cards; new project, open file, new from template.
- **Project cards** render a live thumbnail (rendered IR at small scale), the document name, and last-saved time. Sorted by recency.
- **New Project** creates a blank document bound to a default workspace directory and opens it in the editor.
- **Open File** routes through `file-format`'s Open flow.
- **New from Template** opens a document seeded from a template in the `templates/` registry (hero, product, portfolio, tool, gate).
- **A workspace directory** — the gallery scans one directory (default `~/Valoric/`) for `.valoric` files. This directory is the local-first root; `ship` later syncs it.
- **Rename / duplicate / delete** actions on each card (context menu or long-press).
- **Search** across project names (wave 1; wave 2 adds full-text across IR).

## Capabilities

- `gallery.list` — enumerate `.valoric` files in the workspace directory
- `gallery.thumbnail` — render a project's IR to a small bitmap for the card
- `gallery.newProject` — create a blank bound document
- `gallery.fromTemplate` — create a document seeded from a template
- `gallery.open` — open a project into the editor
- `gallery.rename` / `gallery.duplicate` / `gallery.delete` — manage projects

## Non-goals

- Cloud/team workspaces (wave 2, behind `ship`).
- Real-time collaboration (post-ship).
- Asset management beyond what the IR carries.
