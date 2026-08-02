---
description: "Wire up RevenueCat — keys, entitlements, paywall placement, gating, and the store-review requirements"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,bunx:*,ls:*,cat:*), Glob, Grep, Skill
argument-hint: "[--entitlement pro] [--remove]"
---

# /expo-stack:configure-monetization

Load `expo-stack-monetization` first, and defer to `revenuecat/ai-toolkit` (`revenuecat-purchase-flow`, `revenuecat-paywall`, `revenuecat-testing-setup`) for the SDK's own surface. This command covers the wiring and the things that get apps rejected.

If the app was scaffolded with `--no-revenuecat`, run `/expo-stack:add revenuecat` first.

## What the user must do outside the codebase

State this up front, because everything else waits on it and none of it can be done for them:

1. A RevenueCat account, with an app configured for each platform.
2. Products created in **App Store Connect** and **Google Play Console** — subscriptions need pricing, duration and a filled tax/banking profile before they are purchasable.
3. Those products imported into RevenueCat and attached to an **entitlement** (the default identifier is `pro`).
4. An **offering** containing the packages the paywall shows.

Ask for the two public SDK keys. Do not invent them, and do not proceed as if they exist.

## Wiring

`src/lib/purchases.ts` already holds `configurePurchases()` and `hasEntitlement()`. Two things to check:

**Keys.** Public SDK keys belong in `EXPO_PUBLIC_RC_IOS_KEY` / `EXPO_PUBLIC_RC_ANDROID_KEY` — they are designed to ship in the client. The RevenueCat **secret** key is not; if a Convex action ever calls the REST API, that goes in Convex env.

If the project uses app variants, resolve the key per variant alongside the bundle identifier in `app.config.ts`, so a dev build cannot transact against production.

**Init.** `configurePurchases()` runs once from the root layout. Confirm it is actually called — a missing call fails silently and looks like "purchases do nothing".

## Gating

Always on the **entitlement identifier**, never a product id and never a cached local boolean:

```tsx
const info = await Purchases.getCustomerInfo()
const isPro = info.entitlements.active['pro'] !== undefined
```

A cached "user is pro" flag survives a cancelled subscription and breaks restore-on-a-new-device. Entitlements are what let pricing change, plans be added and promos run without an app update.

If a Convex function needs to know entitlement status server-side, drive it from a **RevenueCat webhook into a Convex HTTP action** — never from a value the client sent. Client-reported subscription status is a client-controlled value.

## Paywall

Prefer `react-native-purchases-ui`, which renders paywalls configured remotely in the dashboard: copy, pricing and layout change without a store release. Build a custom paywall only when the design genuinely cannot be expressed there — the cost is a review cycle per pricing experiment.

Placement is an onboarding decision: after value has been shown and after sign-up, so the purchase attaches to an account. A paywall on first launch converts worse and reads as hostile. See `expo-stack-onboarding`.

## Store review — the rejections

Each of these is found late and costs a full review cycle:

- **A visible restore-purchases action.** Required on iOS.
- **Terms and privacy links on the paywall.**
- **Accurate price, period and renewal terms shown before purchase.** Auto-renewal must be disclosed.
- **No steering to payment outside store IAP** for digital goods.
- **Sign in with Apple** if the app offers Google sign-in. Unrelated to purchases, same review, same cost.

Handle the user-cancelled purchase path explicitly — it is not an error and must not surface as one.

## Testing

Sandbox accounts on both stores, and specifically these four paths: purchase, cancel mid-flow, restore on a fresh install, and a lapsed subscription. `revenuecat-testing-setup` has the mechanics.

RevenueCat is native, so **Expo Go cannot run it** — a development build is required, and a rebuild after install. If purchases silently do nothing, check that first; the error does not say so.

Verify the paywall on a device with argent, on a small screen. A paywall whose CTA sits below the fold converts at zero, and that is invisible in code review.

## `--remove`

Strip monetization: remove `react-native-purchases`, `react-native-purchases-ui`, `src/lib/purchases.ts`, the entry-point call, the paywall route and the `EXPO_PUBLIC_RC_*` vars. Confirm with the user first — if the app has ever shipped a purchase, removing the SDK strips existing subscribers' access, which is a support incident rather than a cleanup.
