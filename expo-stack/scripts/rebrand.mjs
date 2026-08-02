#!/usr/bin/env node
/**
 * expo-stack rebrand — change app identity across every file that carries it.
 *
 *   node rebrand.mjs [--name "New Name"] [--bundle-id com.acme.app]
 *                    [--scheme acme] [--slug new-slug] [--dir .] [--dry-run]
 *
 * Identity is duplicated across five files by necessity, and changing it by
 * hand reliably misses one. The expensive miss is `scheme`: it lives in
 * app.json AND in convex/auth.ts trustedOrigins, and when they disagree the
 * OAuth callback is rejected with an error that points at neither.
 *
 * Colours, icons and typography are NOT here — those are judgement, and belong
 * to the /expo-stack:rebrand command with a human in the loop.
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const argv = process.argv.slice(2)
const dryRun = argv.includes('--dry-run')
const flag = (name) => {
  const i = argv.indexOf(`--${name}`)
  return i >= 0 && argv[i + 1] && !argv[i + 1].startsWith('--') ? argv[i + 1] : undefined
}

const root = flag('dir') ?? '.'
const next = {
  name: flag('name'),
  bundleId: flag('bundle-id'),
  scheme: flag('scheme'),
  slug: flag('slug'),
}

if (!Object.values(next).some(Boolean)) {
  console.error('\n  Usage: node rebrand.mjs [--name "New Name"] [--bundle-id com.acme.app] [--scheme acme] [--slug new-slug]')
  console.error('  Nothing to do — pass at least one.\n')
  process.exit(1)
}

if (next.bundleId && !/^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$/.test(next.bundleId)) {
  console.error(`\n  ✗ "${next.bundleId}" is not a valid bundle identifier.`)
  console.error('    Reverse-DNS, letters/digits/underscores per segment: com.acme.myapp\n')
  process.exit(1)
}

if (next.scheme && !/^[a-z][a-z0-9]*$/.test(next.scheme)) {
  console.error(`\n  ✗ "${next.scheme}" is not a valid URL scheme.`)
  console.error('    Lowercase letters and digits, starting with a letter. No dashes.\n')
  process.exit(1)
}

const appJsonPath = join(root, 'app.json')
if (!existsSync(appJsonPath)) {
  console.error(`\n  ✗ No app.json at ${root}. Run this from the app directory.\n`)
  process.exit(1)
}

const appJson = JSON.parse(readFileSync(appJsonPath, 'utf8'))
const current = {
  name: appJson.expo?.name,
  bundleId: appJson.expo?.ios?.bundleIdentifier,
  scheme: appJson.expo?.scheme,
  slug: appJson.expo?.slug,
}

const changes = []
const warnings = []

// ── app.json ─────────────────────────────────────────────────────────────────

const nextAppJson = structuredClone(appJson)
if (next.name) nextAppJson.expo.name = next.name
if (next.slug) nextAppJson.expo.slug = next.slug
if (next.scheme) nextAppJson.expo.scheme = next.scheme
if (next.bundleId) {
  nextAppJson.expo.ios = { ...nextAppJson.expo.ios, bundleIdentifier: next.bundleId }
  nextAppJson.expo.android = { ...nextAppJson.expo.android, package: next.bundleId }
}
changes.push(['app.json', `${JSON.stringify(nextAppJson, null, 2)}\n`])

// ── app.config.ts ────────────────────────────────────────────────────────────
// Holds the variant identity. Its APP_ID_PREFIX must track the bundle id, or
// dev/preview/production builds keep pointing at the old identity.

const configPath = join(root, 'app.config.ts')
if (existsSync(configPath)) {
  let config = readFileSync(configPath, 'utf8')
  let touched = false

  if (next.bundleId && current.bundleId) {
    const before = config
    config = config.replaceAll(`'${current.bundleId}'`, `'${next.bundleId}'`)
    if (config !== before) touched = true
    else warnings.push('app.config.ts — APP_ID_PREFIX did not match the old bundle id; check it by hand')
  }

  if (next.name && current.name) {
    const before = config
    config = config.replaceAll(`'${current.name}'`, `'${next.name}'`)
    config = config.replaceAll(`'${current.name} (Dev)'`, `'${next.name} (Dev)'`)
    config = config.replaceAll(`'${current.name} (Preview)'`, `'${next.name} (Preview)'`)
    if (config !== before) touched = true
  }

  if (next.slug && current.slug) {
    config = config.replaceAll(`'${current.slug}'`, `'${next.slug}'`)
    touched = true
  }

  if (touched) changes.push(['app.config.ts', config])
} else if (next.bundleId) {
  warnings.push('No app.config.ts — variant identities are not configured, so only app.json changed')
}

// ── convex/auth.ts ───────────────────────────────────────────────────────────
// trustedOrigins must contain the scheme or the deep-link callback is rejected.

if (next.scheme) {
  const authPath = ['convex/auth.ts', 'packages/backend/auth.ts']
    .map((p) => join(root, p))
    .find(existsSync)

  if (authPath) {
    const auth = readFileSync(authPath, 'utf8')
    if (current.scheme && auth.includes(`'${current.scheme}://'`)) {
      changes.push([
        authPath.replace(`${root}/`, ''),
        auth.replaceAll(`'${current.scheme}://'`, `'${next.scheme}://'`),
      ])
    } else {
      warnings.push(
        `${authPath} — trustedOrigins does not contain '${current.scheme}://'. Set it to '${next.scheme}://' by hand, or auth deep links will be rejected.`,
      )
    }
  } else {
    warnings.push('No convex/auth.ts found — set trustedOrigins to the new scheme wherever auth is configured')
  }
}

// ── package.json ─────────────────────────────────────────────────────────────

if (next.slug) {
  const pkgPath = join(root, 'package.json')
  if (existsSync(pkgPath)) {
    const pkg = JSON.parse(readFileSync(pkgPath, 'utf8'))
    if (pkg.name !== next.slug) {
      pkg.name = next.slug
      changes.push(['package.json', `${JSON.stringify(pkg, null, 2)}\n`])
      warnings.push('Workspace scripts referencing the old package name (--filter <name>) need updating too')
    }
  }
}

// ── report ───────────────────────────────────────────────────────────────────

console.log('')
console.log(`  rebrand${dryRun ? '   (dry run)' : ''}`)
console.log('  ' + '─'.repeat(58))
for (const [key, value] of Object.entries(next)) {
  if (value) console.log(`  ${key.padEnd(10)} ${current[key] ?? '—'}  →  ${value}`)
}

console.log('')
console.log(`  files  (${changes.length})`)
for (const [file] of changes) console.log(`    ${dryRun ? 'would write' : 'write'} → ${file}`)

if (warnings.length) {
  console.log('')
  for (const w of warnings) console.log(`  ! ${w}`)
}

if (next.bundleId) {
  console.log('')
  console.log('  Changing the bundle identifier makes this a DIFFERENT APP to every store')
  console.log('  and every device. Existing installs will not update to it, and an app')
  console.log('  already published under the old id cannot be renamed into the new one.')
  console.log('  Safe before first release; a migration afterwards.')
}

if (dryRun) {
  console.log('\n  Dry run — nothing written.\n')
  process.exit(0)
}

for (const [file, content] of changes) {
  writeFileSync(join(root, file), content)
}

console.log('')
console.log('  Written. Verify the resolved config:')
console.log('    npx expo config --json | jq \'.name, .scheme, .ios.bundleIdentifier\'')
console.log('    APP_VARIANT=production npx expo config --json | jq \'.name, .ios.bundleIdentifier\'')
console.log('')
console.log('  Then rebuild native — identity is baked into the binary, so this is')
console.log('  never an OTA-safe change.')
console.log('')
