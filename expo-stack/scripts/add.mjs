#!/usr/bin/env node
/**
 * expo-stack add — layer one part of the stack onto an existing Expo app.
 *
 *   node add.mjs <feature> [--dir .] [--dry-run] [--pm bun|pnpm|yarn|npm]
 *
 * Features: uniwind, convex-auth, i18n, ui-kit, motion, revenuecat, premium
 *
 * Deliberately conservative: it prints the install commands and the files it
 * would create, and it NEVER overwrites an existing file. Wiring an existing
 * _layout.tsx or metro.config.js is an edit, not a copy — this reports what
 * needs changing and leaves the edit to whoever can read the surrounding code.
 */
import { existsSync, mkdirSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs'
import { dirname, join, relative, resolve } from 'node:path'
import { execSync } from 'node:child_process'
import { fileURLToPath } from 'node:url'

import { EXPO_MANAGED, RESOLVED, latestOf, resolveAuthSet } from './versions.mjs'
import { addCmd, detectPm, dlxCmd } from './lib/pm.mjs'

const HERE = dirname(fileURLToPath(import.meta.url))
const TEMPLATES = resolve(HERE, '..', 'templates', 'base')

const FEATURES = {
  uniwind: {
    describe: 'Uniwind (Tailwind v4) styling',
    expoManaged: [],
    resolved: ['uniwind', 'tailwindcss', 'tailwind-merge'],
    files: ['src/global.css', 'metro.config.js'],
    manual: [
      'metro.config.js — wrap the config with withUniwindConfig as the OUTERMOST wrapper',
      'src/app/_layout.tsx — add `import "../global.css"` (never in the root entry file, or every CSS edit forces a full reload)',
      'tsconfig.json — include src/uniwind-types.d.ts (Metro generates it; TS errors until the bundler has run once)',
      'In a monorepo — add an @source directive to global.css for each packages/* that ships components',
    ],
  },
  'convex-auth': {
    describe: 'Convex + Better Auth',
    expoManaged: ['expo-secure-store', 'expo-constants'],
    resolved: ['convex'],
    authSet: true,
    files: [
      'convex/convex.config.ts',
      'convex/auth.config.ts',
      'convex/auth.ts',
      'convex/http.ts',
      'convex/schema.ts',
      'convex/users.ts',
      'src/lib/auth-client.ts',
    ],
    manual: [
      'src/app/_layout.tsx — wrap in ConvexBetterAuthProvider with expectAuth: true, and gate routes with Stack.Protected',
      'convex/auth.ts — set trustedOrigins to your app scheme from app.json',
      '.env.local — EXPO_PUBLIC_CONVEX_URL (API origin) and EXPO_PUBLIC_CONVEX_SITE_URL (SITE origin). They are different endpoints; swapping them is the most common failure',
      'npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)"  — Convex env, not .env',
    ],
  },
  i18n: {
    describe: 'react-i18next + expo-localization',
    expoManaged: ['expo-localization', 'expo-sqlite'],
    resolved: ['react-i18next', 'i18next'],
    files: ['src/i18n/index.ts', 'src/i18n/locales/en.ts', 'src/i18n/locales/es.ts'],
    manual: [
      'src/app/_layout.tsx — add `import "@/i18n"` at the very top, before anything that calls t()',
      'Locale objects must be wrapped as { translation: ... } in resources — otherwise t() renders the key instead of the text',
    ],
  },
  'ui-kit': {
    describe: 'FlashList, TrueSheet, keyboard-controller, charts, calendars, pager, Expo UI',
    expoManaged: EXPO_MANAGED.ui.concat(['@expo/ui']),
    resolved: RESOLVED.ui,
    files: [
      'src/components/sheet.tsx',
      'src/components/chart.tsx',
      'src/components/date-field.tsx',
      'src/components/date-field.ios.tsx',
      'src/components/empty-state.tsx',
      'src/components/keyboard-spacer.tsx',
      'src/hooks/use-gradual-animation.ts',
    ],
    manual: [
      'src/app/_layout.tsx — wrap the app in KeyboardProvider',
      'Rebuild native after installing (expo prebuild + run) — several of these are native modules',
    ],
  },
  motion: {
    describe: 'react-native-ease + Reanimated + Skia',
    expoManaged: ['react-native-ease', 'react-native-reanimated', 'react-native-worklets', '@shopify/react-native-skia'],
    resolved: [],
    files: ['src/components/skeleton.tsx'],
    manual: [
      'react-native-ease is native — run `npx expo prebuild` and recompile; a JS reload will not pick it up',
      'Reserve Reanimated for gestures, layout and interruptible motion; use EaseView for enter/exit and state transitions',
    ],
  },
  revenuecat: {
    describe: 'RevenueCat purchases + paywalls',
    expoManaged: ['react-native-purchases', 'react-native-purchases-ui'],
    resolved: [],
    files: ['src/lib/purchases.ts'],
    manual: [
      'Call configurePurchases() once from the root layout',
      'Needs a development build — RevenueCat does not work in Expo Go',
      'Gate on entitlement identifiers, never on a cached local boolean',
      'App Review requires a visible restore-purchases action and links to terms + privacy on the paywall',
    ],
  },
  'deep-linking': {
    describe: 'Universal / App Links + the +native-intent rewrite hook',
    expoManaged: ['expo-linking'],
    resolved: [],
    files: ['src/app/+native-intent.tsx', 'src/lib/linking.ts'],
    manual: [
      'app.config.ts — ios.associatedDomains ["applinks:<domain>"] AND android.intentFilters with autoVerify. Adding only one means the link opens the browser on the other platform',
      'Host /.well-known/apple-app-site-association (no extension, application/json) and /.well-known/assetlinks.json over HTTPS with no redirects — assetlinks needs the SHA-256 of the cert that actually ships, i.e. the EAS one',
      'Native config: rebuild. Associated domains and intent filters never take effect over OTA',
      'Hold a resolved link until every root-layout gate settles (intro, session, onboarding), then router.replace() exactly once — otherwise the auth redirect swallows it',
      'For deferred links (user installs BECAUSE of the link) add Detour or an attribution SDK — see src/lib/linking.ts',
    ],
  },
  premium: {
    describe: 'Press feedback + haptics (pressto)',
    expoManaged: ['expo-haptics', 'react-native-gesture-handler', 'react-native-reanimated', 'react-native-worklets'],
    resolved: ['pressto'],
    files: ['src/components/pressable.tsx', 'src/components/empty-state.tsx', 'src/components/skeleton.tsx'],
    manual: [
      'src/app/_layout.tsx — wrap in PressablesConfig with animationType="scale" and a light haptic on press-in, so one setting governs the whole app',
      'Replace TouchableOpacity throughout; verify haptics on a physical device (the simulator reports success and does nothing)',
    ],
  },
}

// ── args ─────────────────────────────────────────────────────────────────────

const argv = process.argv.slice(2)
const feature = argv.find((a) => !a.startsWith('--'))
const dryRun = argv.includes('--dry-run')
const dirFlag = argv.indexOf('--dir')
const root = dirFlag >= 0 ? argv[dirFlag + 1] : '.'
const pmFlag = argv.indexOf('--pm')

if (!feature || !FEATURES[feature]) {
  console.error('\n  Usage: node add.mjs <feature> [--dir .] [--dry-run]\n')
  console.error('  Features:')
  for (const [name, spec] of Object.entries(FEATURES)) {
    console.error(`    ${name.padEnd(14)} ${spec.describe}`)
  }
  console.error('')
  process.exit(1)
}

const spec = FEATURES[feature]
const { pm, reason } = detectPm({ explicit: pmFlag >= 0 ? argv[pmFlag + 1] : undefined, cwd: root })

// ── app identity for token substitution ──────────────────────────────────────

const appJson = existsSync(join(root, 'app.json'))
  ? JSON.parse(readFileSync(join(root, 'app.json'), 'utf8'))
  : null

const tokens = {
  APP_NAME: appJson?.expo?.name ?? 'App',
  SLUG: appJson?.expo?.slug ?? 'app',
  SCHEME: appJson?.expo?.scheme ?? 'app',
  BUNDLE_ID: appJson?.expo?.ios?.bundleIdentifier ?? 'com.example.app',
  PM: pm,
}

if (!appJson) {
  console.log('\n  ! No app.json found — is this an Expo project root? Continuing with placeholder tokens.')
}

// ── resolve ──────────────────────────────────────────────────────────────────

console.log('')
console.log(`  expo-stack add ${feature}${dryRun ? '   (dry run)' : ''}`)
console.log('  ' + '─'.repeat(62))
console.log(`  ${spec.describe}`)
console.log(`  package mgr    ${pm}  (${reason})`)
console.log('')

const resolvedVersions = {}
for (const name of spec.resolved) {
  try {
    resolvedVersions[name] = await latestOf(name)
  } catch (err) {
    console.log(`  ! could not resolve ${name}: ${err.message} — will install unpinned`)
  }
}

const specs = Object.entries(resolvedVersions).map(([n, v]) => `${n}@${v}`)

if (spec.authSet) {
  try {
    const authSet = await resolveAuthSet()
    for (const [name, version] of Object.entries(authSet)) {
      if (!name.startsWith('_')) specs.push(`${name}@${version}`)
    }
    console.log(`  auth set: ${authSet._source}`)
  } catch (err) {
    console.log(`  ! could not derive the Better Auth version set: ${err.message}`)
  }
}

const commands = []
if (spec.expoManaged.length) {
  commands.push([
    dlxCmd(pm, 'expo', `install ${spec.expoManaged.join(' ')}`),
    'resolved against the installed SDK, not npm latest',
  ])
}
if (specs.length) {
  commands.push([addCmd(pm, specs), 'resolved from the registry'])
}

console.log('')
console.log('  install')
for (const [cmd, note] of commands) {
  console.log(`    ${cmd}`)
  console.log(`      ↳ ${note}`)
}

// ── files ────────────────────────────────────────────────────────────────────

const toWrite = []
const conflicts = []

for (const rel of spec.files) {
  const src = join(TEMPLATES, rel)
  if (!existsSync(src)) continue
  const dest = join(root, rel)
  if (existsSync(dest)) conflicts.push(rel)
  else toWrite.push([src, dest, rel])
}

console.log('')
if (toWrite.length) {
  console.log(`  new files  (${toWrite.length})`)
  for (const [, , rel] of toWrite) console.log(`    write  → ${rel}`)
}
if (conflicts.length) {
  console.log('')
  console.log(`  already present — NOT touched  (${conflicts.length})`)
  for (const rel of conflicts) console.log(`    keep   → ${rel}`)
  console.log('    Compare them against templates/base/ yourself; overwriting your versions')
  console.log('    is not something a script should decide.')
}

console.log('')
console.log('  wiring you have to do by hand')
for (const step of spec.manual) console.log(`    · ${step}`)

if (dryRun) {
  console.log('')
  console.log('  Dry run complete. Re-run without --dry-run to install and write.')
  console.log('')
  process.exit(0)
}

// ── execute ──────────────────────────────────────────────────────────────────

for (const [cmd] of commands) {
  console.log(`\n  $ ${cmd}`)
  execSync(cmd, { stdio: 'inherit', cwd: root })
}

for (const [src, dest] of toWrite) {
  const content = readFileSync(src, 'utf8').replace(/\{\{(\w+)\}\}/g, (m, k) => (k in tokens ? tokens[k] : m))
  mkdirSync(dirname(dest), { recursive: true })
  writeFileSync(dest, content)
}

console.log(`\n  wrote ${toWrite.length} files`)
console.log('')
console.log('  Then run the doctor to check the wiring:')
console.log(`    node ${relative(root, join(HERE, 'doctor.mjs')) || 'doctor.mjs'}`)
console.log('')
