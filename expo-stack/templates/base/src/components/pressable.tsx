import { PressableOpacity, PressableScale } from 'pressto'
import { withUniwind } from 'uniwind'

/**
 * Uniwind only adds `className` to React Native's built-in components. Every
 * third-party component needs wrapping with withUniwind once, or `className` is
 * simply not part of its props and TypeScript rejects it.
 *
 * Wrap here, import from here everywhere. One import site for the app's primary
 * touchable also means swapping the implementation later is a one-file change.
 *
 * Why pressto rather than Pressable directly: between finger-down and the action
 * firing there is ~100ms in which a good app acknowledges the touch with a small
 * scale-down. iOS 26 Liquid Glass does this for free; Android and pre-26 iOS do
 * not — which is most users. pressto bundles the animation and the haptic, both
 * configured once in PressablesConfig at the app root.
 *
 * Never TouchableOpacity: fewer events, worse accessibility, nothing recommends
 * it now.
 */
export const Press = withUniwind(PressableScale)
export const PressFade = withUniwind(PressableOpacity)
