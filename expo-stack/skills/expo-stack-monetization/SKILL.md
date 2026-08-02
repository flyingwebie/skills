---
name: expo-stack-monetization
description: RevenueCat in an Expo app — install and config plugin, per-platform keys, entitlement gating, paywall placement, and store-review requirements. Use when adding subscriptions or in-app purchases, gating a feature behind a paywall, or debugging purchases, restores and entitlements.
---

# Monetization

Optional in this stack — `/expo-stack:new --no-revenuecat` skips it entirely. Defer to `revenuecat/ai-toolkit` (`revenuecat-purchase-flow`, `revenuecat-paywall`, `revenuecat-testing-setup`, `revenuecat-troubleshoot`) for the SDK's own surface. This skill covers what is specific to this stack and what App Review will reject you for.

## Install

```bash
npx expo install react-native-purchases react-native-purchases-ui
```

**Native — Expo Go cannot run this.** You need a development build (`eas build --profile development`, or a local build). The Preview API mode offers mock behaviour but cannot make real purchases. If purchases "do nothing", check first that you are on a dev build and not Expo Go.

After install, rebuild. A hot reload will not pick up the native module, and the error it produces does not say so.

## Configure

```tsx
// src/lib/purchases.ts
import Purchases from 'react-native-purchases'
import { Platform } from 'react-native'

export function configurePurchases() {
  const apiKey = Platform.select({
    ios: process.env.EXPO_PUBLIC_RC_IOS_KEY,
    android: process.env.EXPO_PUBLIC_RC_ANDROID_KEY,
  })
  if (!apiKey) return          // web, or a build without monetization
  Purchases.configure({ apiKey })
}
```

Called once from the root layout. The public SDK keys are safe in `EXPO_PUBLIC_*` — they are designed to ship in the client. The RevenueCat **secret** key is not; it belongs in Convex env if you ever call the REST API from a Convex action.

Keys differ per platform and per app variant. If you run dev/preview/production variants (see `/expo-stack:ship`), resolve the key through `app.config.ts` alongthe bundle identifier so a dev build cannot transact against production.

## Gate on entitlements, never on a local flag

```tsx
const info = await Purchases.getCustomerInfo()
const isPro = info.entitlements.active['pro'] !== undefined
```

Entitlement identifiers, not product identifiers — that is what lets you change pricing, add plans, or run promos without shipping an app update. A locally-cached "user is pro" boolean is the classic bug: it survives a cancelled subscription and breaks restore-on-new-device.

In this stack, put the check behind a hook and let RevenueCat be the source of truth for **access**, while Convex stores anything you need server-side (e.g. "this user was pro when they created this record"). If a Convex function must know the current status, verify it server-side via a RevenueCat webhook into a Convex HTTP action rather than trusting a value the client sent.

## Paywalls

`react-native-purchases-ui` renders paywalls configured remotely in the RevenueCat dashboard — copy, pricing and layout change without an app release. Prefer that over a hand-built paywall unless the design genuinely cannot be expressed there; a hardcoded paywall means a store review cycle for every pricing experiment.

Placement, per `expo-stack-onboarding`: after value has been demonstrated and after sign-up, so the purchase attaches to an account and restores across devices. A paywall on first launch converts worse and reads as hostile.

## Store review requirements

These are rejection causes, discovered late, each costing a review cycle:

- **A visible restore-purchases action.** Required on iOS. Non-negotiable.
- **Links to your terms and privacy policy** on the paywall.
- **Accurate price, period and renewal terms** shown before purchase — auto-renewal must be disclosed.
- **No mention of payment methods outside the store's IAP** for digital goods.
- If the app offers Google sign-in, it must also offer **Sign in with Apple** — unrelated to purchases, same review, same cost.

Handle the user-cancelled purchase path explicitly: it is not an error and must not surface as one.

## Testing

Sandbox accounts on both stores before shipping, and specifically test: purchase, cancel mid-flow, restore on a fresh install, and a subscription that has lapsed. `revenuecat-testing-setup` covers the mechanics.

Verify the paywall itself on a device with argent — a paywall whose CTA is below the fold on a small screen converts at zero.
