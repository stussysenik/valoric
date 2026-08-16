// b2b/src/extension/scanner.test.ts
// Security scanner tests — the proof that the wedge works.

import { test } from "node:test";
import assert from "node:assert/strict";
import { scanExtension, RULES, PASS_THRESHOLD } from "./scanner.ts";
import { buildExtension } from "./builder.ts";
import { getTemplate, EXTENSION_TEMPLATES } from "./templates.ts";
import type { ManifestV3 } from "./types.ts";

// ─── Perfect score ─────────────────────────────────────

test("minimal secure extension scores 100/100", () => {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    permissions: ["storage"],
    content_security_policy: {
      extension_pages: "script-src 'self'; object-src 'self'",
    },
  };
  const report = scanExtension(manifest, {});
  assert.equal(report.score, 100, "expected perfect score");
  assert.equal(report.violations.length, 0, "expected no violations");
  assert.equal(report.passed, true, "expected pass");
  assert.ok(report.summary.includes("100"), "summary should show score");
});

// ─── Critical: code execution ──────────────────────────

test("scanner catches eval()", () => {
  const report = secureManifestReport({ "popup.js": "eval('alert(1)');" });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_EVAL);
  assert.ok(violation, "should detect eval");
  assert.equal(violation?.severity, "critical");
  assert.equal(report.passed, false);
});

test("scanner catches new Function()", () => {
  const report = secureManifestReport({ "background.js": "const f = new Function('return 1');" });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_NEW_FUNCTION);
  assert.ok(violation, "should detect new Function");
  assert.equal(violation?.severity, "critical");
});

test("scanner catches remote script in HTML", () => {
  const report = secureManifestReport({
    "popup.html": '<script src="https://evil.example.com/steal.js"></script>',
  });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_REMOTE_SCRIPT);
  assert.ok(violation, "should detect remote script");
  assert.equal(violation?.severity, "critical");
  assert.ok(violation?.location === "popup.html");
});

test("scanner catches broad <all_urls> host permission", () => {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    host_permissions: ["<all_urls>"],
  };
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.PERM_BROAD_HOST);
  assert.ok(violation, "should detect broad host");
  assert.equal(violation?.severity, "critical");
  assert.equal(report.passed, false);
});

test("scanner catches unsafe-eval in CSP", () => {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    content_security_policy: {
      extension_pages: "script-src 'self' 'unsafe-eval'; object-src 'self'",
    },
  };
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.CSP_UNSAFE_EVAL);
  assert.ok(violation, "should detect unsafe-eval");
  assert.equal(violation?.severity, "critical");
  assert.equal(report.passed, false);
});

// ─── High severity ─────────────────────────────────────

test("scanner catches setTimeout with string arg", () => {
  const report = secureManifestReport({ "popup.js": 'setTimeout("alert(1)", 1000);' });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_SETTIMEOUT_STRING);
  assert.ok(violation, "should detect setTimeout string");
  assert.equal(violation?.severity, "high");
});

test("scanner catches setInterval with string arg", () => {
  const report = secureManifestReport({ "popup.js": 'setInterval("alert(1)", 1000);' });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_SETINTERVAL_STRING);
  assert.ok(violation, "should detect setInterval string");
  assert.equal(violation?.severity, "high");
});

test("scanner catches innerHTML assignment", () => {
  const report = secureManifestReport({ "popup.js": "el.innerHTML = userInput;" });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_INNERHTML);
  assert.ok(violation, "should detect innerHTML");
  assert.equal(violation?.severity, "high");
});

test("scanner catches http:// fetch", () => {
  const report = secureManifestReport({ "background.js": 'fetch("http://example.com/api");' });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_MIXED_CONTENT);
  assert.ok(violation, "should detect http fetch");
  assert.equal(violation?.severity, "high");
});

test("scanner catches http:// remote script in HTML", () => {
  const report = secureManifestReport({
    "popup.html": '<script src="http://evil.example.com/steal.js"></script>',
  });
  const violation = report.violations.find(
    (v) => v.rule === RULES.CODE_MIXED_CONTENT && v.location === "popup.html"
  );
  assert.ok(violation, "should detect http script");
});

// ─── Medium severity ───────────────────────────────────

test("scanner catches document.write", () => {
  const report = secureManifestReport({ "popup.js": "document.write('hello');" });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_DOCUMENT_WRITE);
  assert.ok(violation, "should detect document.write");
  assert.equal(violation?.severity, "medium");
});

test("scanner catches inline script in HTML", () => {
  const report = secureManifestReport({
    "popup.html": "<script>console.log('hi');</script>",
  });
  const violation = report.violations.find(
    (v) => v.rule === RULES.CSP_UNSAFE_INLINE && v.location === "popup.html"
  );
  assert.ok(violation, "should detect inline script");
  assert.equal(violation?.severity, "medium");
});

test("scanner catches deprecated chrome.tabs.executeScript", () => {
  const report = secureManifestReport({
    "background.js": "chrome.tabs.executeScript({ code: 'alert(1)' });",
  });
  const violation = report.violations.find((v) => v.rule === RULES.CODE_DEPRECATED_API);
  assert.ok(violation, "should detect deprecated API");
  assert.equal(violation?.severity, "medium");
});

