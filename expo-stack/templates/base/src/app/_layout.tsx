import '@/i18n'
import '../global.css'

import { useEffect } from 'react'
import { Stack, SplashScreen } from 'expo-router'
import { ConvexReactClient } from 'convex/react'
import { ConvexBetterAuthProvider } from '@convex-dev/better-auth/react'
import { KeyboardProvider } from 'react-native-keyboard-controller'
import { PressablesConfig } from 'pressto'
import * as Haptics from 'expo-haptics'

import { authClient } from '@/lib/auth-client'
import { useHasSeenIntro } from '@/lib/onboarding-store'

// expectAuth: true makes the client wait for a token instead of firing
// unauthenticated queries on launch.
const convex = new ConvexReactClient(process.env.EXPO_PUBLIC_CONVEX_URL!, {
  expectAuth: true,
  unsavedChangesWarning: false,
})

SplashScreen.preventAutoHideAsync()

export default function RootLayout() {
  return (
    <ConvexBetterAuthProvider client={convex} authClient={authClient}>
      <KeyboardProvider>
        {/* Configured once here, so every PressableScale / PressableOpacity in
            the app gets the same press animation and haptic. animationType is
            'timing' | 'spring' — the scale amount lives in config.minScale. */}
        <PressablesConfig
          animationType="spring"
          config={{ minScale: 0.97 }}
          globalHandlers={{
            onPressIn: () => Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light),
          }}
        >
          <RootNavigator />
        </PressablesConfig>
      </KeyboardProvider>
    </ConvexBetterAuthProvider>
  )
}

function RootNavigator() {
  const hasSeenIntro = useHasSeenIntro()
  const { data: session, isPending } = authClient.useSession()

  const ready = !isPending

  useEffect(() => {
    if (ready) SplashScreen.hideAsync()
  }, [ready])

  // Hold the splash screen until auth has resolved. Rendering before then
  // flashes the sign-in screen at already-authenticated users on every launch.
  if (!ready) return null

  return (
    <Stack screenOptions={{ headerShown: false }}>
      <Stack.Protected guard={!hasSeenIntro}>
        <Stack.Screen name="(onboarding)" />
      </Stack.Protected>

      <Stack.Protected guard={hasSeenIntro && !session}>
        <Stack.Screen name="(auth)" />
      </Stack.Protected>

      <Stack.Protected guard={!!session}>
        <Stack.Screen name="(app)" />
      </Stack.Protected>
    </Stack>
  )
}
