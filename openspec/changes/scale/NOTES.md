# NOTES: scale

## N1 — Nim → Haxe retarget (2026-07-27, teacher)

Authored while D1 was contested; D1 is now agreed (Haxe everywhere) and waves
1–3 are built in Haxe. Bindings retargeted, provisional banner removed. No law
changed. Binding map:

| was (Nim) | is (Haxe) |
|---|---|
| `kernel/scale.nim` | `kernel/scale/Scale.hx` (package `kernel.scale`) |
| `kernel/ir.nim` | `kernel/ir/Ir.hx` + `Parse.hx` + `Ser.hx` (already split) |
| `kernel/canonical.nim` | `kernel/canonical/Canonical.hx` |
| `Option[T]` | `haxe.ds.Option<T>` (the ADT — not `Null<T>`, which the kernel reserves for reader functions) |
| `not compiles(...)` | a `kernel/tests/neg/Neg*.hx` file that must fail to compile, through the gate's existing `neg_test` helper |
| `nim c` / `nim js` | `--interp` / `--js` / `--cpp` (three-way, matching `kernel/tests/Parity.hx`) |
| `kernel/verify_m13.sh` | `kernel/verify_scale.sh` |

One structural improvement falls out of the retarget: Nim's `Node` was a
variant object, so the spec required `style` on *every kind branch*. Haxe's
`Node` is a `@:structInit class` carrying `k: NodeKind`, so `style` is declared
once and is present on every kind by construction — there is no branch to
forget.

## N2 — QUESTION FOR THE USER: the type ladder is not monotonic

The spec quoted a monotonic sans ramp (9 → 11 → 13 → 17 → 23 → 31 → 41). The
live `ds/tokens.json` is different, and **not monotonic in size**:

| key | size | line | weight |
|---|---|---|---|
| `_2` | 9 | 12 | 400 |
| `_1` | 11 | 16 | 400 |
| `0` | 13 | 20 | 400 |
| `1` | **12** | 16 | **500** |
| `2` | 14 | 20 | 600 |
| `3` | 18 | 24 | 600 |
| `4` | 24 | 32 | 600 |

Steps `1` and `2` are chrome *label* roles (heavier, tighter), not larger body
sizes — which is correct for the macOS register D16 moved to, but it means
`larger(0) == 1` makes text **smaller** (13px → 12px).

Specced behaviour, pending the user: `smaller`/`larger` walk the **declared
ladder position**, never the pixel value. The alternative — sorting the ladder
by size — would put `1` before `0` and make the emitted `--type-N` names read
out of order against `ds/valoric.css`.

**The fork:** (a) keep the role ladder and accept that `larger` means "next
role up", or (b) split the enum into a body ramp and a chrome set so `larger`
is honestly monotonic within each. Recommendation: (b), confidence 0.6 — a
derivation named `larger` that shrinks text is a signifier lying about its
mechanism, and this is exactly the class of defect the typed scale exists to
make impossible. Not acted on: it changes token structure, which is D16
territory and the user's call.

## N3 — three stale facts corrected against the live tokens

The spec's normative values had drifted from `ds/tokens.json`. Corrected, with
the consequences to the refusal fixtures:

1. **Radii** were `s:4 m:8 l:12 full:999`; they are `s:2 m:4 l:6 full:999`
   (Face Law's 2/4/6 register). Consequence: the spec's radius refusal
   scenario used `6`, which is now an **on-scale value** — the fixture would
   have asserted a refusal that must not happen. Changed to `5`, expecting
   `nearest: m(4), l(6)`.
2. **Colour var names** are `--semantic-<role>`, not `--<role>` — `ds/Emit.hx`
   line 62 emits the `semantic` block with that prefix. `cssOf`'s `bg`/`fg`
   emission corrected, and the motion curve is `--motion-ease`, not `--ease`.
3. **Type emission is one shorthand**, not three declarations. `ds/Emit.hx`
   line 32 emits `--type-<k>: <weight> <size>px/<line>px <family>`, so `step`
   emits `font:var(--type-<k>)`. The spec's `--type-<step>-size` /
   `-line` / `-weight` custom properties do not exist and never did.

Also: the `motion` token block contains `ease` (a cubic-bezier curve). It is
excluded from the `Motion` enum cross-check — `Motion` is durations only.

The type-step refusal fixture moved with the values: `step:15` now expects
`nearest: 0(13/20), 2(14/20)` (distances 2 and 1), not the old
`0(13/20), 1(17/24)`.

## N4 — what the retarget did not touch

D16 is contested, so the token *values* above are provisional on it. This
change consumes them as normative and cross-checks them at gate time; a D16
resolution changes the numbers quoted in refusal fixtures and nothing else.
That is the intended coupling — the cross-checks are gates precisely so the
two cannot drift again the way N3 documents.
