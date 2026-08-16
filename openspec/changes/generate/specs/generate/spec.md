# Spec: Generate

> A customer-facing generation flow. A person lands on a page, describes her
> business in one sentence, and gets a live website she can preview, name, and
> publish to a public URL.
>
> Language: Haxe (D1). Depends on: `golem`, `ship`, `Site`, `Store`.

## 1 · Flow

```
Land → Describe → Generate → Preview → Publish → Manage
```

1. **Land.** A static HTML page (`bin/generate.html`) served by the existing
   `serve.sh`. No workbench chrome, no page rail, no panels. One sentence in
   the hero: what the product is and what the person will get.
2. **Describe.** A single text input. The label is a noun (Face Law: ≤32
   chars): "Your business". Placeholder: "A ramen bar in Sapporo". One button:
   "Generate".
3. **Generate.** On submit, the sentence goes to `Golem.spawn` through the
   injected `Wire`. The wire is `Wires.post` (sys) or `Wires.xhr` (js) — the
   same one `PChat` already uses. The bytes face gate 1 then gate 2. A refusal
   renders inline (not a toast, not a dialog): the sentence the gate wrote,
   where it failed.
4. **Preview.** A passing document renders in an iframe. The iframe `src` is
   `/c/<creation>?rt=1` — the existing `Site.html` with `runtime=true`, so
   buttons work and navigation is real. Below the iframe: a text input for the
   site's name and two buttons: "Edit" and "Publish".
5. **Publish.** "Publish" assigns a URL. The URL is a claim about a machine; the
   operator supplies the machine. This surface asks for a host
   (`shop.example.com`), writes the mapping `host → creation` to the store, and
   prints the live URL. No DNS, no TLS, no hosting — those are the operator's
   standing `USER` gate (ship tasks 9).
6. **Manage.** A `/sites` page lists every creation the operator has published:
   its name, its URL, and a "Delete" button. The list reads `Store.dir(root)`.

## 2 · Pages

### 2.1 `generate.html` (landing + describe + generate)

One HTML file, Haxe-served, achromatic chrome (Face Law: neutral surfaces, the
four crayons only for state). Structure:

- **Header.** `Valoric` (noun, the product's name). No nav.
- **Hero.** One sentence (value): "A website from a sentence." One line below
  (noun): what it costs and how long it takes. "$29/mo · 60 seconds".
- **Input.** Text field, id `prompt`, label "Your business". Button
  `id="go"`, label "Generate".
- **Status.** Empty until something happens. Running: "Generating…" with the
  prompt echoed. Refusal: the gate's `render()` text. Done: empty (the preview
  replaces it).
- **Preview mount.** Empty until a document passes. After: an iframe filling
  the work area (60/30/10: 60 the preview), a name input, and the two buttons.

### 2.2 `/c/<creation>` (existing, unchanged)

`Site.html` with `runtime=true`. Already built. Buttons work, navigation is
real, the evaluator is embedded. The only change: it is now reachable from a
public flow, not just the workbench.

### 2.3 `/sites` (manage)

A list. Each row: name (editable inline), URL (a link, `target=_blank`),
"Delete". Reads `Store.dir(root)` and renders one row per creation. Empty
state: real structure with zero rows — "No sites yet. Generate your first."

## 3 · Wire

The flow talks to the kernel over HTTP, the same way `Valoricd` already serves.
No new endpoints. The existing routes carry every act the flow needs:

| Act | Method | Route | Already exists |
|-----|--------|-------|---------------|
| Generate | POST | `/v0/generate` | No — new, task 1 |
| Serve page | GET | `/c/<creation>` | Yes (`Valoricd.handlePage`) |
| List sites | GET | `/v0/sites` | No — new, task 2 |
| Delete | DELETE | `/c/<creation>` | No — new, task 3 |
| Publish | POST | `/v0/publish` | No — new, task 4 |

The `/v0/generate` handler is a thin shell: it calls `Golem.spawn` with the
picked provider and the posted prompt, runs `Repair.parseWithRepair`, and
returns the canonical document bytes or the pathed refusal. The kernel owns the
grammar; this handler only relays.

## 4 · Generate handler

```
POST /v0/generate
body: { prompt: String }
200: { ok: true, doc: String (canonical IR bytes) }
400: { ok: false, gate: "G1Shape"|"G2Graph", path: String, msg: String }
```

