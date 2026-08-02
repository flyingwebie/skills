---
name: expo-stack-onboarding
description: Onboarding flows in this stack — the pre-sign-in sequence, the post-sign-up sequence, where each piece of state lives, and how the router gates them. Use when building or changing a first-run experience, a multi-step questionnaire, a welcome/permission flow, or deciding whether a step belongs before or after authentication.
---

# Onboarding

Two distinct flows with different storage, different failure modes, and different reasons to exist. Conflating them is the usual mistake.

| | Pre-sign-in | Post-sign-up |
|---|---|---|
| Purpose | Show value, earn the account | Personalise, collect what the product needs |
| Runs | Once per **device install** | Once per **user** |
| State | Local (`expo-sqlite/kv-store`) | Convex (`users.onboardingCompletedAt`) |
| Survives reinstall? | No — and that is fine | Yes, it is on the account |
| Skippable? | Yes, always | Only if every step is genuinely optional |

## The constraint: day 0

55% of three-day-trial cancellations happen on the **day of install**, usually minutes after it — not on the day the trial would convert. Whatever the app's business model, the first session is the whole decision, and onboarding is the only screen standing in front of it.

So the target is not "a nice intro". It is **something that is visibly the user's inside ~30 seconds**. For a utility that means their data on screen — a few bullets, authorize, then real content. For a product whose value accrues over time (health, learning, finance) it means committing to a goal they chose, because the thing being shown early is intent rather than data.

That reframes every step as a cost:

- Each field is friction. Collect it later, or infer it.
- Each permission prompt is friction *and* a permanent risk — a denied iOS permission cannot be re-requested in-app. Ask in context (see below), never in an up-front row.
- Sign-up itself is friction. Where the product allows it, show value before demanding an account; the gates in this stack make either order a one-line change.

**Then iterate it, constantly.** Onboarding is the highest-leverage screen and it is pure JS, so it ships over the air: change the flow Monday, read the drop-off midweek, ship the next variant before Friday, no store review in the loop (`/expo-stack:ship`). Treat it like a landing page — instrument each step, find where people leave, A/B the step that leaks. The version six months out should be unrecognisable, because ~20 variants will have been shipped in between.

Instrument before optimising. A funnel with no per-step events cannot tell you which step is the leak, and the leak is rarely the step you would guess.

## Route structure

```
src/app/
├── _layout.tsx                 # providers + guards
├── (onboarding)/               # pre-sign-in — no session required
│   ├── _layout.tsx
│   ├── index.tsx               #   value prop
│   ├── features.tsx
│   └── permissions.tsx         #   ask in context, not up front
├── (auth)/
│   ├── sign-in.tsx
│   └── sign-up.tsx
└── (app)/
    ├── _layout.tsx
    ├── setup/                  # post-sign-up — session required
    │   ├── profile.tsx
    │   └── preferences.tsx
    └── (tabs)/
```

Route files stay one-line re-exports of `src/screens/*` — the steps have real logic and it does not belong in `src/app`.

## Gating

Three flags, evaluated in order, each with its own loading state:

```tsx
const hasSeenIntro = useHasSeenIntro()        // local, sync after first read
const { data: session, isPending } = authClient.useSession()
const user = useQuery(api.users.current)      // undefined while loading

if (isPending || (session && user === undefined)) return null   // splash still up

<Stack>
  <Stack.Protected guard={!hasSeenIntro}>
    <Stack.Screen name="(onboarding)" />
  </Stack.Protected>

  <Stack.Protected guard={hasSeenIntro && !session}>
    <Stack.Screen name="(auth)" />
  </Stack.Protected>

  <Stack.Protected guard={!!session}>
    <Stack.Screen name="(app)" />
  </Stack.Protected>
</Stack>
```

Keep the splash screen up until every flag has resolved. Rendering before then flashes the wrong screen on each launch — the most visible cheap bug in an otherwise finished app.

