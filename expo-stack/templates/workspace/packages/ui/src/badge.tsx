import { Text, View } from 'react-native'

/**
 * Deliberately styled with Tailwind classes: if this renders unstyled in the
 * app, the @source directive in global.css is missing or wrong. It is the
 * canary for workspace styling being wired up correctly.
 */
export function Badge({ label }: { label: string }) {
  return (
    <View className="self-start rounded-full bg-brand px-3 py-1">
      <Text className="text-xs font-semibold text-brand-fg">{label}</Text>
    </View>
  )
}
