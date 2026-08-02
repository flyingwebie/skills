---
name: expo-stack-data-auth
description: Wiring Convex and Better Auth into an Expo Router app — cloud or self-hosted Convex, the expo/convex client plugins, route guards, and env-var discipline. Use when setting up or debugging auth, adding a Convex function or schema, choosing between cloud and self-hosted, or when sessions, cookies, redirects or convex env vars misbehave.
---

# Convex + Better Auth

Defer to `get-convex/agent-skills` for Convex functions, schema and query performance, and to `better-auth/skills` for Better Auth options, plugins and security. This skill owns the **seam**: how the two meet inside an Expo Router app, and the env wiring that differs between cloud and self-hosted.

## Deployment target: cloud or self-hosted

**The app code is identical.** Only the env vars and the CLI's target change.

| | cloud | self-hosted |
|---|---|---|
| CLI target | `CONVEX_DEPLOYMENT` (`CONVEX_DEPLOY_KEY` in CI) | `CONVEX_SELF_HOSTED_URL` + `CONVEX_SELF_HOSTED_ADMIN_KEY` |
| API origin → `EXPO_PUBLIC_CONVEX_URL` | `https://<name>.convex.cloud` | backend `CONVEX_CLOUD_ORIGIN`, port **3210** |
| Site origin (HTTP actions) → `EXPO_PUBLIC_CONVEX_SITE_URL` | `https://<name>.convex.site` | backend `CONVEX_SITE_ORIGIN`, port **3211** |
| Dashboard | dashboard.convex.dev | self-hosted, port **6791**, authenticated with the admin key |
| Admin key | n/a | `docker compose exec backend ./generate_admin_key.sh` |

**Never set both sets.** Convex refuses to run with a mix of cloud and self-hosted vars, specifically so you cannot deploy to the wrong place. If you see that error, you have leftovers in `.env.local` — that is the guard working, not a bug.

Once either set is in place, `npx convex dev`, `convex deploy`, `convex env set` and codegen behave the same.

## The two origins — the failure everyone hits

- `EXPO_PUBLIC_CONVEX_URL` → the **API** origin. Used by `ConvexReactClient`.
- `EXPO_PUBLIC_CONVEX_SITE_URL` → the **site** origin (HTTP actions). Used by `authClient.baseURL`, and it is where Better Auth's routes are mounted.

On cloud they differ only by TLD, which makes them easy to swap and hard to notice. Self-hosted they are two unrelated FQDNs on two ports. Symptoms of a swap: queries work but sign-in 404s, or auth works but no data arrives. **Check this first** whenever auth misbehaves.

## Wiring

### `convex/convex.config.ts`

```ts
import { defineApp } from 'convex/server'
import betterAuth from '@convex-dev/better-auth/convex.config'

const app = defineApp()
app.use(betterAuth)

export default app
```

### `convex/auth.config.ts`

```ts
import { getAuthConfigProvider } from '@convex-dev/better-auth/auth-config'
import type { AuthConfig } from 'convex/server'

export default {
  providers: [getAuthConfigProvider()],
} satisfies AuthConfig
```

### `convex/auth.ts`

```ts
import { createClient, type GenericCtx } from '@convex-dev/better-auth'
import { convex } from '@convex-dev/better-auth/plugins'
import { betterAuth } from 'better-auth/minimal'
import { expo } from '@better-auth/expo'
import { components } from './_generated/api'
import type { DataModel } from './_generated/dataModel'
import { query } from './_generated/server'
import authConfig from './auth.config'

export const authComponent = createClient<DataModel>(components.betterAuth)

export const createAuth = (ctx: GenericCtx<DataModel>) =>
  betterAuth({
    trustedOrigins: ['myapp://'],          // must match app.json `scheme`
    database: authComponent.adapter(ctx),
    emailAndPassword: { enabled: true, requireEmailVerification: false },
    plugins: [expo(), convex({ authConfig })],
  })

export const getCurrentUser = query({
  args: {},
  handler: async (ctx) => authComponent.getAuthUser(ctx),
})
```

### `convex/http.ts`

```ts
import { httpRouter } from 'convex/server'
import { authComponent, createAuth } from './auth'

const http = httpRouter()
authComponent.registerRoutes(http, createAuth)

export default http
```

Without this file there are no auth endpoints at all — everything else looks correct and nothing works.

### `src/lib/auth-client.ts`

```ts
import { createAuthClient } from 'better-auth/react'
import { convexClient } from '@convex-dev/better-auth/client/plugins'
import { expoClient } from '@better-auth/expo/client'
import Constants from 'expo-constants'
import * as SecureStore from 'expo-secure-store'

export const authClient = createAuthClient({
  baseURL: process.env.EXPO_PUBLIC_CONVEX_SITE_URL,   // SITE origin
  plugins: [
    expoClient({
      scheme: Constants.expoConfig?.scheme as string,
      storagePrefix: Constants.expoConfig?.scheme as string,
      storage: SecureStore,
    }),
    convexClient(),
  ],
})
```

`expo-secure-store` is the cookie store — the OS keychain/keystore, not AsyncStorage. Do not substitute AsyncStorage; session tokens would land in plaintext.

