import type { ConfigContext, ExpoConfig } from 'expo/config'

/**
 * Dynamic config layered on top of app.json.
 *
 * Expo reads app.json first and hands it here as `config`; whatever this
 * function returns is the resolved config. Two rules:
 *
 *  1. ALWAYS spread `...config` (and `...config.ios`, `...config.android`).
 *     Forgetting the spread silently drops everything in app.json.
 *  2. This must export a FUNCTION. A plain object makes Expo ignore app.json.
 *
 * Check the result with `npx expo config --json | jq .name`.
 */

const APP_ID_PREFIX = '{{BUNDLE_ID}}'

type Variant = 'development' | 'preview' | 'production'

// Missing APP_VARIANT falls through to development on purpose: `expo start`,
// `expo run` and `expo prebuild` never ask which variant you meant, and locally
// you almost always want the dev one. Production identity should require asking
// for it — the alternative is quietly writing test data to the real backend.
const variant = (process.env.APP_VARIANT ?? 'development') as Variant

function getAppId(v: Variant) {
  switch (v) {
    case 'development':
      return `${APP_ID_PREFIX}.dev`
    case 'preview':
      return `${APP_ID_PREFIX}.preview`
    case 'production':
      return APP_ID_PREFIX
  }
}

function getAppName(v: Variant) {
  switch (v) {
    case 'development':
      return '{{APP_NAME}} (Dev)'
    case 'preview':
      return '{{APP_NAME}} (Preview)'
    case 'production':
      return '{{APP_NAME}}'
  }
}

export default ({ config }: ConfigContext): ExpoConfig => ({
  ...config,
  name: getAppName(variant),
  slug: config.slug ?? '{{SLUG}}',
  ios: {
    ...config.ios,
    bundleIdentifier: getAppId(variant),
  },
  android: {
    ...config.android,
    package: getAppId(variant),
  },
  extra: {
    ...config.extra,
    // APP_VARIANT is only visible to this config file, so surface it for app code.
    appVariant: variant,
  },
})
