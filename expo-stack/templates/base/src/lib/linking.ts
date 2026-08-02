/**
 * Link rewriting, called from src/app/+native-intent.tsx.
 *
 * Keep the logic here rather than in the route folder, and keep it cheap: it
 * runs before the first frame, so anything slow here is startup latency.
 */

/**
 * Short links that expand to a real route. Empty by default — add entries as
 * you add the routes they point at, e.g.
 *
 *   [/^\/i\/([\w-]+)$/, (m) => `/invite/${m[1]}`],
 *
 * A rewrite that targets a route which does not exist yet turns a working link
 * into a 404, so the pair goes in together.
 */
const REWRITES: Array<[RegExp, (m: RegExpMatchArray) => string]> = []

export async function rewriteIncomingPath(path: string, _initial: boolean): Promise<string> {
  for (const [pattern, toRoute] of REWRITES) {
    const match = path.match(pattern)
    if (match) return toRoute(match)
  }

  return path
}

/**
 * Deferred deep linking — the link a user tapped BEFORE installing the app.
 *
 * Both stores drop the URL at the install boundary, so a new user arrives with
 * no trace of the invite or campaign that brought them. Closing that gap needs
 * a service: Detour resolves through this same +native-intent hook, while
 * attribution-first SDKs (AppsFlyer, Branch, Adjust) hand you a raw URL in a
 * detached callback and leave the router glue to you.
 *
 *   npx expo install @swmansion/react-native-detour
 *
 * Then replace the export in +native-intent.tsx with:
 *
 *   import { createDetourNativeIntentHandler } from '@swmansion/react-native-detour/expo-router'
 *   export const redirectSystemPath = createDetourNativeIntentHandler({
 *     fallbackPath: '/',
 *     hosts: [/\.godetour\.link$/i],
 *   })
 *
 * Matching is deterministic on Android (Install Referrer carries a click id)
 * and probabilistic on iOS (the App Store is a privacy boundary), so the
 * no-link path must be a sane default screen — never an error or a dead end.
 *
 * Whatever resolves the link, hold it until every gate in the root layout has
 * settled — intro seen, session loaded, onboarding complete — then replace()
 * once. See skills/expo-stack-deep-linking.
 */
