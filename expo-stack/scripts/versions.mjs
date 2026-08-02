#!/usr/bin/env node
/**
 * Version resolution for expo-stack.
 *
 * Nothing is pinned in the templates. This module decides versions at scaffold
 * time and writes a receipt so a past run stays explainable without freezing
 * the next one.
 *
 * Two categories:
 *
 *   EXPO_MANAGED  installed via `expo install`, which resolves the version Expo
 *                 validated against the installed SDK. Never resolved here — a
 *                 bare add would happily install one built for another SDK, and
 *                 the failure surfaces later in a native build.
 *
 *   RESOLVED      everything else: query npm for dist-tags.latest.
 *
 * Plus one mandatory pin: better-auth, @better-auth/expo and
 * @convex-dev/better-auth ship as a set. That version is DERIVED from the
 * Convex component's declared range, never guessed.
 *
 * Usage:
 *   node versions.mjs                 # print the resolved plan as JSON
 *   node versions.mjs --no-revenuecat --no-i18n
 */

/** Installed with `expo install` — version comes from the SDK, not from npm. */
export const EXPO_MANAGED = {
  core: [
    'expo-router',
    'expo-constants',
    'expo-linking',
    'expo-splash-screen',
    'expo-secure-store',
    'expo-sqlite',
    'expo-haptics',
    'react-native-reanimated',
    'react-native-worklets',
    'react-native-gesture-handler',
    'react-native-safe-area-context',
    'react-native-screens',
    '@expo/ui',
  ],
  ui: [
    '@shopify/flash-list',
    '@shopify/react-native-skia',
    'react-native-keyboard-controller',
    'react-native-pager-view',
    '@lodev09/react-native-true-sheet',
    'react-native-ease',
  ],
  i18n: ['expo-localization'],
  revenuecat: ['react-native-purchases', 'react-native-purchases-ui'],
}

/** Resolved to `latest` from the npm registry. */
export const RESOLVED = {
  core: ['uniwind', 'tailwindcss', 'tailwind-merge', 'convex', 'pressto'],
  ui: ['react-native-gifted-charts', 'react-native-calendars'],
  i18n: ['react-i18next', 'i18next'],
}

/** The one mandatory pin — derived, not declared. */
export const AUTH_SET = {
  component: '@convex-dev/better-auth',
  pinned: ['better-auth', '@better-auth/expo'],
}

const REGISTRY = 'https://registry.npmjs.org'

async function fetchPackument(name) {
  const res = await fetch(`${REGISTRY}/${encodeURIComponent(name).replace('%40', '@')}`, {
    headers: { accept: 'application/vnd.npm.install-v1+json' },
  })
  if (!res.ok) throw new Error(`npm registry ${res.status} for ${name}`)
  return res.json()
}

async function fetchFullPackument(name) {
  const res = await fetch(`${REGISTRY}/${encodeURIComponent(name).replace('%40', '@')}`)
  if (!res.ok) throw new Error(`npm registry ${res.status} for ${name}`)
  return res.json()
}

export async function latestOf(name) {
  const doc = await fetchPackument(name)
  const latest = doc['dist-tags']?.latest
  if (!latest) throw new Error(`no dist-tags.latest for ${name}`)
  return latest
}

/**
 * Read the Better Auth range the Convex component actually accepts, then pick a
 * published version inside it.
 *
 * The component declares its requirement in peerDependencies or dependencies.
 * We honour the major.minor it names and take the newest patch, rather than
 * `latest`, because a Better Auth minor bump ahead of the component is exactly
 * the mismatch that fails at runtime with an opaque session error.
 */
export async function resolveAuthSet() {
  const componentVersion = await latestOf(AUTH_SET.component)
  const full = await fetchFullPackument(AUTH_SET.component)
  const manifest = full.versions?.[componentVersion] ?? {}
  const declared =
    manifest.peerDependencies?.['better-auth'] ?? manifest.dependencies?.['better-auth'] ?? null

  let betterAuth
  let source

  if (declared) {
    const match = declared.match(/(\d+)\.(\d+)/)
    if (match) {
      const [, major, minor] = match
      const betterAuthDoc = await fetchFullPackument('better-auth')
      const candidates = Object.keys(betterAuthDoc.versions ?? {})
        .filter((v) => v.startsWith(`${major}.${minor}.`) && !v.includes('-'))
        .sort(comparePatch)
      betterAuth = candidates.at(-1) ?? (await latestOf('better-auth'))
      source = `derived from ${AUTH_SET.component}@${componentVersion} requiring "${declared}"`
    }
  }

  if (!betterAuth) {
    betterAuth = await latestOf('better-auth')
    source = `fallback: ${AUTH_SET.component}@${componentVersion} declared no better-auth range`
  }

  // @better-auth/expo must match better-auth EXACTLY, not merely be compatible.
  return {
    [AUTH_SET.component]: componentVersion,
    'better-auth': betterAuth,
    '@better-auth/expo': betterAuth,
    _source: source,
  }
}

function comparePatch(a, b) {
  const pa = Number(a.split('.')[2] ?? 0)
  const pb = Number(b.split('.')[2] ?? 0)
  return pa - pb
}

function groupsFor(features) {
  const groups = ['core', 'ui']
  if (features.i18n) groups.push('i18n')
  if (features.revenuecat) groups.push('revenuecat')
  return groups
}

/** Everything a scaffold run needs: what to expo-install, what to add, the pins. */
export async function resolvePlan(features = { i18n: true, revenuecat: true }) {
  const groups = groupsFor(features)

  const expoManaged = groups.flatMap((g) => EXPO_MANAGED[g] ?? [])
  const resolvedNames = groups.flatMap((g) => RESOLVED[g] ?? [])

  const settled = await Promise.allSettled(resolvedNames.map((n) => latestOf(n)))

  const resolved = {}
  const failures = []
  resolvedNames.forEach((name, i) => {
    const result = settled[i]
    if (result.status === 'fulfilled') resolved[name] = result.value
    else failures.push({ name, reason: String(result.reason?.message ?? result.reason) })
  })

  let authSet = null
  try {
    authSet = await resolveAuthSet()
  } catch (error) {
    failures.push({ name: AUTH_SET.component, reason: String(error?.message ?? error) })
  }

  return {
    resolvedAt: new Date().toISOString(),
    features,
    expoManaged,
    resolved,
    authSet,
    failures,
  }
}

/** `name@version` specs for a plain install; unresolved names get no version. */
export function toSpecs(plan) {
  const specs = Object.entries(plan.resolved).map(([n, v]) => `${n}@${v}`)
  if (plan.authSet) {
    for (const [name, version] of Object.entries(plan.authSet)) {
      if (!name.startsWith('_')) specs.push(`${name}@${version}`)
    }
  }
  return specs
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const argv = process.argv.slice(2)
  const plan = await resolvePlan({
    i18n: !argv.includes('--no-i18n'),
    revenuecat: !argv.includes('--no-revenuecat'),
  })
  console.log(JSON.stringify(plan, null, 2))
  if (plan.failures.length) process.exitCode = 1
}
