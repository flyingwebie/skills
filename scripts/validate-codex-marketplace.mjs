#!/usr/bin/env node

import fs from "node:fs";
import path from "node:path";
import process from "node:process";

const root = process.cwd();
const errors = [];
const categories = new Set([
  "Productivity",
  "Creativity",
  "Developer Tools",
  "Business & Operations",
  "Data & Analytics",
  "Communication",
  "Education & Research",
  "Security",
  "Finance",
  "Healthcare",
  "Travel",
  "Entertainment",
  "Other",
]);

function fail(scope, message) {
  errors.push(`${scope}: ${message}`);
}

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch (error) {
    fail(path.relative(root, file), `invalid JSON (${error.message})`);
    return null;
  }
}

function parseFrontmatter(file) {
  const text = fs.readFileSync(file, "utf8").replace(/\r\n/g, "\n");
  const lines = text.split("\n");
  if (lines[0] !== "---") return null;
  const end = lines.indexOf("---", 1);
  if (end < 0) return null;

  const values = {};
  for (let index = 1; index < end; index += 1) {
    const match = lines[index].match(/^([A-Za-z0-9_-]+):\s*(.*)$/);
    if (!match) continue;
    const [, key, raw] = match;
    if (raw === ">" || raw === "|") {
      const chunks = [];
      while (index + 1 < end && /^\s+/.test(lines[index + 1])) {
        chunks.push(lines[index + 1].trim());
        index += 1;
      }
      values[key] = chunks.join(" ").trim();
    } else {
      values[key] = raw.replace(/^("|')|("|')$/g, "").trim();
    }
  }
  return values;
}

function insideRoot(candidate) {
  const relative = path.relative(root, candidate);
  return relative !== "" && !relative.startsWith("..") && !path.isAbsolute(relative);
}

const marketplacePath = path.join(root, ".agents", "plugins", "marketplace.json");
const marketplace = readJson(marketplacePath);
const legacyMarketplace = readJson(path.join(root, ".claude-plugin", "marketplace.json"));

if (!marketplace || !legacyMarketplace) process.exit(1);
if (!marketplace.name) fail("marketplace", "top-level name is required");
if (!marketplace.interface?.displayName) fail("marketplace", "interface.displayName is required");
if (!Array.isArray(marketplace.plugins) || marketplace.plugins.length === 0) {
  fail("marketplace", "plugins must be a non-empty array");
}

const legacyByName = new Map((legacyMarketplace.plugins ?? []).map((entry) => [entry.name, entry]));
const codexNames = new Set();
let skillCount = 0;

for (const entry of marketplace.plugins ?? []) {
  const scope = `plugin ${entry.name ?? "<unnamed>"}`;
  if (!entry.name || !/^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/.test(entry.name)) {
    fail(scope, "name must be 1-64 ASCII letters, digits, underscores, or hyphens");
    continue;
  }
  if (codexNames.has(entry.name)) fail(scope, "duplicate marketplace entry");
  codexNames.add(entry.name);

  if (entry.source?.source !== "local") fail(scope, "repo entries must use source.source=local");
  if (typeof entry.source?.path !== "string" || !entry.source.path.startsWith("./")) {
    fail(scope, "source.path must be a ./-prefixed path relative to the marketplace root");
    continue;
  }
  if (entry.policy?.installation !== "AVAILABLE") fail(scope, "policy.installation must be AVAILABLE");
  if (!entry.policy?.authentication) fail(scope, "policy.authentication is required");
  if (!categories.has(entry.category)) fail(scope, `unsupported category ${JSON.stringify(entry.category)}`);

  const pluginRoot = path.resolve(root, entry.source.path);
  if (!insideRoot(pluginRoot) || !fs.existsSync(pluginRoot)) {
    fail(scope, "source.path must resolve to a plugin directory inside the marketplace root");
    continue;
  }

  const manifestPath = path.join(pluginRoot, ".codex-plugin", "plugin.json");
  const manifest = readJson(manifestPath);
  if (!manifest) continue;

  if (manifest.name !== entry.name) fail(scope, "manifest name does not match marketplace name");
  if (!/^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$/.test(manifest.version ?? "")) {
    fail(scope, "manifest version must be semantic versioning");
  }
  if (typeof manifest.description !== "string" || !manifest.description.trim()) {
    fail(scope, "manifest description is required");
  }
  if (!manifest.author?.name) fail(scope, "author.name is required");
  if (!manifest.interface) fail(scope, "interface metadata is required");

  const ui = manifest.interface ?? {};
  if (!ui.displayName || ui.displayName.length > 30) fail(scope, "interface.displayName must be 1-30 characters");
  if (!ui.shortDescription || ui.shortDescription.length > 30 || /[\r\n]/.test(ui.shortDescription)) {
    fail(scope, "interface.shortDescription must be one line and 1-30 characters");
  }
  if (!ui.longDescription || ui.longDescription.length > 4000) fail(scope, "interface.longDescription must be 1-4000 characters");
  if (!ui.developerName || ui.developerName.length > 80 || /[\r\n]/.test(ui.developerName)) {
    fail(scope, "interface.developerName must be one line and 1-80 characters");
  }
  if (!categories.has(ui.category)) fail(scope, `unsupported interface.category ${JSON.stringify(ui.category)}`);
  if (ui.category !== entry.category) fail(scope, "marketplace and manifest categories must match");
  if (ui.defaultPrompt && (!Array.isArray(ui.defaultPrompt) || ui.defaultPrompt.length > 3)) {
    fail(scope, "interface.defaultPrompt must contain at most three prompts");
  }
  for (const prompt of ui.defaultPrompt ?? []) {
    if (typeof prompt !== "string" || !prompt.trim() || prompt.length > 128 || /[\r\n@]/.test(prompt)) {
      fail(scope, "each default prompt must be one line, contain no @mention, and be at most 128 characters");
    }
  }

  if (typeof manifest.skills !== "string" || !manifest.skills.startsWith("./")) {
    fail(scope, "skills must be a ./-prefixed path");
  } else {
    const skillsRoot = path.resolve(pluginRoot, manifest.skills);
    if (!insideRoot(skillsRoot) || !fs.statSync(skillsRoot, { throwIfNoEntry: false })?.isDirectory()) {
      fail(scope, "skills path must resolve to a directory inside the repository");
    } else {
      const skillDirs = fs.readdirSync(skillsRoot, { withFileTypes: true }).filter((item) => item.isDirectory());
      const names = new Set();
      for (const directory of skillDirs) {
        const skillFile = path.join(skillsRoot, directory.name, "SKILL.md");
        if (!fs.existsSync(skillFile)) continue;
        skillCount += 1;
        const frontmatter = parseFrontmatter(skillFile);
        const skillScope = path.relative(root, skillFile);
        if (!frontmatter) {
          fail(skillScope, "missing or incomplete YAML frontmatter");
          continue;
        }
        if (!frontmatter.name) fail(skillScope, "frontmatter name is required");
        if (!frontmatter.description) fail(skillScope, "frontmatter description is required");
        if ((frontmatter.description ?? "").length > 1024) fail(skillScope, "description exceeds 1,024 characters");
        if (names.has(frontmatter.name)) fail(skillScope, `duplicate skill name ${frontmatter.name} inside plugin`);
        names.add(frontmatter.name);
      }
      if (!names.has(entry.name)) fail(scope, `missing Codex entry skill named ${entry.name}`);
    }
  }

  if (manifest.hooks) {
    if (typeof manifest.hooks !== "string" || !manifest.hooks.startsWith("./")) {
      fail(scope, "hooks must be a ./-prefixed path");
    } else {
      const hooksPath = path.resolve(pluginRoot, manifest.hooks);
      const hooks = readJson(hooksPath);
      for (const [event, groups] of Object.entries(hooks?.hooks ?? {})) {
        for (const group of groups ?? []) {
          for (const handler of group.hooks ?? []) {
            if (handler.type !== "command") fail(scope, `${event} uses unsupported hook handler type ${handler.type}`);
          }
        }
      }
    }
  }

  const legacy = legacyByName.get(entry.name);
  if (!legacy) fail(scope, "missing matching legacy Claude marketplace entry");
  if (legacy && legacy.version !== manifest.version) fail(scope, "Codex and Claude marketplace versions differ");
  const legacyManifest = readJson(path.join(pluginRoot, ".claude-plugin", "plugin.json"));
  if (legacyManifest && legacyManifest.version !== manifest.version) fail(scope, "Codex and Claude manifest versions differ");
}

for (const name of legacyByName.keys()) {
  if (!codexNames.has(name)) fail("marketplace", `legacy plugin ${name} is missing from the Codex marketplace`);
}

if (errors.length > 0) {
  console.error(`Codex marketplace validation failed with ${errors.length} error(s):`);
  for (const error of errors) console.error(`- ${error}`);
  process.exit(1);
}

console.log(`Codex marketplace valid: ${codexNames.size} plugins, ${skillCount} skills.`);
