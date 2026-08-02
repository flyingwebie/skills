/**
 * Package-manager detection and command construction.
 *
 * bun is primary; pnpm and yarn are supported; npm is the fallback. Every
 * install in this plugin routes through here so no command string is duplicated
 * per manager — that is what stops a mixed-lockfile repo.
 */
import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { execSync } from 'node:child_process'

export const MANAGERS = ['bun', 'pnpm', 'yarn', 'npm']

const LOCKFILES = {
  'bun.lock': 'bun',
  'bun.lockb': 'bun',
  'pnpm-lock.yaml': 'pnpm',
  'yarn.lock': 'yarn',
  'package-lock.json': 'npm',
}

function onPath(bin) {
  try {
    execSync(`command -v ${bin}`, { stdio: 'ignore' })
    return true
  } catch {
    return false
  }
}

/**
 * Detection order: explicit flag -> lockfile -> packageManager field -> bun ->
 * npm. Anything else risks writing a second lockfile into an existing repo.
 */
export function detectPm({ explicit, cwd = process.cwd() } = {}) {
  if (explicit) {
    if (!MANAGERS.includes(explicit)) {
      throw new Error(`Unknown package manager "${explicit}". One of: ${MANAGERS.join(', ')}`)
    }
    return { pm: explicit, reason: 'explicit --pm flag' }
  }

  for (const [file, pm] of Object.entries(LOCKFILES)) {
    if (existsSync(join(cwd, file))) return { pm, reason: `found ${file}` }
  }

  const pkgPath = join(cwd, 'package.json')
  if (existsSync(pkgPath)) {
    try {
      const field = JSON.parse(readFileSync(pkgPath, 'utf8')).packageManager
      if (field) {
        const pm = String(field).split('@')[0]
        if (MANAGERS.includes(pm)) return { pm, reason: `packageManager field: ${field}` }
      }
    } catch {
      // Unparseable package.json is not our problem here.
    }
  }

  if (onPath('bun')) return { pm: 'bun', reason: 'bun on PATH' }
  return { pm: 'npm', reason: 'fallback' }
}

/** Install declared dependencies. */
export function installCmd(pm) {
  return pm === 'npm' ? 'npm install' : `${pm} install`
}

/** Add packages. `cwd` targets one workspace from the repo root. */
export function addCmd(pm, specs, { dev = false, workspaceName, workspaceDir } = {}) {
  const list = specs.join(' ')
  const devFlag = dev ? (pm === 'npm' ? '--save-dev' : '-D') : ''

  if (workspaceName && workspaceDir) {
    switch (pm) {
      case 'bun':
        return `bun add ${devFlag} --cwd ${workspaceDir} ${list}`.replace(/\s+/g, ' ').trim()
      case 'pnpm':
        return `pnpm --filter ${workspaceName} add ${devFlag} ${list}`.replace(/\s+/g, ' ').trim()
      case 'yarn':
        return `yarn workspace ${workspaceName} add ${devFlag} ${list}`.replace(/\s+/g, ' ').trim()
      case 'npm':
        return `npm install ${devFlag} --workspace ${workspaceName} ${list}`.replace(/\s+/g, ' ').trim()
    }
  }

  const verb = pm === 'npm' ? 'install' : 'add'
  return `${pm} ${verb} ${devFlag} ${list}`.replace(/\s+/g, ' ').trim()
}

/** Run a one-off binary without adding it as a dependency. */
export function dlxCmd(pm, spec, args = '') {
  switch (pm) {
    case 'bun':
      return `bunx --bun ${spec} ${args}`.trim()
    case 'pnpm':
      return `pnpm dlx ${spec} ${args}`.trim()
    case 'yarn':
      return `yarn dlx ${spec} ${args}`.trim()
    default:
      return `npx --yes ${spec} ${args}`.trim()
  }
}

/** Run a script in one workspace. */
export function filterRunCmd(pm, workspaceName, script) {
  switch (pm) {
    case 'bun':
      return `bun run --filter ${workspaceName} ${script}`
    case 'pnpm':
      return `pnpm --filter ${workspaceName} ${script}`
    case 'yarn':
      return `yarn workspace ${workspaceName} ${script}`
    default:
      return `npm run ${script} --workspace ${workspaceName}`
  }
}

/** Run one script across every workspace. */
export function runAllCmd(pm) {
  switch (pm) {
    case 'bun':
      return 'bun run --filter "*"'
    case 'pnpm':
      return 'pnpm -r'
    case 'yarn':
      return 'yarn workspaces foreach -A run'
    default:
      return 'npm run --workspaces --if-present'
  }
}

/**
 * Workspace hoisting requirements. React Native's Metro resolver and the native
 * build systems cannot follow pnpm's isolated symlinks or Yarn PnP, so these
 * files are mandatory, not optional.
 */
export function workspaceFilesFor(pm) {
  switch (pm) {
    case 'pnpm':
      // pnpm ignores the `workspaces` field entirely — it needs the YAML file.
      return ['pnpm-workspace.yaml', '.npmrc']
    case 'yarn':
      return ['.yarnrc.yml']
    default:
      return []
  }
}

export function pmVersion(pm) {
  try {
    return execSync(`${pm} --version`, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] })
      .trim()
      .replace(/^v/, '')
  } catch {
    return null
  }
}

/**
 * The `packageManager` field must carry a concrete version — Corepack rejects
 * "pnpm@latest" outright ("latest is not a valid version"), and under Corepack
 * that failure takes the whole install command down with it.
 *
 * Returns null when the manager is not on PATH, in which case omit the field
 * rather than guessing.
 */
export function packageManagerField(pm) {
  const version = pmVersion(pm)
  return version ? `${pm}@${version}` : null
}
