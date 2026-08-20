# Spec: Serve Error Propagation

## Requirement: foldCreation SHALL return refusal as data

### Scenario: Successful fold returns Rt

GIVEN a stored creation with valid document
WHEN `Serve.foldCreation(id)` is called
THEN the result is `SOk(rt)` where `rt` is the folded runtime

### Scenario: Parse refusal is returned as data

GIVEN a stored creation with corrupt document that fails gate 1
WHEN `Serve.foldCreation(id)` is called
THEN the result is `SRefusal(refusal)` where `refusal.gate == G1Shape`

### Scenario: Missing creation returns refusal

GIVEN no creation at the given id
WHEN `Serve.foldCreation(id)` is called
THEN the result is `SRefusal(refusal)` where `refusal.msg` names the missing creation

## Requirement: renderPage SHALL render refusal text on failure

### Scenario: Successful render returns HTML

GIVEN a stored creation with valid document
WHEN `Serve.renderPage(id)` is called
THEN the result is an HTML string with the embedded runtime

### Scenario: Failed render returns refusal page

GIVEN a stored creation with corrupt document
WHEN `Serve.renderPage(id)` is called
THEN the result is an HTML string containing the refusal text (gate + path + msg)
AND the HTTP status is 400, not 200

## Requirement: handle SHALL return structured error JSON

### Scenario: Successful handle returns {ok: true, html}

GIVEN a stored creation with valid document
WHEN `Serve.handle(id)` is called
THEN the result is `haxe.Json.stringify({ok: true, html: ...})`

### Scenario: Failed handle returns {ok: false, gate, path, msg}

GIVEN a stored creation with corrupt document
WHEN `Serve.handle(id)` is called
THEN the result is `haxe.Json.stringify({ok: false, gate: "G2Graph", path: "root.kids[0]", msg: "..."})`

## Requirement: Sites.handle SHALL distinguish corrupt from missing

### Scenario: Corrupt creation appears in list with error marker

GIVEN a stored creation with corrupt document
WHEN `Sites.handle()` lists it
THEN the entry includes an `error` field with the refusal msg
AND the list still returns 200 (partial success)

### Scenario: Missing creation does not appear

GIVEN no creation at a path
WHEN `Sites.handle()` lists it
THEN the entry is absent (not an error — it was never created)

## Normative

- **Face Law**: The refusal text is a noun or value, not prose. No "sorry", no explanation.
- **Determinism** (D86): Same corrupt document, same refusal text, same bytes.
- **Compiler Law** (D137): Haxe's exhaustive match ensures both `PApp` and `PRefusal` are handled.
