# summon — NOTES

## Design answers (teacher, 2026-07-31), with confidence

1. **Key seam: the daemon relays (0.85).** A page cannot hold a secret in
   shipped bytes, the provider's CORS policy is not ours, and `valoricd` is
   already the hosted seam the $40 tier is (canon 21/22) — so the key lives in
   the daemon's environment and the face speaks to `/v0/golem`. Verbatim body
   relay both ways keeps `Golem.answer` the single response parser. The
   alternative (per-user key typed into the page, direct XHR to Cerebras) was
   rejected: it fails on CORS at the provider, and it puts the secret in page
   memory of a surface whose bytes are served.
2. **Prompt-vs-chrome boundary (0.9).** The law binds what the product prints,
   never what the person types — the prompt has the same standing as text
   inside a creation. Chrome around the field: `Golem` (noun), `Accept`/
   `Reject` (commands), strip values. No placeholder: a placeholder is a chrome
   string that instructs.
3. **Pending under D44/D68 (0.8).** Waiting is a true value — `golem 1.2s` in
   the strip's existing gesture region (`#note`), rewritten in place; no
   region's box moves. Faults render through `say()` with the existing
   `golem/cerebras/<fault>` path; Q-golem-1 untouched.
4. **Undo (0.95).** Accept = `Doc.morph` → `into()` → one `Op` with inverse
   patches → existing `walk()`. Zero new undo code; the spec's scenario proves
   pre-accept bytes return under `edit.undo`.
5. **Provenance (0.9).** `Writer {Human, Golem, Import}` and
   `EventKind {…, Accept, Reject}` already exist; `Ops.coalesce` already
   closes an op on writer change. The only code change is `Log.emit` growing
   an optional writer (it hardcodes `Human` today). Accept/Reject events carry
   writer `Human` — the verdict is the person's; the `Struct` op event carries
   `Golem` — the authorship is the golem's.

## Named limits

- **N1 — the relay serializes the daemon.** `valoricd` handles one connection
  at a time (`sync/Valoricd.hx:51-55`); a provider call takes seconds, during
  which the daemon serves nothing else. Acceptable for one person on loopback;
  a hosted relay needs the concurrency `ship` already defers.
- **N2 — the no-key answer wears the provider's error shape.** Chosen so one
  parser reads both sides of the relay; it is a declared fault channel, not a
  fabricated transcript, and the message names `GOLEM_KEY`. If this reads as
  too clever, the alternative is a `Fault` branch for relay-config — which
  widens a closed enum and touches Q-golem-1's territory.
- **N3 — origin check is a courtesy fence, not auth.** Loopback bind plus a
  loopback-`Origin` check stops a drive-by web page from burning quota; it is
  not an account model. DNS-rebinding-grade hostility is out of scope with
  public hosting itself.
- **N4 — grammar refusals and human rejections share `EventKind.Reject`.**
  Distinguished by the `p` prefix (`golem/` vs a document path). No schema
  widening; if the corpus later needs them typed apart, that is an events
  decision, not a surface one.
- **N5 — a proposal is judged blind in v0.** The strip presents that a
  proposal stands, not what it looks like; artboard preview belongs to the
  designer-process change (D49, gated on its scholar pass — deliberately not
  cited by any requirement here).
- **N6 — the two-target fault-name divergence stands.** Sys names a completed
  non-2xx `Net`, js reads the body and may name it `Quota` (archive N/Q-golem-3
  finding). The relay does not close it and no gate leg may.

## Open questions

- **Q-summon-1 (2026-07-31, user).** `cmd+g` collides with the macOS
  find-again convention. Nothing in Valoric binds ⌘G today and the keymap is
  data (one row in `binds`), so the cost of a veto is one line. Claude's
  confidence ⌘G is right anyway: 0.6. Closed by a word in review; not
  blocking.
- **Q-golem-1, Q-golem-2** — unchanged, parked, specced around. The Q-golem-2
  sitting now also proves the relay leg (task 6.1).
