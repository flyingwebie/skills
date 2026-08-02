#!/usr/bin/env node
/**
 * expo-stack scaffold.
 *
 *   node scaffold.mjs --name my-app [flags]
 *
 * Flags:
 *   --name <dir>              required
 *   --app-name <str>          display name (default: title-cased --name)
 *   --bundle-id <id>          default: com.<name>
 *   --scheme <str>            default: <slug> with dashes removed
 *   --pm bun|pnpm|yarn|npm    default: detected
 *   --workspace               app at apps/<name>/, shared code in packages/*
 *   --convex cloud|self-hosted    default: cloud
 *   --convex-package          Convex in packages/backend instead of the app
 *   --no-i18n                 skip react-i18next
 *   --no-revenuecat           skip RevenueCat
 *   --dry-run                 print the file plan and install commands; write nothing
 *
 * Everything is resolved, nothing is pinned — see scripts/versions.mjs.
 */
import { existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync, appendFileSync } from 'node:fs'
import { dirname, join, relative, resolve } from 'node:path'
import { execSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'

import { resolvePlan, toSpecs } from './versions.mjs'
import {
  addCmd,
  detectPm,
  dlxCmd,
  filterRunCmd,
  installCmd,
  packageManagerField,
  runAllCmd,
  workspaceFilesFor,
} from './lib/pm.mjs'

const HERE = dirname(fileURLToPath(import.meta.url))
const TEMPLATES = resolve(HERE, '..', 'templates')

// ── args ─────────────────────────────────────────────────────────────────────

function parseArgs(argv) {
  const flags = { convex: 'cloud' }
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i]
    if (!arg.startsWith('--')) continue
    const key = arg.slice(2)
    if (key.startsWith('no-')) {
      flags[key.slice(3)] = false
      continue
    }
    const next = argv[i + 1]
    if (next && !next.startsWith('--')) {
      flags[key] = next
      i++
    } else {
      flags[key] = true
    }
  }
  return flags
}

function titleCase(slug) {
  return slug
    .split(/[-_\s]+/)
    .filter(Boolean)
    .map((w) => w[0].toUpperCase() + w.slice(1))
    .join(' ')
}

function die(message) {
  console.error(`\n  ✗ ${message}\n`)
  process.exit(1)
}

// ── template walking ─────────────────────────────────────────────────────────

function walk(dir, base = dir) {
  const out = []
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry)
    if (statSync(full).isDirectory()) out.push(...walk(full, base))
    else out.push(relative(base, full))
  }
  return out
}

function substitute(content, tokens) {
  return content.replace(/\{\{(\w+)\}\}/g, (match, key) =>
    key in tokens ? tokens[key] : match,
  )
}

/** Drop JSON fields whose token resolved to nothing, so we never emit `"x": ""`. */
function stripEmptyJsonFields(content) {
  return content.replace(/^\s*"[\w-]+":\s*"",?\n/gm, '')
}

// ── plan ─────────────────────────────────────────────────────────────────────

/**
 * Which template files land where, given the flags. Returned as data so
 * --dry-run and the real run cannot disagree.
 */
