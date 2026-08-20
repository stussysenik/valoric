# Spec: stripe-billing — the B2B revenue layer

> Language: Haxe (D1 agreed) for the shell; Stripe MCP server (mcp.stripe.com) for agent-side Stripe operations. Depends on: `ship` (sync tier), local prefs, Tauri HTTP receiver for webhooks. Chrome strings obey the Face Law; token law is normative. Stripe best-practices skill applies.

## ADDED Requirements

### Requirement: Subscription tiers
The shell SHALL support three subscription tiers: **Free** (local-only, max 3 projects, no sync), **Pro** ($40/mo, unlimited local projects, cloud sync, generation metered), **Team** ($200/mo, 5 seats, shared workspaces, audit log, generation metered). The current tier SHALL be cached locally in prefs as a `tier` record (`{ tier, seats, usageTokens, periodStart }`). Feature gating SHALL read the local `tier` record, not a network call.

#### Scenario: Free tier gates projects
- **GIVEN** a Free user with 3 projects
- **WHEN** they attempt to create a 4th project
- **THEN** a prompt reads "Free is limited to 3 projects. Upgrade to Pro for unlimited." with an Upgrade button

#### Scenario: Team tier enables shared workspaces
- **GIVEN** a Team user
- **WHEN** they open the gallery
- **THEN** shared workspaces are visible and editable

### Requirement: Checkout flow
The agent SHALL create a Stripe Checkout Session via the MCP server (`stripe.sessions.create`) when the user initiates an upgrade. The session SHALL use the user's email (from local prefs or prompt) and the selected tier's price ID. On success, the shell SHALL open the Stripe-hosted checkout URL in the system browser. On `checkout.session.completed` webhook, the local `tier` record SHALL update to the purchased tier.

#### Scenario: Upgrade opens checkout
- **GIVEN** a Free user
- **WHEN** they click "Upgrade to Pro"
- **THEN** the agent creates a Checkout Session and opens the Stripe checkout page in the browser
- **WHEN** the user completes payment and Stripe fires `checkout.session.completed`
- **THEN** the local `tier` record updates to `pro` and sync features unlock

### Requirement: Usage-based billing for generation
Every generation (golem proposal) SHALL report metered usage to Stripe via the MCP server (`stripe.usage.record`). The meter SHALL count LLM tokens consumed (input + output). Usage SHALL be reported at most once per 60 seconds (billed per-event, throttled). The billing settings panel SHALL display current period usage (tokens and estimated cost).

#### Scenario: Generation reports usage
- **GIVEN** a Pro user who triggers a golem proposal consuming 2000 tokens
- **WHEN** the proposal completes
- **THEN** the agent records 2000 tokens to the Stripe meter (throttled to once per 60s)
- **WHEN** the user opens billing settings
- **THEN** the current period shows the cumulative token count and estimated cost

### Requirement: Webhook receiver
The Tauri shell SHALL expose a local HTTP endpoint (or register a custom protocol handler) that receives Stripe webhook events. The endpoint SHALL verify the webhook signature (Stripe signing secret) before accepting the event. Accepted events SHALL update the local `tier` record: `checkout.session.completed` → set tier, `invoice.paid` → extend period, `customer.subscription.updated` → update seats/tier, `customer.subscription.deleted` → revert to free.

#### Scenario: Webhook updates tier
- **GIVEN** a user whose subscription was upgraded server-side
- **WHEN** Stripe fires `customer.subscription.updated` with `tier=team`
- **THEN** the webhook receiver verifies the signature, accepts the event, and the local `tier` record updates to `team`

#### Scenario: Invalid webhook rejected
- **GIVEN** a webhook request with an invalid signature
- **WHEN** the receiver processes it
- **THEN** the event is rejected (no tier change) and logged

### Requirement: Billing settings panel
The shell SHALL provide a billing settings panel (opened from the gallery menu or `⌘⇧B`) showing: current plan name and price, current period usage (tokens + estimated cost), a list of past invoices (date, amount, status), and an "Upgrade" / "Manage" button. The panel SHALL read from the local `tier` record and the MCP server (for invoices).

#### Scenario: Panel shows usage
- **GIVEN** a Pro user who has consumed 50,000 tokens this period
- **WHEN** they open billing settings
- **THEN** the panel shows "Pro — $40/mo", "50,000 tokens (~$2.00)", and a list of invoices

### Requirement: Stripe best-practices compliance
The integration SHALL follow the Stripe best-practices skill: use a **Restricted API key** (`rk_` prefix), never pass `payment_method_types` (let Stripe dynamically determine methods), instantiate a `StripeClient` (not the deprecated global pattern), and pass `integration_identifier` on Checkout Session creation. The latest Stripe API version SHALL be used (`2026-07-29.dahlia`).

#### Scenario: No payment_method_types
- **GIVEN** any Stripe API call in the integration
- **THEN** none include `payment_method_types` (Stripe determines methods dynamically)

#### Scenario: Restricted key used
- **GIVEN** the integration's API key
- **THEN** it starts with `rk_` (Restricted API Key), not `sk_`
