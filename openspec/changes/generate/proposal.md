# Proposal: Customer-Facing Generation Flow

## Why

The workbench is fully done. The golem seam is live (Cerebras + Groq). The
server (`valoricd`) serves on loopback with CRDT sync. The emit registry has
seven targets. The kernel is verified. What is not built is the front door a
person walks through to get a running website.

Today, generation lives on the **PChat** page of the workbench — a panel an
operator reaches after they already know the product. That is the wrong shape
for a customer. A customer does not want a workbench. She wants a sentence, a
preview, and a URL she can send to her customers.

This change builds that front door.

## What

A **Generate** surface — a single page a person lands on, describes her business
in one sentence, and gets a live website she can preview, edit minimally, and
publish to a public URL. The flow is:

1. **Land** on a public page (static HTML, Haxe-served).
2. **Describe** the business in one sentence.
3. **Generate** — the sentence goes to the golem seam; the bytes return; gate 1
   and gate 2 judge them; a passing document renders live in an iframe.
4. **Preview** — the running creation, served with its runtime, so buttons
   work and navigation is real.
5. **Publish** — the creation is assigned a public URL. The URL is a claim about
   a machine; the operator supplies the machine (domain, TLS, hosting).
6. **Manage** — a list of the operator's creations, each with its URL, edit
   link, and delete.

The change does NOT build auth, accounts, payments, or multi-tenancy. Those are
later changes. This is the smallest whole thing that takes a stranger from "I
have a business" to "I have a URL."

## Scope

In:
- A `Generate` page in the workbench (a new `PageKind` or a route outside the
  page model).
- A public landing page (static, Haxe-served).
- A prompt input wired to the existing `Golem.spawn` seam.
- A preview surface (iframe serving `Site.html` with `runtime=true`).
- A publish action that assigns a URL and stores the creation.
- A management list (the operator's creations).

Out:
- Auth, accounts, login.
- Payments or billing.
- Customer editing of the generated IR (she regenerates, not rewrites).
- SEO, analytics, custom domains (the operator supplies these).
- Mobile apps, desktop shells, native anything.

## Monetization shape

The product is a hosted website. The operator pays monthly for hosting and the
right to regenerate. The first invoice is a client invoice (Stripe deferred to a
a later change). The gate is the URL: no URL before the operator supplies a
machine; no machine before she says she will pay.
