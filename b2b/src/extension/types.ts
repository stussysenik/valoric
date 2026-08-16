// b2b/src/extension/types.ts
// Shared types for the Chrome extension builder.

export type SecuritySeverity = "critical" | "high" | "medium" | "low" | "info";

export interface SecurityViolation {
  rule: string;
  severity: SecuritySeverity;
  message: string;
  location?: string;
}

export interface SecurityWarning {
  code: string;
  message: string;
  suggestion?: string;
}

export interface SecurityReport {
  score: number;
  violations: SecurityViolation[];
  warnings: SecurityWarning[];
  passed: boolean;
  summary: string;
}

export interface ManifestV3 {
  manifest_version: 3;
  name: string;
  version: string;
  description?: string;
  icons?: Record<string, string>;
  action?: { default_popup?: string; default_icon?: Record<string, string>; default_title?: string };
  background?: { service_worker?: string; type?: "module" };
  permissions?: string[];
  host_permissions?: string[];
  content_scripts?: Array<{ matches: string[]; js?: string[]; css?: string[]; run_at?: string }>;
  web_accessible_resources?: Array<{ resources: string[]; matches: string[] }>;
  externally_connectable?: { matches: string[] };
  sandbox?: { pages: string[] };
  content_security_policy?: { extension_pages?: string; sandbox?: string };
  options_page?: string;
  side_panel?: { default_path?: string };
  devtools_page?: string;
  [key: string]: unknown;
}

export type ExtensionTarget = "popup" | "content" | "sidepanel" | "background" | "devtools" | "options";

export interface ExtensionTemplate {
  id: string;
  name: string;
  description: string;
  targets: ExtensionTarget[];
  manifest: ManifestV3;
  files: Record<string, string>;
}

export interface ExtensionProject {
  id: string;
  name: string;
  version: string;
  description: string;
  template: string;
  targets: ExtensionTarget[];
  manifest: ManifestV3;
  files: Record<string, string>;
  createdAt: number;
  updatedAt: number;
  securityReport?: SecurityReport;
  published: boolean;
  publishUrl?: string;
}
