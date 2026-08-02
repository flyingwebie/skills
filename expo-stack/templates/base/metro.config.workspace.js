// Monorepo Metro config. Used when the app lives at apps/<name>/ in a workspace.
//
// Without watchFolders + nodeModulesPaths, Metro cannot resolve packages hoisted
// to the workspace root, and the errors look like missing modules rather than a
// resolver problem.
//
// eslint-disable-next-line @typescript-eslint/no-var-requires
const path = require('node:path')
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { getDefaultConfig } = require('expo/metro-config')
// eslint-disable-next-line @typescript-eslint/no-var-requires
const { withUniwindConfig } = require('uniwind/metro')

const projectRoot = __dirname
const workspaceRoot = path.resolve(projectRoot, '../..')

const config = getDefaultConfig(projectRoot)

config.watchFolders = [workspaceRoot]
config.resolver.nodeModulesPaths = [
  path.resolve(projectRoot, 'node_modules'),
  path.resolve(workspaceRoot, 'node_modules'),
]
config.resolver.disableHierarchicalLookup = false

// Outermost wrapper. Remember to add an @source directive in global.css for
// every packages/* directory that ships components, or their Tailwind classes
// are silently never generated.
module.exports = withUniwindConfig(config, {
  cssEntryFile: './src/global.css',
  dtsFile: './src/uniwind-types.d.ts',
})
