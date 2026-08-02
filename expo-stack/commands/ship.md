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
- Test the purchase, cancel, restore and lapsed-subscription paths in sandbox.
- **Deep links** verified in all four states — cold, warm, already-on-target, and not-installed (the deferred path, which needs a real TestFlight/store install). See `expo-stack-deep-linking`.

```bash
eas submit --profile production --platform ios
```

## The listing is half the launch

Around 65–70% of installs come from store search, so a binary that passes review and a listing nobody finds is a half-finished ship. Load `expo-stack-aso` and do this **before** submitting, not after the numbers disappoint:

- **Name (30), subtitle (30), keyword field (100)** on iOS; **title (30), short description (80), full description (4000)** on Play. The two stores want different copy — iOS concentrates ranking in three short fields, Play indexes the prose.
- **Screenshots for every required device size**, captured from the real app with realistic data (argent: `launch-app` → `describe` → `gesture-tap` → `screenshot`). Their captions are indexed by Apple's semantic search, so they rank as well as convert — and users decide in about seven seconds.
- An **app preview video** — first thing on the page, and it moves conversion more than the screenshots.
- **A localized listing for every locale the app ships** (`expo-stack-i18n`). Shipping a language in-app without the matching store listing means users can run it in their language but not find it.
- A **review prompt** wired to a success moment, not to launch — iOS allows three per user per year.

Metadata submits on its own review path with no new binary, so listing iteration is cheaper than app iteration. Revisit monthly, change one variable at a time. `eronred/aso-skills` does the audit / keyword-research / metadata-generation loop against live store data.

## Do not

- Ship an OTA to production without a preview pass.
- Assume a dependency update is JS-only. Check the fingerprint.
- Guess whether a variant resolved correctly. Run `npx expo config`.
- Ship associated domains, intent filters, or a scheme change as an OTA. Native config, new build.
- Submit with a listing written in the last ten minutes. It decides whether anyone sees the build you spent weeks on.
