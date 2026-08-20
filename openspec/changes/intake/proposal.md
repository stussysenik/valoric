# Proposal: intake (English in, website out — the product front door)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `golem` (the provider seam,
> built — Cerebras live, 10/10 valid on held-out prompts), `kernel` (both
> gates), `ledger` (the op stream), `serve` (the renderer the candidate is kept
> into). Blocks nothing. Origin: user direction 2026-08-20 — *"we need to sell
> the one thing... the user uses English and writes input and Valoric acts as the
> frontend generation algorithm... figure out the right combinations and present
> them... set theory style of frontend generation... think about how humans have
> been operating or thinking."*

## Why

**The product is a text box that returns a website.** A person running a
restaurant, a shop, a portfolio describes what they need in English; Valoric
returns a working, good-looking, live site. That is the one thing — the Unix
tool, the sellable organ. Everything else (the canvas, the graph, the studio)
is the hand-edit layer a power user reaches *after* the site exists; it is not
the front door, and it is not what a paying client sees.

Three findings decide the shape, and each is measured rather than assumed:

1. **A prompt box is the wrong instrument, and the reason is measured.** The
   gulf of envisioning (CHI 2024) decomposes into a capability gap (*what can it
   do*), an instruction gap (*how do I say it*), and an intentionality gap
   (*what will come back*). A free-text box fails all three at once. A **form**
   closes the capability gap by construction: the fields that exist are the
   things that can be said. Valoric can afford this where incumbents cannot,
   because its lexicon is closed and about a hundred words (D53) — the form is a
   rendering of the grammar, so a person who can read the form knows what the
   system can do.
2. **The form must be generated, not scripted** (D49). A fixed questionnaire is
   a template, and a template is fatal the moment it is load-bearing: it cannot
   express the set of valid answers a real business has. So each answer
   conditions the next field set, the whole exchange is conditioned on the
   project's ledger history (state = fold(ledger), D32), and the second ask in a
   session is cheaper than the first because the interview lands the customer at
   a *point* in the typed space and every later ask is a transformation from
   there (D56). This is the set-theory angle: the person's answers define the
   set of valid sites, and the interview enumerates that set one field at a
   time.
3. **The candidate is kept per node, not per document.** A proposal that is 80%
   right is kept at 80% rather than re-rolled — that is the regeneration-roulette
   wound closed at the interaction layer. The ghost renders *over* the live
   artifact before anything is written (feedforward, CHI 2013), so the person
   sees what will happen before committing.

## What changes

The interview is **the product's front door** — a stack of typed rows the
person fills, generated per answer, that ends in a candidate website facing the
gates. It is not a demo for the canvas; it is the thing a paying client uses.

- **`golem/Intake.hx`** (exists: types + seed) — gains `readFields(bytes)` (parse
  a provider reply into a field set or `null`), and `ask(answered)` (assemble
  the answered form into the one prompt string). These are the two pure
  functions the spec already requires and the code does not yet carry.
- **`golem/Golem.hx`** — gains one call shape: `fields(answered)` returns the
  next field set for a partially answered form, through the existing provider
  seam, key handling and repair bound. No new provider code.
- **`ui/Intake.hx`** (new) — the surface: the field rows, the drop target, the
  proposal's ghost, the accept/refuse controls. Built from the same block
  library as every other panel (D40).
- **`kernel/ir/Ir.hx`** — the asset node kind and its typed aspect, if `data`
  has not already landed it.
- **`ui/Shell.hx`** — the intake's registry entries, and the language line in
  the cuff (the same organ at a selection instead of at the document).

### The lifecycle

`Ask → Draft → Ghost → Kept` — one closed enum, one value in session state.

- **Ask** — fields render, the person answers, images drop. Nothing proposed,
  nothing billed.
- **Draft** — the answered form goes to the proposer, which returns bytes. Gate
  1 (schema parse) and gate 2 (graph type-check) run, plus the face lint. A
  failure returns the path-qualified error and retries within the existing
  ≤2-attempt bound; a document that fails both attempts is **unrepresentable and
  therefore unbillable**.
- **Ghost** — the candidate renders *over* the live artifact, clearly marked as
  pending. Nothing written to the ledger. The person sees what will happen
  before committing.
- **Kept** — acceptance writes the candidate as ledger ops, **per node**: the
  ghost's parts each carry keep and drop, so a partly-right proposal is kept
  partly.

At no point does the artifact stop being live, and at no point is a spinner the
only feedback.

## What does not change

- **No new provider work.** The seam, the key, the repair bound and the
  scorecard are `golem`'s and already green.
- **The canvas is not the product.** The canvas is the hand-edit layer a power
  user reaches after the site exists. The intake is the front door a paying
  client meets. Conflating the two is the failure mode this reframing removes.
- **No nearest-neighbour template application.** The interview may propose a
  starting archetype; the candidate always faces both gates, and no match is
  ever load-bearing for correctness.

## Risks

1. **A generated form is a form the user cannot predict.** Mitigated by the
   field set being drawn from the closed lexicon and by every field being one of
   four typed kinds.
2. **The interview becomes a wizard nobody can leave.** Mitigated by the
   pick-up-and-play law: the artboard is live and editable at every step, the
   interview can be dismissed at any field, and dismissing keeps every answer
   already given as ledger state to resume from.
3. **Image intake invites a raster product.** Mitigated by the leaf rule: an
   image is a typed node with grips, and no proposal may return pixels where
   structure was asked for.
