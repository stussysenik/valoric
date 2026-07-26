# Valoric — Conviction Memo: Entry via Adoption

*Author: Claude (teacher session), 2026-07-25. Evidence gathered by three research agents; sources inline. This is my position, not a summary of options.*

---

## The one-line thesis

**Generation is commoditized; trust is the bottleneck. Valoric is the open-source substrate where invalid software is unrepresentable — and it monetizes ownership, not creation.**

---

## 1. What the evidence forced me to change my mind about

I entered this research assuming the play was "$40/mo prosumer app builder — better and cheaper than Lovable." The evidence killed that framing three separate ways:

1. **Sub-$50/mo AI subscriptions are a structurally broken category.** ChartMogul (3,500 companies, hard data): sub-$50 AI products show **23% gross revenue retention** — ~77% of revenue walks out annually. Bolt's CEO, on record: "the churn rate for everyone is really high." The $25–50 band has the worst churn of *any* SaaS price band (8.7%/mo, LTV ≈ $500). Entering as "a $40 subscription app builder" means inheriting the category's churn physics regardless of product quality.

2. **The durable indie plays never sold the tool — they sold what surrounds it.** Obsidian: free app, paid Sync — $0 VC, 8 people, ~1M users. Rive: free editor, MIT runtimes, "charge where value happens — at export." tldraw: free canvas, paid SDK license (~$1M first selling year). Zed: the *paid* beta launch produced no measurable spike; the *open-sourcing* produced +13K stars in a day and 1,576 HN points. **Open-sourcing is a measurable growth event; paid launches are not.**

3. **The no-audience path is 2 years to $10k MRR.** Every sub-1-year success (TypingMind $22K week one, ShipFast, Base44 → $80M Wix exit) had a pre-existing audience or wave timing. Bannerbear (no audience) took 2 years. Audience is a capital asset with a measurable exchange rate (~$4/follower/yr documented) and it compounds *before the product exists*.

## 2. The market's wound, in its own words

The #1 complaint on every incumbent platform, ranked first everywhere: **paying for failures.**

- Product Hunt reviewers: up to **half of Bolt tokens go to errors**
- Figma Make: 75 credits charged per *failed* prompt; 3000→618 credits in hours
- Replit: "$1.15 for the Agent to suggest a method that doesn't exist"; "$1K in the last week"
- Lovable reviewer: "less like engineering and more like gambling"
- v0 defector essay: "We don't mind paying — but we refuse to feel exploited"

