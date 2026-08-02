import { useState } from 'react'
import { ScrollView, Text, TextInput, View } from 'react-native'
import { Link } from 'expo-router'
import { useTranslation } from 'react-i18next'
import { Press } from '@/components/pressable'

import { authClient } from '@/lib/auth-client'
import { KeyboardSpacer } from '@/components/keyboard-spacer'

export default function SignUp() {
  const { t } = useTranslation()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [pending, setPending] = useState(false)
  const [error, setError] = useState<string | null>(null)

  async function submit() {
    setPending(true)
    setError(null)
    const { error } = await authClient.signUp.email({ email, password, name: email })
    setPending(false)
    if (error) setError(error.message ?? t('home.error'))
    // On success the root guard swaps to (app), which redirects into /setup.
  }

  return (
    <View className="flex-1 bg-bg">
      <ScrollView
        contentInsetAdjustmentBehavior="automatic"
        keyboardDismissMode="on-drag"
        className="flex-1"
        contentContainerClassName="gap-3 px-6 py-6"
      >
        <TextInput
          className="rounded-xl border border-border bg-surface px-4 py-3 text-fg"
          placeholder={t('auth.email')}
          autoCapitalize="none"
          autoComplete="email"
          keyboardType="email-address"
          value={email}
          onChangeText={setEmail}
          autoFocus
        />
        <TextInput
          className="rounded-xl border border-border bg-surface px-4 py-3 text-fg"
          placeholder={t('auth.password')}
          autoComplete="new-password"
          secureTextEntry
          value={password}
          onChangeText={setPassword}
          onSubmitEditing={submit}
        />

        {error ? <Text className="text-sm text-danger">{error}</Text> : null}

        <Press
          onPress={submit}
          disabled={pending}
          className="items-center rounded-2xl bg-brand px-6 py-4"
        >
          <Text className="font-semibold text-brand-fg">{t('auth.signUp')}</Text>
        </Press>

        <View className="flex-row justify-center gap-2 pt-2">
          <Text className="text-sm text-muted">{t('auth.haveAccount')}</Text>
          <Link href="/sign-in" className="text-sm font-semibold text-brand">
            {t('auth.signIn')}
          </Link>
        </View>
      </ScrollView>

      <KeyboardSpacer />
    </View>
  )
}
