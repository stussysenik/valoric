# Spec: B2B Web Builder

## ADDED Requirements

### Requirement: Deterministic Generation
SHALL the system generate identical HTML from identical parameter sets.

#### Scenario: Same input produces same output
- GIVEN a validated parameter vector `{ business: "Bella's", palette: "sunset", ... }`
- WHEN `Generator.render(params)` is called multiple times
- THEN the output HTML is byte-identical across all invocations

### Requirement: Grammar Constraint
SHALL every parameter value conform to its declared domain.

#### Scenario: Invalid parameter rejected
- GIVEN a parameter `palette` with domain `["ocean", "forest", "sunset", "mono", "earth"]`
- WHEN the system receives `palette: "neon-pink"`
- THEN generation is refused with the reason `"palette: value 'neon-pink' not in domain"`

#### Scenario: Valid parameter accepted
- GIVEN the same palette parameter
- WHEN the system receives `palette: "ocean"`
- THEN the parameter passes validation

### Requirement: BYOK Authentication
SHALL the user provide their own API key, stored only in browser localStorage.

#### Scenario: Key persisted across sessions
- GIVEN a user enters their OpenAI key
- WHEN they close and reopen the browser
- THEN the key is pre-filled from localStorage

#### Scenario: No server-side key storage
- GIVEN any API request
- WHEN the request reaches the server
- THEN no API key is logged, stored, or persisted server-side

### Requirement: Five Business Archetypes
SHALL the system support generation for restaurant, shop, portfolio, service, and landing page.

#### Scenario: Restaurant generation
- GIVEN prompt "Italian restaurant in Brooklyn"
- WHEN generation completes
- THEN the output contains sections appropriate to a restaurant (menu, about, contact, hours)

#### Scenario: Portfolio generation
- GIVEN prompt "Photographer portfolio"
- WHEN generation completes
- THEN the output contains sections appropriate to a portfolio (gallery, about, contact)

### Requirement: Live Preview Refinement
SHALL any parameter change immediately re-render the preview.

#### Scenario: Palette change updates preview
- GIVEN a generated site with palette "ocean"
- WHEN the user selects palette "sunset" from dropdown
- THEN the preview iframe re-renders with the new palette within 100ms

#### Scenario: Text parameter edits inline
- GIVEN a generated site with business name "Bella's"
- WHEN the user edits the business name field to "Trattoria Bella"
- THEN the preview reflects the new name on next render

### Requirement: Tachyons-Only Output
SHALL generated HTML use only Tachyons utility classes for styling.

#### Scenario: No inline styles in output
- GIVEN any generated HTML
- WHEN inspected for `style="..."` attributes
- THEN zero inline styles are present

#### Scenario: No custom CSS classes in output
- GIVEN any generated HTML
- WHEN inspected for class names not in the Tachyons vocabulary
- THEN only Tachyons classes are present

### Requirement: Export
SHALL the user be able to download the generated site as a self-contained HTML file.

#### Scenario: Download produces valid HTML file
- GIVEN a generated site
- WHEN the user clicks "Export"
- THEN a `.html` file downloads containing the complete page with Tachyons CDN link

### Requirement: Face Law Compliance
SHALL generated output read as professional, not as a template.

#### Scenario: No placeholder content
- GIVEN any generated site
- WHEN inspected for placeholder text
- THEN no "Lorem ipsum", "Your text here", or generic filler is present
