---
description: "Audit an existing Expo project against the expo-stack rules and install the upstream skill packs"
allowed-tools: Read, Bash(node:*,npx:*,bunx:*,bun:*,pnpm:*,yarn:*,npm:*,ls:*,cat:*,curl:*), Glob, Grep
argument-hint: "[--dir .] [--install-skills] [--fix]"
---

# /expo-stack:doctor

Two jobs: check the wiring that mechanically goes wrong, and install the skill packs that own their own domains.

## Run the checks

```bash
node ${CLAUDE_PLUGIN_ROOT}/scripts/doctor.mjs [--dir <path>] [--json]
```

Exits 1 on any ERROR-level finding, so it works as a CI gate.

What it verifies — all of it detectable, none of it requiring judgement:

- **Env** — the two Convex origins are set and distinct (and not swapped); no mixed cloud/self-hosted vars; `BETTER_AUTH_SECRET` not in `.env`; nothing secret-looking in an `EXPO_PUBLIC_*` var.
- **Metro** — `withUniwindConfig` present and outermost; `cssEntryFile` a relative string pointing at a file that exists.
- **Workspace** — pnpm has `node-linker=hoisted` and `pnpm-workspace.yaml`; Yarn ≥2 has `nodeLinker: node-modules`; exactly one lockfile.
- **Better Auth** — `better-auth` and `@better-auth/expo` match exactly.
- **Icons** — no mixed vector-icon packages; flags `@expo/vector-icons`.
- **Linking** — a scheme is declared at all; `associatedDomains` and `intentFilters` are both present or both absent, never one; a hand-written `+native-intent.tsx` passes `/api/auth` through untouched.
- **Convex** — `http.ts` exists and calls `registerRoutes`; `trustedOrigins` contains the app scheme from `app.json`.
- **Source patterns** — `@react-navigation/*` imports, `KeyboardAvoidingView`, `TouchableOpacity`, legacy shadow props, `estimatedItemSize`, interpolation inside a class name. Comment lines are skipped.

Then run the two it cannot replace:

```bash
npx expo install --check    # Expo packages vs the installed SDK
npx expo-doctor             # config problems, duplicate native deps
```

Duplicate-native-dependency warnings are the usual cause of "works in Expo Go, crashes in a dev build". Resolve them before building.

## Install the upstream skill packs

With `--install-skills` the script prints the commands. Run them, then report what was installed:

```bash
npx skills add expo/skills                        # Expo SDK, Router, Expo UI, EAS
npx skills add get-convex/agent-skills            # Convex functions, schema, performance
npx skills add better-auth/skills                 # Better Auth config, plugins, security
npx skills add uni-stack/uniwind                  # Uniwind API, theming, NativeWind migration
npx skills add lodev09/react-native-true-sheet    # TrueSheet
npx skills add revenuecat/ai-toolkit              # RevenueCat paywalls, purchase flow, testing
npx skills add code-with-beto/skills              # Theming, app icon, local builds
npx skills add mobbin/skills                      # Design references (needs a paid Mobbin plan)
```

These are the source of truth for their own APIs. This plugin's skills own the seams between them, the decision tables where two libraries overlap, and the libraries nobody else covers — so installing these makes both sets better, not redundant.

Skip a pack when the project does not use it. Do not install RevenueCat skills into an app with no monetization.

## Fixing

With `--fix`, apply only the changes that are unambiguous and local:

- Add the missing pnpm `.npmrc` / Yarn `.yarnrc.yml` hoisting settings.
- Align `@better-auth/expo` to the installed `better-auth` version.
- Run the vector-icons codemod (`npx @react-native-vector-icons/codemod`), then `npx expo doctor`.
- Run the React Navigation → `expo-router/react-navigation` codemod.

Everything else, report and leave. Rewriting someone's `_layout.tsx` provider tree or replacing every `TouchableOpacity` across an app is a change they should see as a diff and approve, not a side effect of an audit.

State clearly which findings you fixed and which you left, and why.

## Reading the results

A warning is not a defect. `TouchableOpacity` in a codebase that predates this plugin is a migration item, not a bug. Rank by user-visible impact: a swapped Convex origin breaks auth today; a legacy shadow prop looks slightly wrong on Android.

Do not report a clean project as if it were suspicious. If there is nothing to fix, say so in one line.
