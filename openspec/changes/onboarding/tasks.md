# Tasks: onboarding

## 1. First-run detection

- [ ] 1.1 Implement local prefs read/write (`onboarded` flag + recent commands + workspace dir)
- [ ] 1.2 On boot: read `onboarded`; route gallery to onboarding variant or normal

## 2. Starter templates

- [ ] 2.1 On first run (`onboarded: false`): create three `.valoric` files in workspace from `templates/` registry
- [ ] 2.2 Names: "Starter — Hero", "Starter — Pricing", "Starter — Portfolio"

## 3. Onboarding gallery variant

- [ ] 3.1 Render "New from Template" CTA card above the grid
- [ ] 3.2 Render 3-step overlay with icons, dismiss button

## 4. Milestone tracking

- [ ] 4.1 Track three milestones: opened/created doc, used tool, made edit
- [ ] 4.2 Auto-dismiss overlay when all three hit (persist `onboarded: true`)
- [ ] 4.3 Manual dismiss → close for session, reappear next launch if incomplete

## 5. Verification

- [ ] 5.1 First launch → overlay + starters visible
- [ ] 5.2 Returning user (`onboarded: true`) → normal gallery
- [ ] 5.3 Click starter → editor opens with editable doc
- [ ] 5.4 Complete all milestones → overlay dismisses, `onboarded` flips
- [ ] 5.5 All strings pass Face Law check (no `!`, `please`, `simply`)
