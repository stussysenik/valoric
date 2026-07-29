# Investor's Note — 2026-07-27 → 18 months

*Written by Claude at user direction. Status: derived from the ledger (D1–D58), the gate record, and the garden math — nothing here is a number the tree does not already record. Confidence stated inline; falsifiers in VALORIC.mdx §11 apply to every claim.*

## What this is

Valoric is the open-source substrate where invalid software is unrepresentable: apps are typed data (one IR), the canvas/code/running-app are projections of one artifact, every mutation is an event in a user-owned ledger, and the LLM is demoted from author to proposer behind two gates — so a failed generation cannot exist and cannot be billed. The sentence no incumbent can say: **"You cannot be billed for a failure — failures are unrepresentable."** The research bet underneath (D56): DSL design, domain-driven design, data-driven design, and visual-builder design are one implementation — constructive data modeling — and no one has shipped that commercially.

## Where it stands today (verified, not projected)

- Waves 1–3 built and gate-verified: design tokens + face lint, canonical ledger (byte-golden round-trip), kernel (241 assertions, pulse p99 0.41ms against a 5ms bound), canvas first render 15.3ms. 36 commits, one repository, one language (Haxe) compiling to C++/JS with byte parity.
- The face has failed live review three times — recorded as pain, not spin (D24/D29). The workbench respec (Resolve page model, device frames) is the current fight. Ease-of-use *is* the product; this gate is the product gate.
- The factory is real: unattended night-runs commit per verified unit on a branch, state on disk, spend capped per unit, cost-per-km measured (D43). One 12-unit run landed; one 8-hour stall was found and fixed with a wall clock (D29).

## The operating model going forward (D54/D58 — why 6 months condenses)

The affordable unit is the **two-day wall**: laws locked in the .md corpus, agents run, and the product is the verified build-out at each wall — displayed means ready (D44), so every stop is a whole product, just a smaller one. The user stops authoring specs (D58); direction lives entirely in the corpus and agents derive the rest. What the old roadmap priced as ~6 calendar months of burst-days becomes a series of day-walls run in parallel — the calendar compresses; the verified-LOC arithmetic (~1,200–1,300/day/lane, §8 garden math) does not. The honest constraint is spend, and the lever is cost-per-km, never burn rate.

## The 18 months (2026-07 → 2028-01)

**Months 0–2 (Aug–Sep 2026) — the steel thread.** Workspace face passes the scan test; editor lands direct IR manipulation <100ms (the thesis-bearing wall no ancestor attempted); ship closes the loop: create → edit → sync → deploy → live URL, verified in mobile browsers on iPhone and Android day one (D57, Argent as the device instrument). First dollars: $40/mo flat, no credits ever. *Kill condition: M12 directness fails or the closed algebra needs escape hatches (falsifiers 2, 5).*

**Months 2–6 (Oct 2026–Jan 2027) — the wound demo and the first hundred.** Split-screen demo (incumbent breaks the nav, meter running; Valoric, 100 edits, `failures billed: 0`). OSS substrate in public, remix-as-URL live — every shipped creation an ad, every remix an onboarding. Target exit: ~1–2K stars, first 50–60 paying (ramen ≈ 55 subs). The **wild test** (falsifier 6) runs here: one outside hobbyist, unaided, makes one real thing and keeps it. *Kill condition: no measurable win in retries-to-valid (falsifier 3).*

**Months 6–12 (Feb–Jul 2027) — the instrument class.** The niche claim goes live: 2D physics + canvas engine, engine-grade motion by default (D47 — "Unreal-engine websites"); instrument-class demos (generative visual, audio-reactive, piano-grade latency, D41); asset profiles (SVG/.gif emission, D50); the builder forever free, the generative seam as the honest meter (D55, pricing user-decided). Target exit: 10%+ MoM star growth, several hundred paying, the ledger corpus demonstrably non-inert (falsifier 4 answered with usage folds, D43).

**Months 12–18 (Aug 2027–Jan 2028) — 1,000 true fans.** $40K MRR = 1,000 subs is the memo's number and remains the target; native shells (Haxe → iOS/Android binaries) exercise the already-paid-for seam; multiplayer stays CRDT-shaped roadmap, not promise. Positioning matures from wedge to category quietly (D51: the memory is the moat, revealed not announced). Funding stance unchanged: default-alive; capital only to amplify a working wedge — this note is a record, not a raise.

## Why this wins, in one paragraph

Every incumbent's architecture chose their pricing: probabilistic generation is their COGS, so they bill failures and their retention shows it (23% GRR sub-$50; Lovable −40% traffic). Valoric's architecture chose the opposite pricing: generation-as-selection over a closed space is nearly free, failures don't exist, and the compounding asset is the user-owned ledger — revenue object = data object. The field is converging on the thesis from outside (thin agents over semantic layers, ontology-gated toolcalls — READINGS 2026-07-27) while reaching for bolt-on reasoners where Valoric makes the constraints unrepresentable. The moat is not the idea; it is the combination — IR + ledger + ownership + billing — executed by a factory whose cost per verified kilometre is measured every night.

**The bar (D58): built for the grandkids of the Turing Award winners** — a tool computing's deepest lineage, judged by its next generation, would keep. Held beside Figma, Linear, Blender, and Logic, or it has failed — regardless of green gates.

## What kills it (unchanged, §11)

Subagent leverage leaks · escape hatches reopen the space · no measurable determinism win · inert ledger by Cohort 2 · directness fails at 100ms · the wild hobbyist walks away. Each has a scheduled test; none is deferred past its wave.
