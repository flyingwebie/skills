import { Platform } from 'react-native'
import Purchases from 'react-native-purchases'

/**
 * RevenueCat is native — it does NOT work in Expo Go. You need a development
 * build, and a rebuild after installing. If purchases silently do nothing,
 * check that first; the error message does not say so.
 *
 * The public SDK keys are designed to ship in the client, so EXPO_PUBLIC_* is
 * correct here. The RevenueCat SECRET key is not — put that in Convex env if a
 * Convex action ever calls the REST API.
 */
export function configurePurchases() {
  const apiKey = Platform.select({
    ios: process.env.EXPO_PUBLIC_RC_IOS_KEY,
    android: process.env.EXPO_PUBLIC_RC_ANDROID_KEY,
  })

  // No key means web, or a build without monetization. Not an error.
  if (!apiKey) return

  Purchases.configure({ apiKey })
}

/**
 * Gate on ENTITLEMENT identifiers, never on product identifiers and never on a
 * cached local boolean. A cached flag survives a cancelled subscription and
 * breaks restore-on-a-new-device; an entitlement lets you change pricing, add
 * plans and run promos without shipping an update.
 */
export async function hasEntitlement(entitlementId = 'pro') {
  const info = await Purchases.getCustomerInfo()
  return info.entitlements.active[entitlementId] !== undefined
}
