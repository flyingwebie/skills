---
name: expo-stack-versions
description: How package versions are resolved in an expo-stack project, and the one place a pin is mandatory. Use before installing, upgrading, or writing any dependency into package.json for an Expo app in this stack — and whenever a version looks stale or a peer-dependency conflict appears.
---

# Version resolution

**Nothing in this stack is pinned in generated code.** Any hardcoded version in a template is a bug. This skill defines how versions are decided instead.

If npm says the current Expo SDK is newer than any number mentioned in this repo, **npm is right**. Numbers here are the state of the world when it was written; the resolution rules are the actual contract.

## Resolution order

1. **The SDK comes from the template.** `create-expo-app@latest` picks it. Read the result out of the generated `package.json` — never assume.
2. **Expo-aware native packages: `expo install <pkg>`, never a bare add.** `expo install` resolves the version Expo validated against the installed SDK. Bare `bun add expo-haptics` will happily install a version built for another SDK and the failure surfaces later, in a native build.
3. **Everything else resolves `latest` at install time** — `uniwind`, `convex`, `react-native-gifted-charts`, `react-i18next`, `i18next`, `tailwindcss`, `tailwind-merge`.
4. **Record the outcome.** `scripts/versions.mjs` queries `https://registry.npmjs.org/<pkg>` for `dist-tags.latest` and writes `.expo-stack/resolved-versions.json` into the project — a receipt, not a lockfile. It makes a past run explainable without freezing the next one.
5. **Check drift, don't guess it.** `npx expo install --check` (Expo packages vs SDK), `npx expo-doctor` (config + duplicate native deps), then the manager's own `outdated`.

## The one mandatory pin

Three packages must agree:

- `better-auth`
- `@better-auth/expo`
- `@convex-dev/better-auth`

`@convex-dev/better-auth` supports a **range** of Better Auth versions, and `@better-auth/expo` must match `better-auth` **exactly** — they ship as a set. A mismatch here does not fail at install; it fails at runtime with an opaque session or cookie error.

Derive it, don't guess:

```bash
# what range does the Convex component actually accept?
npm view @convex-dev/better-auth peerDependencies
npm view @convex-dev/better-auth dependencies
```

Then install `better-auth` and `@better-auth/expo` at the same resolved version inside that range. `scripts/versions.mjs` does exactly this; if you are doing it by hand, do it in that order.

## Hard constraints that are not about "latest"

These are real compatibility floors, not preferences:

| Constraint | Why |
|---|---|
| Convex **≥ 1.25** | required by `@convex-dev/better-auth` |
| Uniwind requires **Tailwind v4** | v3 config format is not supported at all |
| Uniwind **Pro** requires Reanimated **4** + `react-native-nitro-modules` | check the Pro compatibility table before upgrading Pro |
| FlashList **v2** requires the New Architecture | v2 is JS-only and dropped size estimates; v1 for old-arch projects |
| TrueSheet **v3** requires Fabric + RN ≥ 0.81 | use 2.x on the old architecture |
| `react-native-ease` needs a **prebuild + recompile** after install | it is native; a JS reload will not pick it up |
| `pressto` peers | `react-native-reanimated`, `react-native-gesture-handler`, `react-native-worklets` |

## Reference snapshot

Taken 2026-07-30. **For sanity-checking only** — if your resolution produced something newer, keep it.

| Package | Then | Note |
|---|---|---|
| `expo` | 57.0.9 (SDK 57) | RN 0.86, React 19.2; SDK 56 = 56.0.18 |
| `uniwind` | 1.10.0 | |
| `convex` | latest | ≥1.25 required |
| `@convex-dev/better-auth` | 0.12.5 | source of the Better Auth range |
| `better-auth` | 1.6.25 | with matching `@better-auth/expo` |
| `react-native-reanimated` | 4.5.3 | |
| `react-native-ease` | 0.7.3 | |
| `@shopify/flash-list` | 2.3.2 | |
| `@shopify/react-native-skia` | 2.10.1 | |
| `@lodev09/react-native-true-sheet` | 3.11.9 | |
| `react-native-keyboard-controller` | 1.22.2 | |
| `react-native-pager-view` | 8.0.4 | |
| `react-native-calendars` | 1.1314.0 | |
| `react-native-gifted-charts` | 1.4.77 | |
| `@react-native-community/datetimepicker` | 9.1.0 | fallback only — Expo UI first |
| `react-i18next` | 17.0.11 | + `i18next`, `expo-localization` |
| `react-native-purchases` | 10.5.0 | + `react-native-purchases-ui` |
| `pressto` | 0.7.0 | |
| `expo-haptics` | 57.0.1 | tracks the SDK |

## Upgrading an existing project

Use `npx expo upgrade`/the SDK upgrade guide (or the `expo/skills` `expo-upgrade` skill) rather than bumping `expo` by hand. Then, in order:

1. Run the SDK's codemods. SDK 56 shipped one for the Expo Router → React Navigation decoupling; skipping it leaves `@react-navigation/*` imports that no longer resolve.
2. `npx expo install --fix`.
3. `npx expo-doctor` — resolve duplicate-native-dependency warnings before building; they are the usual cause of "works in Expo Go, crashes in a dev build".
4. Rebuild native. An SDK bump always requires a new binary; it is never OTA-safe.

## Known regressions worth knowing before you debug

- **Hermes V1 + Reanimated**: 25–30% higher memory use, present in SDK 56 and 57. Real, upstream, not your code.
- **iOS deployment target moved to 16.4 in SDK 56** (was 15.1). Native deps that still declare 15.1 need a config plugin to bump their target, or the build fails at link time.
- **Expo Go from the App Store cannot run SDK 55/56** because of Apple's rules on apps that execute downloaded code. Use a development build; `expo.dev/go` and TestFlight have builds if you truly need Expo Go.