function buildFilePlan(ctx) {
  const files = []
  const skipped = []

  for (const rel of walk(join(TEMPLATES, 'base'))) {
    // Two Metro configs ship; exactly one applies.
    if (rel === 'metro.config.js' && ctx.workspace) {
      skipped.push([rel, 'workspace layout uses metro.config.workspace.js'])
      continue
    }
    if (rel === 'metro.config.workspace.js') {
      if (!ctx.workspace) {
        skipped.push([rel, 'standalone layout uses metro.config.js'])
        continue
      }
      files.push([join('base', rel), join(ctx.appDir, 'metro.config.js')])
      continue
    }

    // Exactly one env example, never both — mixing cloud and self-hosted vars
    // makes Convex refuse to start.
    if (rel === '.env.example' && ctx.selfHosted) {
      skipped.push([rel, 'self-hosted uses .env.self-hosted.example'])
      continue
    }
    if (rel === '.env.self-hosted.example' && !ctx.selfHosted) {
      skipped.push([rel, 'cloud uses .env.example'])
      continue
    }
    if (rel === '.env.self-hosted.example' && ctx.selfHosted) {
      files.push([join('base', rel), join(ctx.appDir, '.env.example')])
      continue
    }

    if (rel === 'src/lib/purchases.ts' && !ctx.features.revenuecat) {
      skipped.push([rel, '--no-revenuecat'])
      continue
    }
    if (rel.startsWith('src/i18n/') && !ctx.features.i18n) {
      skipped.push([rel, '--no-i18n'])
      continue
    }

    // Appended to the generated .gitignore rather than replacing it.
    if (rel === '.gitignore.append') {
      files.push([join('base', rel), join(ctx.appDir, '.gitignore'), 'append'])
      continue
    }

    // app.config.ts overrides app.json — both are wanted. Expo tooling
    // (eas build:configure, eas update:configure) only writes into a static
    // app.json, and some services require it to exist.
    const dest = ctx.convexInPackage && rel.startsWith('convex/')
      ? join(ctx.backendDir, rel.replace(/^convex\//, ''))
      : join(ctx.appDir, rel)

    files.push([join('base', rel), dest])
  }

  // Written BEFORE install: the package manager cannot resolve a workspace
  // filter until the root manifest and workspace declaration exist.
  const rootFiles = []
  if (ctx.workspace) {
    rootFiles.push([join('workspace', 'package.json'), 'package.json'])
    for (const name of workspaceFilesFor(ctx.pm)) {
      rootFiles.push([join('workspace', name), name])
    }
    for (const rel of walk(join(TEMPLATES, 'workspace', 'packages'))) {
      files.push([join('workspace', 'packages', rel), join('packages', rel)])
    }
  }

  if (ctx.selfHosted) {
    for (const rel of walk(join(TEMPLATES, 'self-hosted'))) {
      files.push([join('self-hosted', rel), join('self-hosted', rel)])
    }
  }

  return { files, rootFiles, skipped }
}

function buildCommandPlan(ctx, plan) {
  const cmds = []
  const target = ctx.workspace
    ? { workspaceName: ctx.slug, workspaceDir: ctx.appDir }
    : {}

  cmds.push([
    'create',
    dlxCmd(ctx.pm, 'create-expo-app@latest', `${ctx.appDir} --template default --no-install`),
    'latest SDK comes from the template, never a pinned number',
  ])

  cmds.push(['install', installCmd(ctx.pm), 'install the template deps first'])

  const expoInstall = ctx.workspace
    ? `${filterRunCmd(ctx.pm, ctx.slug, 'exec')} expo install ${plan.expoManaged.join(' ')}`
    : `${dlxCmd(ctx.pm, 'expo', `install ${plan.expoManaged.join(' ')}`)}`

  cmds.push([
    'expo install',
    expoInstall,
    'resolves each package to the version Expo validated for this SDK',
  ])

  const specs = toSpecs(plan)
  if (specs.length) {
    cmds.push([
      'add',
      addCmd(ctx.pm, specs, target),
      'non-Expo packages at resolved latest; better-auth trio derived from the Convex component',
    ])
  }

  if (ctx.features.revenuecat === false) {
    cmds.push(['skip', '# RevenueCat skipped (--no-revenuecat)', ''])
  }

  return cmds
}

// ── main ─────────────────────────────────────────────────────────────────────

const flags = parseArgs(process.argv.slice(2))

if (!flags.name || flags.name === true) {
  die('--name is required.  node scaffold.mjs --name my-app [--dry-run]')
}

const slug = String(flags.name).toLowerCase().replace(/[^a-z0-9-]/g, '-')
const dryRun = Boolean(flags['dry-run'])
const workspace =
  Boolean(flags.workspace) ||
  existsSync('pnpm-workspace.yaml') ||
  (existsSync('package.json') &&
    (() => {
      try {
        return Boolean(JSON.parse(readFileSync('package.json', 'utf8')).workspaces)
      } catch {
        return false
      }
    })())

const { pm, reason: pmReason } = detectPm({
  explicit: flags.pm === true ? undefined : flags.pm,
})

if (flags.convex !== 'cloud' && flags.convex !== 'self-hosted') {
  die(`--convex must be "cloud" or "self-hosted" (got "${flags.convex}")`)
}

const ctx = {
  slug,
  pm,
  workspace,
  selfHosted: flags.convex === 'self-hosted',
  convexInPackage: Boolean(flags['convex-package']),
  appDir: workspace ? join('apps', slug) : slug,
  backendDir: join('packages', 'backend'),
  features: {
    i18n: flags.i18n !== false,
    revenuecat: flags.revenuecat !== false,
  },
}

const tokens = {
  APP_NAME: flags['app-name'] && flags['app-name'] !== true ? String(flags['app-name']) : titleCase(slug),
  SLUG: slug,
  BUNDLE_ID:
    flags['bundle-id'] && flags['bundle-id'] !== true
      ? String(flags['bundle-id'])
      : `com.${slug.replace(/-/g, '')}`,
  SCHEME: flags.scheme && flags.scheme !== true ? String(flags.scheme) : slug.replace(/-/g, ''),
  PM: pm,
  // Concrete version required — Corepack rejects "pnpm@latest" and takes the
  // install command down with it.
  PM_FIELD: packageManagerField(pm) ?? '',
  PM_FILTER: filterRunCmd(pm, slug, '').trim(),
  PM_RUN_ALL: runAllCmd(pm),
}

console.log('')
console.log(`  expo-stack scaffold${dryRun ? '  (dry run — nothing will be written)' : ''}`)
console.log('  ' + '─'.repeat(60))
console.log(`  app            ${tokens.APP_NAME}  (${slug})`)
console.log(`  location       ${ctx.appDir}${workspace ? '   [workspace]' : '   [standalone]'}`)
console.log(`  bundle id      ${tokens.BUNDLE_ID}`)
console.log(`  scheme         ${tokens.SCHEME}://`)
console.log(`  package mgr    ${pm}  (${pmReason})`)
console.log(`  convex         ${ctx.selfHosted ? 'self-hosted' : 'cloud'}${ctx.convexInPackage ? '  in packages/backend' : ''}`)
console.log(`  i18n           ${ctx.features.i18n ? 'yes' : 'no'}`)
console.log(`  revenuecat     ${ctx.features.revenuecat ? 'yes' : 'no'}`)
console.log('')

if (!dryRun && existsSync(ctx.appDir)) {
  die(`${ctx.appDir} already exists. Pick another --name, or remove it.`)
}

console.log('  resolving versions from the npm registry…')
const plan = await resolvePlan(ctx.features)

if (plan.failures.length) {
  console.log('')
  for (const f of plan.failures) console.log(`  ! could not resolve ${f.name}: ${f.reason}`)
  console.log('    (those will be installed without a version, letting the manager pick)')
}

const { files, rootFiles, skipped } = buildFilePlan(ctx)
const commands = buildCommandPlan(ctx, plan)

console.log('')
console.log('  commands')
console.log('  ' + '─'.repeat(60))
for (const [label, cmd, note] of commands) {
  console.log(`  ${label}`)
  console.log(`    ${cmd}`)
  if (note) console.log(`    ↳ ${note}`)
}

console.log('')
console.log(`  files  (${rootFiles.length + files.length})`)
console.log('  ' + '─'.repeat(60))
for (const [, dest] of rootFiles) {
  console.log(`  write  → ${dest}   [before install]`)
}
for (const [src, dest, mode] of files) {
  console.log(`  ${mode === 'append' ? 'append →' : 'write  →'} ${dest}`)
}

if (skipped.length) {
  console.log('')
  console.log(`  not written  (${skipped.length})`)
  console.log('  ' + '─'.repeat(60))
  for (const [rel, why] of skipped) console.log(`  ${rel}   — ${why}`)
}

console.log('')
console.log('  resolved versions')
console.log('  ' + '─'.repeat(60))
for (const [name, version] of Object.entries(plan.resolved)) {
  console.log(`  ${name.padEnd(32)} ${version}`)
}
if (plan.authSet) {
  for (const [name, version] of Object.entries(plan.authSet)) {
    if (!name.startsWith('_')) console.log(`  ${name.padEnd(32)} ${version}   [pinned as a set]`)
  }
  console.log(`  ↳ ${plan.authSet._source}`)
}
console.log(`  ${plan.expoManaged.length} more resolved by \`expo install\` against the installed SDK`)

if (dryRun) {
  console.log('')
  console.log('  Dry run complete. Re-run without --dry-run to execute.')
  console.log('')
  process.exit(0)
}

// ── execute ──────────────────────────────────────────────────────────────────

function run(cmd, cwd) {
  console.log(`\n  $ ${cmd}${cwd && cwd !== '.' ? `      (in ${cwd})` : ''}`)
  execSync(cmd, { stdio: 'inherit', cwd: cwd ?? process.cwd() })
}

/**
 * Where installs run. In a workspace the root manifest owns the dependency
 * graph and the commands carry a --filter, so they run from the root. Standalone
 * there is no root manifest at all — running there fails with "no package.json".
 */
const installCwd = ctx.workspace ? '.' : ctx.appDir

function writeFiles(list) {
  for (const [src, dest, mode] of list) {
    let content = substitute(readFileSync(join(TEMPLATES, src), 'utf8'), tokens)
    if (dest.endsWith('.json')) content = stripEmptyJsonFields(content)
    mkdirSync(dirname(dest) || '.', { recursive: true })
    if (mode === 'append' && existsSync(dest)) appendFileSync(dest, `\n${content}`)
    else writeFileSync(dest, content)
  }
}

console.log('')
run(commands[0][1]) // create-expo-app

// Workspace root manifest must exist before install, or `--filter <name>`
// cannot resolve the app.
if (rootFiles.length) {
  writeFiles(rootFiles)
  console.log(`\n  wrote ${rootFiles.length} workspace root files`)
}

// Installs run BEFORE our templates land. `expo install` auto-registers config
// plugins, and it can only do that in a static app.json — once app.config.ts
// exists it refuses ("Cannot automatically write to dynamic config") and exits
// non-zero. So: install against the template's static config, then overwrite.
for (const [, cmd] of commands.slice(1)) {
  if (cmd.startsWith('#')) continue
  run(cmd, installCwd)
}

// The default template ships a demo app: its own routes (index, explore, a tabs
// group) plus the components, hooks and constants they use. This stack replaces
// all of it, and leaving it behind is not harmless — the demo routes become real
// reachable routes, and its components import routes and theme constants we
// remove, so the project does not typecheck.
//
// Clear the directories we fully own, then write ours. Anything worth keeping
// from the demo is still in the template's git history.
const OWNED_DIRS = ['app', 'components', 'hooks', 'constants']
const { rmSync } = await import('node:fs')
const cleared = []
for (const dir of OWNED_DIRS) {
  const full = join(ctx.appDir, 'src', dir)
  if (!existsSync(full)) continue
  cleared.push(`${dir}/ (${readdirSync(full).length} entries)`)
  rmSync(full, { recursive: true, force: true })
}
if (cleared.length) {
  console.log(`\n  cleared the template's demo app — ${cleared.join(', ')}`)
}

// Capture the plugin list expo install just registered, so overwriting app.json
// does not silently drop a plugin a package needs. Merging beats hardcoding:
// which packages require a config plugin changes with every SDK.
const generatedAppJson = join(ctx.appDir, 'app.json')
let installedPlugins = []
if (existsSync(generatedAppJson)) {
  try {
    installedPlugins = JSON.parse(readFileSync(generatedAppJson, 'utf8')).expo?.plugins ?? []
  } catch {
    // Nothing to merge; our own list stands.
  }
}

writeFiles(files)
console.log(`  wrote ${files.length} files`)

if (installedPlugins.length) {
  const ours = JSON.parse(readFileSync(generatedAppJson, 'utf8'))
  const nameOf = (p) => (Array.isArray(p) ? p[0] : p)
  const have = new Set((ours.expo.plugins ?? []).map(nameOf))
  const added = installedPlugins.filter((p) => !have.has(nameOf(p)))
  if (added.length) {
    ours.expo.plugins = [...(ours.expo.plugins ?? []), ...added]
    writeFileSync(generatedAppJson, `${JSON.stringify(ours, null, 2)}\n`)
    console.log(`  merged config plugins from expo install: ${added.map(nameOf).join(', ')}`)
  }
}

// Generate Uniwind's type definitions now rather than leaving the project in a
// state where `tsc` fails on a fresh clone. Metro emits these on the CSS
// transform, which may not have happened yet; the CLI does it deterministically.
// It also validates the theme blocks and reports any variable missing from one
// theme, which is worth catching at scaffold time.
try {
  run(dlxCmd(pm, 'uniwind', 'generate-artifacts --css ./src/global.css --dts ./src/uniwind-types.d.ts'), ctx.appDir)
} catch {
  console.log('\n  ! could not generate Uniwind types now — run this after the first `expo start`:')
  console.log('      npx uniwind generate-artifacts --css ./src/global.css --dts ./src/uniwind-types.d.ts')
}

// The receipt: a record of what this run resolved, not a lockfile.
const receiptDir = join(ctx.appDir, '.expo-stack')
mkdirSync(receiptDir, { recursive: true })
writeFileSync(
  join(receiptDir, 'resolved-versions.json'),
  JSON.stringify({ ...plan, scaffold: { pm, workspace, convex: flags.convex, tokens } }, null, 2),
)

console.log('')
console.log('  ' + '─'.repeat(60))
console.log('  Done. Next:')
console.log('')
console.log(`    cd ${ctx.appDir}`)
console.log(`    cp .env.example .env.local          # fill in the two Convex origins`)
if (ctx.selfHosted) {
  console.log(`    docker compose -f ../self-hosted/docker-compose.yml up -d`)
  console.log(`    # then generate an admin key — see self-hosted/SELF-HOSTING.md`)
} else {
  console.log(`    npx convex dev                      # writes CONVEX_DEPLOYMENT`)
}
console.log(`    npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)"`)
console.log(`    npx expo start --clear`)
console.log('')
console.log('  Note: `tsc` reports "Cannot find module \'./_generated/api\'" until')
console.log('  `convex dev` has run once — Convex codegen needs a deployment, so')
console.log('  those errors are expected on a fresh clone, not a broken scaffold.')
console.log('')
