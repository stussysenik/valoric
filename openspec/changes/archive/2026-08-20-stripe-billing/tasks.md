# Tasks: stripe-billing

## 1. Tier model

- [ ] 1.1 Define `tier` record: `{ tier: Free|Pro|Team, seats, usageTokens, periodStart }`
- [ ] 1.2 Persist `tier` to local prefs; read on boot (no network gate on actions)
- [ ] 1.3 Implement feature gating: Free → max 3 projects, no sync; Pro → unlimited + sync; Pro/Team → metered generation; Team → shared workspaces + audit log

## 2. Stripe MCP integration

- [ ] 2.1 Configure Stripe MCP server (mcp.stripe.com) in the agent's MCP config
- [ ] 2.2 Use Restricted API key (`rk_` prefix), never `sk_`
- [ ] 2.3 Instantiate `StripeClient` (not global pattern)
- [ ] 2.4 Use latest API version (`2026-07-29.dahlia`)
- [ ] 2.5 Never pass `payment_method_types` (dynamic methods)

## 3. Checkout flow

- [ ] 3.1 Implement `stripe.checkout(tier)` — create Checkout Session via MCP, pass `integration_identifier`
- [ ] 3.2 Open Stripe-hosted checkout URL in system browser
- [ ] 3.3 On `checkout.session.completed` webhook → update local `tier` record

## 4. Usage-based billing

- [ ] 4.1 Implement `stripe.usage(tokens)` — report metered usage via MCP
- [ ] 4.2 Throttle usage reports to once per 60 seconds
- [ ] 4.3 Track LLM tokens (input + output) per generation event
- [ ] 4.4 Display current period usage in billing settings panel

## 5. Webhook receiver

- [ ] 5.1 Expose local HTTP endpoint (Tauri) or custom protocol handler for Stripe webhooks
- [ ] 5.2 Verify webhook signature (Stripe signing secret) before accepting
- [ ] 5.3 Handle events: `checkout.session.completed`, `invoice.paid`, `customer.subscription.updated`, `customer.subscription.deleted`
- [ ] 5.4 Reject invalid signatures; log all webhook attempts

## 6. Billing settings panel

- [ ] 6.1 Create billing settings panel (`⌘⇧B` or gallery menu)
- [ ] 6.2 Show: current plan + price, period usage (tokens + cost), invoice list
- [ ] 6.3 Upgrade / Manage button → triggers checkout flow

## 7. Verification

- [ ] 7.1 Free user blocked at 4th project with upgrade prompt
- [ ] 7.2 Upgrade → checkout opens → payment → tier updates on webhook
- [ ] 7.3 Generation reports usage (throttled to 60s)
- [ ] 7.4 Invalid webhook signature rejected
- [ ] 7.5 No `payment_method_types` in any Stripe call
- [ ] 7.6 API key starts with `rk_`
