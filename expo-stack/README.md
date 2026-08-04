# 📱 expo-stack

Scaffolds a production-grade Expo app on one opinionated stack, and keeps it honest afterwards.

[![Version](https://img.shields.io/badge/version-0.3.0-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Type](https://img.shields.io/badge/type-plugin-8A4FFF?style=flat-square)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Expo SDK](https://img.shields.io/badge/Expo%20SDK-always%20latest-000020?style=flat-square)](https://docs.expo.dev)
[![Backend](https://img.shields.io/badge/Convex-cloud%20or%20self--hosted-16A34A?style=flat-square)](https://convex.dev)
[![Auth](https://img.shields.io/badge/auth-Better%20Auth-EA580C?style=flat-square)](https://better-auth.com)
[![Styling](https://img.shields.io/badge/Uniwind-Tailwind%20v4-38BDF8?style=flat-square)](https://tailwindcss.com)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

> **Codex CLI:** invoke `$expo-stack <new|setup|doctor|add|rebrand|customize-onboarding|configure-monetization|add-language|polish|ship>`. Claude Code keeps `/expo-stack:<workflow>`.

Not a package list — a set of decisions. Everywhere two libraries in this stack overlap, the plugin has already picked one and can tell you why.

```mermaid
flowchart LR
    A["⚡ /expo-stack:new"] --> B{"Convex: cloud or self-hosted?"}
    B --> C{"standalone or workspace?"}
    C --> D["📋 plan shown"]
    D --> E["🏗️ scaffold — Router, Convex, Better Auth, Uniwind, i18n, onboarding"]
    E --> F["🔧 /setup · 🎨 /rebrand · 🚪 /customize-onboarding"]
    F --> G["💰 /configure-monetization · 🌍 /add-language"]
    G --> H["🚀 /ship — premium-UI audit on a real device, then ASO"]
```

## The stack

**Expo Router** (latest SDK) · **Convex** (cloud *or* self-hosted) · **Better Auth** · **Uniwind** (Tailwind v4) · **react-i18next** · onboarding before *and* after sign-in · **Expo UI** first, community packages as fallbacks · **react-native-ease** + **Reanimated** + **Skia** · **FlashList v2** · **react-native-keyboard-controller** · **TrueSheet** · **gifted-charts** · **react-native-calendars** · **pager-view** · **pressto** · **RevenueCat** (optional) · `StyleSheet` where a class name genuinely cannot express the value.

## Requirements

- Node 20+
- One of bun (preferred), pnpm, yarn, npm
- A Convex account (cloud) **or** Docker (self-hosted)
- Xcode / Android Studio for native builds. Most of this stack is native, so **Expo Go will not run it** — you need a development build.

---

## Quick start

```
/expo-stack:new my-app
```

That is the whole thing. It asks two questions it cannot infer (cloud or self-hosted Convex; standalone or workspace), shows you the plan, then builds.

To see the plan without writing anything:

```bash
node ~/.claude/plugins/expo-stack/scripts/scaffold.mjs --name my-app --dry-run
```

The dry run prints the resolved versions, the exact install commands, and every file it would write. Nothing is hidden behind the command.

### After it finishes

```bash
cd my-app
cp .env.example .env.local
```

Fill in **two different** Convex origins. This is the one thing worth slowing down for:

| Variable | Is | Cloud | Self-hosted |
|---|---|---|---|
| `EXPO_PUBLIC_CONVEX_URL` | API origin, used by the Convex client | `https://<name>.convex.cloud` | port **3210** |
| `EXPO_PUBLIC_CONVEX_SITE_URL` | SITE origin (HTTP actions), used by `authClient.baseURL` | `https://<name>.convex.site` | port **3211** |

Swapping them is the most common failure in this stack, and the symptom lies: queries work but sign-in 404s, or auth works but no data arrives.

```bash
npx convex dev                                                     # cloud: writes CONVEX_DEPLOYMENT + generates types
npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)" # Convex env, never .env
npx expo start --clear
```

Self-hosted instead of `convex dev`: bring up `self-hosted/docker-compose.yml`, generate an admin key, then point `CONVEX_SELF_HOSTED_URL` at it. `self-hosted/SELF-HOSTING.md` has the order and the gotchas.

---

## Two things that look broken on first run and are not

**1. `tsc` reports `Cannot find module './_generated/api'`.**
Convex codegen requires a configured deployment — `npx convex codegen` refuses without one. Those errors disappear the moment `npx convex dev` runs once. Do not "fix" them by loosening types in `convex/*.ts`; they are correct.

In CI, order it: point at a deployment → `npx convex codegen` → `tsc`.

**2. There is an `as BetterAuthClientPlugin` assertion in `src/lib/auth-client.ts`.**
Deliberate. With `better-auth` 1.6.x and `@convex-dev/better-auth` 0.12.x the Expo plugin's inferred shape does not structurally satisfy the plugin interface, and without the assertion the error surfaces at `ConvexBetterAuthProvider` — far from its cause. Verified as upstream type friction, not a version skew (single copies of `better-auth`, `@better-auth/core`, `@better-auth/expo`, all matching). Retry removing it after a Better Auth bump.

---

## Commands

Roughly in the order you use them.

| Command | What it does |
|---|---|
| `/expo-stack:new` | Scaffold a new app |
| `/expo-stack:setup` | First run — env, Convex, secrets, dev build, verified on a device |
| `/expo-stack:rebrand` | Name, bundle id, scheme, theme colours, icon, splash |
| `/expo-stack:customize-onboarding` | Design the first-run flow — pre/post sign-in, gating, permissions |
| `/expo-stack:configure-monetization` | RevenueCat — keys, entitlements, paywall, review requirements |
| `/expo-stack:add-language` | Add a locale — typed file, registration, translation, RTL |
| `/expo-stack:add <feature>` | Layer one part of the stack onto an existing app |
| `/expo-stack:polish` | Premium-UI audit — flat buttons, missing empty states, keyboard bugs |
| `/expo-stack:doctor` | Audit a project + install the upstream skill packs |
| `/expo-stack:ship` | App variants, EAS build/submit, OTA discipline, pre-submission checks |

### Typical path

```
/expo-stack:new my-app          # scaffold
/expo-stack:setup               # running on a device, signed in
/expo-stack:rebrand "My App"    # identity + colours
/expo-stack:customize-onboarding
/expo-stack:add-language fr
/expo-stack:polish              # UI quality pass
/expo-stack:ship                # variants, build, submit
```

### `/expo-stack:new`

| Flag | Default | |
|---|---|---|
| `--pm bun\|pnpm\|yarn\|npm` | detected | lockfile → `packageManager` field → bun → npm |
| `--workspace` | auto | forced on inside an existing monorepo |
| `--convex cloud\|self-hosted` | `cloud` | same app code either way |
| `--convex-package` | off | Convex in `packages/backend` instead of the app |
| `--no-i18n` / `--no-revenuecat` | both on | |
| `--app-name` / `--bundle-id` / `--scheme` | derived from the name | |
| `--dry-run` | off | print the plan, write nothing |

### `/expo-stack:add <feature>`

Brownfield-safe: installs, writes **new files only**, never overwrites, and reports the wiring that needs a real edit.

| Feature | Adds |
|---|---|
| `uniwind` | Uniwind + Tailwind v4 + tailwind-merge, `global.css`, Metro config |
| `convex-auth` | Convex + Better Auth, the whole `convex/` wiring, auth client |
| `i18n` | react-i18next + i18next + expo-localization, typed locale files |
| `ui-kit` | FlashList, TrueSheet, keyboard-controller, charts, calendars, pager, Expo UI |
| `motion` | react-native-ease, Reanimated, Skia |
| `revenuecat` | Purchases + paywall UI, entitlement helper |
| `deep-linking` | `+native-intent.tsx` rewrite hook, link helpers, the Universal/App Links checklist |
| `premium` | pressto + expo-haptics press feedback |

It deliberately will not edit your `_layout.tsx` or `metro.config.js` — those are edits that must respect what is already there, so it tells you exactly what to change and leaves it to you.

### `/expo-stack:doctor`

Exits 1 on any error, so it works as a CI gate. Checks:

- Both Convex origins set, distinct, not swapped; no mixed cloud/self-hosted vars; `BETTER_AUTH_SECRET` not in `.env`; nothing secret-looking in an `EXPO_PUBLIC_*` var
- `withUniwindConfig` present and **outermost**; `cssEntryFile` a relative string pointing at a real file
- Workspace hoisting (`node-linker=hoisted` / `nodeLinker: node-modules`); exactly one lockfile
- `better-auth` and `@better-auth/expo` match exactly
- No mixed vector-icon packages
- A URL scheme is declared; `associatedDomains` and `intentFilters` are both present or both absent; `+native-intent.tsx` passes auth callbacks through
- `convex/http.ts` exists and calls `registerRoutes`; `trustedOrigins` contains the app scheme
- Source patterns: `@react-navigation/*` imports, `KeyboardAvoidingView`, `TouchableOpacity`, legacy shadow props, `estimatedItemSize`, interpolation inside a class name

Flags: `--dir <path>`, `--json`, `--install-skills`.

---

## What you get

```
my-app/
├── app.json                 # static base
├── app.config.ts            # dynamic override, switches on APP_VARIANT
├── eas.json                 # development / preview / production profiles
├── metro.config.js          # withUniwindConfig, outermost
├── convex/
│   ├── convex.config.ts · auth.config.ts · auth.ts · http.ts
│   └── schema.ts · users.ts
├── self-hosted/             # only with --convex self-hosted
│   ├── docker-compose.yml   #   Postgres 17 + RustFS + backups + export sweep
│   └── SELF-HOSTING.md
└── src/
    ├── app/                 # ROUTES ONLY — every file re-exports a screen
    │   ├── (onboarding)/    #   pre-sign-in, device-local, skippable
    │   ├── (auth)/          #   sign-in · sign-up
    │   └── (app)/           #   setup/ (post-sign-up) + (tabs)/ NativeTabs
    ├── screens/             # where the real UI lives
    ├── components/          # sheet · chart · date-field(.ios) · empty-state
    │                        # keyboard-spacer · pressable · skeleton
    ├── hooks/use-gradual-animation.ts
    ├── lib/                 # auth-client · onboarding-store · purchases
    ├── i18n/                # typed en/es locales, device detection + override
    └── global.css           # Tailwind v4 theme variants
```

Route files are one-line re-exports on purpose: moving a screen, or presenting it as a sheet *and* a tab, becomes a one-line change instead of an import rewrite.

---

## Always the latest

Nothing is pinned in the generated project. `create-expo-app@latest` picks the SDK, `expo install` resolves every Expo-aware native package to the version Expo validated for that SDK, everything else resolves `latest` at install time, and the run is recorded in `.expo-stack/resolved-versions.json` — a receipt, not a lockfile.

The one mandatory pin is `better-auth` + `@better-auth/expo` + `@convex-dev/better-auth`. They ship as a set, and a mismatch fails at *runtime* with an opaque session error, not at install. The version is **derived** from the Convex component's declared range, never guessed:

```bash
node scripts/versions.mjs     # prints the resolved plan as JSON
```

## Workspaces

bun is primary; pnpm and yarn work; npm is the fallback.

React Native cannot follow pnpm's isolated symlinks or Yarn PnP, so the scaffold writes the hoisting settings your manager needs (`node-linker=hoisted`, `nodeLinker: node-modules`), points Metro's `watchFolders`/`nodeModulesPaths` at the workspace root, and adds `@source` directives to `global.css` for every `packages/*` that ships components — without that last one Tailwind silently never sees those class names and the components render unstyled with no error.

## Convex: cloud or self-hosted

Same app code either way; only the env wiring and the CLI target change.

| | cloud | self-hosted |
|---|---|---|
| CLI target | `CONVEX_DEPLOYMENT` | `CONVEX_SELF_HOSTED_URL` + `CONVEX_SELF_HOSTED_ADMIN_KEY` |
| API origin | `*.convex.cloud` | `CONVEX_CLOUD_ORIGIN`, port 3210 |
| Site origin | `*.convex.site` | `CONVEX_SITE_ORIGIN`, port 3211 |
| Dashboard | dashboard.convex.dev | self-hosted, port 6791, admin key |

**Never set both sets** — Convex refuses to run with a mix, deliberately, so you cannot deploy to the wrong place.

`templates/self-hosted/` ships a Coolify-ready compose: Postgres 17 as the system of record, RustFS for S3-compatible storage with its five buckets created by a one-shot init job, an off-site backup sidecar, and a daily export sweep.

## Skills

Loaded automatically when relevant; read them before changing generated code.

| Skill | Owns |
|---|---|
| `expo-stack-versions` | How versions resolve; the one real pin |
| `expo-stack-architecture` | Layout, routes-only rule, platform extensions, monorepo |
| `expo-stack-styling` | Uniwind vs StyleSheet, native style props, theming |
| `expo-stack-data-auth` | Convex + Better Auth, cloud and self-hosted |
| `expo-stack-onboarding` | Pre/post sign-in flows, gating, persistence |
| `expo-stack-i18n` | react-i18next, device locale, user override |
| `expo-stack-motion` | ease vs Reanimated vs Skia |
| `expo-stack-ui-kit` | Sheets, charts, lists, pickers, calendars, keyboard, pager, icons |
| `expo-stack-premium-ui` | How it **behaves** — the "feels premium" checklist + audit mode |
| `expo-stack-visual-design` | How it **looks** — the eight principles + screenshot-critique loop |
| `expo-stack-deep-linking` | Scheme, Universal/App Links, `+native-intent.tsx`, deferred links |
| `expo-stack-monetization` | RevenueCat, entitlement gating, paywall as a product, trial/pricing decisions |
| `expo-stack-aso` | Store metadata, keywords, screenshots, review prompts, listing localization |

## Composes with the official skill packs

`/expo-stack:doctor --install-skills` installs these rather than re-documenting them:

`expo/skills` · `get-convex/agent-skills` · `better-auth/skills` · `uni-stack/uniwind` · `revenuecat/ai-toolkit` · `lodev09/react-native-true-sheet` · `code-with-beto/skills` · `eronred/aso-skills` · `mobbin/skills`

Ours own the integration seams, the decision tables, and the libraries nobody else covers.

## Mobbin MCP (optional)

With a **paid** Mobbin plan, the UI skills ground layout decisions in shipped products instead of inventing them:

```bash
claude mcp add mobbin --scope user --transport http https://api.mobbin.com/mcp
# then /mcp → mobbin → sign in
```

Entirely optional. Without it the plugin works from its own checklist and says so once.

## Troubleshooting

| Symptom | Cause |
|---|---|
| Queries work, sign-in 404s | The two Convex origins are swapped |
| `Cannot find module './_generated/api'` | `npx convex dev` has not run yet |
| Auth "just stops working" after an update | `better-auth` and `@better-auth/expo` drifted apart |
| Component renders completely unstyled | Class names outside the CSS entry's directory — add `@source` |
| `className` rejected by TypeScript | Third-party component — wrap it with `withUniwind` once |
| `All themes must have the same variables` | A variable exists in one `@variant` block but not the other |
| Purchases silently do nothing | Running in Expo Go — RevenueCat needs a development build |
| Works in Expo Go, crashes in a dev build | Duplicate native deps — run `npx expo-doctor` |
| Animation janky in development | Reproduce in a **release** build first; debug numbers are meaningless |
| Deep link opens the browser, not the app | One platform's link config is missing, or the hosted AASA/assetlinks file is wrong — run `/expo-stack:doctor` |
| Deep link opens the app but lands on the wrong screen | A root-layout gate replaced it. Hold the link until every gate settles, then `replace()` once |

## Credits

Distilled from [Expo's engineering blog](https://expo.dev/blog) — folder structure, app variants, the App&Flow animation benchmark, Router v56 decoupling, OTA practices, vector-icon migration, deferred deep linking, the visual-design principles, the subscription-economics data, and ASO in an AI workflow — and [Code with Beto](https://codewithbeto.dev) (Expo UI tips, native style props, keyboard avoidance, the premium-feel checklist, SDK breakdowns).

Beto also ships `@codewithbeto/ship`, which scaffolds his Platano template — that path needs a Code with Beto Pro subscription, so this plugin scaffolds its own.

## Not included

Analytics, crash reporting and testing — project decisions, not stack decisions.