- Pick the provider: `Reg.pick(read)` walks `Reg.order()`, takes the first row
  whose key is present. No key → `PNone` → `{ok:false, gate:"G1Shape",
  path:"golem/provider", msg: "No LLM key. Set CEREBRAS_API_KEY or GROQ_API_KEY."}`.
- Build the wire: `Wires.post(host, port)` for sys, `Wires.xhr(host)` for js.
  The host is the same origin the page was served from.
- Run `Golem.spawn(provider, wire, prompt, answer)`.
- On `ABytes(b)`: run `Repair.parseWithRepair(b, provider, wire)`. Return the
  canonical `Ser.serializeApp` of the parsed `App`.
- On `ANo(no)`: return the refusal as 400.

## 5 · Publish handler

```
POST /v0/publish
body: { creation: String, host: String }
200: { ok: true, url: "https://<host>/c/<creation>" }
400: { ok: false, msg: String }
```

- Validate: `creation` must exist in `Store.dir(root)`. `host` must be a valid
  host (no scheme, no path, no port — `example.com`, not `https://`).
- Write the mapping: `Store.link(root, host, creation)`. One host maps to one
  creation; a second publish of the same host overwrites (the operator is
  renaming, not multihoming).
- Return the URL.

## 6 · Delete handler

```
DELETE /c/<creation>
200: { ok: true }
404: { ok: false, msg: "No such creation." }
```

- `Store.erase(root, creation)`. Idempotent: a second delete of the same
  creation returns `{ok:true}` (it is already gone, which is what was asked).

## 7 · List handler

```
GET /v0/sites
200: { ok: true, sites: [{creation:String, name:String, host: String?}] }
```

- `Store.dir(root)` → for each creation, read its name (the first text node's
  content, or "Untitled") and its host (from `Store.links(root, creation)`).

## 8 · Client (js)

The `generate.html` page is static HTML + a `generate.js` script. The script:

1. On `go` click: `POST /v0/generate` with the prompt.
2. On 200: set the iframe `src` to `/c/<creation>?rt=1`. The creation id is the
   SHA-256 of the canonical bytes (the same genesis hash `Store` already uses).
3. On 400: render `path + ": " + msg` in the status area, in the refusal crayon.
4. On "Publish": prompt for a host (a text input, not `window.prompt` — Face
   Law forbids instruction), then `POST /v0/publish`. Print the URL as a link.
5. On "Edit": open the workbench at `/bin/dom.html#flow=<creation>` — the
   existing workbench, seeded with the creation. The operator already knows the
   workbench; this is the escape hatch for the parts the simple flow cannot do.

## 9 · Face Law

- Every string a person sees is a noun, a value, or a ≤2-word command. The
  input label is "Your business" (noun). The button is "Generate" (command).
  The status is a value ("Generating…") or a refusal (`golem/G1Shape/...`).
- No second person. No "you", no "your app", no "press the buttons".
- No roadmap state. No "coming soon", no "not built", no "yet".
- No IR vocabulary on the generate page. "Node", "edge", "cell", "slot",
  "stack" live in the workbench, not here.
- The 60/30/10 holds: the preview is the work (60), the name + buttons are the
  controls (30), the status strip is the state (10).
- Empty states show real structure with zero rows. "No sites yet." not a
  sentence about the future.

## 10 · Totality

Every handler is total. No act throws. A partial state (a publish with no
creation, a delete with no target) is a valid state modelled as a refusal, not
a transient error. Gateable: seeded random creation ids, asserting every
intermediate both compiles and renders.

## 11 · Gates

- `bash generate/verify_generate.sh` — the subsystem gate.
  - Wire: a generate call against a taped wire (no socket) returns the canned
    document; a refusal call returns the pathed refusal.
  - Handler: a generate with `PNone` returns a 400 naming the variables it
    looked for.
  - Publish: a publish of a nonexistent creation returns a 400.
  - List: an empty store returns `{ok:true, sites:[]}`.
  - Delete: a delete of a missing creation returns `{ok:true}`.
  - The gate prints what IS and IS NOT proven, and the NOT PROVEN lines are
    honest: "a live LLM call has never completed from this handler" stays named
    until it runs.

## 12 · What is NOT in scope

- Auth, accounts, login. The operator is the only person who uses this surface
  today; she is already at the machine.
- Payments. The first invoice is a client invoice; Stripe is a later change.
- Customer editing of the IR. She regenerates, not rewrites. "Edit" opens the
  workbench for the operator, not the customer.
- SEO, analytics, custom domains. The operator supplies these.
- Mobile apps, desktop shells. The generate page is web-only; the workbench
  already has native shells.
