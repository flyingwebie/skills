---
description: "Add a language to the app — creates the typed locale file, registers it, and translates the strings"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,bunx:*,ls:*,cat:*), Glob, Grep, Skill
argument-hint: "<language code> [--label \"Français\"] [--dry-run]"
---

# /expo-stack:add-language

Add a locale. Load `expo-stack-i18n` for the setup this edits.

If the app was scaffolded with `--no-i18n`, run `/expo-stack:add i18n` first.

## Two halves

**Mechanical — scripted.** Creating the locale file with the right structure and registering it in three places:

```bash
node ${CLAUDE_PLUGIN_ROOT}/scripts/add-language.mjs fr --dry-run
```

It copies `en.ts`'s structure (so nesting, key order and comments survive, and the diff a human reviews is purely values), then inserts the import, the `resources` entry and the `languageLabels` entry. Registration is scoped to those specific object literals, not to "the last line that looks similar" — the label block sits above `i18n.init()`, which contains lines of the same shape.

Accepts `fr`, `pt-BR`, `zh-Hant`. Labels default to the language's **endonym** — `Français`, not `French`. That is deliberate: a language picker a user cannot currently read must still be navigable, so each option is shown in its own language. Override with `--label` only for a good reason.

**Translation — yours.** The script leaves values in English on purpose. A script cannot translate, and emitting English strings under a French key would be worse than leaving them obviously untranslated.

## Translating

Work through `src/i18n/locales/<code>.ts`. This is a genuinely good task to do carefully rather than fast:

- **Match the register.** UI copy is terser than prose. If the English is `Save`, the target is the platform's conventional verb for that button, not a sentence.
- **Use platform conventions.** Every OS ships localised standard terms — settings, cancel, done. Match what the user already sees in system UI rather than a literal translation.
- **Respect placeholders exactly.** `{{count}}` and `{{name}}` must survive verbatim; a translated or reordered placeholder breaks at runtime, not at compile time.
- **Plurals go through i18next's `_one`/`_other` suffixes** with the `count` option. Not every language has two plural forms, so hand-rolled `count === 1 ? … : …` is wrong outside English.
- **Do not translate** brand names, or user-generated content. Locale files are UI chrome only.

`tsc` is the safety net: keys are checked against `en.ts`, so anything missed or misspelled is a compile error, not a silent runtime fallback.

## Length

Translations are routinely 30% longer than English — German and Finnish especially. Check the screens where text sits next to a fixed element: buttons, tab labels, list rows, the paywall CTA. Truncation and wrapping are the two failure modes, and both are invisible until you look.

## RTL

Adding Arabic, Hebrew, Farsi or Urdu is not just a locale file. The script warns, and the warning is real:

- Every hardcoded `marginLeft` / `left` / `text-left` becomes a layout bug. Switch to logical properties — Tailwind's `ms-*`/`me-*`, `start`/`end`.
- `I18nManager.forceRTL` **only takes effect after an app restart**, so a language switch alone will not flip the layout.
- Budget a full-app pass, not a translation pass. Say so before starting rather than after.

Do not add the RTL block to `src/i18n/index.ts` until an RTL language actually ships — a permanently-false branch is dead code.

## Verify

Do not stop at "it compiles". Drive it with argent:

1. Settings → pick the new language → strings change
2. Walk onboarding, sign-in and the tabs in that language, looking for truncation and untranslated leftovers
3. Set the **device** language to it, clear the app's stored override, relaunch — device detection should pick it up with no user action
4. Switch back — the override should persist across a restart

Step 3 is the one people skip, and device detection is the path most users actually take.

## Removing a language

Delete the locale file and its three registrations. Check nothing stored an override pointing at it — a user whose saved preference names a removed language should fall back cleanly, not crash on a missing key.
