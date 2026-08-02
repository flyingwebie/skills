import { Text } from 'react-native'
import { Press } from '@/components/pressable'

type Props = {
  value: Date
  onChange: (next: Date) => void
  label?: string
}

/**
 * Default (extension-less) implementation — REQUIRED even when every real
 * platform has its own file, because Metro needs something to fall back to.
 *
 * date-field.ios.tsx uses Expo UI's native picker. Add date-field.android.tsx
 * and date-field.web.tsx as needed. Props must stay identical across variants:
 * to every caller this is one component.
 */
export function DateField({ value, label }: Props) {
  return (
    <Press className="rounded-xl border border-border bg-surface px-4 py-3">
      {label ? <Text className="text-xs text-muted">{label}</Text> : null}
      <Text className="text-base text-fg">{value.toLocaleDateString()}</Text>
    </Press>
  )
}
