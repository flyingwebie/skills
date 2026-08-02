import { ScrollView, Text, View } from 'react-native'
import { useTranslation } from 'react-i18next'
import { Press } from '@/components/pressable'
import { Uniwind, useUniwind } from 'uniwind'

import { authClient } from '@/lib/auth-client'
import {
  changeLanguage,
  getStoredPreference,
  languageLabels,
  supportedLanguages,
} from '@/i18n'

/**
 * A settings screen is the surface where native platform colours earn their
 * keep. If you install code-with-beto/skills → theming, swap the token classes
 * here for its useColors() hook and this screen starts following the OS palette
 * (and Material You on Android) instead of your brand.
 */
export default function Settings() {
  const { t, i18n } = useTranslation()
  const { theme, hasAdaptiveThemes } = useUniwind()

  // When adaptive themes are on, 'system' is the active choice — not the
  // resolved light/dark value. Getting this wrong makes the picker look stuck.
  const activeTheme = hasAdaptiveThemes ? 'system' : theme
  const activeLanguage = getStoredPreference()

  const themes = [
    { key: 'light', label: t('settings.themeLight') },
    { key: 'dark', label: t('settings.themeDark') },
    { key: 'system', label: t('settings.themeSystem') },
  ] as const

  return (
    <ScrollView
      contentInsetAdjustmentBehavior="automatic"
      className="flex-1 bg-bg"
      contentContainerClassName="gap-8 px-4 py-6"
    >
      <Section title={t('settings.appearance')}>
        {themes.map((option) => (
          <Row
            key={option.key}
            label={option.label}
            selected={activeTheme === option.key}
            onPress={() => Uniwind.setTheme(option.key)}
          />
        ))}
      </Section>

      <Section title={t('settings.language')}>
        <Row
          label={t('settings.system')}
          selected={activeLanguage === 'system'}
          onPress={() => changeLanguage('system')}
        />
        {supportedLanguages.map((code) => (
          <Row
            key={code}
            label={languageLabels[code]}
            selected={activeLanguage === code && i18n.language === code}
            onPress={() => changeLanguage(code)}
          />
        ))}
      </Section>

      <Press
        onPress={() => authClient.signOut()}
        className="items-center rounded-2xl border border-border px-6 py-4"
      >
        <Text className="font-semibold text-danger">{t('auth.signOut')}</Text>
      </Press>
    </ScrollView>
  )
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <View className="gap-2">
      <Text className="px-1 text-xs font-semibold uppercase tracking-wide text-muted">
        {title}
      </Text>
      <View className="overflow-hidden rounded-2xl border border-border bg-surface">
        {children}
      </View>
    </View>
  )
}

function Row({
  label,
  selected,
  onPress,
}: {
  label: string
  selected: boolean
  onPress: () => void
}) {
  return (
    <Press
      onPress={onPress}
      className="flex-row items-center justify-between border-b border-border px-4 py-3"
    >
      <Text className="text-base text-fg">{label}</Text>
      {selected ? <Text className="text-base text-brand">✓</Text> : null}
    </Press>
  )
}
