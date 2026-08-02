import { Text, View } from 'react-native'
import { FlashList } from '@shopify/flash-list'
import { useQuery } from 'convex/react'
import { useTranslation } from 'react-i18next'
import { api } from '@convex/_generated/api'

import { EmptyState } from '@/components/empty-state'
import { ListSkeleton } from '@/components/skeleton'

export default function Home() {
  const { t } = useTranslation()
  const user = useQuery(api.users.current)

  // Convex returns undefined while loading — not null, not []. Treating it as
  // empty makes the empty state flash on every load, which reads as broken.
  if (user === undefined) return <ListSkeleton />

  const items = user?.profile ? [user.profile] : []

  return (
    <FlashList
      // The list is the screen's root component, so the automatic inset
      // behaviour and the iOS large-title collapse both work.
      contentInsetAdjustmentBehavior="automatic"
      data={items}
      keyExtractor={(item, index) => item._id ?? String(index)}
      ListEmptyComponent={
        <EmptyState title={t('home.empty')} body={t('home.emptyBody')} />
      }
      renderItem={({ item }) => (
        <View className="border-b border-border px-4 py-4">
          <Text className="text-base text-fg">{item.displayName ?? '—'}</Text>
        </View>
      )}
    />
  )
}
