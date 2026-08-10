// do-it/workflows/build-band.js — one build band as a graph.
//
// Dispatched ONLY from a bare interactive `/do-it:build --workflow`.
// FORBIDDEN inside /do-it:loop and /do-it:ralph — references/workflow-dispatch.md § 6.
//
// What this script does NOT do, deliberately:
//   * no git. The loop thread created the worktrees and owns every branch.
//   * no bookkeeping. Not a box, not a progress line, not the memo.
//   * no gate marker, no archive, no spec delta.
//   * no isolation: 'worktree'. Workflow's worktree is a FRESH TEMPORARY one,
//     auto-removed if unchanged. Do-it needs a named, branch-pinned tree whose
//     commits survive to archive. Using it would discard a no-op change's tree
//     or strand commits on an anonymous branch nobody merges.
//
// What it adds over the Task band, and nothing else: the report edge carries a
// schema, so the shape the dispatcher parses is enforced rather than requested;
// and each task runs on the agent type its layer resolved to.
//
// The contract guarantees only a runId and a completion notification, so the
// band is emitted with log() as BAND_RESULT rather than relying on the return.
//
// args: { pluginRoot, repoRoot, today,
//         tasks: [{ changeId, taskId, layer, text, cwd, paths, baseSha, agentType }] }

export const meta = {
  name: 'do-it-build-band',
  description: 'Build one Do-it band: one subagent per task, each in a worktree the loop thread already created. Writes no bookkeeping.',
  phases: [{ title: 'Build', detail: 'One subagent per task, in parallel, each in its own prepared worktree' }],
}

// Field names are 1:1 with the key:value block authored in references/briefs/
// build-task.md, so build-loop Step 6's table reads identically on both paths.
const REPORT_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['task', 'files', 'tests', 'typecheck', 'lint', 'security', 'commit', 'screenshot', 'checkpoint'],
  properties: {
    task: { type: 'string', description: '{change-id}/{task-id}' },
    files: { type: 'array', items: { type: 'string' } },
    tests: {
      type: 'object',
      additionalProperties: false,
      required: ['status'],
      properties: {
        status: { enum: ['pass', 'fail', 'skipped'] },
        passed: { type: 'integer' },
        failed: { type: 'integer' },
      },
    },
    typecheck: { enum: ['pass', 'fail', 'skipped'] },
    lint: { enum: ['pass', 'fail', 'skipped'] },
    security: {
      type: 'object',
      additionalProperties: false,
      required: ['status'],
      properties: {
        status: { enum: ['clean', 'warn', 'blocking'] },
        detail: {
          type: 'array',
          items: { type: 'string' },
          description: 'Plain English, verbatim from security-check.sh. NEVER compressed.',
        },
      },
    },
    commit: { type: 'string', description: 'sha, or "-" if nothing was committed' },
    screenshot: { type: 'string', description: 'repo-root-relative path, or "-"' },
    reusable: { type: 'string' },
    checkpoint: { type: 'string', description: '"NONE", or plain English describing what stopped you' },
  },
}

// The same precedence build-loop Step 6b applies, so a red band reads the same
// either way. Returns null when the report is green.
function redReason(r) {
  if (!r) return 'no report (agent died or was skipped)'
  const t = (r.tests && r.tests.status) || 'missing'
  const s = (r.security && r.security.status) || 'missing'
  if (t === 'missing' || s === 'missing') return 'malformed report'
  if (!r.commit || r.commit === '-') return 'no commit'
  if (t === 'fail') return 'tests red'
  if (r.typecheck === 'fail') return 'typecheck red'
  if (r.lint === 'fail') return 'lint red'
  if (s === 'blocking') return 'security blocking: ' + ((r.security.detail || []).join('; '))
  if (r.checkpoint && r.checkpoint !== 'NONE') return 'checkpoint: ' + r.checkpoint
  return null
}

const R = args.pluginRoot
const tasks = args.tasks || []

function brief(t) {
  return [
    'Build exactly ONE task, then stop.',
    'Read and follow this brief in full: ' + R + '/references/briefs/build-task.md',
    'Your layer recipe is in: ' + R + '/references/layer-recipes.md  (layer: ' + t.layer + ')',
    '',
    'change-id: ' + t.changeId,
    'task-id: ' + t.taskId,
    'task: ' + t.text,
    'cwd (all edits and the commit happen here): ' + t.cwd,
    'repo_root (screenshot destination ONLY): ' + args.repoRoot,
    'PLUGIN_ROOT: ' + R,
    'paths: ' + t.paths,
    '',
    'You may not write anything under .do-it/ except',
    args.repoRoot + '/.do-it/preview/' + t.changeId + '/' + t.taskId + '.png',
    'If your capture tool is unreachable, report screenshot: "-". Never boot a preview.',
    'Return the structured report.',
  ].join('\n')
}

phase('Build')

const reports = await parallel(
  tasks.map((t) => () =>
    agent(brief(t), {
      label: 'build ' + t.changeId + '/' + t.taskId,
      phase: 'Build',
      schema: REPORT_SCHEMA,
      agentType: t.agentType || 'do-it:builder',
    }),
  ),
)

// ---- the edge: plain JS. The loop thread does everything downstream. ----
const band = tasks.map((t, i) => {
  const r = reports[i]
  return {
    task: t.changeId + '/' + t.taskId,
    cwd: t.cwd,
    baseSha: t.baseSha,
    layer: t.layer,
    report: r,
    reason: redReason(r),
  }
})

const green = band.filter((b) => !b.reason).length
log('band: ' + green + '/' + band.length + ' green')
for (const b of band) {
  if (b.reason) log('  ' + b.task + ' RED — ' + b.reason)
}

// The dispatcher reads the band back from THIS line. It is the contract.
log('BAND_RESULT ' + JSON.stringify({ today: args.today, band }))

return { today: args.today, band }
