#!/usr/bin/env node
/**
 * expo-stack doctor — audit an existing project.
 *
 *   node doctor.mjs [--dir .] [--install-skills] [--json]
 *
 * Checks the things that are (a) mechanically detectable and (b) actually go
 * wrong in this stack. Anything requiring judgement belongs in the skills, not
 * here.
 *
 * Exit code 1 if any ERROR-level finding is present, so it can gate CI.
 */
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs'
import { join, relative } from 'node:path'
import { execSync } from 'node:child_process'

import { detectPm, dlxCmd, workspaceFilesFor } from './lib/pm.mjs'

/** Skill packs that own their own domains. We defer rather than duplicate. */
export const UPSTREAM_SKILLS = [
  ['expo/skills', 'Expo SDK, Router, Expo UI, EAS'],
  ['get-convex/agent-skills', 'Convex functions, schema, performance'],
  ['better-auth/skills', 'Better Auth config, plugins, security'],
  ['uni-stack/uniwind', 'Uniwind API, theming, NativeWind migration'],
  ['lodev09/react-native-true-sheet', 'TrueSheet'],
  ['revenuecat/ai-toolkit', 'RevenueCat paywalls, purchase flow, testing'],
  ['code-with-beto/skills', 'Theming, app icon, local builds, ship'],
  ['eronred/aso-skills', 'ASO audit, keyword research, store metadata'],
  ['mobbin/skills', 'Design references (needs a paid Mobbin plan)'],
]

const findings = []
const add = (level, title, detail) => findings.push({ level, title, detail })
const error = (t, d) => add('ERROR', t, d)
const warn = (t, d) => add('WARN', t, d)
const ok = (t, d) => add('OK', t, d)

// ── helpers ──────────────────────────────────────────────────────────────────

function readJson(path) {
  try {
    return JSON.parse(readFileSync(path, 'utf8'))
  } catch {
    return null
  }
}

function walkSource(dir, out = []) {
  if (!existsSync(dir)) return out
  for (const entry of readdirSync(dir)) {
    if (entry === 'node_modules' || entry.startsWith('.')) continue
    const full = join(dir, entry)
    if (statSync(full).isDirectory()) walkSource(full, out)
    else if (/\.[jt]sx?$/.test(full)) out.push(full)
  }
  return out
}

