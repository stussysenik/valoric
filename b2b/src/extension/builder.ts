// b2b/src/extension/builder.ts
// Extension package builder with integrated security scanning.

import { scanExtension } from "./scanner.ts";
import { getTemplate } from "./templates.ts";
import type {
  ExtensionProject,
  ManifestV3,
  SecurityReport,
} from "./types.ts";

export interface BuildOptions {
  templateId: string;
  name: string;
  version: string;
  description?: string;
  customFiles?: Record<string, string>;
  customManifest?: Partial<ManifestV3>;
}

export interface BuildResult {
  project: ExtensionProject;
  report: SecurityReport;
  package: Record<string, string>;
  manifest: string;
}

export function buildExtension(options: BuildOptions): BuildResult {
  const template = getTemplate(options.templateId);
  if (!template) {
    throw new Error(`Unknown template: ${options.templateId}`);
  }

  const manifest: ManifestV3 = {
    ...template.manifest,
    name: options.name,
    version: options.version,
    ...(options.description ? { description: options.description } : {}),
    ...(options.customManifest ?? {}),
  };

  const files = { ...template.files, ...(options.customFiles ?? {}) };

  const manifestJson = JSON.stringify(manifest, null, 2);
  const packageFiles = { ...files, "manifest.json": manifestJson };

  const report = scanExtension(manifest, files);

  const now = Date.now();
  const project: ExtensionProject = {
    id: crypto.randomUUID(),
    name: options.name,
    version: options.version,
    description: options.description ?? manifest.description ?? "",
    template: options.templateId,
    targets: template.targets,
    manifest,
    files,
    createdAt: now,
    updatedAt: now,
    securityReport: report,
    published: false,
  };

  return { project, report, package: packageFiles, manifest: manifestJson };
}

export function downloadPackage(
  result: BuildResult
): void {
  const blob = new Blob(
    [JSON.stringify(result.package, null, 2)],
    { type: "application/json" }
  );
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = `${result.project.name.replace(/\s+/g, "-").toLowerCase()}-extension.json`;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}

export function downloadFile(
  filename: string,
  content: string,
  mime = "text/plain"
): void {
  const blob = new Blob([content], { type: mime });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}
