// b2b/src/extension/manifest.ts
// MV3 manifest generator with secure defaults.

import type { ExtensionTarget, ManifestV3 } from "./types.ts";

const SECURE_CSP = "script-src 'self'; object-src 'self'";

export interface ManifestOptions {
  name: string;
  version: string;
  description?: string;
  targets: ExtensionTarget[];
  permissions?: string[];
  hostPermissions?: string[];
  optionsPage?: boolean;
}

export function buildManifest(options: ManifestOptions): ManifestV3 {
  const permissions = new Set(options.permissions ?? []);
  const hostPermissions = new Set(options.hostPermissions ?? []);
  const targets = new Set(options.targets);

  const manifest: ManifestV3 = {
    manifest_version: 3,
    name: options.name,
    version: options.version,
    description: options.description ?? "",
    content_security_policy: { extension_pages: SECURE_CSP },
  };

  if (targets.has("popup")) {
    manifest.action = {
      default_popup: "popup.html",
      default_title: options.name,
    };
  }

  if (targets.has("background")) {
    manifest.background = {
      service_worker: "background.js",
      type: "module",
    };
    permissions.add("storage");
  }

  if (targets.has("content")) {
    manifest.content_scripts = [
      {
        matches: ["https://*/*"],
        js: ["content.js"],
        run_at: "document_idle",
      },
    ];
    permissions.add("activeTab");
  }

  if (targets.has("sidepanel")) {
    manifest.side_panel = { default_path: "sidepanel.html" };
    permissions.add("sidePanel");
  }

  if (targets.has("devtools")) {
    manifest.devtools_page = "devtools.html";
  }

  if (targets.has("options") || options.optionsPage) {
    manifest.options_page = "options.html";
  }

  // Remove permissions that are target-inferred to avoid duplication
  if (!targets.has("content")) {
    permissions.delete("activeTab");
  }
  if (!targets.has("background")) {
    permissions.delete("storage");
  }

  const finalPermissions = [...permissions].filter(
    (p) => !p.includes("://")
  );
  const finalHostPermissions = [
    ...hostPermissions,
    ...[...permissions].filter((p) => p.includes("://")),
  ];

  if (finalPermissions.length > 0) {
    manifest.permissions = finalPermissions;
  }
  if (finalHostPermissions.length > 0) {
    manifest.host_permissions = finalHostPermissions;
  }

  return manifest;
}

export function validateManifestName(name: string): string | null {
  if (name.length === 0) return "Name is required.";
  if (name.length > 45) return "Name must be 45 characters or fewer.";
  return null;
}

export function validateManifestVersion(version: string): string | null {
  if (version.length === 0) return "Version is required.";
  if (!/^\d+\.\d+(\.\d+)?$/.test(version))
    return "Version must be in format X.Y or X.Y.Z.";
  return null;
}
