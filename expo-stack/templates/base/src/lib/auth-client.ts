import { createAuthClient } from 'better-auth/react'
import type { BetterAuthClientPlugin } from 'better-auth/client'
import { convexClient } from '@convex-dev/better-auth/client/plugins'
import { expoClient } from '@better-auth/expo/client'
import Constants from 'expo-constants'
import * as SecureStore from 'expo-secure-store'

/**
 * baseURL is the Convex SITE origin (HTTP actions), not the API origin.
 *
 *   EXPO_PUBLIC_CONVEX_URL       -> API   (cloud: *.convex.cloud  | self-hosted: :3210)
 *   EXPO_PUBLIC_CONVEX_SITE_URL  -> SITE  (cloud: *.convex.site   | self-hosted: :3211)
 *
 * Swapping them is the most common failure in this stack: queries work but
 * sign-in 404s, or auth works but no data arrives.
 */
export const authClient = createAuthClient({
  baseURL: process.env.EXPO_PUBLIC_CONVEX_SITE_URL,
  plugins: [
    // The assertion is deliberate and load-bearing. With better-auth 1.6.x and
    // @convex-dev/better-auth 0.12.x, the Expo plugin's inferred shape does not
    // structurally satisfy BetterAuthClientPlugin, and without the assertion the
    // error surfaces confusingly at ConvexBetterAuthProvider instead of here.
    // Everything is installed at matching versions — this is upstream type
    // friction, not a version skew. Retry removing it after a Better Auth bump.
    expoClient({
      scheme: Constants.expoConfig?.scheme as string,
      storagePrefix: Constants.expoConfig?.scheme as string,
      // The OS keychain/keystore. Do not substitute AsyncStorage — session
      // tokens would be stored in plaintext.
      storage: SecureStore,
    }) as BetterAuthClientPlugin,
    convexClient(),
  ],
})
