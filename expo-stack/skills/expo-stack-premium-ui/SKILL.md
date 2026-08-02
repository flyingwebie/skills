---
name: expo-stack-premium-ui
description: The checklist that separates an app that feels built with care from one that feels generated — press feedback, restrained motion, haptics, keyboard behaviour, loading and empty states, native colours, sheets over modals. Use when building any interactive screen, and in audit mode when asked to polish, review UI quality, or make an app feel premium or native.
---

# Premium UI

Premium is not flashy. Wild animations and heavy blur do not make an app feel expensive — they usually make it feel slow. What reads as quality is a pile of small invisible decisions, each individually easy and collectively rarely done.

Distilled from [Beto's "How I Make My Apps Feel Premium"](https://codewithbeto.dev/blog/how-i-make-apps-feel-premium) (the five areas below are its structure; sections 3–5 are behind a free membership, so those items here come from his videos and Expo's own guidance), plus the App & Flow animation benchmark.

Two modes: **build** (apply while writing a screen) and **audit** (`/expo-stack:polish`).

**Scope:** this is how an app *behaves*. How it *looks* — contrast, hierarchy, white space, and the screenshot-critique loop that lets an agent judge them — is `expo-stack-visual-design`. Both are needed and they fail independently: a beautifully composed screen with a flat button still feels cheap under a finger, and a screen that passes every check below can still look generated.

## 1. Press feedback

**Nothing interactive may be a flat rectangle.** Between finger-down and the action firing there is ~100 ms in which a good app acknowledges the touch — a small scale-down that makes the control feel like a physical object. A cheap app does nothing until the action completes.

iOS 26 with Liquid Glass gives this for free. That leaves two gaps that cover most of your users: **Android**, and **anyone not yet on iOS 26**.

Use `pressto` — built on Reanimated and Gesture Handler, it bundles the press animation *and* haptics, configured once at the app entry point:

```tsx
import { PressablesConfig } from 'pressto'
import * as Haptics from 'expo-haptics'

<PressablesConfig
  animationType="scale"
  onPressIn={() => Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light)}
>
  {/* app */}
</PressablesConfig>
```

Then every `PressableScale` / `PressableOpacity` in the app inherits it, with per-component opt-out where a press should be silent.

Where `pressto` is not used: `Pressable`, never `TouchableOpacity`. `Pressable` gives `onPressIn`/`onPressOut`/`onLongPress` and better accessibility; nothing recommends `TouchableOpacity` now.

**Audit:** every `Pressable`/`TouchableOpacity` with no visual state change on press is a finding. So is every `TouchableOpacity`.

## 2. Restrained animation

Subtle. The failure mode is the opposite of what people expect: discovering Reanimated and animating everything. Cards bounce in, headers parallax, tabs swirl, and the result reads as unfinished.

- Enter/exit and state transitions: yes — via `EaseView`, which runs off the JS thread entirely.
- Gestures and interruptible motion: Reanimated.
- Navigation transitions: the system's, via Expo Router.
- Parallax headers, bouncing cards, animated progress bars: only when asked for.

150–300 ms for most transitions. Under 100 ms reads as a glitch, over 400 ms as waiting. Full reasoning in `expo-stack-motion`.

**Audit:** more than ~3 independent animations on one screen, or any animation over 400 ms, is worth questioning.

## 3. Haptics

Paired with press feedback, not sprinkled. Configured once via `pressto`'s global config so a single setting governs the whole app, with opt-out per component.

Where haptics belong beyond presses: a completed action (`notificationAsync(Success)`), a destructive confirm (`Warning`), a snap or detent change. Where they do not: scrolling, every keystroke, passive state changes. Over-haptics is as cheap-feeling as none.

Requires a **physical device** to verify — the simulator reports success and does nothing.

**Audit:** haptics on a primary action → good. Haptics on every list-item render or on scroll → finding.

## 4. Keyboard behaviour

The screen that most often gives away a rushed app. `react-native-keyboard-controller` with an animated spacer driven by the keyboard's per-frame height, so content tracks the keyboard's real curve rather than snapping after it settles. Never `KeyboardAvoidingView`. Implementation in `expo-stack-ui-kit`.

