import { Text, View } from 'react-native'
import { useRouter } from 'expo-router'
import { useTranslation } from 'react-i18next'
import { EaseView } from 'react-native-ease'
import { Press } from '@/components/pressable'

import { useMarkIntroSeen } from '@/lib/onboarding-store'

/**
 * Pre-sign-in onboarding: show value, earn the account. Device-local, skippable,
 * once per install.
 *
 * The reveal is staggered through EaseView, which hands the animation to the OS
 * — no shared values, no per-frame JS. Animate the content, not the chrome.
 */
export default function Welcome() {
  const { t } = useTranslation()
  const router = useRouter()
  const markSeen = useMarkIntroSeen()

  const finish = () => {
    markSeen()
    router.replace('/sign-up')
  }

  const delays = [0, 90, 180]

  return (
    <View className="flex-1 justify-end gap-4 bg-bg px-6 pb-16">
      <EaseView
        animate={{ opacity: 1 }}
        transition={{ type: 'timing', duration: 300, delay: delays[0] }}
      >
        <Text className="text-4xl font-bold text-fg">{t('onboarding.welcomeTitle')}</Text>
      </EaseView>

      <EaseView
        animate={{ opacity: 1 }}
        transition={{ type: 'timing', duration: 300, delay: delays[1] }}
      >
        <Text className="text-base text-muted">{t('onboarding.welcomeBody')}</Text>
      </EaseView>

      <EaseView
        animate={{ opacity: 1 }}
        transition={{ type: 'timing', duration: 300, delay: delays[2] }}
        className="gap-3 pt-4"
      >
        <Press
          onPress={finish}
          className="items-center rounded-2xl bg-brand px-6 py-4"
          style={{ boxShadow: '0 4px 16px rgba(79,70,229,0.28)' }}
        >
          <Text className="text-base font-semibold text-brand-fg">
            {t('onboarding.getStarted')}
          </Text>
        </Press>

        {/* Every pre-sign-in step gets a skip. A wall in front of the value
            proposition is not onboarding. */}
        <Press onPress={finish} className="items-center py-3">
          <Text className="text-sm text-muted">{t('common.skip')}</Text>
        </Press>
      </EaseView>
    </View>
  )
}
