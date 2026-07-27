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
| `v`       | str     | Version identifier (e.g. `"v1"`, `"v2"` or hash) |
| `parents` | [str]   | Parent version IDs (empty array for genesis) |
| `ops`     | [str]   | Op IDs that constitute this version |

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

Op IDs are SHA-256 hex of the op's canonical JSON bytes with the `id` field
set to empty string `""`. This ensures the hash is stable and independent of
the ID field.

## Torn-File Recovery

On load, if the final line of `events.jsonl` or `versions.jsonl` is truncated
(malformed JSON), all complete records are loaded and the torn tail is
reported. The system never guesses at partial data.

## Branching

A branch is created automatically when a commit occurs from a non-leaf HEAD.
No explicit branch API exists. Each version has a parent pointer; reading the
version DAG from any head follows the parent chain back to genesis.
