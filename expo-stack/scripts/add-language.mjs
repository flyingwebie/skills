#!/usr/bin/env node
/**
 * expo-stack add-language — register a new locale.
 *
 *   node add-language.mjs <code> [--label "Français"] [--dir .] [--dry-run]
 *
 * Mechanical half only: it copies the source locale's structure into a new file
 * (values left in English as a starting point) and registers it in
 * src/i18n/index.ts. TRANSLATING the values is the agent's job afterwards —
 * a script cannot do that, and pretending otherwise would ship English strings
 * labelled as French.
 *
 * Copying the structure rather than generating it means comments, nesting and
 * key order survive, so the diff a human reviews is purely the values.
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

// Endonyms — a language picker should show each language in that language, not
// translated into the current one.
const KNOWN_LABELS = {
  ar: 'العربية', cs: 'Čeština', da: 'Dansk', de: 'Deutsch', el: 'Ελληνικά',
  en: 'English', es: 'Español', fi: 'Suomi', fr: 'Français', he: 'עברית',
  hi: 'हिन्दी', hu: 'Magyar', id: 'Bahasa Indonesia', it: 'Italiano',
  ja: '日本語', ko: '한국어', nl: 'Nederlands', no: 'Norsk', pl: 'Polski',
  pt: 'Português', 'pt-BR': 'Português (Brasil)', ro: 'Română', ru: 'Русский',
  sv: 'Svenska', th: 'ไทย', tr: 'Türkçe', uk: 'Українська', vi: 'Tiếng Việt',
  zh: '中文', 'zh-Hant': '繁體中文',
}

// Languages written right-to-left. Adding one of these has app-wide layout
// consequences, so the command warns rather than silently proceeding.
const RTL = new Set(['ar', 'he', 'fa', 'ur'])

const argv = process.argv.slice(2)
const code = argv.find((a) => !a.startsWith('--'))
const dryRun = argv.includes('--dry-run')
const flag = (name) => {
  const i = argv.indexOf(`--${name}`)
  return i >= 0 ? argv[i + 1] : undefined
}
const root = flag('dir') ?? '.'

if (!code) {
  console.error('\n  Usage: node add-language.mjs <code> [--label "Français"] [--dir .] [--dry-run]')
  console.error('  Example: node add-language.mjs fr\n')
  process.exit(1)
}

if (!/^[a-z]{2}(-[A-Za-z]{2,4})?$/.test(code)) {
  console.error(`\n  ✗ "${code}" is not a language code. Use "fr", "pt-BR", "zh-Hant".\n`)
  process.exit(1)
}

const i18nDir = join(root, 'src', 'i18n')
const localesDir = join(i18nDir, 'locales')
const indexPath = join(i18nDir, 'index.ts')
const sourcePath = join(localesDir, 'en.ts')
const targetPath = join(localesDir, `${code}.ts`)

if (!existsSync(indexPath) || !existsSync(sourcePath)) {
  console.error(`\n  ✗ No i18n setup found at ${i18nDir}.`)
  console.error('    Run /expo-stack:add i18n first.\n')
  process.exit(1)
}

if (existsSync(targetPath)) {
  console.error(`\n  ✗ ${targetPath} already exists. Edit it directly, or delete it first.\n`)
  process.exit(1)
}

const label = flag('label') ?? KNOWN_LABELS[code] ?? code
const varName = code.replace(/-/g, '')

// ── build the locale file ────────────────────────────────────────────────────

const source = readFileSync(sourcePath, 'utf8')

// Take everything from the opening brace of the object to its closing brace,
// so nesting, comments and key order are preserved exactly.
const start = source.indexOf('export const en = {')
const end = source.lastIndexOf('}')
if (start === -1 || end === -1) {
  console.error('\n  ✗ Could not find `export const en = {` in locales/en.ts.')
  console.error('    The file has been restructured — add the locale by hand.\n')
  process.exit(1)
}

const body = source.slice(source.indexOf('{', start), end + 1)

const localeFile = `import type { Translations } from './en'

// Annotated with Translations so a missing or misspelled key is a compile error
// rather than a string that silently falls back at runtime.
//
// Values below are still ENGLISH — copied from the source locale as a starting
// point. Translate them.
export const ${varName}: Translations = ${body}
`

// ── register it in index.ts ──────────────────────────────────────────────────

let index = readFileSync(indexPath, 'utf8')
const edits = []
const failed = []

function insertAfterLastImport(addition, description) {
  const matches = [...index.matchAll(/^import \{ \w+ \} from '\.\/locales\/\w+'$/gm)]
  if (!matches.length) {
    failed.push(description)
    return
  }
  const last = matches[matches.length - 1]
  const at = last.index + last[0].length
  index = index.slice(0, at) + addition + index.slice(at)
  edits.push(description)
}

/**
 * Insert an entry just before the closing brace of a specific object literal.
 *
 * Scoped to the block on purpose: a naive "insert after the last line that looks
 * like `key: 'value',`" hits `fallbackLng: 'en'` inside the i18n.init() call
 * further down the file, which typechecks as a valid object and so fails
 * silently at the wrong place.
 */
function insertIntoBlock(declaration, entry, description) {
  const declAt = index.indexOf(declaration)
  if (declAt === -1) {
    failed.push(description)
    return
  }
  const open = index.indexOf('{', declAt)
  if (open === -1) {
    failed.push(description)
    return
  }

  let depth = 0
  let close = -1
  for (let i = open; i < index.length; i++) {
    if (index[i] === '{') depth++
    else if (index[i] === '}') {
      depth--
      if (depth === 0) {
        close = i
        break
      }
    }
  }
  if (close === -1) {
    failed.push(description)
    return
  }

  index = `${index.slice(0, close)}${entry}\n${index.slice(close)}`
  edits.push(description)
}

insertAfterLastImport(
  `\nimport { ${varName} } from './locales/${code}'`,
  `import { ${varName} }`,
)

insertIntoBlock(
  'export const resources = ',
  `  '${code}': { translation: ${varName} },`,
  `resources['${code}']`,
)

insertIntoBlock(
  'export const languageLabels',
  `  '${code}': '${label}',`,
  `languageLabels['${code}']`,
)

// ── report ───────────────────────────────────────────────────────────────────

console.log('')
console.log(`  add-language ${code}${dryRun ? '   (dry run)' : ''}`)
console.log('  ' + '─'.repeat(58))
console.log(`  label        ${label}`)
console.log(`  new file     ${targetPath}`)
if (edits.length) console.log(`  registered   ${edits.join(', ')}`)
if (RTL.has(code.split('-')[0])) {
  console.log('')
  console.log('  ! This is a right-to-left language.')
  console.log('    Every hardcoded marginLeft / left / text-left becomes a layout bug.')
  console.log('    Switch to logical properties (ms-*/me-*, start/end) before shipping,')
  console.log('    and note that I18nManager.forceRTL only takes effect after a restart.')
}

if (failed.length) {
  console.log('')
  console.log(`  ! could not auto-register: ${failed.join(', ')}`)
  console.log('    src/i18n/index.ts has been customised. Add those entries by hand.')
}

if (dryRun) {
  console.log('\n  Dry run — nothing written.\n')
  process.exit(0)
}

writeFileSync(targetPath, localeFile)
if (edits.length) writeFileSync(indexPath, index)

console.log('')
console.log('  Written. Next: translate the values in')
console.log(`    ${targetPath}`)
console.log('  Keys are type-checked against en.ts, so `tsc` catches anything missed.')
console.log('')
