# Proposal: stripe-billing — the B2B revenue layer

> Decision dependencies: **D42** (ship is the value tier) · **ship** change · **Stripe agents docs** (mcp.stripe.com, agentic commerce) · Stripe best-practices skill (installed at `.agents/skills/stripe-best-practices`).

## Why

Valoric has no way to get paid. The vision says "ship is the value tier" (D42) — cloud sync, teams, the paid surface. But the *billing* that makes it paid is unspecified. Stripe is the answer, and Stripe now ships agent-first tools: an MCP server (mcp.stripe.com) so the agent manages resources, agent skills for idiomatic integration, usage-based billing for LLM tokens, and agentic commerce for agent-initiated transactions.

The buyer is B2B: design teams, marketing teams, creative studios. That means seat-based subscriptions (not just individual $40/mo), invoicing, and usage-based billing for generation (the only organ with real marginal cost — every LLM token costs us, so every token the user generates costs them). Stripe handles both.

Using Stripe's MCP server means the *agent itself* can provision checkouts, read invoices, manage subscriptions — no human has to leave the tool to set up billing. That's the agentic commerce loop: the user says "upgrade to team," the agent calls Stripe through MCP, the checkout appears, the user pays, the agent enables the feature. No context switch.

## What Changes

- **Stripe SDK integrated** via the MCP server (mcp.stripe.com) — the agent reads/writes Stripe resources (customers, subscriptions, invoices) through MCP, not raw API calls.
- **Subscription tiers**: Free (local-only, 3 projects), Pro ($40/mo, unlimited local + sync), Team ($200/mo, 5 seats + shared workspaces + audit log). Prices are illustrative — validated with buyers before lock.
- **Checkout flow** — `stripe.sessions.create` (Checkout Sessions, per Stripe best-practices) for initial subscription. The agent creates the session, the user pays in Stripe's hosted page, Stripe webhooks back to enable the tier.
- **Usage-based billing for generation** — metered billing tracks LLM tokens consumed by the golem. Billed per-token (or per-1k-tokens) on top of the base subscription. This is the marginal-cost pass-through: generation costs us, generation costs the user.
- **Webhook endpoint** — a small HTTP receiver (Tauri-side or a lightweight service) that listens for Stripe events (`checkout.session.completed`, `invoice.paid`, `customer.subscription.updated`) and updates the local tier state.
- **Local tier state** — the shell reads a local `tier` record (free/pro/team, seats, usage this period) that gates features. No network call on every action — the tier is cached locally, synced on webhook.
- **Billing settings UI** — a panel showing current plan, usage this period, invoices, and an "Upgrade" button that triggers the agentic checkout flow.

## Capabilities

- `stripe.checkout(tier)` — create a Checkout Session, return the URL
- `stripe.subscribe(tier)` — create a Subscription (for agentic flows)
- `stripe.usage(tokens)` — report metered usage for generation
- `stripe.tier` — read the current local tier state
- `stripe.invoices` — list invoices for the billing settings panel

## Non-goals

- Connect marketplace (Valoric is not a marketplace).
- Treasury / financial accounts.
- Tax/VAT automation (Stripe Tax is wave 2; manual tax handling until volume demands it).
- Multi-currency (USD-only until international buyers appear).
