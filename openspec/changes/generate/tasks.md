# Tasks: Generate

> Language: Haxe (D1). Depends on: `golem`, `ship`, `Site`, `Store`.
> Gate: `generate/verify_generate.sh`.

MATLAB law: one step → compile → run its test → inspect the state → next.
Never commit or stage. If the spec is ambiguous, write the question to
`openspec/changes/generate/NOTES.md` and stop that task.

## Built (student session)

- [ ] 1. **Generate handler.** `sync/Generate.hx` — a thin shell over the golem
      seam. `apply(store, prompt, host, port, back)` picks the provider
      (`Reg.pick`), builds the wire (`Wires.post`/`Wires.xhr`), runs
      `Golem.spawn` + `Repair.parseWithRepair`, returns `{ok, doc}` or
      `{ok:false, gate, path, msg}`. PNone returns a refusal naming every
      variable in `Reg.order()`. Pure and total — no socket in this file; the
      wire is injected.

- [ ] 2. **List handler.** `sync/Generate.hx` — `sites(store)` returns
      `[{creation, name, host}]` from `Store.dir` + `Store.links`. Empty store
      returns `[]`.

- [ ] 3. **Delete handler.** `sync/Generate.hx` — `erase(store, creation)` calls
      `Store.erase`. Idempotent: a missing creation returns `{ok:true}`.

- [ ] 4. **Publish handler.** `sync/Generate.hx` — `publish(store, creation, host)`
      validates the creation exists and the host is a bare host (no scheme, no
      path), writes `Store.link`, returns `{ok, url}`.

- [ ] 5. **Wire the routes into `Valoricd`.** Four new cases in
      `Valoricd.handle`: `POST /v0/generate`, `GET /v0/sites`,
      `DELETE /c/<creation>`, `POST /v0/publish`. Each calls the matching
      function from `Generate.hx` and frames the JSON response.

- [ ] 6. **`bin/generate.html`.** One static HTML file. Header (`Valoric`),
      hero (value sentence + price), text input `id="prompt"`, button `id="go"`,
      status mount, preview iframe (name input + "Edit" + "Publish" buttons).
      Achromatic chrome, Face Law strings only. Served by the existing
      `serve.sh` static handler.

- [ ] 7. **`bin/generate.js`.** Client script. On `go`: `POST /v0/generate`,
      on 200 set iframe `/c/<creation>?rt=1`, on 400 render refusal. On
      "Publish": ask for a host (inline input, not `window.prompt`), `POST
      /v0/publish`, render the URL as a link. On "Edit": open
      `/bin/dom.html#flow=<creation>`.

- [ ] 8. **`bin/sites.html` + `sites.js`.** Management page. `GET /v0/sites`,
      render one row per creation (name, URL link, "Delete"). Empty state shows
      "No sites yet."

- [ ] 9. **Link store.** `Store.link(root, host, creation)` and
      `Store.links(root, creation)` — a second file in the creation dir,
      `links.json`, keyed by host. One host maps to one creation; republish
      overwrites. `Store.existing` already keys by creation id; this adds a
      reverse index.

- [ ] 10. **Gate.** `generate/verify_generate.sh`. A generate call against a
       taped wire returns the canned document; a refusal call returns the
       pathed refusal. A generate with PNone returns a 400 naming the
       variables. A publish of a missing creation returns a 400. An empty
       sites list returns `[]`. A delete of a missing creation returns
       `{ok:true}`. Prints what IS and IS NOT proven; the NOT PROVEN lines
       are honest (live LLM call untested from this handler).

- [ ] 11. **Wire the gate.** `v` (`verify`) runs `generate/verify_generate.sh`.
       Root `verify.sh` includes it. Fails fail the session.
