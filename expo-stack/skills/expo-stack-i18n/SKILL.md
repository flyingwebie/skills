---
name: expo-stack-i18n
description: Multi-language support with react-i18next, i18next and expo-localization in an Expo Router app — typed locale files, device-language detection, a persisted user override, and RTL. Use when adding localisation, adding a language, changing how strings are organised, or when translations resolve to their key instead of text.
---

# i18n

`react-i18next` + `i18next` + `expo-localization`. The setup is small; the parts that go wrong are the init order and the shape of the resource object.

## Install

```bash
npx expo install expo-localization
bun add react-i18next i18next        # or your project's manager
```

`expo-localization` adds a config plugin to `app.json` automatically — confirm it is there after install. It works in Expo Go, so no rebuild is needed for i18n alone.

## Locale files — typed

```ts
// src/i18n/locales/en.ts
export const en = {
  common: { cancel: 'Cancel', save: 'Save', retry: 'Try again' },
  home: { title: 'Hello world', empty: 'Nothing here yet' },
  settings: { language: 'Language', system: 'Use device language' },
} as const

export type Translations = typeof en
```

```ts
// src/i18n/locales/es.ts
import type { Translations } from './en'

export const es: Translations = {
  common: { cancel: 'Cancelar', save: 'Guardar', retry: 'Reintentar' },
  home: { title: 'Hola mundo', empty: 'Aquí no hay nada todavía' },
  settings: { language: 'Idioma', system: 'Usar idioma del dispositivo' },
}
```

English is the source of truth and exports the type; every other locale is annotated with it, so a missing or misspelled key is a **compile error** rather than a string that silently falls back at runtime. This is the single highest-value decision in the whole setup.

**Do not add `as const` to the source locale.** It looks like an improvement and it breaks the whole pattern: `Translations` would then carry literal types (`cancel: 'Cancel'`), so every other locale would have to repeat the *English* text to typecheck — `cancel: 'Cancelar'` becomes `Type '"Cancelar"' is not assignable to type '"Cancel"'`. Without it, values widen to `string`, which is exactly what you want: keys checked, text free.

File names are the language code (`en.ts`, `es.ts`, `pt-BR.ts`) — it makes the resource map mechanical.

Namespace by screen, plus a `common` group for repeated actions. Flat files become unnavigable at around 100 strings.

## Init

```ts
// src/i18n/index.ts
import i18n from 'i18next'
import { initReactI18next } from 'react-i18next'
import { getLocales } from 'expo-localization'
import Storage from 'expo-sqlite/kv-store'
import { en } from './locales/en'
import { es } from './locales/es'

export const resources = {
  en: { translation: en },
  es: { translation: es },
} as const

export const supportedLanguages = Object.keys(resources) as (keyof typeof resources)[]
export const languageLabels: Record<string, string> = { en: 'English', es: 'Español' }

const OVERRIDE_KEY = 'language-override'

export function resolveDeviceLanguage() {
  const code = getLocales()[0]?.languageCode
  return code && code in resources ? code : 'en'
}

export function resolveInitialLanguage() {
  const override = Storage.getItemSync(OVERRIDE_KEY)   // sync — decides the first frame
  if (override && override !== 'system' && override in resources) return override
  return resolveDeviceLanguage()
}

i18n.use(initReactI18next).init({
  resources,
  lng: resolveInitialLanguage(),
  fallbackLng: 'en',
  supportedLngs: supportedLanguages,
  interpolation: { escapeValue: false },   // React already escapes
})

export async function changeLanguage(next: string) {
  Storage.setItemSync(OVERRIDE_KEY, next)
  await i18n.changeLanguage(next === 'system' ? resolveDeviceLanguage() : next)
}

export default i18n
```

Notes on the details:

- **`{ translation: … }` is not optional.** Passing the locale object directly is the most common mistake, and the symptom is `t('home.title')` rendering the literal string `home.title`. If you see keys instead of text, check this first, then check the init import.
- `interpolation.escapeValue: false` — i18next's HTML escaping is for the web; React Native has no HTML and double-escaping mangles apostrophes.
- The override is read **synchronously** so the first rendered frame is already in the right language. `expo-sqlite/kv-store` gives you that; AsyncStorage does not.
- `'system'` is a stored value, not a language — it means "follow the device", so the device locale is re-read on every launch.

## Wire it up

```tsx
// src/app/_layout.tsx
import '@/i18n'          // side-effect import — must run before any t() call
import '@/global.css'
```

Import once, at the top of the root layout. Not in a component, not lazily.

## Usage

```tsx
import { useTranslation } from 'react-i18next'

const { t } = useTranslation()
<Text>{t('home.title')}</Text>
<Text>{t('items.count', { count: items.length })}</Text>
```

Pluralisation uses i18next's `_one` / `_other` suffixes and the `count` option — do not hand-roll `count === 1 ? … : …`, since not every language has two plural forms.

## Language picker

```tsx
import { changeLanguage, languageLabels, supportedLanguages } from '@/i18n'

// 'system' first, then each supported language
const options = ['system', ...supportedLanguages]
```

Ship the override even when device-locale detection works. A user whose phone is in one language but who wants the app in another is common — and it is also how QA checks translations without changing device settings.

## RTL

```ts
import { I18nManager } from 'react-native'
import { getLocales } from 'expo-localization'

const isRTL = getLocales()[0]?.textDirection === 'rtl'
I18nManager.allowRTL(isRTL)
I18nManager.forceRTL(isRTL)
```

Two caveats: **`forceRTL` needs an app restart to take effect**, and once you support an RTL language every hardcoded `marginLeft`/`left` becomes a layout bug. Use logical properties (`start`/`end`, Tailwind's `ms-*`/`me-*`) from the beginning if RTL is even a possibility — retrofitting is a whole-app pass. Uniwind also offers `LayoutDirection` for forcing direction on a subtree.

Do not add the RTL block until you actually ship an RTL language; a permanently-false branch is dead code.

## Adding a language

Mechanical enough to delegate: copy `en.ts`, translate the values, add it to `resources` and `languageLabels`. TypeScript reports anything missed. This is a good task to hand to an agent — the type annotation is the safety net that makes it safe to do so.

## What not to translate

Do not put user-generated content, brand names, or Convex data through `t()`. Locale files are for UI chrome. Content localisation belongs in the data model.