**The `as BetterAuthClientPlugin` assertion on `expoClient(...)` is deliberate.** With `better-auth` 1.6.x and `@convex-dev/better-auth` 0.12.x, the Expo plugin's inferred shape does not structurally satisfy `BetterAuthClientPlugin`, and without the assertion the error surfaces at `ConvexBetterAuthProvider` in `_layout.tsx` — far from its cause and very hard to read. Import the type from `better-auth/client` (not `better-auth/react`). This is upstream type friction, not a version skew: verify with `npm ls better-auth @better-auth/core @better-auth/expo` that there is exactly one copy of each at matching versions, and if so, leave the assertion. Retry removing it after a Better Auth bump.

## Typechecking before the first `convex dev`

`convex/_generated/` does not exist until Convex codegen has run, and **codegen requires a configured deployment** — `npx convex codegen` fails with `No CONVEX_DEPLOYMENT set`. So on a fresh clone `tsc` reports "Cannot find module './_generated/api'" until someone runs `npx convex dev` once.

That means `_generated` cannot be committed-around or stubbed in CI without cost. Order CI as: provision/point at a deployment → `npx convex codegen` → `tsc`. Do not "fix" the errors by loosening types in `convex/*.ts`; they are correct and they disappear the moment codegen runs.

### `src/app/_layout.tsx`

```tsx
import { ConvexReactClient } from 'convex/react'
import { ConvexBetterAuthProvider } from '@convex-dev/better-auth/react'
import { authClient } from '@/lib/auth-client'

const convex = new ConvexReactClient(process.env.EXPO_PUBLIC_CONVEX_URL!, {
  expectAuth: true,
  unsavedChangesWarning: false,
})

export default function RootLayout() {
  return (
    <ConvexBetterAuthProvider client={convex} authClient={authClient}>
      {/* … */}
    </ConvexBetterAuthProvider>
  )
}
```

`expectAuth: true` makes the client wait for a token instead of firing unauthenticated queries on launch — without it you get a burst of failures on every cold start.

## Route guards

All routes always exist in Expo Router; access is a runtime concern. Use `Stack.Protected` with a `guard`:

```tsx
const { data: session, isPending } = authClient.useSession()

<Stack>
  <Stack.Protected guard={!!session}>
    <Stack.Screen name="(app)" />
  </Stack.Protected>
  <Stack.Protected guard={!session}>
    <Stack.Screen name="(auth)" />
  </Stack.Protected>
</Stack>
```

Hold the splash screen until `isPending` resolves. Skipping that produces a visible flash of the sign-in screen for already-authenticated users on every launch — the cheapest quality bug to fix and the most noticeable.

A deep link into a protected route redirects to sign-in; preserve the intended destination and resume after auth. Presenting sign-in as a `formSheet` over the current screen keeps the destination on the stack for free — see `expo-stack-ui-kit`.

## Env vars and secrets

```bash
# cloud
npx convex dev                                   # writes CONVEX_DEPLOYMENT

# self-hosted (.env.local)
CONVEX_SELF_HOSTED_URL=https://convex-api.example.com
CONVEX_SELF_HOSTED_ADMIN_KEY=…

# either way — server secrets go in Convex, not .env
npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)"
```

Rules:

- Only `EXPO_PUBLIC_*` is inlined into the client bundle. Anything else in `.env` is invisible to app code — and anything secret in an `EXPO_PUBLIC_*` var is shipped to every user's device.
- `BETTER_AUTH_SECRET` and OAuth client secrets belong in Convex env (`convex env set`), never in `.env` or `app.config.ts`.
- Social redirect URIs use the **site** origin: `<site-origin>/api/auth/callback/<provider>`.
- Offering Google sign-in on iOS obliges you to offer Sign in with Apple. This is an App Review rejection, discovered late, costing a full review cycle.

## Convex query patterns in components

`useQuery` returns `undefined` while loading — not `null`, not an empty array. Handle it explicitly at every call site; treating it as "no data" renders an empty state during every load. See `expo-stack-premium-ui`.

```tsx
const items = useQuery(api.items.list)
if (items === undefined) return <Skeleton />
if (items.length === 0) return <EmptyState />
```

## Self-hosted operations

`templates/self-hosted/` ships a working Coolify compose. The parts that bite later:

- **Pin `convex-backend` and `convex-dashboard` to the same image digest** and upgrade them together. They are versioned as a pair, and a backend release can require SQL migrations against Postgres — migrate, then bump both.
- **`POSTGRES_URL` carries no database name.** Convex derives the database from `INSTANCE_NAME` with dashes converted to underscores. If the pre-created `POSTGRES_DB` does not match that transform, Convex quietly creates a second, empty database and your data appears to vanish.
- **`DO_NOT_REQUIRE_SSL=true` is only valid on an internal Docker network.** Never carry it to a managed or remote Postgres.
- **Keep Postgres next to the backend.** Cross-region DB latency dominates every query; nothing in the app can compensate.
- **The backend is single-node.** Scale vertically.
- **The admin key also authenticates the dashboard** — treat it as a per-environment secret and generate a distinct one per environment.
- **Back up off-site.** The backup sidecar needs its own admin key and an external S3/R2 target; backing up into the same RustFS instance protects against nothing. Prune leftover export archives from `/convex/data/storage/exports` or they accumulate after every run.
- Storage needs five buckets: `convex-snapshot-exports`, `convex-snapshot-imports`, `convex-modules`, `convex-user-files`, `convex-search-indexes`.

Self-hosted covers the cloud product's free-tier feature set; the hosted product is what is optimised for scale.
