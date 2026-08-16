# PLAN — B2B Chrome Extension Store (security-first builder)

## Thesis
A security-first B2B Chrome Extension Builder that extends the existing `b2b/` workspace.
Every extension is validated against Chrome security best practices before it can be built.
The security scanner is the wedge — it's what makes the "safe secure" claim falsifiable.

## Falsifier
- Builder produces a valid MV3 extension package (.zip)
- Scanner catches: excessive permissions, unsafe CSP, eval/new Function, remote script loading,
  `<all_urls>` host permissions, inline scripts, mixed content, missing sandbox
- Collaboration syncs extension projects in real-time
- Build is deterministic (same input → same output bytes)

## Sources
- Cobalt.io "Introduction to Chrome Browser Extension Security Testing"
- qubika.com "Chrome Extension Development: Guide, Security & Best Practices"
- Chrome for Developers: Review Process, Best Practices, Publishing
- CRXcavator / Tarnish / Spin.AI / Extension Auditor Pro security scanning approaches
- Google Cloud Blog: Publishing extensions for the enterprise

## Steps

1. Create `b2b/src/extension/` module directory + types
2. Implement `scanner.ts` — security scanner (permissions, CSP, code patterns, manifest)
3. Implement `manifest.ts` — MV3 manifest generator with secure defaults
4. Implement `templates.ts` — extension templates (popup, content, sidepanel, background)
5. Implement `builder.ts` — extension package builder with integrated scanning
6. Implement `store.ts` — store dashboard Lit component (project management)
7. Update `targets.ts` — add chrome-extension artifact type
8. Update `workspace.ts` — integrate extension builder view into workspace
9. Update `collaboration.ts` — add extension operations
10. Write tests for scanner + builder
11. Verify: pnpm check + manual build
12. Commit

## Stage
`-1 -> 0`: First contract. The wedge is "security-first extension builder."
Artifact: a web app where a team collaborates on Chrome extensions and every build
passes a security scanner that names violations or green-lights the package.
Gate: scanner catches injected vulnerabilities; builder produces valid MV3; collaboration syncs.
