# Spec: onboarding — the first run that makes you make

> Language: Haxe (D1 agreed). Depends on: `project-gallery`, `file-format`, local prefs. Chrome strings obey the Face Law; token law is normative.

## ADDED Requirements

### Requirement: First-run detection
The shell SHALL check a local prefs flag (`onboarded`) on boot. If `false`, the gallery SHALL render the onboarding variant (starter templates + prompt overlay). If `true`, the gallery renders normally. The flag SHALL persist across launches.

#### Scenario: First launch shows onboarding
- **GIVEN** the user has never launched Valoric (prefs `onboarded: false`)
- **WHEN** the shell boots
- **THEN** the gallery shows three starter templates and the 3-step overlay

#### Scenario: Returning user skips onboarding
- **GIVEN** prefs `onboarded: true`
- **WHEN** the shell boots
- **THEN** the gallery renders normally (no overlay, no starter templates unless they were kept)

### Requirement: Starter templates
On first run, the shell SHALL create three `.valoric` documents in the workspace directory: "Starter — Hero", "Starter — Pricing", "Starter — Portfolio". These SHALL be real, editable documents seeded from the corresponding templates in the `templates/` registry. They SHALL appear as project cards in the gallery.

#### Scenario: Starter templates are editable
- **GIVEN** first run
- **WHEN** the user clicks "Starter — Hero"
- **THEN** the editor opens with a hero section the user can immediately point at and edit

### Requirement: Make-your-first-thing CTA
The onboarding gallery SHALL render a "New from Template" CTA card above the grid. Clicking it SHALL open the template picker (same as the gallery's New from Template door).

#### Scenario: CTA opens template picker
- **GIVEN** the onboarding gallery
- **WHEN** the user clicks the "New from Template" card
- **THEN** the template picker opens

### Requirement: 3-step prompt overlay
The onboarding gallery SHALL render a dismissable 3-step overlay: "1. Point — tap a tool, tap the canvas. 2. Describe — tell the golem what to change. 3. Rewind — ⌘Z brings it back." Each step SHALL have a one-line description and an icon. The overlay SHALL have a "Dismiss" button and SHALL auto-dismiss permanently once the user completes all three verbs (detected: used a tool, sent a prompt, pressed undo).

#### Scenario: Overlay auto-completes
- **GIVEN** the overlay is visible
- **WHEN** the user uses a tool, sends a prompt, and presses undo (in any order)
- **THEN** the overlay dismisses and does not reappear

#### Scenario: Manual dismiss
- **GIVEN** the overlay is visible
- **WHEN** the user clicks "Dismiss"
- **THEN** the overlay closes for this session but may reappear on next launch if milestones aren't met

### Requirement: Onboarding completion
The shell SHALL mark `onboarded: true` when the user has (a) opened or created a document, (b) used at least one tool, and (c) made at least one edit. The flag SHALL persist to local prefs. Subsequent launches skip the onboarding variant.

#### Scenario: Completion persists
- **GIVEN** the user completes all three milestones
- **WHEN** they quit and relaunch
- **THEN** the gallery renders normally (no overlay)

### Requirement: Face Law compliance
All onboarding strings SHALL obey the Face Law (CLAUDE.md §Face Law): second-person, present tense, no exclamation marks, no "please", no "simply". Strings: "Point. Describe. Rewind.", "New from Template", "Dismiss", "Starter — Hero", "Starter — Pricing", "Starter — Portfolio".

#### Scenario: No exclamation marks
- **GIVEN** all onboarding strings
- **THEN** none contain "!" or "please" or "simply"