Also:

- `KeyboardToolbar` for multi-field forms.
- `ignoreSafeArea="keyboard"` on any Expo UI `Host`, or it fights your handling and content jumps.
- Auto-focus the first input when a screen exists to collect one value.
- Dismiss on tap-outside and on scroll.

Test on an **iPhone SE**. If it works on the smallest screen it works everywhere.

**Audit:** any `KeyboardAvoidingView` is a finding. Any form screen not verified on a small device is unverified.

## 5. Loading and empty states

Three states per async surface, all designed: loading, empty, error. The common failure is designing one.

- **Loading:** a skeleton in the shape of the content, not a centred spinner. A spinner says "wait"; a skeleton says "here is what is coming".
- **Empty:** `ListEmptyComponent`, not a conditional wrapped around the list — that keeps the list as the screen root and preserves inset behaviour. An empty state needs a reason and an action, not just "No items".
- **Error:** a message and a retry, never a silent blank.

Convex specifically: `useQuery` returns `undefined` while loading — not `null`, not `[]`. Handle it explicitly at each call site:

```tsx
const items = useQuery(api.items.list)
if (items === undefined) return <ListSkeleton />
if (items.length === 0) return <EmptyState onAction={…} />
```

Treating `undefined` as empty means the empty state flashes on every load — subtle, constant, and reads as broken.

**Audit:** any `useQuery` whose result is used without a distinct `undefined` branch. Any list without `ListEmptyComponent`. Any centred `ActivityIndicator` where a skeleton would fit.

## Plus two that carry disproportionate weight in this stack

**Native platform colours.** For system-feeling surfaces use `Colors.ios.*` / `Colors.android.dynamic.*` rather than brand tokens. Dark mode becomes automatic and Android follows the user's wallpaper (Material You) — the app adapts to the device instead of imposing on it. Brand tokens for brand surfaces, platform colours for system surfaces. `code-with-beto/skills` → `theming` scaffolds a `useColors()` hook that unifies both.

**Sheets, not modals.** `presentation: 'formSheet'` with detents over `Modal`. Liquid Glass on iOS 26, correct drag physics, and the screen behind stays visible so context is not lost. A full-screen `Modal` for what is really a picker is a web habit.

## Beyond the app window

Out of the scaffold's default scope, but increasingly what users read as "a real app": home-screen **widgets**, **Live Activities**, **App Intents** and **Spotlight** indexing on iOS. `expo-apple-targets` is the way into that native code from an Expo project without ejecting the rest of it.

Worth raising when the product has a state a user would want glanceable — a countdown, a balance, a delivery, a streak. Not worth building speculatively: each is a separate native target with its own review surface, and a widget nobody asked for is cost with no signal.

## Audit mode

`/expo-stack:polish` walks the app surface by surface and reports each miss as:

```
src/screens/settings/index.tsx:42 — TouchableOpacity with no press state → wrap with PressableScale
src/screens/home/index.tsx:88 — useQuery result used without an undefined branch → add ListSkeleton
```

Ordered by user-visible impact, not by file. Then, where argent is available, **verify rather than assert**: launch the app, `describe` to find the control, tap it, look for the state change; open a form, focus a field, confirm content moved with the keyboard. A press animation that exists in code but is not visible on device is not done.

Report what is already right, briefly. An audit that only lists faults gives no signal about what to preserve.

## Mobbin (optional, paid plan)

If Mobbin MCP tools are in scope, ground the layout in shipped products rather than inventing one: `search_screens` / `search_flows` / `search_sections` for the surface being built — onboarding, paywall, settings, empty state — then implement the pattern with this stack's primitives.

Detection only. No Mobbin connection means proceed from the checklist and mention once that Mobbin would sharpen it. Setup (needs a paid plan):

```bash
claude mcp add mobbin --scope user --transport http https://api.mobbin.com/mcp
```

## The compounding argument

None of these individually justifies a sprint. Together they are the difference between an app users describe as "nice" and one they cannot articulate a problem with. They are also cheap: press feedback is one wrapper, empty states are one prop, keyboard handling is one hook. The reason apps ship without them is not cost — it is that nobody made a list.
