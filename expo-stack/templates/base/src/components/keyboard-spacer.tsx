import Animated, { useAnimatedStyle } from 'react-native-reanimated'
import { useGradualAnimation } from '@/hooks/use-gradual-animation'

/**
 * A view that grows with the keyboard. Put it as the last child of a flex
 * container and the content above it is pushed up in step with the keyboard.
 *
 * Pass `withToolbar` when a KeyboardToolbar is present so the extra offset is
 * accounted for.
 */
export function KeyboardSpacer({ withToolbar = false }: { withToolbar?: boolean }) {
  const { height, offset } = useGradualAnimation()

  const style = useAnimatedStyle(() => {
    const base = Math.abs(height.value)
    return { height: base > 0 && withToolbar ? base + offset : base }
  })

  return <Animated.View style={style} />
}
