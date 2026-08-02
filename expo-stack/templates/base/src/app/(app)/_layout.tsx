import { Redirect, Stack } from 'expo-router'
import { useQuery } from 'convex/react'
import { api } from '@convex/_generated/api'

import { ListSkeleton } from '@/components/skeleton'

/**
 * The post-sign-up gate lives here, not at the root: it needs a session to
 * evaluate. useQuery returns undefined while loading — not null, not {} — so
 * that branch must be explicit or the redirect fires before the answer arrives.
 */
export default function AppLayout() {
  const user = useQuery(api.users.current)

  if (user === undefined) return <ListSkeleton rows={3} />
  if (user && !user.profile?.onboardingCompletedAt) {
    return <Redirect href="/setup/profile" />
  }

  return (
    <Stack screenOptions={{ headerShown: false }}>
      <Stack.Screen name="(tabs)" />
      <Stack.Screen name="setup" options={{ headerShown: false }} />
    </Stack>
  )
}
