import { Text, View } from 'react-native'
import { Press } from '@/components/pressable'

type Props = {
  title: string
  body?: string
  actionLabel?: string
  onAction?: () => void
}

/**
 * An empty state needs a reason and a way out, not just "No items".
 *
 * Pass this to a list's ListEmptyComponent rather than wrapping the list in a
 * conditional — that keeps the list as the screen's root component, which is
 * what preserves contentInsetAdjustmentBehavior and the large-title collapse.
 */
export function EmptyState({ title, body, actionLabel, onAction }: Props) {
  return (
    <View className="flex-1 items-center justify-center gap-2 px-8 py-16">
      <Text className="text-center text-lg font-semibold text-fg">{title}</Text>
      {body ? <Text className="text-center text-sm text-muted">{body}</Text> : null}
      {actionLabel && onAction ? (
        <Press
          onPress={onAction}
          className="mt-4 rounded-xl bg-brand px-5 py-3"
          style={{ boxShadow: '0 2px 8px rgba(0,0,0,0.12)' }}
        >
          <Text className="font-semibold text-brand-fg">{actionLabel}</Text>
        </Press>
      ) : null}
    </View>
  )
}
