import { rewriteIncomingPath } from '@/lib/linking'

/**
 * Expo Router calls this with every incoming URL BEFORE the first screen
 * mounts. It is the only place a link can be rewritten without racing the
 * navigation tree, and it is router configuration rather than a screen — so it
 * is one of the two files allowed in src/app that does not render anything.
 *
 * Two rules:
 *   1. Never throw. This runs on the launch path with no error boundary above.
 *   2. Let auth callbacks through untouched. Rewriting one breaks OAuth in a
 *      way that looks like an outage at the provider.
 */
const isAuthCallback = (path: string) => path.startsWith('/api/auth')

export async function redirectSystemPath({
  path,
  initial,
}: {
  path: string
  /** true on a cold launch, false when the app was already running. */
  initial: boolean
}): Promise<string> {
  if (isAuthCallback(path)) return path

  try {
    return await rewriteIncomingPath(path, initial)
  } catch {
    return '/'
  }
}
