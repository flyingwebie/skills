---
description: "App variants, EAS build/submit, OTA discipline and pre-submission checks"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,bunx:*,eas:*,ls:*,cat:*,jq:*,git:*,openssl:*), Glob, Grep
argument-hint: "[variants|build|update|preflight] [--profile development|preview|production]"
---

# /expo-stack:ship

Getting an app out and keeping it updatable. Defer to `expo/skills` (`eas-workflows`, `eas-app-stores`, `expo-deployment`) for EAS mechanics — this command is the sequence and the decisions.

## `variants` — install dev and production side by side

You can only have one app per bundle identifier on a device. Without variants, debugging a production bug means uninstalling the production app, and you will do that more than once before fixing it.

Every build has two independent settings:

- **Identity** — the bundle identifier / package name, baked into the native build. Give each variant its own and they coexist on one device.
- **Environment** — the variables loaded when the config is evaluated. EAS has three built in: `development`, `preview`, `production`.

The scaffold already ships this: static `app.json` as the base, `app.config.ts` switching on `APP_VARIANT` for identity and name, `eas.json` with matching profiles.

Two rules that break it silently:

1. **Always spread `...config`** (and `...config.ios`, `...config.android`). Forgetting the spread drops everything in `app.json` — setting `bundleIdentifier` without spreading `config.ios` keeps the ID and loses the rest.
2. **`app.config.ts` must export a function.** A plain object makes Expo ignore `app.json` entirely.

Keep both files. Expo tooling (`eas build:configure`, `eas update:configure`) only writes into a static `app.json`, and some services require it to exist.

Verify, do not assume:

```bash
npx expo config --json | jq '.name, .ios.bundleIdentifier'
APP_VARIANT=production npx expo config --json | jq '.name, .ios.bundleIdentifier'
```

Note the default: a missing `APP_VARIANT` falls through to `development`. `expo start`, `expo run` and `expo prebuild` never ask which variant you meant, and locally you almost always want dev. Falling through to production means quietly writing test data into the real backend.

## `build`

```bash
eas build --profile development --platform ios   # dev client, internal
eas build --profile preview --platform all       # internal distribution
eas build --profile production --platform all
```

Before the first production build:

- A **development build** is required for anything native — RevenueCat, `react-native-ease`, TrueSheet, Skia. Expo Go cannot run them, and Expo Go from the App Store cannot run recent SDKs at all (Apple's rules on apps that execute downloaded code).
- **iOS deployment target is 16.4** as of SDK 56 (was 15.1). Native deps still declaring 15.1 need a config plugin to bump their target, or the build fails at link time.
- In a **monorepo**, EAS needs the workspace root as build context. Run a real `eas build --profile development` early; a project that bundles locally can still fail on EAS over a missing root file. Be careful with `.easignore` — excluding `packages/` breaks the build in a way that is slow to diagnose.

## `update` — OTA discipline

```bash
eas update --channel preview --message "…"     # test here first
eas update --channel production --message "…"
```

**Always preview before production.** Not optional discipline — it is where env-var, bundler and asset problems surface.

**Use fingerprint to decide whether an OTA is even legal.** Runtime versioning is the compatibility firewall between JS and the native binary; ship an update that needs native changes to users on an older binary and the app crashes. The scaffold sets `runtimeVersion: { policy: "appVersion" }`.

```bash
npx expo-updates fingerprint:generate
```

If the fingerprint changed against the last build, native code changed and you need a new build first. Automate this in CI and the guesswork disappears.

**Can go OTA:** JavaScript, business logic, UI components, styles, layouts, images, fonts, copy.
**Needs a new build:** installing or upgrading a native module, an SDK bump, changes to icons/splash/entitlements/scheme, anything in `ios/` or `android/`.

Bump the app version when any of the "needs a build" cases apply. Use gradual rollout for production and know the rollback command before you need it.

## `preflight` — before submitting

Run `/expo-stack:doctor` and `/expo-stack:polish` first, then:

- **Sign in with Apple** is mandatory if you offer Google sign-in. This is a rejection, found late, costing a full review cycle.
- **Restore purchases** must be visible if you sell subscriptions, with terms and privacy links on the paywall, and accurate price/period/renewal disclosure.
- Privacy manifest / API declarations complete; no leftover SDKs you stopped using.
- Screenshots for every required device size, and an **app preview video** — it is the first thing users see and it moves conversion more than the screenshots.
- Test the purchase, cancel, restore and lapsed-subscription paths in sandbox.

For App Store listing quality (keywords, subtitle, competitor positioning) there are dedicated ASO skill packs — `eronred/aso-skills` and Expo's own ASO post. Out of scope here.

```bash
eas submit --profile production --platform ios
```

## Do not

- Ship an OTA to production without a preview pass.
- Assume a dependency update is JS-only. Check the fingerprint.
- Guess whether a variant resolved correctly. Run `npx expo config`.
