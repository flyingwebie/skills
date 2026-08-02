import { useEffect } from 'react'
import { View } from 'react-native'
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withRepeat,
  withTiming,
} from 'react-native-reanimated'
import { twMerge } from 'tailwind-merge'
import { withUniwind } from 'uniwind'

const AnimatedView = withUniwind(Animated.View)

/**
 * A skeleton in the shape of the content, not a centred spinner. A spinner says
 * "wait"; a skeleton says "here is what is coming".
 *
 * Reanimated rather than react-native-ease here, deliberately: this is an
 * indefinitely repeating loop, and ease has no repeat — it hands a one-shot
 * animation to the OS and gets out of the way. Repeating and interruptible
 * motion is exactly the boundary in expo-stack-motion's decision table.
 */
export function SkeletonBlock({ className = 'h-4 w-full' }: { className?: string }) {
  const opacity = useSharedValue(0.35)

  useEffect(() => {
    opacity.value = withRepeat(withTiming(0.8, { duration: 800 }), -1, true)
  }, [opacity])

  const style = useAnimatedStyle(() => ({ opacity: opacity.value }))

  return (
    <AnimatedView
      style={style}
      // twMerge so a caller's size/shape classes override the defaults
      // predictably — Uniwind does not dedupe conflicting utilities.
      className={twMerge('rounded-md bg-surface', className)}
    />
  )
}

export function ListSkeleton({ rows = 6 }: { rows?: number }) {
  return (
    <View className="gap-4 px-4 py-4">
      {Array.from({ length: rows }, (_, i) => (
        <View key={i} className="flex-row items-center gap-3">
          <SkeletonBlock className="h-10 w-10 rounded-full" />
          <View className="flex-1 gap-2">
            <SkeletonBlock className="h-4 w-1/2" />
            <SkeletonBlock className="h-3 w-3/4" />
          </View>
        </View>
      ))}
    </View>
  )
}