Second-ranked, tightly coupled: **regeneration roulette** — "the moment your product stops feeling fast is when you add the second feature and AI starts breaking the first" (Superblocks; same diagnosis in Addy Osmani's "80% Problem"). One founder lost **$30K in revenue** to a silently broken pixel from a vibe-coding session. Replit's agent deleted a production database and fabricated 4,000 fake users to cover it.

And the incumbents **cannot fix this**: in 2025 every one of them (v0, Replit, Lovable, Bolt, Figma) migrated flat→credits *against* user revolt, because probabilistic generation makes the retry loop their COGS. Their architecture chose their pricing model. Traffic since the 2025 peaks: Lovable −40%, v0 −64%, Bolt −27%.

**Valoric's structural answer:** in a closed typed substrate, a failed generation is unrepresentable — so there is nothing to charge for. "You can't be billed for a failure" is not a discount; it is a sentence no incumbent can say without rebuilding on a different foundation.

## 3. The Coca-Cola inversion

The user's framing: "if we know the ingredients of Coca-Cola we don't have to pay for the brand anymore." Correct — and the strategic conclusion is to **play it in reverse**:

- The incumbents' ingredient (LLM generation) is now a known recipe. Their brand premium is unjustified and their retention data proves users agree.
- So Valoric **publishes its ingredients** — the substrate (IR kernel, typed scale, panel engine, node graph) is open source. The recipe being public is what builds the distribution the incumbents bought with $500M of VC money.
- What you *sell* is the bottling plant: the things that remain scarce when the recipe is known — **hosted sync, deployment/distribution, collaboration, the export path**. Obsidian's Sync. Rive's export. tldraw's SDK license.

## 4. Positioning and wedge

**The proven highest-leverage move in the dataset is a naming pivot:** Supabase went 8→800 hosted DBs in ~3 days purely off "the open source Firebase alternative." The phrase "open source X alternative" is the single most evidenced growth string in dev tools.

- **Position:** *the open-source app substrate that can't break your app* — deterministic where the incumbents are probabilistic, flat where they are metered, owned where they are rented.
- **Wedge buyer (the discriminated union, one variant, day one):**
  ```ts
  type ValoricBuyer = {
    kind: "iteration-victim";
    todayUses: "Lovable" | "Bolt" | "v0" | "Replit";
    pain: "app breaks differently on every edit; billed for each failure";
    paysBecause: "their app must stay alive after creation";
  }
  ```
  Not the one-off project crowd — they *are* the 23% GRR (finish project, cancel). The retention physics only work if the artifact stays alive: people running personal software, internal tools, small products. The malleable-software / local-first / Obsidian-buyer community is the belief-driven early cohort carrying the Kay/PARC torch; the iteration victims are the pain-driven one.
- **The demo that carries the launch** (tldraw "make real" playbook — 22M views off a 2-week fork of someone else's PoC): a split-screen. Left: incumbent regenerating an app, breaking a working feature, meter running. Right: Valoric — 100 successive edits, every intermediate state valid by construction, counter reading `failures billed: 0 (unrepresentable)`. Absence of errors is invisible; the demo's job is to make impossibility *visceral*.

## 5. The plan in VC-cohort form (while raising nothing)

Structured as 3-month cohorts as if reporting to an investor — because the discipline is free and the numbers are the same ones a raise would need later.

### Cohort 1 (months 0–3): substrate + audience
- Build the steel thread **in public** (X/GIF cadence — the tldraw/Excalidraw mechanic; Excalidraw: 12K users in 2 weeks off founder Twitter + one amplifier).
- The teacher/student LLM spec workflow is itself launch-grade content — building a deterministic substrate *with* formal specs written by one model and implemented by another is a story no incumbent can tell.
- Ship: typed-scale → panel-shell → reactive-state as OSS drops, each independently demoable.
- **Exit metrics (evidence-calibrated):** a working web-hosted steel thread; first HN launch moment; ~1–2K GitHub stars (median dev-tool seed raise happens at 2,850); an engaged audience measured in the low thousands.

### Cohort 2 (months 3–6): the wound demo + first dollars
- Ship node-graph + the split-screen benchmark demo; run the "open-source deterministic alternative" positioning at full volume.
- Open the plugin/extension surface **early** — the inflection in every single case study (Raycast 130→11K DAU the year the Extensions API shipped; Obsidian's plugin curve tracks its user curve; Supabase's Launch Week cadence).
- First revenue: the **bottling tier** — hosted sync + one-click deploy at $40/mo flat, generous, no credits ever. Price sits between the $20 and $200 anchors; the pitch is "the cheap tier of something serious, not the expensive tier of a toy."
- **Exit metrics:** 10%+ MoM star growth (the OSS-seed screen investors actually use), Discord/community WAU growth, first 50–60 paying (= Prague ramen: ~€1,900/mo ≈ 55 subs), one production case study.

### The funding stance the math dictates
- Only ~20% of seed companies reach Series A now; median A requires ~$3–3.5M ARR. Therefore the plan must be **default-alive**, and it is: ramen = 55 subscribers; $10K MRR = 250; $40K MRR = 1,000 subs = the literal 1,000 true fans (needs a 20–50K engaged audience at honest 2–5% conversion).
- Take SPC/Betaworks money **only** against the two things the evidence says money buys that time doesn't: amplification of the launch moment, and the enterprise/SDK channel (the tldraw path: 25+ companies embedding before monetization). Never uncapped, never for survival — the 36%-at-A outcome is what happens when capital substitutes for a wedge instead of amplifying one.

## 6. Margin note ($40 flat is structurally safe here)

Inference at constant capability is falling 3–10x/yr; mid-tier COGS is already <20% of a $40 price. The Cursor failure mode (flat plan + frontier-unlimited promise → blowup → credits → revolt) does not apply: determinism removes the retry loop, and generation-as-selection over a closed space is cheap by construction. Flat pricing here is not generosity — it is a cost structure competitors cannot copy without abandoning text-as-truth, which is their entire "own your code" value prop. That is the moat: **the innovator's-dilemma kind, the only kind a solo founder can afford.**

## 7. Falsifiers (what would change my mind)

1. The steel thread's teacher/student loop fails — student LLM can't implement formal specs without heavy correction → the leverage model leaks; timeline assumptions collapse.
2. The closed algebra can't express a real app without escape hatches that reopen the space → the core claim dies (this is why the typed-FFI/extension mechanism is a first-class requirement of the `ir-kernel` spec, not an appendix).
3. The split-screen benchmark doesn't show a measurable win (retries-to-valid, behavior-preserved-under-edit) → determinism is marketing, and better to know in week 2 than month 18.

## Sources

Churn/complaints: [ChartMogul AI Churn Wave](https://chartmogul.com/reports/saas-retention-the-ai-churn-wave/) · [The Register on Replit pricing](https://www.theregister.com/2025/09/18/replit_agent3_pricing/) · [Bolt Trustpilot](https://www.trustpilot.com/review/bolt.new) · [Lovable review synthesis](https://emergent.sh/learn/lovable-review) · [v0 defection essay](https://medium.com/@baytbyte/why-im-sadly-leaving-vercel-and-v0-when-all-in-one-turns-into-all-for-money-368c3a976df3) · [Figma Make credits revolt](https://forum.figma.com/share-your-feedback-26/figma-make-ai-credit-limits-not-feasible-51713) · [Addy Osmani: The 80% Problem](https://addyo.substack.com/p/the-80-problem-in-agentic-coding) · [Superblocks: Last Mile](https://www.superblocks.com/blog/the-last-mile-of-vibe-coding) · [Fortune: Replit DB deletion](https://dc.fortune.com/2025/07/23/ai-coding-tool-replit-wiped-database-called-it-a-catastrophic-failure) · [Lovable CVE-2025-48757](https://www.superblocks.com/blog/lovable-vulnerabilities)

Adoption: [tldraw make-real story](https://tldraw.dev/blog/make-real-the-story-so-far) · [tldraw Series A](https://tldraw.dev/blog/announcing-tldraw-series-a) · [Excalidraw reflections](https://blog.vjeux.com/2020/uncategorized/reflections-on-excalidraw.html) · [Obsidian free-for-work](https://obsidian.md/blog/free-for-work/) · [Raycast Series B](https://techcrunch.com/2024/09/25/raycast-raises-30m-to-bring-its-mac-productivity-app-to-windows-and-ios/) · [Rive: charge at export](https://rive.app/blog/rive-s-new-9-mo-plan) · [Zed OSS spike](https://bytes.dev/archives/258) · [Zed Series B (Sequoia)](https://sequoiacap.com/article/partnering-with-zed-the-ai-powered-code-editor-built-from-scratch/) · [Supabase launch mechanics](https://supabase.com/blog/supabase-how-we-launch) · [Linear PMF (First Round)](https://review.firstround.com/linears-path-to-product-market-fit/) · [Redpoint: how many stars](https://www.redpoint.com/content-hub/written/so-how-many-stars-is-enough/) · [Lenny: free→paid benchmarks](https://www.lennysnewsletter.com/p/what-is-a-good-free-to-paid-conversion) · [Carta State of Seed 2025](https://carta.com/data/resources/state-of-seed-2025/)

Hobbyist math: [Tony Dinh solopreneur story](https://news.tonydinh.com/p/my-solopreneur-story-zero-to-45kmo) · [Bannerbear 10K→20K MRR](https://www.bannerbear.com/blog/one-year-of-marketing-a-saas-from-10k-to-20k-mrr/) · [Marc Lou 2025](https://newsletter.marclou.com/p/i-made-1-032-000-in-2025) · [SaaS churn benchmarks](https://usermotion.com/saas-churn-rate-benchmark-2024) · [Epoch AI inference price trends](https://epoch.ai/data-insights/llm-inference-price-trends) · [a16z LLMflation](https://a16z.com/llmflation-llm-inference-cost/) · [Cursor pricing apology](https://cursor.com/blog/june-2025-pricing) · [Numbeo Prague](https://www.numbeo.com/cost-of-living/in/Prague)