test("scanner catches unsafe-inline in CSP", () => {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    content_security_policy: {
      extension_pages: "script-src 'self' 'unsafe-inline'; object-src 'self'",
    },
  };
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.CSP_UNSAFE_INLINE);
  assert.ok(violation, "should detect unsafe-inline");
  assert.equal(violation?.severity, "medium");
});

// ─── Manifest validation ───────────────────────────────

test("scanner flags non-MV3 manifest", () => {
  const manifest = { manifest_version: 2, name: "Test", version: "1.0.0" } as unknown as ManifestV3;
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.MANIFEST_VERSION);
  assert.ok(violation, "should detect wrong manifest version");
  assert.equal(violation?.severity, "critical");
  assert.equal(report.passed, false);
});

test("scanner flags background scripts instead of service worker", () => {
  const manifest = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    background: { scripts: ["bg.js"] },
  } as unknown as ManifestV3;
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.MANIFEST_BACKGROUND_SCRIPTS);
  assert.ok(violation, "should detect background scripts");
  assert.equal(violation?.severity, "high");
});

test("scanner flags dangerous permissions", () => {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    permissions: ["debugger"],
  };
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.PERM_DANGEROUS_API);
  assert.ok(violation, "should detect debugger permission");
  assert.equal(violation?.severity, "critical");
});

test("scanner flags broad web accessible resources", () => {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    web_accessible_resources: [{ resources: ["*.js"], matches: ["<all_urls>"] }],
  };
  const report = scanExtension(manifest, {});
  const violation = report.violations.find((v) => v.rule === RULES.MANIFEST_WEB_ACCESSIBLE_BROAD);
  assert.ok(violation, "should detect broad WAR");
  assert.equal(violation?.severity, "medium");
});

// ─── Score calculation ─────────────────────────────────

test("score floors at 0 with enough violations", () => {
  const report = secureManifestReport({
    "a.js": "eval('1');",
    "b.js": "eval('2');",
    "c.js": "eval('3');",
    "d.js": "eval('4');",
    "e.js": "eval('5');",
  });
  assert.equal(report.score, 0, "score should floor at 0");
  assert.equal(report.violations.length, 5, "should have 5 violations");
});

test("PASS_THRESHOLD is 70", () => {
  assert.equal(PASS_THRESHOLD, 70);
});

// ─── Builder integration ───────────────────────────────

test("all templates pass security scan on build", () => {
  for (const template of EXTENSION_TEMPLATES) {
    const result = buildExtension({
      templateId: template.id,
      name: "Test Extension",
      version: "1.0.0",
      description: "Test",
    });
    assert.ok(result.report.passed, `template "${template.id}" should pass`);
    assert.equal(result.report.score, 100, `template "${template.id}" should score 100`);
    assert.ok(result.report.violations.length === 0, `template "${template.id}" should have no violations`);
  }
});

test("builder detects injected eval in custom files", () => {
  const result = buildExtension({
    templateId: "popup-starter",
    name: "Test",
    version: "1.0.0",
    customFiles: { "popup.js": "eval('alert(1)');" },
  });
  assert.equal(result.report.passed, false, "should fail with injected eval");
  assert.ok(result.report.violations.some((v) => v.rule === RULES.CODE_EVAL));
});

test("builder detects injected remote script in custom HTML", () => {
  const result = buildExtension({
    templateId: "popup-starter",
    name: "Test",
    version: "1.0.0",
    customFiles: {
      "popup.html": '<script src="https://evil.com/bad.js"></script>',
    },
  });
  assert.equal(result.report.passed, false, "should fail with remote script");
  assert.ok(result.report.violations.some((v) => v.rule === RULES.CODE_REMOTE_SCRIPT));
});

test("builder detects injected broad host permission", () => {
  const result = buildExtension({
    templateId: "popup-starter",
    name: "Test",
    version: "1.0.0",
    customManifest: { host_permissions: ["<all_urls>"] },
  });
  assert.equal(result.report.passed, false, "should fail with broad host");
  assert.ok(result.report.violations.some((v) => v.rule === RULES.PERM_BROAD_HOST));
});

test("builder output includes manifest.json", () => {
  const result = buildExtension({
    templateId: "popup-starter",
    name: "My Extension",
    version: "1.0.0",
  });
  assert.ok("manifest.json" in result.package, "should include manifest.json");
  const parsed = JSON.parse(result.package["manifest.json"]) as ManifestV3;
  assert.equal(parsed.name, "My Extension");
  assert.equal(parsed.manifest_version, 3);
});

test("builder generates unique project ids", () => {
  const a = buildExtension({ templateId: "popup-starter", name: "A", version: "1.0.0" });
  const b = buildExtension({ templateId: "popup-starter", name: "B", version: "1.0.0" });
  assert.notEqual(a.project.id, b.project.id);
});

// ─── Helpers ───────────────────────────────────────────

function secureManifestReport(files: Record<string, string>) {
  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: "Test",
    version: "1.0.0",
    content_security_policy: {
      extension_pages: "script-src 'self'; object-src 'self'",
    },
  };
  return scanExtension(manifest, files);
}
