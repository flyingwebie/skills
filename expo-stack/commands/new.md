---
description: "Scaffold a production-grade Expo app on the expo-stack (Expo Router + Convex + Better Auth + Uniwind + i18n + onboarding)"
allowed-tools: Read, Write, Edit, Bash(node:*,npx:*,bunx:*,bun:*,pnpm:*,yarn:*,npm:*,ls:*,cat:*,mkdir:*,git:*,docker:*,openssl:*), Glob, Grep
argument-hint: "<app-name> [--pm bun|pnpm|yarn|npm] [--workspace] [--convex cloud|self-hosted] [--no-i18n] [--no-revenuecat]"
---

# /expo-stack:new

Scaffold a new Expo app on this plugin's fixed stack. The generator is a script, not a prompt — deterministic boilerplate, no LLM drift.

## Arguments

`$ARGUMENTS` is parsed as `<app-name> [flags]`.

| Flag | Default | Notes |
|---|---|---|
| `--pm bun\|pnpm\|yarn\|npm` | detected | Detection: lockfile → `packageManager` field → `bun` → `npm` |
| `--workspace` | auto | Forced on when scaffolding inside an existing monorepo |
| `--convex cloud\|self-hosted` | `cloud` | Same app code either way |
| `--convex-package` | off | Convex in `packages/backend` instead of the app |
| `--no-i18n`, `--no-revenuecat` | on | |
| `--app-name`, `--bundle-id`, `--scheme` | derived | |

If no app name is given, ask for one. Do not invent it.

## Ask before scaffolding, but only what matters

Two questions change the output materially and cannot be inferred:

1. **Convex cloud or self-hosted?** If the user has their own Convex deployment (Coolify, Docker, Fly), say self-hosted. Do not assume cloud just because it is the default.
2. **Standalone or workspace?** Check for an existing `pnpm-workspace.yaml` or a `workspaces` field first — if one exists, this is a workspace and there is nothing to ask.

Everything else has a sensible default. Do not interrogate the user about bundle identifiers.

## Run it

```bash
node ${CLAUDE_PLUGIN_ROOT}/scripts/scaffold.mjs --name <app-name> [flags] --dry-run
```

**Show the dry run first.** It prints the resolved versions, the exact install commands, and every file it will write. Then run without `--dry-run`.

The script:

1. Resolves versions from the npm registry — nothing is pinned in the templates. `create-expo-app@latest` picks the SDK; `expo install` resolves each native package against that SDK; the `better-auth` trio is derived from `@convex-dev/better-auth`'s declared range.
2. Writes workspace root files (before install, so `--filter` can resolve the app).
3. Installs — **while `app.json` is still the template's static file**. `expo install` registers config plugins and cannot write to a dynamic `app.config.ts`; it exits non-zero if one exists. This ordering is load-bearing.
4. Clears the template's `src/app` (its `index.tsx`/`explore.tsx` would otherwise remain as real, reachable routes) and writes ours.
5. Merges any config plugins `expo install` registered into our `app.json`.
6. Writes `.expo-stack/resolved-versions.json` as the run's receipt.

## After scaffolding

Walk the user through, in order:

```bash
cd <app-dir>
cp .env.example .env.local
```

Then fill in **two different** Convex origins — this is where people lose an afternoon:

- `EXPO_PUBLIC_CONVEX_URL` — the API origin (`*.convex.cloud`, or port 3210 self-hosted)
- `EXPO_PUBLIC_CONVEX_SITE_URL` — the SITE origin for HTTP actions (`*.convex.site`, or port 3211)

```bash
npx convex dev                                                    # cloud: writes CONVEX_DEPLOYMENT
npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)" # Convex env, never .env
npx expo start --clear
```

For self-hosted, bring up `self-hosted/docker-compose.yml` and generate an admin key first — `self-hosted/SELF-HOSTING.md` has the order.

Tell the user plainly: **TypeScript will report errors until Metro has run once.** Uniwind generates `uniwind-types.d.ts` from the bundler. That is expected, not a broken scaffold.

Finish with `/expo-stack:doctor` to confirm the wiring, then offer `/expo-stack:polish` once there is real UI.

## Then read the skills

The generated code embodies decisions documented in the skills. Load the relevant one before changing any of it:

`expo-stack-architecture` (layout, routes-only rule) · `expo-stack-styling` (Uniwind vs StyleSheet) · `expo-stack-data-auth` (Convex + Better Auth, cloud and self-hosted) · `expo-stack-onboarding` · `expo-stack-i18n` · `expo-stack-motion` · `expo-stack-ui-kit` · `expo-stack-premium-ui` · `expo-stack-monetization` · `expo-stack-versions`

## Do not

- Hardcode a version anywhere. If a version is needed, the script resolves it.
- Restructure the generated layout to match a different convention. It matches Expo's own recommendation.
- Put logic in `src/app` route files. They are one-line re-exports; that is the point.
