// do-it/workflows/map-codebase.js — /do-it:map Steps 4-7 as a graph.
//
// Dispatched ONLY from a bare interactive /do-it:map. See references/workflow-dispatch.md.
//
// Steps 1-3 stay in the command thread and are not convertible: prior-state
// detection, the Refresh/Update/Skip question, and the migration confirmation
// all need a human. A background run cannot prompt, and guessing there would
// silently overwrite someone's prior planning state.
//
// What this buys over the Task band, and nothing else:
//   * schema — "return ONLY {files, line_counts}" stops being a promise in prose.
//     That promise is what makes "the orchestrator never reads the mapped
//     documents" true, and today nothing enforces it.
//   * tiering — CONCERNS.md is the only genuinely judgment-shaped output here.
//     It runs deep while the two manifest-reading focuses run cheap.
//
// args: { pluginRoot, headSha, mappedAt, scope, focus?, pathScopeHint?,
//         subagentConcurrency?, knowledgeMaintenance?, migrated?, backup? }

export const meta = {
  name: 'do-it-map-codebase',
  description: 'Map a brownfield codebase into .do-it/codebase/ with four schema-enforced, model-tiered mappers.',
  phases: [
    { title: 'Map', detail: 'Focus mappers write the seven files, chunked to the configured concurrency' },
    { title: 'Repair', detail: 'Re-stamp any file that came back without valid frontmatter' },
    { title: 'Seed', detail: 'Optional docs/ seed from the map module list' },
  ],
}

const R = args.pluginRoot
const FM =
  'last_mapped_commit: ' + args.headSha +
  '\nlast_mapped_at: ' + args.mappedAt +
  '\nscope: ' + args.scope

const MAPPER_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['focus', 'files'],
  properties: {
    focus: { enum: ['tech', 'arch', 'quality', 'concerns'] },
    files: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['path', 'lines', 'frontmatter_ok'],
        properties: {
          path: { type: 'string' },
          lines: { type: 'integer' },
          frontmatter_ok: { type: 'boolean' },
        },
      },
    },
    modules: { type: 'array', items: { type: 'string' } },
  },
}

const FOCUS = [
  { key: 'tech', files: 'STACK.md, INTEGRATIONS.md', model: 'haiku', effort: 'low' },
  { key: 'arch', files: 'ARCHITECTURE.md, STRUCTURE.md', model: 'sonnet', effort: 'medium' },
  { key: 'quality', files: 'CONVENTIONS.md, TESTING.md', model: 'sonnet', effort: 'low' },
  { key: 'concerns', files: 'CONCERNS.md', model: 'opus', effort: 'high' },
]

const wanted = args.focus ? FOCUS.filter((f) => f.key === args.focus) : FOCUS

// subagent_concurrency must cap this fan-out, or the setting is a lie in the very
// script meant to honour it. Workflow's own cap (min(16, cores-2)) is separate.
const W = Math.max(1, args.subagentConcurrency || 4)

phase('Map')

const reports = []
for (let i = 0; i < wanted.length; i += W) {
  const batch = wanted.slice(i, i + W)
  const got = await parallel(
    batch.map((f) => () =>
      agent(
        'Read ' + R + '/references/briefs/map-focus.md and follow it exactly.\n' +
        'FOCUS: ' + f.key + '\n' +
        'FILES YOU OWN (write these, nothing else): .do-it/codebase/{' + f.files + '}\n' +
        'TEMPLATES: ' + R + '/references/map-templates.md\n' +
        'FRONTMATTER (verbatim, do not invent values):\n' + FM + '\nfocus: ' + f.key + '\n' +
        'PATH_SCOPE_HINT: ' + (args.pathScopeHint || '(none - full repo)') + '\n' +
        'Write the files to disk. Return only the structured result - never document contents.',
        { label: 'map:' + f.key, phase: 'Map', schema: MAPPER_SCHEMA, model: f.model, effort: f.effort },
      ),
    ),
  )
  for (const g of got) reports.push(g)
}

// ---- edges: plain JS, zero tokens ----
const ok = reports.filter(Boolean)
const missing = wanted
  .filter((f) => !ok.some((r) => r.focus === f.key))
  .map((f) => f.key)

const unstamped = ok.flatMap((r) =>
  r.files.filter((x) => !x.frontmatter_ok).map((x) => x.path),
)

if (unstamped.length) {
  phase('Repair')
  await agent(
    'Prepend exactly this frontmatter block to each file below, replacing any partial block. ' +
    'Do not touch the body.\n---\n' + FM + '\n---\nFiles: ' + unstamped.join(' ') +
    '\nReturn "stamped ' + unstamped.length + '".',
    { label: 'stamp-repair', phase: 'Repair', model: 'haiku', effort: 'low' },
  )
}

const modules = Array.from(new Set(ok.flatMap((r) => r.modules || [])))

if (args.knowledgeMaintenance && modules.length) {
  phase('Seed')
  await agent(
    'Seed the LLM Wiki from the codebase map that now exists on disk. Follow ' +
    R + '/skills/map-codebase/SKILL.md Step 7 exactly.\n' +
    '1. Copy ' + R + '/references/docs-template/ into docs/ (skip entirely if docs/index.md already exists).\n' +
    '2. Fill docs/overview.md from .do-it/codebase/ARCHITECTURE.md + STACK.md — one paragraph plus links.\n' +
    '3. Stub docs/entities/<module>.md for each of: ' + modules.join(', ') + '\n' +
    '   Each: name, one-line role, key paths. Nothing more.\n' +
    '4. Stamp every seeded page with last_verified: ' + args.mappedAt + ' and index it in docs/index.md.\n' +
    '5. Append one bootstrap-from-map entry to docs/log.md, shape per ' +
    R + '/skills/llm-wiki/references/log-format.md\n' +
    '6. Run ' + R + '/scripts/wiki-check.sh and fix everything it prints. Finish only at zero findings.\n' +
    'Write docs/ only. Never .do-it/**. Return "seeded {N} pages" and nothing else.',
    { label: 'wiki-seed', phase: 'Seed', model: 'sonnet', effort: 'medium' },
  )
}

// The run is BACKGROUND, so Step 8's report is emitted from in here — the command
// thread has nothing to relay at return time.
const files = ok.flatMap((r) => r.files)
log(
  'Mapped ' + files.length + ' files into .do-it/codebase/ — ' +
  files.map((f) => f.path + ' ' + f.lines + ' lines').join(', '),
)
log('Mode:     ' + (args.focus ? 'fast --focus ' + args.focus : 'full'))
log('Scope:    ' + args.scope)
log('Migrated: ' + (args.migrated || 'none') + '   Backup: ' + (args.backup || 'n/a'))
log('Wiki seed: ' + (args.knowledgeMaintenance ? (modules.length ? 'complete' : 'existing') : 'deferred'))
log('Next: /do-it:prd to write the PRD against this map, or /do-it:do to route.')
if (missing.length) {
  log('FOCUS FAILED: ' + missing.join(', ') + ' — rerun /do-it:map --fast --focus <key>')
}

return { files, missing, modules, unstamped_repaired: unstamped.length }
