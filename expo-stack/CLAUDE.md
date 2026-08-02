# expo-stack — Project Rules

Router plus the non-negotiables. Domain detail lives in the skills; when this file seems to conflict with a skill, the skill wins.

## The stack (fixed, not a menu)

| Layer | Choice |
|---|---|
| App shell | Expo (latest SDK) + Expo Router, `src/app` routes-only |
| Styling | Uniwind (Tailwind v4) + `StyleSheet` for truly dynamic values |
| Backend | Convex — **cloud or self-hosted**, same app code |
| Auth | Better Auth via `@convex-dev/better-auth` + `@better-auth/expo` |
| i18n | `react-i18next` + `i18next` + `expo-localization` |
| Native UI | **Expo UI first**; community packages as documented fallbacks |
| Motion | `react-native-ease` (enter/exit, state) · Reanimated (gesture, layout, interruptible) · Skia (canvas) |
| Lists | `@shopify/flash-list` v2 |
| Monetization | RevenueCat (optional) |

## Entry points

| Command | When |
|---|---|
| `/expo-stack:new` | Greenfield app (or a new app inside an existing monorepo) |
| `/expo-stack:setup` | Straight after `new` — env, Convex, secrets, dev build, device verification |
| `/expo-stack:rebrand` | Name, bundle id, scheme, theme colours, icon, splash |
| `/expo-stack:customize-onboarding` | Reshape the first-run flow |
| `/expo-stack:configure-monetization` | RevenueCat wiring, entitlements, paywall |
| `/expo-stack:add-language` | Add a locale |
| `/expo-stack:add <feature>` | Layer one part of the stack onto an existing Expo app |
| `/expo-stack:polish` | Premium-UI audit of an existing app |
| `/expo-stack:doctor` | Audit an existing project + install the upstream skill packs |
| `/expo-stack:ship` | App variants, EAS build/submit, OTA discipline |

Scripts back the mechanical half of several of these: `scaffold.mjs`, `versions.mjs`, `doctor.mjs`, `add.mjs`, `rebrand.mjs`, `add-language.mjs`. All take `--dry-run`. Show the dry run before running for real.

## Non-negotiables (all paths)

1. **Never hardcode a package version in generated code.** Expo-aware packages go in via `expo install`; everything else resolves `latest` at scaffold time. `scripts/versions.mjs` owns resolution and writes `.expo-stack/resolved-versions.json` as the receipt. The single mandatory pin is `better-auth` ↔ `@better-auth/expo` ↔ `@convex-dev/better-auth` — derive it from the component's peer range, never guess. See `skills/expo-stack-versions`.
2. **`src/app` holds routes only.** Every route file is a thin re-export of a `src/screens/*` component. No state, no fetching, no layout logic in a route file. Exactly two non-screen files are allowed there and both stay thin: `+api.ts` (logic in `src/server/`) and `+native-intent.tsx` (logic in `src/lib/`).
3. **Platform extensions over `Platform.OS` branches** for anything more than a one-liner: `.ios.tsx`, `.android.tsx`, `.native.tsx`, `.web.tsx`. A default (extension-less) file must always exist.
4. **`withUniwindConfig` is the outermost Metro wrapper.** Any other `with*Config` goes inside it.
5. **Never mix Convex cloud and self-hosted env vars.** `CONVEX_DEPLOYMENT` and `CONVEX_SELF_HOSTED_URL` are mutually exclusive — Convex refuses to run with both, and that guard is a feature.
6. **`EXPO_PUBLIC_CONVEX_URL` ≠ `EXPO_PUBLIC_CONVEX_SITE_URL`.** The client uses the API origin; Better Auth's `baseURL` uses the **site** origin (HTTP actions). Swapping them is the most common failure in this stack.
7. **Secrets live in Convex env, not `.env`.** `npx convex env set BETTER_AUTH_SECRET=...`. Only `EXPO_PUBLIC_*` is inlined into the client bundle.
8. **One lockfile.** Detect the package manager once (`--pm` → lockfile → `packageManager` field → `bun` → `npm`) and route every install through it.
9. **Prefer native RN style props over a library**: `boxShadow`, `gap`, `filter`, `mixBlendMode`, experimental `backgroundImage` linear-gradient. See `skills/expo-stack-styling` — this is the single most common category of AI-generated mistake in React Native.
10. **Restraint in motion.** Enter/exit and state transitions only, unless the user asks for more. Reproduce jank in a **release** build before optimizing anything.
11. **No visual judgement without a screenshot.** Layout, balance and hierarchy cannot be assessed by reading JSX. Run the app, capture the screen, critique it by principle name — or state that the visual pass did not run. See `expo-stack-visual-design`.

## Compose, don't duplicate

The official packs own their own API surface. Install them (`/expo-stack:doctor`) and defer:

| Domain | Upstream pack |
|---|---|
| Expo SDK, Router, Expo UI, EAS | `expo/skills` |
| Convex functions, schema, perf | `get-convex/agent-skills` |
| Better Auth config, plugins, security | `better-auth/skills` |
| Uniwind API, theming, migration | `uni-stack/uniwind` |
| RevenueCat paywalls, testing | `revenuecat/ai-toolkit` |
| TrueSheet | `lodev09/react-native-true-sheet` |
| Theming, app icon, local builds | `code-with-beto/skills` |
| ASO audit, keyword research, metadata | `eronred/aso-skills` |
| Design references (paid plan) | `mobbin/skills` + Mobbin MCP |

Our skills own the **seams** (Convex ↔ Better Auth ↔ Router guards ↔ onboarding ↔ i18n), the **decision tables** where two libraries overlap, and the libraries nobody publishes a skill for.

## Skill map

| Skill | Owns |
|---|---|
| `expo-stack-versions` | How versions resolve; the one real pin |
| `expo-stack-architecture` | Folder layout, routes-lean rule, platform extensions, monorepo |
| `expo-stack-styling` | Uniwind vs StyleSheet, native style props, theming |
| `expo-stack-data-auth` | Convex + Better Auth wiring, cloud **and** self-hosted |
| `expo-stack-onboarding` | Pre/post sign-in onboarding, gating, persistence |
| `expo-stack-i18n` | react-i18next setup, device locale, user override |
| `expo-stack-motion` | ease vs Reanimated vs Skia |
| `expo-stack-ui-kit` | Sheets, charts, lists, pickers, calendars, keyboard, pager, icons |
| `expo-stack-premium-ui` | How it **behaves** — the "feels premium" checklist + audit mode |
| `expo-stack-visual-design` | How it **looks** — the eight principles + screenshot-critique loop |
| `expo-stack-deep-linking` | Scheme, Universal/App Links, `+native-intent.tsx`, deferred links |
| `expo-stack-monetization` | RevenueCat, entitlement gating, paywall as a product, trial/pricing decisions |
| `expo-stack-aso` | Store metadata, keywords, screenshots, review prompts, listing localization |

## Verification is not optional

A change to visible UI is not done until it has been seen running. Drive the real app with **argent** (`list-devices` → `boot-device` → `launch-app` → `describe` → `gesture-tap`). Never derive tap coordinates from a screenshot.
