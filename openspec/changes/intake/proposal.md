# Proposal: intake (the interview is the front door)

> **Language: Haxe 4.3.x — D1 agreed.** Depends on: `grain` (the instrument the
> proposer speaks through), `golem` (the provider seam, built — Cerebras live,
> 10/10 valid on held-out prompts), `kernel` (both gates), `ledger` (the op
> stream). Blocks nothing. Origin: user direction 2026-07-30 — *"we're creating
> the onboarding demo in the form filling or interview call it whatever we
> gather and also accept image aspects and all… that's a clearly fundable
> idea"*, on D81 (*the demo is one interview*) and D86 (*nLPCLI and the
> interview are the same organ*).

## Why

**The artifact shown to a customer is a conversation that ends in a running
app.** D81 named it; nothing implements it. `golem/` can already propose a valid
document from one prompt string, and `grain` gives that proposal an instrument
to arrive through — but there is no front door, so the first thing a person
meets is an empty artboard and a decision they have not been helped to make.

Three findings decide the shape, and each is on the record rather than assumed:

1. **A prompt box is the wrong instrument, and the reason is measured.** The
   gulf of envisioning (CHI 2024) decomposes into a capability gap (*what can it
   do*), an instruction gap (*how do I say it*), and an intentionality gap
   (*what will come back*). A free text box fails all three at once. A **form**
   closes the capability gap by construction: the fields that exist are the
   things that can be said, so a person who can read the form knows what the
   system can do. Valoric can afford this where incumbents cannot, because its
   lexicon is closed and about a hundred words (D53) — the form is a rendering
   of the grammar.
2. **The form must be generated, not scripted** (D49). A fixed questionnaire is
   a template, and a template is the thing D81's own recorded counter warns
   about: nearest-neighbour matching is safe as a *proposal* and fatal the
   moment it is load-bearing. So each answer conditions the next field set, the
   whole exchange is conditioned on the project's ledger history (state =
   fold(ledger), D32), and the second app in a session is cheaper than the first
   because the interview lands the customer at a *point* in the typed space and
   every later ask is a transformation from there (D56).
3. **Images are input, and the substrate already says how.** Standard formats
   embed as typed asset nodes referencing bytes (D55) — no parallel asset
   pipeline. An image dropped into the interview is therefore not a special
   case: it becomes a typed node, it carries its intrinsic aspect as a typed
   value, and it gets grips and inspector rows like every other part the moment
   it lands.

## What changes

The interview is **the instrument at document grain with no selection yet**. It
is not a second surface, and it is not chat: it is a stack of typed rows the
person fills, generated per answer, that ends in a candidate document facing the
gates.

- **`golem/Intake.hx`** (new, pure) — the `Field` type and the `Answer` record;
  assembly of the answered form into the proposer's prompt; parsing of the
  proposer's reply into either the next field set or a candidate document. No
  network, no DOM, so it is tested under `--interp` against fixtures.
- **`golem/Golem.hx`** — one added call shape: `fields()` returns the next field
  set for a partially answered form. The existing provider seam, key handling
  and repair bound are unchanged.
- **`ui/Intake.hx`** (new) — the surface: the field rows, the drop target, the
  proposal's ghost, and the accept/refuse controls. Built from the same block
  library as every other panel (D40).
- **`kernel/ir/Ir.hx`** — the asset node kind and its typed aspect, if `data`
  has not already landed it; the change carries the seam either way because
  schema outranks projections and cannot be retrofitted.
- **`ui/Shell.hx`** — the intake's registry entries, and the language line in
  the cuff, which is the same organ at a selection instead of at the document.

### The lifecycle, and why it has these four states

`Ask → Draft → Ghost → Kept` — one closed enum, one value in session state.

- **Ask** — fields render, the person answers, images drop. Nothing is proposed
  yet and nothing is billed.
- **Draft** — the answered form goes to the proposer, which returns bytes.
  Gate 1 (schema parse) and gate 2 (graph type-check) run, plus the face lint.
  A failure returns the path-qualified error and retries within the existing
  ≤2-attempt bound; a document that fails both attempts is **unrepresentable and
  therefore unbillable** — the sentence no incumbent can say.
- **Ghost** — the candidate renders *over* the live artifact, at document grain,
  clearly marked as pending. Nothing has been written to the ledger. This is
  feedforward (CHI 2013): the person sees what will happen before committing,
  which is the mechanism the `Thinking…` pill replaces with nothing.
- **Kept** — acceptance writes the candidate as ledger ops. Acceptance is **per
  node, not per document**: the ghost's parts each carry keep and drop, so a
  proposal that is 80% right is kept at 80% rather than re-rolled. That is the
  regeneration-roulette wound (§3) closed at the interaction layer.

At no point does the artifact stop being live (Tanimoto level 4), and at no
point is a spinner the only feedback.

### The face lint is the third gate, and it is a decision to record

The two gates prove the document is *valid*. They do not prove it is *good*: a
proposal can type-check and still put 18px chrome type on a tinted neutral, and
D73 already measured that valid does not yet mean useful. This change runs the
existing face lint over every proposal as a third gate, so a generated surface
inherits the design laws the way it inherits the type laws — canon §2's "a rule
(`validate()`)" applied to generation.

**This is a new decision and it is filed as such** (`DOCS/DECISIONS.md`, D88
proposed, Claude-originated, 0.85): it strengthens the billing law rather than
weakening it — a proposal refused by the face lint costs the user nothing, same
as one refused by the type checker — but it does mean the golem can be refused
for taste, and the user should say whether that is wanted before it hardens.

## What does not change

- **No new provider work.** The seam, the key, the repair bound and the
  scorecard are `golem`'s and already green.
- **No multi-client real time.** Concurrent editing is CRDT-shaped ledger work
  at years 2–3 and must not ride in on the word *session* (D86 layer 3).
- **No nearest-neighbour template application.** The interview may propose a
  starting archetype; the candidate always faces both gates, and no match is
  ever load-bearing for correctness (D81's recorded counter).

## Risks

1. **A generated form is a form the user cannot predict.** Mitigated by the
   field set being drawn from the closed lexicon and by every field being one of
   four typed kinds — a person sees a control they already know how to operate,
   and the same field never renders two ways.
2. **The interview becomes a wizard nobody can leave.** Mitigated by the
   pick-up-and-play law: the artboard is live and editable at every step, the
   interview can be dismissed at any field, and dismissing keeps every answer
   already given as ledger state to resume from.
3. **Image intake invites a raster product.** Mitigated by the leaf rule from
   `grain`: an image is a typed node with grips, and no proposal may return
   pixels where structure was asked for. An image is a *source* for the
   interview, never its output.
