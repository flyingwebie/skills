// eslint-disable-next-line @typescript-eslint/no-var-requires
const { getDefaultConfig } = require('expo/metro-config')
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { withUniwindConfig } = require('uniwind/metro')

const config = getDefaultConfig(__dirname)

// Add your own Metro modifications here, above the wrapper.

// withUniwindConfig must be the OUTERMOST wrapper. If you add another
// with*Config, it goes inside this call, not around it.
module.exports = withUniwindConfig(config, {
  // Relative path string from the project root. Not absolute, not path.resolve().
  // This location also defines Tailwind's scan root — class names outside this
  // directory are never generated unless you add an @source directive.
  cssEntryFile: './src/global.css',
  dtsFile: './src/uniwind-types.d.ts',
  // Uncomment while debugging styles; it reports web-only CSS that RN cannot apply.
  // debug: true,
})
