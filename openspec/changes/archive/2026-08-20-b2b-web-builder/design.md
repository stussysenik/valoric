# Technical Design — B2B Web Builder

## Architecture

```
b2b/
  public/              # Document root
    index.php          # Single entry point (router + template)
    api.php            # API endpoint (generate, refine)
    .htaccess          # URL rewriting
    assets/
      app.js           # jQuery frontend
      style.css        # Tachyons overrides + custom tokens
  src/
    Grammar.php        # Closed lexicon + parameter definitions
    Archetype.php      # Business type definitions
    Generator.php      # Deterministic IR → HTML renderer
    LlmClient.php      # BYOK OpenAI/Anthropic client
  grammar.json         # The closed lexicon (single source of truth)
```

## The Grammar (Determinism Core)

A site is described by a fixed parameter vector. Every parameter has:
- `name`: from the closed lexicon
- `type`: string | color | enum | number
- `domain`: legal values/range
- `default`: fallback value

```json
{
  "business": { "type": "string", "domain": "non-empty" },
  "tagline": { "type": "string", "domain": "max-120-chars" },
  "palette": { "type": "enum", "domain": ["ocean", "forest", "sunset", "mono", "earth"] },
  "hero": { "type": "enum", "domain": ["image", "gradient", "solid"] },
  "sections": { "type": "enum", "domain": ["about", "menu", "gallery", "contact", "testimonials", "pricing", "faq"] },
  "cta": { "type": "string", "domain": "max-40-chars" },
  "tone": { "type": "enum", "domain": ["professional", "friendly", "playful", "minimal"] }
}
```

## Generation Pipeline

1. **Ingest**: User types "A cozy Italian restaurant in Brooklyn with a wine focus"
2. **Map**: LLM maps intent → parameter values (constrained by grammar, no free text in structure)
3. **Validate**: Every parameter checked against its domain. Invalid → refusal with reason
4. **Render**: Deterministic function `render(params) → HTML` (pure, no randomness)
5. **Serve**: HTML injected into preview iframe

## Refinement Loop

After generation, user can:
- Directly edit any parameter (dropdowns, color pickers, text inputs)
- Ask for refinements in natural language ("make it more formal", "emphasize the wine list")
- Every change re-renders deterministically

## Styling: Tachyons

All output HTML uses Tachyons utility classes. No inline styles. No CSS files in output. The grammar maps:
- Palette → Tachyons color prefixes
- Tone → Tachyons type scale + spacing density
- Sections → Tachyons layout patterns (flex, grid, spacing)

## API

```
POST /api.php?action=generate
  Body: { "prompt": "...", "key": "sk-..." }
  Response: { "params": {...}, "html": "..." }

POST /api.php?action=refine
  Body: { "params": {...}, "instruction": "...", "key": "sk-..." }
  Response: { "params": {...}, "html": "..." }
```

## Why This Stack

- **PHP**: runs everywhere, no build step, single-file deploy
- **jQuery**: DOM manipulation without framework overhead
- **Tachyons**: functional CSS, no naming decisions, 100% responsive by default
- **No npm**: zero dependencies in production, just copy files to any host
