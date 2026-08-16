// b2b/src/extension/scanner.ts
// Chrome extension security scanner — static analysis for MV3 compliance.
//
// Every rule is named and produces a structured violation. The scanner is
// deterministic: same manifest + files → same report. No network access.
//
// Scoring: 100 − sum(severity_weight). Pass threshold: 70 with zero critical.

import type {
  ManifestV3,
  SecurityReport,
  SecuritySeverity,
  SecurityViolation,
  SecurityWarning,
} from "./types.ts";

// ─── Constants ──────────────────────────────────────────

export const PASS_THRESHOLD = 70;

export const RULES = {
  // Permissions
  PERM_BROAD_HOST: "perm_broad_host",
  PERM_DANGEROUS_API: "perm_dangerous_api",
  PERM_DEPRECATED: "perm_deprecated",
  PERM_EXCESSIVE: "perm_excessive",

  // CSP
  CSP_UNSAFE_EVAL: "csp_unsafe_eval",
  CSP_UNSAFE_INLINE: "csp_unsafe_inline",
  CSP_REMOTE_SOURCE: "csp_remote_source",
  CSP_MISSING_OBJECT_SRC: "csp_missing_object_src",

  // Code
  CODE_EVAL: "code_eval",
  CODE_NEW_FUNCTION: "code_new_function",
  CODE_SETTIMEOUT_STRING: "code_settimeout_string",
  CODE_SETINTERVAL_STRING: "code_setinterval_string",
  CODE_INNERHTML: "code_innerhtml",
  CODE_DOCUMENT_WRITE: "code_document_write",
  CODE_REMOTE_SCRIPT: "code_remote_script",
  CODE_MIXED_CONTENT: "code_mixed_content",
  CODE_DEPRECATED_API: "code_deprecated_api",

  // Manifest
  MANIFEST_VERSION: "manifest_version",
  MANIFEST_BACKGROUND_SCRIPTS: "manifest_bg_scripts",
  MANIFEST_WEB_ACCESSIBLE_BROAD: "manifest_web_accessible_broad",
  MANIFEST_EXTERNALLY_CONNECTABLE: "manifest_externally_connectable",
} as const;

const SEVERITY_WEIGHT: Record<SecuritySeverity, number> = {
  critical: 25,
  high: 15,
  medium: 10,
  low: 5,
  info: 0,
};

// Known dangerous API permissions (beyond activeTab/storage which are safe-ish)
const DANGEROUS_PERMS: Record<string, SecuritySeverity> = {
  debugger: "critical",
  declarativeNetRequest: "medium",
  desktopCapture: "high",
  downloads: "medium",
  geolocation: "high",
  management: "medium",
  nativeMessaging: "high",
  privacy: "medium",
  proxy: "high",
  tabCapture: "high",
  tabs: "medium",
  webNavigation: "medium",
  webRequest: "medium",
};

const DEPRECATED_PERMS = new Set(["webRequestBlocking"]);

const BROAD_HOST_PATTERNS = [
  /^<all_urls>$/,
  /^\*:\/\/\/$/,
  /^http:\/\/\/$/,
  /^file:\/\//,
];

// ─── Public API ─────────────────────────────────────────

export function scanExtension(
  manifest: ManifestV3,
  files: Record<string, string> = {}
): SecurityReport {
  const violations: SecurityViolation[] = [];
  const warnings: SecurityWarning[] = [];

  scanManifest(manifest, violations, warnings);
  scanCSP(manifest, violations, warnings);

  for (const [path, content] of Object.entries(files)) {
    const ext = path.split(".").pop()?.toLowerCase();
    if (ext === "js" || ext === "mjs") {
      scanJs(path, content, violations, warnings);
    } else if (ext === "html" || ext === "htm") {
      scanHtml(path, content, violations, warnings);
    }
  }

  const score = calculateScore(violations);
  const passed =
    score >= PASS_THRESHOLD && !violations.some((v) => v.severity === "critical");

  return {
    score: clamp(score, 0, 100),
    violations,
    warnings,
    passed,
    summary: passed
      ? `Passed — security score ${score}/100`
      : `Failed — ${violations.length} violation(s), score ${score}/100`,
  };
}

// ─── Manifest scanning ──────────────────────────────────

