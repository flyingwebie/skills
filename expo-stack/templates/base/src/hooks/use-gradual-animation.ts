import { useKeyboardHandler } from 'react-native-keyboard-controller'
import { useSharedValue } from 'react-native-reanimated'

/**
 * Tracks the keyboard's height frame by frame.
 *
 * Pair it with an animated spacer at the bottom of the screen whose height is
 * this value: the content is pushed up along the keyboard's real animation
 * curve instead of snapping after it settles. That per-frame tracking is what
 * makes it feel native, and it is why this stack does not use
 * KeyboardAvoidingView.
 *
 *   const { height } = useGradualAnimation()
 *   const spacer = useAnimatedStyle(() => ({ height: Math.abs(height.value) }))
 *   ...
 *   <Animated.View style={spacer} />
 *
 * OFFSET adds room above the keyboard — set it to your KeyboardToolbar height
 * when you use one, or 0 when you do not.
 */
const OFFSET = 42

export function useGradualAnimation() {
  const height = useSharedValue(0)

  useKeyboardHandler(
    {
      onMove: (event) => {
        'worklet'
        height.value = Math.max(event.height, 0)
      },
    },
    [],
  )

  return { height, offset: OFFSET }
}
