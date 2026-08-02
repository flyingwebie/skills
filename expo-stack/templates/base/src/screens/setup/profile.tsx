import { useState } from 'react'
import { ScrollView, Text, TextInput, View } from 'react-native'
import { useMutation } from 'convex/react'
import { useTranslation } from 'react-i18next'
import { Press } from '@/components/pressable'
import { api } from '@convex/_generated/api'

import { KeyboardSpacer } from '@/components/keyboard-spacer'

/**
 * Post-sign-up onboarding: personalise, collect what the product needs. Runs
 * once per USER, so completion is stored in Convex and survives a reinstall.
 *
 * Write each step as you go rather than accumulating answers to submit at the
 * end — people abandon multi-step flows, partial answers are worth keeping, and
 * resuming mid-flow then costs nothing.
 */
export default function SetupProfile() {
  const { t, i18n } = useTranslation()
  const complete = useMutation(api.users.completeOnboarding)
  const [displayName, setDisplayName] = useState('')
  const [pending, setPending] = useState(false)

  async function submit() {
    setPending(true)
    await complete({ displayName: displayName.trim(), locale: i18n.language })
    // The (app) layout gate re-evaluates and lets the tabs render.
  }

  return (
    <View className="flex-1 bg-bg">
      <ScrollView
        contentInsetAdjustmentBehavior="automatic"
        keyboardDismissMode="on-drag"
        className="flex-1"
        contentContainerClassName="gap-4 px-6 py-8"
      >
        <Text className="text-2xl font-bold text-fg">What should we call you?</Text>

        <TextInput
          className="rounded-xl border border-border bg-surface px-4 py-3 text-fg"
          placeholder="Your name"
          value={displayName}
          onChangeText={setDisplayName}
          onSubmitEditing={submit}
          autoFocus
          returnKeyType="done"
        />

        <Press
          onPress={submit}
          disabled={pending || displayName.trim().length === 0}
          className="items-center rounded-2xl bg-brand px-6 py-4"
        >
          <Text className="font-semibold text-brand-fg">{t('common.continue')}</Text>
        </Press>
      </ScrollView>

      <KeyboardSpacer />
    </View>
  )
}