function scanManifest(
  manifest: ManifestV3,
  violations: SecurityViolation[],
  warnings: SecurityWarning[]
): void {
  if (manifest.manifest_version !== 3) {
    violations.push({
      rule: RULES.MANIFEST_VERSION,
      severity: "critical",
      message: `Manifest version ${manifest.manifest_version} is not supported. Use Manifest V3.`,
      location: "manifest_version",
    });
  }

  const bg = manifest.background as Record<string, unknown> | undefined;
  if (bg && "scripts" in bg && !("service_worker" in bg)) {
    violations.push({
      rule: RULES.MANIFEST_BACKGROUND_SCRIPTS,
      severity: "high",
      message: "Background scripts are MV2-only. Use a service_worker in MV3.",
      location: "background",
    });
  }

  const permissions = manifest.permissions ?? [];
  const hostPermissions = manifest.host_permissions ?? [];

  for (const host of [
    ...hostPermissions,
    ...permissions.filter((p) => p.includes("://")),
  ]) {
    if (BROAD_HOST_PATTERNS.some((re) => re.test(host))) {
      violations.push({
        rule: RULES.PERM_BROAD_HOST,
        severity: "critical",
        message: `Broad host permission "${host}" grants access to all sites. Restrict to specific domains.`,
        location: "host_permissions",
      });
    }
  }

  for (const perm of permissions) {
    if (DANGEROUS_PERMS[perm]) {
      violations.push({
        rule: RULES.PERM_DANGEROUS_API,
        severity: DANGEROUS_PERMS[perm],
        message: `Permission "${perm}" is sensitive. Ensure it is required and justified.`,
        location: "permissions",
      });
    }
    if (DEPRECATED_PERMS.has(perm)) {
      violations.push({
        rule: RULES.PERM_DEPRECATED,
        severity: "high",
        message: `Permission "${perm}" is deprecated in MV3.`,
        location: "permissions",
      });
    }
  }

  if (permissions.length > 5) {
    warnings.push({
      code: RULES.PERM_EXCESSIVE,
      message: `Extension requests ${permissions.length} permissions. Review if all are necessary.`,
      suggestion: "Apply the principle of least privilege.",
    });
  }

  const war = manifest.web_accessible_resources;
  if (war) {
    for (const entry of war) {
      if (entry.matches.some((m) => m === "<all_urls>" || m.includes("*"))) {
        violations.push({
          rule: RULES.MANIFEST_WEB_ACCESSIBLE_BROAD,
          severity: "medium",
          message:
            "web_accessible_resources with broad matches exposes resources to all sites.",
          location: "web_accessible_resources",
        });
      }
    }
  }

  const ext = manifest.externally_connectable as
    | { matches?: string[] }
    | undefined;
  if (
    ext &&
    (!ext.matches ||
      ext.matches.length === 0 ||
      ext.matches.includes("<all_urls>"))
  ) {
    violations.push({
      rule: RULES.MANIFEST_EXTERNALLY_CONNECTABLE,
      severity: "medium",
      message:
        "externally_connectable should list specific allowed origins only.",
      location: "externally_connectable",
    });
  }
}

// ─── CSP scanning ───────────────────────────────────────