The post-sign-up gate lives in `src/app/(app)/_layout.tsx`, not the root: it needs a session to evaluate, and a `<Redirect href="/setup/profile" />` when `user.onboardingCompletedAt == null` keeps it to one line.

## Local flag

```ts
// src/lib/onboarding-store.ts
import Storage from 'expo-sqlite/kv-store'

const KEY = 'has-seen-intro'

export const hasSeenIntro = () => Storage.getItemSync(KEY) === '1'
export const markIntroSeen = () => Storage.setItemSync(KEY, '1')
```

`expo-sqlite/kv-store` over AsyncStorage: it has a synchronous read, so the first frame can be decided without an await, which is exactly what a launch gate needs. The same store holds the i18n language override (see `expo-stack-i18n`).

Do **not** put this flag in SecureStore. It is not a secret, and SecureStore reads are slower.

## Server-side completion

```ts
// convex/users.ts
export const completeOnboarding = mutation({
  args: { displayName: v.string(), locale: v.optional(v.string()) },
  handler: async (ctx, args) => {
    const user = await authComponent.getAuthUser(ctx)
    if (!user) throw new Error('Not authenticated')
    await ctx.db.patch(user._id, { ...args, onboardingCompletedAt: Date.now() })
  },
})
```

A timestamp, not a boolean — you will want to know *when* someone onboarded (cohorts, re-running a changed flow, debugging), and it costs nothing.

Write each step as you go rather than accumulating answers and submitting at the end. Users abandon multi-step flows; partial answers are worth keeping, and resuming mid-flow is then free.

## Step patterns

**Progress must be visible.** A step counter or progress bar; `react-native-pager-view` for swipeable steps that need gesture-driven paging, a plain `Stack` when each step is a route with its own URL. Prefer the Stack unless swiping between steps is the point — real routes give you back-navigation and deep links for nothing.

**Animate the reveal, not the chrome.** Stagger step content in with `EaseView` and an array of delays; it runs off the JS thread and costs nothing per frame. Do not animate the progress bar, the header and the buttons as well — see `expo-stack-motion` on restraint.

```tsx
const delays = [0, 80, 160, 240]
{items.map((item, i) => (
  <EaseView key={item.id} animate={{ opacity: 1 }} transition={{ type: 'timing', duration: 300, delay: delays[i] }}>
    …
  </EaseView>
))}
```

**Permissions in context, never in a row up front.** Ask for notifications when the user enables a reminder, for the camera when they tap the camera. A permissions carousel during onboarding trains people to deny — and a denied iOS permission cannot be re-requested in-app, so the cost is permanent.

**Every step needs a skip** unless the app genuinely cannot function without the answer. A required step in a pre-sign-in flow is a wall in front of your value proposition.

**Keyboard.** Any step with a text input uses the keyboard handling from `expo-stack-ui-kit` — a questionnaire is exactly where `KeyboardAvoidingView` falls apart.

## Paywall placement

If the app monetises, the paywall is an onboarding step, not a surprise later. Default placement: **after** the value has been shown and after sign-up, so the purchase attaches to an account and restores across devices. Gate it on a RevenueCat entitlement check, never on a local flag.

A **hard paywall** — subscribe before anything unlocks — converts several times better at install and is a legitimate choice for products whose value is obvious in the first minute. It is a positioning decision with real trade-offs, not a default; `expo-stack-monetization` has the numbers and the test to run. Even then it goes after the value proposition, never on the launch frame.

## Deep links arrive mid-gate

The three guards above will happily replace a deep link's destination with `(onboarding)` or `(auth)` and lose it — including a deferred link from a user who installed *because* of that link. Hold the intent until every gate has resolved, then `replace` once. Pattern in `expo-stack-deep-linking`.

## i18n

Onboarding is the first thing a user sees and the most likely thing to be seen in a non-English locale. Every string goes through `t()` from the start; retrofitting onboarding copy is more painful than any other screen because of the layout reflow. Resolve the device locale before the first onboarding frame renders, and offer an explicit language override in settings for users whose device locale is not their preference.
