# Proposal: palette — a creation has colour of its own

> **Language: Haxe 4.3.x — D1 agreed. Depends on: `kernel` (`ir-core`),
> `typed-scale` (archived).**

## Why

The Face Law says the chrome is neutral "so the artboard is the only colour on
screen". The artboard currently has no colour to be. `Style.bg` and `Style.fg`
are `Option<ColorRole>`, and `ColorRole` has exactly ten members — all of them
chrome semantics: `CrSurfaceDesk`, `CrTextPrimary`, and the four crayons with
their softs. A creation can therefore paint itself only in the vocabulary the
chrome uses to mark its own state. Every document built in Valoric comes out
achromatic or wearing the grammar/golem/alive/refusal meanings, which is why a
demo reads as an editor screenshot rather than as an app someone made.

The ramps already exist. `ds/tokens.json` carries `ink`, `paper`, `blue`,
`amber`, `green`, and `red` at full tone, and `ds/valoric.css` already emits
every one as a custom property. Nothing needs to be designed or added to the
design system — the tokens are there and unreachable. This change is a
vocabulary widening in one enum, not a new colour system.

The law is satisfied rather than bent: chrome keeps its ten semantic roles and
gains nothing, so it stays neutral. Only a creation's nodes may name a tone.

## What Changes

**One closed sum replaces one enum reference.** `Style.bg` and `Style.fg`
become `Option<Paint>`:

```haxe
enum Paint {
  PRole(r: ColorRole);   // chrome semantics — unchanged, still the only
                         // vocabulary the chrome itself may use
  PInk(t: InkTone);      // 30 50 70 100
  PPaper(t: PaperTone);  // 0 10 20 30 40 50
  PBlue(t: BlueTone);    // 10 20 40 60 70 80
  PAmber(t: AmberTone);  // 10 20 40 60 70
  PGreen(t: GreenTone);  // 10 20 60 70
  PRed(t: RedTone);      // 10 40 60 70
}
```

Each hue carries its own tone enum listing only the keys `tokens.json` actually
defines. A tone the design system does not have is unrepresentable rather than
refused — no gate-1 check, no runtime path, nothing to test, because
`PGreen(T40)` does not compile. This is the same discipline `Ty`/`Val` already
use: the payload carries its own type.

**Emission is unchanged in kind.** `Scale.cssOf` already emits `var()`
references only; a paint emits `var(--blue-40)` exactly as a role emits
`var(--semantic-grammar)`. No numeric value enters Haxe, so `ds/lint.sh` stays
green by construction.

**Wire form is one word.** `"blue-40"`, `"paper-0"`, `"ink-100"` — the ramp key
verbatim from `tokens.json`, and role names keep the spelling they have today.
One flat lexicon, greppable in a single bare-word query (D53).

## What Does Not Change

- `ColorRole` keeps all ten members and loses none; chrome code is untouched.
- No node kind, action, cell type, or edge shape is added.
- Documents that name no colour serialize to the bytes they serialize to now.
- The four crayons keep their meanings. A creation MAY paint itself
  `PGreen(T60)`; that it resembles `CrAlive` is a coincidence of the ramp, not
  a claim of aliveness, because the crayon roles remain the only thing chrome
  reads.

## Open

- Whether the chrome should be *prevented* by a gate from naming a non-`PRole`
  paint, or whether the law alone carries it. Proposed: a gate, because a law
  that only prose enforces is the defect this project keeps finding.