/** Comment lines mentioning an anti-pattern are usually documenting it. */
const isComment = (line) => /^\s*(\/\/|\/\*|\*|#)/.test(line)

function grepSources(root, pattern) {
  const hits = []
  for (const file of walkSource(join(root, 'src'))) {
    const lines = readFileSync(file, 'utf8').split('\n')
    lines.forEach((line, i) => {
      if (isComment(line)) return
      if (pattern.test(line)) hits.push(`${relative(root, file)}:${i + 1}`)
    })
  }
  return hits
}

// ── checks ───────────────────────────────────────────────────────────────────

function checkEnv(root) {
  const envFiles = ['.env', '.env.local'].map((f) => join(root, f)).filter(existsSync)
  if (!envFiles.length) {
    warn('No .env.local', 'Copy .env.example and fill in the two Convex origins.')
    return
  }

  const text = envFiles.map((f) => readFileSync(f, 'utf8')).join('\n')
  const has = (k) => new RegExp(`^\\s*${k}\\s*=\\s*\\S`, 'm').test(text)

  const cloud = has('CONVEX_DEPLOYMENT') || has('CONVEX_DEPLOY_KEY')
  const selfHosted = has('CONVEX_SELF_HOSTED_URL') || has('CONVEX_SELF_HOSTED_ADMIN_KEY')

  if (cloud && selfHosted) {
    error(
      'Convex cloud and self-hosted vars are both set',
      'Convex refuses to run with a mix, on purpose — it stops you deploying to the wrong place. Remove one set.',
    )
  }

  const apiUrl = text.match(/^\s*EXPO_PUBLIC_CONVEX_URL\s*=\s*(\S+)/m)?.[1]
  const siteUrl = text.match(/^\s*EXPO_PUBLIC_CONVEX_SITE_URL\s*=\s*(\S+)/m)?.[1]

  if (!apiUrl) error('EXPO_PUBLIC_CONVEX_URL is not set', 'The Convex client needs the API origin.')
  if (!siteUrl) {
    error(
      'EXPO_PUBLIC_CONVEX_SITE_URL is not set',
      "Better Auth's baseURL needs the SITE origin (HTTP actions), which is a different host/port from the API.",
    )
  }
  if (apiUrl && siteUrl) {
    if (apiUrl === siteUrl) {
      error(
        'The two Convex origins are identical',
        'API and SITE are different endpoints. Cloud: *.convex.cloud vs *.convex.site. Self-hosted: port 3210 vs 3211.',
      )
    } else if (apiUrl.includes('.convex.site') || siteUrl.includes('.convex.cloud')) {
      error(
        'The two Convex origins look swapped',
        `EXPO_PUBLIC_CONVEX_URL should be the .convex.cloud host and EXPO_PUBLIC_CONVEX_SITE_URL the .convex.site one. Got API=${apiUrl}, SITE=${siteUrl}.`,
      )
    } else {
      ok('Convex origins', 'API and SITE are distinct.')
    }
  }

  const secretInEnv = /^\s*BETTER_AUTH_SECRET\s*=\s*\S/m.test(text)
  if (secretInEnv) {
    error(
      'BETTER_AUTH_SECRET is in .env',
      'It belongs in Convex env: npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)". Anything not prefixed EXPO_PUBLIC_ is invisible to app code anyway.',
    )
  }

  const publicSecret = text.match(/^\s*EXPO_PUBLIC_\w*(SECRET|PRIVATE|TOKEN)\w*\s*=\s*\S+/im)
  if (publicSecret) {
    error(
      'A secret-looking value is in an EXPO_PUBLIC_ var',
      `EXPO_PUBLIC_* is inlined into the client bundle and shipped to every device. Found: ${publicSecret[0].split('=')[0].trim()}`,
    )
  }
}

function checkMetro(root) {
  const configPath = ['metro.config.js', 'metro.config.cjs', 'metro.config.mjs']
    .map((f) => join(root, f))
    .find(existsSync)

  if (!configPath) {
    warn('No metro.config.js', 'Uniwind needs one. Create it with `npx expo customize metro.config.js`.')
    return
  }

  const text = readFileSync(configPath, 'utf8')

  if (!text.includes('withUniwindConfig')) {
    error('metro.config.js does not call withUniwindConfig', 'Uniwind will not process any CSS.')
    return
  }

  // Another wrapper applied outside Uniwind's swallows its transformer.
  const outerWrapper = text.match(/module\.exports\s*=\s*(with\w+)\(/)?.[1]
  if (outerWrapper && outerWrapper !== 'withUniwindConfig') {
    error(
      `${outerWrapper} wraps withUniwindConfig`,
      'withUniwindConfig must be the OUTERMOST wrapper; other with*Config calls go inside it.',
    )
  } else {
    ok('Metro', 'withUniwindConfig is the outermost wrapper.')
  }

  const entry = text.match(/cssEntryFile:\s*['"]([^'"]+)['"]/)?.[1]
  if (!entry) {
    if (/cssEntryFile:\s*(path\.|resolve|__dirname)/.test(text)) {
      error(
        'cssEntryFile is not a relative path string',
        'It must be like "./src/global.css" — not path.resolve(), not absolute.',
      )
    } else {
      warn('cssEntryFile not found in metro.config.js', 'Uniwind needs it to locate your CSS entry.')
    }
  } else if (!existsSync(join(root, entry))) {
    error(`cssEntryFile points at a missing file: ${entry}`, 'Create it with @import "tailwindcss"; @import "uniwind";')
  }
}

function checkWorkspace(root, pm) {
  const isWorkspace =
    existsSync(join(root, 'pnpm-workspace.yaml')) || Boolean(readJson(join(root, 'package.json'))?.workspaces)
  if (!isWorkspace) return

  for (const file of workspaceFilesFor(pm)) {
    if (!existsSync(join(root, file))) {
      error(
        `Workspace is missing ${file}`,
        pm === 'pnpm'
          ? "React Native cannot follow pnpm's isolated symlinks. Add .npmrc with node-linker=hoisted, and declare packages in pnpm-workspace.yaml (pnpm ignores the `workspaces` field)."
          : 'Yarn >= 2 defaults to Plug\'n\'Play, which React Native cannot use. Add .yarnrc.yml with nodeLinker: node-modules.',
      )
    }
  }

  if (pm === 'pnpm' && existsSync(join(root, '.npmrc'))) {
    const npmrc = readFileSync(join(root, '.npmrc'), 'utf8')
    if (!/node-linker\s*=\s*hoisted/.test(npmrc)) {
      error('.npmrc does not set node-linker=hoisted', 'Metro and the native builds cannot resolve isolated node_modules.')
    } else {
      ok('pnpm hoisting', 'node-linker=hoisted is set.')
    }
  }

  const lockfiles = ['bun.lock', 'bun.lockb', 'pnpm-lock.yaml', 'yarn.lock', 'package-lock.json'].filter((f) =>
    existsSync(join(root, f)),
  )
  if (lockfiles.length > 1) {
    error(`Multiple lockfiles: ${lockfiles.join(', ')}`, 'Two dependency graphs depending on who installed last. Keep one.')
  }
}

function checkAuthPins(root) {
  const pkg = readJson(join(root, 'package.json'))
  if (!pkg) return
  const deps = { ...pkg.dependencies, ...pkg.devDependencies }

  const ba = deps['better-auth']
  const expo = deps['@better-auth/expo']
  if (!ba || !expo) return

  const strip = (v) => String(v).replace(/^[\^~>=<\s]+/, '')
  if (strip(ba) !== strip(expo)) {
    error(
      'better-auth and @better-auth/expo versions differ',
      `They ship as a set and must match exactly. Got ${ba} and ${expo}. A mismatch fails at runtime with an opaque session or cookie error, not at install.`,
    )
  } else {
    ok('Better Auth', `better-auth and @better-auth/expo agree (${ba}).`)
  }
}

function checkIcons(root) {
  const pkg = readJson(join(root, 'package.json'))
  if (!pkg) return
  const deps = { ...pkg.dependencies }

  const legacy = ['@expo/vector-icons', 'react-native-vector-icons'].filter((d) => deps[d])
  const scoped = Object.keys(deps).filter((d) => d.startsWith('@react-native-vector-icons/'))

  if (legacy.length && scoped.length) {
    error(
      `Mixed icon packages: ${[...legacy, ...scoped].join(', ')}`,
      'Rendering the same font through different packages produces "?" or empty squares. Migrate fully: npx @react-native-vector-icons/codemod',
    )
  } else if (legacy.includes('@expo/vector-icons')) {
    warn(
      '@expo/vector-icons is being deprecated',
      'Move to the scoped @react-native-vector-icons/* packages: npx @react-native-vector-icons/codemod (worth ~4MB of bundle).',
    )
  }
}

/**
 * Linking config is native and half-configured constantly: teams add the iOS
 * side, ship, and only notice Android opens the browser instead of the app.
 * Both halves also live across app.json and app.config.ts, so read both as text.
 */
function checkLinking(root) {
  const appJson = readJson(join(root, 'app.json'))
  const configPath = join(root, 'app.config.ts')
  const configText = existsSync(configPath) ? readFileSync(configPath, 'utf8') : ''
  const jsonText = appJson ? JSON.stringify(appJson) : ''

  if (!appJson) return

  if (!appJson.expo?.scheme && !/\bscheme\s*:/.test(configText)) {
    error(
      'No URL scheme declared',
      'Better Auth OAuth and magic-link callbacks return on the app scheme. Without one, sign-in fails with an error that blames the provider.',
    )
  }

  const hasIos = /associatedDomains/.test(jsonText) || /associatedDomains/.test(configText)
  const hasAndroid = /intentFilters/.test(jsonText) || /intentFilters/.test(configText)

  if (hasIos && !hasAndroid) {
    warn(
      'associatedDomains set but no Android intentFilters',
      'Universal Links work on iOS only; the same link opens the browser on Android. Add an intentFilter with autoVerify and host the assetlinks.json.',
    )
  } else if (hasAndroid && !hasIos) {
    warn(
      'intentFilters set but no iOS associatedDomains',
      'App Links work on Android only; the same link opens Safari on iOS. Add applinks: to associatedDomains and host the apple-app-site-association file.',
    )
  } else if (hasIos && hasAndroid) {
    ok('Universal / App Links', 'Both platforms declared.')
  }

  const intentPath = ['src/app/+native-intent.tsx', 'app/+native-intent.tsx']
    .map((p) => join(root, p))
    .find(existsSync)

  if (intentPath) {
    const text = readFileSync(intentPath, 'utf8')
    // A hand-written handler that rewrites everything will eat the auth callback.
    if (!/api\/auth/.test(text) && !/createDetourNativeIntentHandler/.test(text)) {
      warn(
        '+native-intent.tsx does not pass auth callbacks through',
        'Rewriting /api/auth/* breaks OAuth in a way that looks like a provider outage. Return the path unchanged for it.',
      )
    }
  }
}

function checkSourcePatterns(root) {
  const checks = [
    [
      'ERROR',
      /from\s+['"]@react-navigation\//,
      'Imports from @react-navigation/*',
      'Expo Router dropped its React Navigation dependency in v56. Import from expo-router/react-navigation instead; there is a codemod.',
    ],
    [
      'WARN',
      /<KeyboardAvoidingView|KeyboardAvoidingView\s+from/,
      'KeyboardAvoidingView in use',
      'This stack uses react-native-keyboard-controller with a per-frame animated spacer instead — see expo-stack-ui-kit.',
    ],
    [
      'WARN',
      /TouchableOpacity/,
      'TouchableOpacity in use',
      'Use Pressable, or pressto for press animation + haptics. TouchableOpacity has fewer events and worse accessibility.',
    ],
    [
      'WARN',
      /shadowOffset|shadowOpacity|shadowRadius|elevation:\s*\d/,
      'Legacy shadow props',
      "Use the boxShadow string instead — one property, identical on both platforms.",
    ],
    [
      'WARN',
      /estimatedItemSize/,
      'estimatedItemSize passed to a list',
      'FlashList v2 sizes automatically; the prop is gone.',
    ],
    [
      // Only interpolation INSIDE a class name is broken (bg-${x}). Appending a
      // whole class string (`p-4 ${className}`) is fine — Tailwind sees the
      // complete name at the call site — though twMerge is better there.
      'ERROR',
      /className=\{?[`'"][^`'"]*[\w-]-\$\{/,
      'Interpolation inside a Tailwind class name',
      'Tailwind resolves class names at build time, so bg-${color} generates no styles at all and the element renders unstyled with no error. Use complete class names in a lookup object, or tailwind-variants.',
    ],
  ]

  for (const [level, pattern, title, detail] of checks) {
    const hits = grepSources(root, pattern)
    if (!hits.length) continue
    const shown = hits.slice(0, 5).join(', ')
    const more = hits.length > 5 ? ` (+${hits.length - 5} more)` : ''
    add(level, title, `${detail}\n         ${shown}${more}`)
  }
}

function checkConvexWiring(root) {
  const convexDir = ['convex', join('packages', 'backend')].map((d) => join(root, d)).find(existsSync)
  if (!convexDir) {
    warn('No convex/ directory found', 'Skipping Convex wiring checks.')
    return
  }

  if (!existsSync(join(convexDir, 'http.ts'))) {
    error(
      'convex/http.ts is missing',
      'Without authComponent.registerRoutes there are no auth endpoints at all — every other file looks correct and nothing works.',
    )
  } else {
    const text = readFileSync(join(convexDir, 'http.ts'), 'utf8')
    if (!text.includes('registerRoutes')) {
      error('convex/http.ts does not call registerRoutes', 'Better Auth routes will not be mounted.')
    } else {
      ok('Convex HTTP routes', 'Auth routes are registered.')
    }
  }

  const authPath = join(convexDir, 'auth.ts')
  if (existsSync(authPath)) {
    const text = readFileSync(authPath, 'utf8')
    if (!/trustedOrigins/.test(text)) {
      warn('trustedOrigins not set in convex/auth.ts', 'The deep-link callback will be rejected. It must contain your app scheme.')
    } else {
      const appJson = readJson(join(root, 'app.json'))
      const scheme = appJson?.expo?.scheme
      if (scheme && !text.includes(`${scheme}://`)) {
        error(
          'trustedOrigins does not include the app scheme',
          `app.json declares scheme "${scheme}", so trustedOrigins needs "${scheme}://".`,
        )
      }
    }
  }
}

function checkToolingDrift(root, pm) {
  const cmds = [
    ['expo install --check', dlxCmd(pm, 'expo', 'install --check')],
    ['expo-doctor', dlxCmd(pm, 'expo-doctor', '')],
  ]
  console.log('\n  Run these for version and native-dependency drift:')
  for (const [label, cmd] of cmds) console.log(`    ${label.padEnd(22)} ${cmd}`)
}

// ── main ─────────────────────────────────────────────────────────────────────

const argv = process.argv.slice(2)
const dirFlag = argv.indexOf('--dir')
const root = dirFlag >= 0 ? argv[dirFlag + 1] : '.'
const asJson = argv.includes('--json')

const { pm, reason } = detectPm({ cwd: root })

checkEnv(root)
checkMetro(root)
checkWorkspace(root, pm)
checkAuthPins(root)
checkIcons(root)
checkLinking(root)
checkConvexWiring(root)
checkSourcePatterns(root)

if (asJson) {
  console.log(JSON.stringify({ pm, findings }, null, 2))
} else {
  const errors = findings.filter((f) => f.level === 'ERROR')
  const warns = findings.filter((f) => f.level === 'WARN')
  const oks = findings.filter((f) => f.level === 'OK')

  console.log('')
  console.log(`  expo-stack doctor   (${root}, ${pm} — ${reason})`)
  console.log('  ' + '─'.repeat(64))

  for (const f of [...errors, ...warns]) {
    console.log(`\n  ${f.level === 'ERROR' ? '✗' : '!'} ${f.title}`)
    console.log(`       ${f.detail}`)
  }

  if (oks.length) {
    console.log('')
    for (const f of oks) console.log(`  ✓ ${f.title} — ${f.detail}`)
  }

  console.log('')
  console.log('  ' + '─'.repeat(64))
  console.log(`  ${errors.length} error(s), ${warns.length} warning(s), ${oks.length} passing`)

  if (argv.includes('--install-skills')) {
    console.log('\n  Upstream skill packs — install these instead of re-deriving their docs:')
    for (const [pack, what] of UPSTREAM_SKILLS) {
      console.log(`    npx skills add ${pack.padEnd(34)} # ${what}`)
    }
  }

  checkToolingDrift(root, pm)
  console.log('')
  process.exitCode = errors.length ? 1 : 0
}