function scanCSP(
  manifest: ManifestV3,
  violations: SecurityViolation[],
  warnings: SecurityWarning[]
): void {
  const csp = manifest.content_security_policy;
  if (!csp) return;

  const extCsp = csp.extension_pages;
  if (!extCsp) return;

  if (extCsp.includes("'unsafe-eval'")) {
    violations.push({
      rule: RULES.CSP_UNSAFE_EVAL,
      severity: "critical",
      message:
        "CSP allows 'unsafe-eval'. This enables code injection attacks.",
      location: "content_security_policy.extension_pages",
    });
  }

  if (extCsp.includes("'unsafe-inline'")) {
    violations.push({
      rule: RULES.CSP_UNSAFE_INLINE,
      severity: "medium",
      message:
        "CSP allows 'unsafe-inline'. Prefer external script files.",
      location: "content_security_policy.extension_pages",
    });
  }

  const remoteMatch = extCsp.match(
    /(?:script-src|default-src)\s[^;]*?(https?:\/\/[^\s;']+)/g
  );
  if (remoteMatch) {
    for (const match of remoteMatch) {
      if (!match.includes("'self'")) {
        violations.push({
          rule: RULES.CSP_REMOTE_SOURCE,
          severity: "critical",
          message: `CSP allows remote script source: ${match.split(/\s+/).pop()}. Only 'self' is secure.`,
          location: "content_security_policy.extension_pages",
        });
      }
    }
  }

  if (!extCsp.includes("object-src")) {
    warnings.push({
      code: RULES.CSP_MISSING_OBJECT_SRC,
      message: "CSP does not specify object-src. MV3 default is 'self'.",
    });
  }
}

// ─── JavaScript scanning ────────────────────────────────

function scanJs(
  path: string,
  content: string,
  violations: SecurityViolation[],
  _warnings: SecurityWarning[]
): void {
  if (/\beval\s*\(/.test(content)) {
    violations.push({
      rule: RULES.CODE_EVAL,
      severity: "critical",
      message: "eval() enables arbitrary code execution. Remove it.",
      location: path,
    });
  }

  if (/\bnew\s+Function\s*\(/.test(content)) {
    violations.push({
      rule: RULES.CODE_NEW_FUNCTION,
      severity: "critical",
      message:
        "new Function() enables arbitrary code execution. Remove it.",
      location: path,
    });
  }

  if (/\bsetTimeout\s*\(\s*['"`]/.test(content)) {
    violations.push({
      rule: RULES.CODE_SETTIMEOUT_STRING,
      severity: "high",
      message:
        "setTimeout with a string argument is eval-like. Use a function reference.",
      location: path,
    });
  }

  if (/\bsetInterval\s*\(\s*['"`]/.test(content)) {
    violations.push({
      rule: RULES.CODE_SETINTERVAL_STRING,
      severity: "high",
      message:
        "setInterval with a string argument is eval-like. Use a function reference.",
      location: path,
    });
  }

  if (/\.innerHTML\s*=/.test(content)) {
    violations.push({
      rule: RULES.CODE_INNERHTML,
      severity: "high",
      message:
        "innerHTML assignment can cause XSS. Use textContent or sanitize input.",
      location: path,
    });
  }

  if (/\bdocument\.write\s*\(/.test(content)) {
    violations.push({
      rule: RULES.CODE_DOCUMENT_WRITE,
      severity: "medium",
      message:
        "document.write() is dangerous and blocked in MV3. Use DOM APIs.",
      location: path,
    });
  }

  if (/\bchrome\.tabs\.executeScript\s*\(/.test(content)) {
    violations.push({
      rule: RULES.CODE_DEPRECATED_API,
      severity: "medium",
      message:
        "chrome.tabs.executeScript is deprecated. Use chrome.scripting.executeScript.",
      location: path,
    });
  }

  if (/\bfetch\s*\(\s*["']http:\/\//.test(content)) {
    violations.push({
      rule: RULES.CODE_MIXED_CONTENT,
      severity: "high",
      message: "fetch() to http:// URL is mixed content. Use https:// only.",
      location: path,
    });
  }
}

// ─── HTML scanning ──────────────────────────────────────

function scanHtml(
  path: string,
  content: string,
  violations: SecurityViolation[],
  _warnings: SecurityWarning[]
): void {
  if (/<script(?![^>]*src)[^>]*>[\s\S]*?<\/script>/i.test(content)) {
    violations.push({
      rule: RULES.CSP_UNSAFE_INLINE,
      severity: "medium",
      message:
        "Inline script tags violate CSP. Move code to external .js files.",
      location: path,
    });
  }

  if (/<script[^>]*src\s*=\s*["']http:\/\//i.test(content)) {
    violations.push({
      rule: RULES.CODE_MIXED_CONTENT,
      severity: "high",
      message: "Remote script loaded over http://. Use https:// only.",
      location: path,
    });
  }

  const remoteScripts = content.match(
    /<script[^>]*src\s*=\s*["']https?:\/\/[^/'"\s]+/gi
  );
  if (remoteScripts) {
    for (const script of remoteScripts) {
      const url = script.match(/src\s*=\s*["']([^"']+)/i)?.[1];
      if (
        url &&
        !url.includes("localhost") &&
        !url.includes("127.0.0.1")
      ) {
        let hostname: string;
        try {
          hostname = new URL(url).hostname;
        } catch {
          continue;
        }
        violations.push({
          rule: RULES.CODE_REMOTE_SCRIPT,
          severity: "critical",
          message: `Remote script from ${hostname} is remote code execution. Bundle locally.`,
          location: path,
        });
      }
    }
  }
}

// ─── Scoring ────────────────────────────────────────────

function calculateScore(violations: SecurityViolation[]): number {
  let score = 100;
  for (const v of violations) {
    score -= SEVERITY_WEIGHT[v.severity];
  }
  return score;
}

function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}
