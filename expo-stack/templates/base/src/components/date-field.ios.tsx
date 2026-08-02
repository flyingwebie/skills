import { DatePicker, Host } from '@expo/ui/swift-ui'

type Props = {
  value: Date
  onChange: (next: Date) => void
  label?: string
}

/**
 * Expo UI first: the SDK ships a native SwiftUI picker, so this is one
 * dependency fewer than @react-native-community/datetimepicker and gets dark
 * mode and Liquid Glass for free. Fall back to the community package only where
 * Expo UI cannot do the job (web, or a mode it lacks).
 *
 * Two Host props that are not optional in practice:
 *
 *   matchContents      sizes the host to its native content. Without it the
 *                      host can be smaller than the picker and presses outside
 *                      that window are SILENTLY swallowed — it looks right and
 *                      does nothing.
 *   ignoreSafeArea     'keyboard' stops SwiftUI from also trying to avoid the
 *                      keyboard, which fights the app's own handling and makes
 *                      content jump.
 */
export function DateField({ value, onChange, label }: Props) {
  return (
    <Host matchContents ignoreSafeArea="keyboard">
      <DatePicker
        title={label}
        selection={value}
        displayedComponents={['date']}
        onDateChange={onChange}
      />
    </Host>
  )
}
