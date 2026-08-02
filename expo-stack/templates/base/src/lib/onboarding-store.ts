import { useCallback, useSyncExternalStore } from 'react'
import Storage from 'expo-sqlite/kv-store'

/**
 * Device-local "has seen the intro" flag.
 *
 * expo-sqlite/kv-store over AsyncStorage because it has a synchronous read: the
 * first frame can be decided without an await, which is exactly what a launch
 * gate needs. Not SecureStore — this is not a secret, and its reads are slower.
 *
 * Per-install, not per-user. The post-sign-up flow's completion lives in Convex
 * (profiles.onboardingCompletedAt) so it survives a reinstall.
 */
const KEY = 'has-seen-intro'

const listeners = new Set<() => void>()

function subscribe(listener: () => void) {
  listeners.add(listener)
  return () => listeners.delete(listener)
}

export const hasSeenIntro = () => Storage.getItemSync(KEY) === '1'

export function markIntroSeen() {
  Storage.setItemSync(KEY, '1')
  listeners.forEach((l) => l())
}

/** Reads synchronously on first render, and re-renders when the flag is set. */
export function useHasSeenIntro() {
  return useSyncExternalStore(subscribe, hasSeenIntro, hasSeenIntro)
}

export function useMarkIntroSeen() {
  return useCallback(markIntroSeen, [])
}
