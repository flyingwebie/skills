---
description: "Layer one part of the expo-stack onto an existing Expo app"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,bunx:*,bun:*,pnpm:*,yarn:*,npm:*,ls:*,cat:*), Glob, Grep
argument-hint: "<uniwind|convex-auth|i18n|ui-kit|motion|revenuecat|deep-linking|premium> [--dry-run]"
---

# /expo-stack:add

Add one layer to an app that already exists. Brownfield-safe: the script installs and writes **new** files only, and reports the wiring that needs a real edit.

## Features

| Feature | Adds |
|---|---|
| `uniwind` | Uniwind + Tailwind v4 + tailwind-merge, `global.css`, Metro config |
| `convex-auth` | Convex + Better Auth (derived version set), the whole `convex/` wiring, auth client |
| `i18n` | react-i18next + i18next + expo-localization, typed locale files |
| `ui-kit` | FlashList, TrueSheet, keyboard-controller, charts, calendars, pager, Expo UI |
| `motion` | react-native-ease, Reanimated, Skia |
| `revenuecat` | Purchases + paywall UI, entitlement helper |
| `deep-linking` | `+native-intent.tsx` rewrite hook, link helpers, the Universal/App Links checklist |
| `premium` | pressto + expo-haptics press feedback |

## Run it

```bash
node ${CLAUDE_PLUGIN_ROOT}/scripts/add.mjs <feature> --dry-run
```

Show the dry run, then run for real. It prints three things: the install commands, the files it will create, and the wiring it will not do for you.

## The wiring is your job, and that is deliberate

The script never overwrites an existing file. Adding a provider to a live `_layout.tsx`, or wrapping an existing `metro.config.js`, is an **edit** — it has to respect what is already there. A script that blindly copies over those files would silently delete someone's work.

So after the script runs, you make those edits yourself. Read the relevant skill first:

| Feature | Skill | The edit that matters most |
|---|---|---|
| `uniwind` | `expo-stack-styling` | `withUniwindConfig` must be the **outermost** Metro wrapper; import `global.css` from `_layout.tsx`, never the root entry file |
| `convex-auth` | `expo-stack-data-auth` | `ConvexBetterAuthProvider` with `expectAuth: true`; `Stack.Protected` guards; the two distinct Convex origins |
| `i18n` | `expo-stack-i18n` | `import '@/i18n'` at the very top of `_layout.tsx` |
| `ui-kit` | `expo-stack-ui-kit` | `KeyboardProvider` at the root |
| `motion` | `expo-stack-motion` | `react-native-ease` needs a prebuild + recompile |
| `revenuecat` | `expo-stack-monetization` | `configurePurchases()` at the root; needs a dev build |
| `deep-linking` | `expo-stack-deep-linking` | Both platforms' link config, or it silently works on one; hold the link until every gate settles |
| `premium` | `expo-stack-premium-ui` | `PressablesConfig` at the root so one setting governs the app |

## Existing conventions win

If the project already has its own folder layout, filename convention, or state approach, **follow it**. This command adds a capability; it does not migrate a codebase to this plugin's structure. Do not move files into `src/screens/` because the templates use it.

Where the project's existing choice conflicts with a stack rule, say so once and let the user decide. The one exception worth pushing on: if `convex-auth` lands in an app whose `EXPO_PUBLIC_CONVEX_SITE_URL` is wrong, auth simply will not work — fix that rather than shipping it broken.

## After

Run `/expo-stack:doctor` — it checks exactly the wiring this command asks you to do by hand.

Then verify on a device with argent rather than asserting it works. A provider added to the wrong place in the tree throws only at runtime.
