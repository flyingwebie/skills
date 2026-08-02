---
name: expo-stack-motion
description: Choosing between react-native-ease, Reanimated and Skia for animation in this stack, with the performance reasoning behind the split. Use when adding any animation or transition, when a screen feels janky, or when deciding whether a motion effect is worth its cost.
---

# Motion

Three tools, non-overlapping jobs. Picking by habit rather than by job is the usual cause of both jank and over-animation.

## The decision table

| Need | Tool | Why |
|---|---|---|
| Enter/exit — fade, slide, scale | **`react-native-ease`** | Handed to the OS; zero per-frame JS or UI-thread work |
| State-change transitions on non-layout props (opacity, transform, background colour) | **`react-native-ease`** | Same |
| Gesture-driven — pan, pinch, swipe-to-dismiss | **Reanimated** | Must be readable and interruptible mid-flight |
| Layout animation — width, height, position, `LayoutAnimation` | **Reanimated** | ease does not animate layout at all |
| Interpolation across a shared value | **Reanimated** | |
| Shared element transitions | **Reanimated** (or Expo Router's native zoom transitions) | |
| Border colour / border radius animation | **Reanimated** | ease does not currently cover borders |
| Canvas, generative, shaders, masks, charts you draw yourself | **Skia** | |
| Screen-to-screen navigation transitions | **Expo Router native APIs** | System animations, free, better than anything JS |

## Why the split exists

Reanimated drives animations on the **UI thread, every frame**. That is what makes it flexible — values are live, readable, interruptible. It also means the animation competes with everything else on that thread: a re-render, a list scroll, an input update. When the frame budget tightens, a slow background translate becomes a stutter.

`react-native-ease` takes the opposite trade. It hands a declarative description to **Core Animation** on iOS and **ObjectAnimator** on Android, then gets out of the way. On iOS, Core Animation runs in a separate OS render server process — the app's UI thread does literally nothing per frame. App & Flow's benchmark (Expo blog, April 2026: Expo SDK 55, RN 0.83, Reanimated 4.3, ease 0.7) measured ~0.01 ms/frame for ease on iOS against several ms for Reanimated, and on Android — where every library shares the UI thread and the comparison is apples-to-apples — ease stayed under the 16.67 ms budget at view counts where Reanimated did not.

The cost of that hand-off: an OS-driven animation **cannot be read or interrupted from JS mid-flight**. Which is exactly why gestures still belong to Reanimated. It is not "ease replaces Reanimated"; they solve different problems.

Two numbers worth remembering from that benchmark:

- **Debug builds lie.** The same animation that blew past the frame budget at 50 views in debug came in at 11 ms in release. Reproduce jank in a **release** build before optimising anything — most reported Reanimated jank is a debug artefact.
- Reanimated's `ANDROID_SYNCHRONOUSLY_UPDATE_UI_PROPS` / `IOS_SYNCHRONOUSLY_UPDATE_UI_PROPS` feature flags cut 11–19% by skipping the shadow-tree commit for non-layout props. They are opt-in because they can cause visual bugs, but worth testing if you are stuck with heavy Reanimated work. RN 0.85's shared animation backend is intended to make them unnecessary; Reanimated's integration is not shipped yet.

## Using ease

```bash
npx expo install react-native-ease
npx expo prebuild && npx expo run:ios     # native — a JS reload will not pick it up
```

```tsx
import { EaseView } from 'react-native-ease'

<EaseView
  animate={{ opacity: visible ? 1 : 0 }}
  transition={{ type: 'timing', duration: 250 }}
  style={styles.card}
/>
```

Staggered reveal — the highest-value use, and the one that most often gets written with Reanimated for no reason:

```tsx
const delays = [0, 80, 160, 240]

{items.map((item, i) => (
  <EaseView
    key={item.id}
    animate={{ opacity: 1, transform: [{ translateY: 0 }] }}
    transition={{ type: 'timing', duration: 300, delay: delays[i] }}
  >
    <Row item={item} />
  </EaseView>
))}
```

Migrating an existing fade: an `Animated.View` with `useAnimatedStyle` + a `useSharedValue` per list item becomes one `EaseView` with no hook and no shared value. If a screen holds one shared value per row purely to fade rows in, that is the signal.

**ease does not do:** gesture-driven animation, layout animation (width/height/position), shared element transitions, borders, old architecture — and **no repeating loops**. Its `transition` has no `repeat`/`reverse`; it hands a one-shot animation to the OS and steps out. So a skeleton pulse, a spinner, a breathing dot all belong to Reanimated:

```tsx
opacity.value = withRepeat(withTiming(0.8, { duration: 800 }), -1, true)
```

That is the boundary in practice: one-shot and fire-and-forget → ease; ongoing or interruptible → Reanimated.

## Restraint

The failure mode is not too little animation, it is too much. The moment Reanimated is installed, cards bounce in, headers parallax, tabs swirl. A screen where everything moves reads as unfinished, not polished.

Defaults for this stack:

- Enter/exit transitions: yes.
- Press feedback: yes, always — see `expo-stack-premium-ui`.
- Navigation transitions: use the system's.
- Parallax headers, bouncing cards, animated progress bars, spinning icons: **only when asked for.**

Durations: 150–300 ms for most UI transitions. Under 100 ms reads as a glitch; over 400 ms reads as slow and starts to feel like waiting.

## Skia

For drawing, not for moving views: custom charts, gradients with masks, shaders, image effects, generative backgrounds. It is the heaviest option in the stack — one Skia canvas is fine, twenty is a performance review.

Before reaching for it, check whether a native RN style prop covers the case: `boxShadow`, `filter`, `mixBlendMode` and `backgroundImage` linear-gradients handle a surprising amount of what Skia used to be needed for. See `expo-stack-styling`.

For standard charts use `react-native-gifted-charts` (`expo-stack-ui-kit`) — do not draw a bar chart by hand in Skia.

## Navigation transitions belong to the router

Expo Router exposes native transitions that no JS animation can match: `Link` with Apple zoom transitions (iOS 18+) for thumbnail → detail continuity, native stack push/pop, `formSheet` presentation with detents, and Native Tabs' scroll-driven minimise behaviour. These are system animations — interruptible, gesture-driven, correct on every device, and free.

Reach for a custom transition only when the system has no equivalent.

## Diagnosing jank

1. **Release build first.** Non-negotiable; debug numbers are meaningless.
2. Count what is animating. 10–100 animated views is normal territory; 500 means the architecture is the problem, not the library.
3. Move anything that qualifies to `EaseView` — that removes it from the UI thread entirely.
4. Profile before changing more. `argent-react-native-profiler` finds re-render storms, which are a far more common cause of dropped frames than the animation library.
5. Only then consider Reanimated's feature flags.

Note the known upstream regression: Hermes V1 + Reanimated uses 25–30% more memory in SDK 56/57. If memory is the symptom rather than frames, that may be the whole answer.
