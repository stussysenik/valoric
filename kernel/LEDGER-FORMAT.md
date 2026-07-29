# Valoric Ledger Format (v0)

The ledger is the append-only, user-owned record of every mutation in a Valoric
creation. It lives as three files in the ledger directory.

## Files

### `ledger/events.jsonl`

One JSON record per line, appended-only. Each record is a canonical JSON object
with exactly these fields, sorted lexicographically:

| Field | Type | Description |
|-------|------|-------------|
| `i`   | int  | Monotonic event index (0-based) |
| `t`   | int  | Logical tick (injected by caller, never wall-clock) |
| `w`   | str  | Writer: `"human"`, `"golem"`, or `"import"` |
| `k`   | str  | Kind: `"key"`, `"pointer"`, `"struct"`, `"mark"`, `"accept"`, or `"reject"` |
| `p`   | obj  | Opaque payload (typed in IR but opaque to the ledger) |

No other fields are permitted. Integers only — no floating-point values.

If the final line is truncated, the ledger reader skips it and reports the
byte range.

### `ledger/versions.jsonl`

One JSON record per line, appended-only. Each record:

| Field     | Type    | Description |
|-----------|---------|-------------|
| `v`       | str     | Version hash (see Hash Recipe) |
| `parents` | [str]   | Parent version hashes (empty array for genesis) |
| `ops`     | [str]   | Op IDs that constitute this version |

No other fields are permitted. `v` is derived, never chosen: a record whose
`v` does not equal its recomputed hash is refused, not repaired.

### `ledger/HEAD`

A single file containing the version hash of the current HEAD. One line,
trimmed.

## Canonicalization

All JSON records use canonical form:
- Object keys sorted lexicographically by UTF-8 byte order
- No insignificant whitespace between tokens
- UTF-8 encoding
- Integers only (floats are refused by type)

## Hash Recipe

One recipe, applied to each record at the field that carries its own hash:
SHA-256 hex of the record's canonical JSON bytes with that field set to the
empty string `""`. Emptying rather than omitting keeps the key set closed, so
the hashed bytes are the record's own shape.

| Record  | Hashed field | Hashed bytes |
|---------|--------------|--------------|
| Op      | `id`         | the op's canonical JSON with `id` set to `""` |
| Version | `v`          | `{"ops": [...], "parents": [...], "v": ""}` |

A version hash therefore covers its op ids and its parents and nothing else.
Parents carry their own hashes, so the chain is transitive: naming a version
names the whole history reachable from it.

Two consequences bind every writer:

- **Names are derived.** A version's identifier is its hash. Counter names
  (`"v0"`, `"v1"`) are not identifiers; a ledger holding them fails
  recomputation at the first reader that checks, including the sync server.
- **Genesis names the creation.** The root version — the unique version with
  empty `parents` — hashes to the creation id `c`. A ledger with zero or more
  than one root is not a creation. `parents` is empty, never `[""]`: an empty
  string is a parent the reader cannot find, so a ledger carrying one has no
  root and no creation id.

## Torn-File Recovery

On load, if the final line of `events.jsonl` or `versions.jsonl` is truncated
(malformed JSON), all complete records are loaded and the torn tail is
reported. The system never guesses at partial data.

## Branching

A branch is created automatically when a commit occurs from a non-leaf HEAD.
No explicit branch API exists. Each version has a parent pointer; reading the
version DAG from any head follows the parent chain back to genesis.
