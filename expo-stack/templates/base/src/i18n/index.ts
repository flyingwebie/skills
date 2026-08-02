import i18n from 'i18next'
import { initReactI18next } from 'react-i18next'
import { getLocales } from 'expo-localization'
import Storage from 'expo-sqlite/kv-store'

import { en } from './locales/en'
import { es } from './locales/es'

// The `{ translation: ... }` wrapper is required. Passing the locale object
// directly is the most common mistake here, and the symptom is t('home.title')
// rendering the literal string "home.title".
export const resources = {
  en: { translation: en },
  es: { translation: es },
} as const

export type LanguageCode = keyof typeof resources

export const supportedLanguages = Object.keys(resources) as LanguageCode[]

export const languageLabels: Record<LanguageCode, string> = {
  en: 'English',
  es: 'Español',
}

const OVERRIDE_KEY = 'language-override'

export function resolveDeviceLanguage(): LanguageCode {
  const code = getLocales()[0]?.languageCode
  return code && code in resources ? (code as LanguageCode) : 'en'
}

/** Read synchronously so the first rendered frame is already correct. */
export function resolveInitialLanguage(): LanguageCode {
  const override = Storage.getItemSync(OVERRIDE_KEY)
  if (override && override !== 'system' && override in resources) {
    return override as LanguageCode
  }
  return resolveDeviceLanguage()
}

/** 'system' is a stored value, not a language — it means "follow the device". */
export function getStoredPreference(): LanguageCode | 'system' {
  const override = Storage.getItemSync(OVERRIDE_KEY)
  if (override && override in resources) return override as LanguageCode
  return 'system'
}

export async function changeLanguage(next: LanguageCode | 'system') {
  Storage.setItemSync(OVERRIDE_KEY, next)
  await i18n.changeLanguage(next === 'system' ? resolveDeviceLanguage() : next)
}

i18n.use(initReactI18next).init({
  resources,
  lng: resolveInitialLanguage(),
  fallbackLng: 'en',
  supportedLngs: supportedLanguages,
  // React already escapes; i18next's HTML escaping is for the web and mangles
  // apostrophes here.
  interpolation: { escapeValue: false },
})

export default i18n
