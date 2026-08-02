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
    // Must match the `scheme` in app.json, or the deep-link callback is rejected.
    trustedOrigins: ['{{SCHEME}}://'],
    database: authComponent.adapter(ctx),
    emailAndPassword: {
      enabled: true,
      requireEmailVerification: false,
    },
    // BETTER_AUTH_SECRET comes from Convex env, never from .env:
    //   npx convex env set BETTER_AUTH_SECRET="$(openssl rand -base64 32)"
    plugins: [expo(), convex({ authConfig })],
  })

export const getCurrentUser = query({
  args: {},
  handler: async (ctx) => authComponent.getAuthUser(ctx),
})
