// do-it/workflows/retrospect.js — /do-it:retrospect as a graph.
//
// Dispatched ONLY from a manual, interactive /do-it:retrospect with no loop in
// flight. The automatic archive-barrier run stays on the Task path permanently:
// Workflow returns a runId immediately, so a background promoter would be
// writing AGENTS.md and .do-it/progress.md while the loop thread writes the memo
// and the next band's progress lines. See references/workflow-dispatch.md § 6.
//
// What this buys: the AGENTS.md admission threshold's criterion (b) is
// COMPARATIVE over the whole candidate set, and today one serial agent
// discovers candidates one at a time and grades each in isolation — the exact
// machine that produces the skill's own named anti-pattern, promoting one-off
// trivia. Four miners gather in parallel, the merge is plain JS, and one writer
// spends its whole budget on tags, wording, and eviction.
//
// The miners are PROMPT-CONSTRAINED read-only, not structurally read-only. A
// workflow agent gets the normal tool set; there is no read-only mode. The
// promoter is the sole writer by phase order, not by sandboxing.
//
// args: { pluginRoot, today, since?, changeId? }

export const meta = {
  name: 'do-it-retrospect',
  description: 'Mine a run with read-only miners, dedupe and rank in JS, promote with a single writer.',
  phases: [
    { title: 'Mine', detail: 'Four read-only miners: metrics, verdicts, loop log, memo' },
    { title: 'Promote', detail: 'One writer applies the tags, the cap and the eviction' },
  ],
}

const R = args.pluginRoot
const SINCE = args.since || 'the whole file (no ### Retrospective marker found)'

const MINE_SCHEMA = {
  type: 'object',
  additionalProperties: false,
  required: ['source', 'candidates'],
  properties: {
    source: { enum: ['metrics', 'verdicts', 'loop', 'memo'] },
    metrics_line: { type: 'string' },
    candidates: {
      type: 'array',
      items: {
        type: 'object',
        additionalProperties: false,
        required: ['pattern', 'looks_like', 'detect', 'prevent', 'tag', 'occurrences', 'attempts', 'evidence'],
        properties: {
          pattern: { type: 'string' },
          looks_like: { type: 'string' },
          detect: { type: 'string' },
          prevent: { type: 'string' },
          tag: { enum: ['CMD', 'CONV', 'FAIL', 'REVIEW', 'ASSUME'] },
          occurrences: { type: 'integer' },
          attempts: { type: 'integer' },
          // A lesson that cannot cite where it was seen cannot be returned.
          evidence: { type: 'array', minItems: 1, items: { type: 'string' } },
        },
      },
    },
  },
}

const MINERS = [
  {
    key: 'metrics',
    model: 'haiku',
    ask:
      'Run ' + R + '/scripts/loop-metrics.sh and put its first summary line VERBATIM in metrics_line. ' +
      'Never re-count by hand. Zeros while .do-it/progress.md clearly shows work is itself a candidate ' +
      '(blocks written off-format).',
  },
  {
    key: 'verdicts',
    model: 'sonnet',
    ask:
      'Read the "### Review —" blocks and "**Verdict:**" lines in .do-it/progress.md since ' + SINCE + ', ' +
      'plus any .do-it/changes/*/review-*.json sidecars. Candidates are complaints recurring ACROSS ' +
      'features, and tasks that kept blocking.',
  },
  {
    key: 'loop',
    model: 'haiku',
    ask:
      'Read .do-it/loop.log. Candidates are stall streaks and pause_keep clusters. Two stalls on one ' +
      'change is a candidate even if the breaker never fired.',
  },
  {
    key: 'memo',
    model: 'sonnet',
    ask:
      'Read .do-it/loop-memo.md "Tried & failed", plus "### Iteration" root causes and ' +
      '<!-- last_reject_reason --> markers in .do-it/progress.md.',
  },
]

phase('Mine')

const mined = await parallel(
  MINERS.map((m) => () =>
    agent(
      'READ-ONLY. You write no files and edit nothing — another agent owns every write this run.\n' +
      'Follow ' + R + '/references/briefs/retro-mine.md. Your source is "' + m.key + '".\n' +
      m.ask + '\n' +
      'Every candidate MUST cite evidence (change-id, date, or the log line) and an HONEST occurrences ' +
      'count. Do not decide admission — that is the promoter\'s job. Return the structured result only.',
      { label: 'mine:' + m.key, phase: 'Mine', schema: MINE_SCHEMA, model: m.model, effort: 'low' },
    ),
  ),
)

// ---- the edge: dedupe and rank in plain JS. No agent, zero tokens. ----
const norm = (s) => String(s).toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim()

const byPattern = new Map()
for (const r of mined.filter(Boolean)) {
  for (const c of r.candidates || []) {
    const k = norm(c.pattern)
    const prev = byPattern.get(k)
    byPattern.set(
      k,
      prev
        ? {
            ...prev,
            occurrences: prev.occurrences + c.occurrences,
            attempts: Math.max(prev.attempts, c.attempts),
            evidence: Array.from(new Set(prev.evidence.concat(c.evidence))),
            sources: Array.from(new Set(prev.sources.concat([r.source]))),
          }
        : { ...c, sources: [r.source] },
    )
  }
}

// A RANK, not a gate. The threshold is "(a) cost more than one attempt to
// discover, OR (b) applies to >=2 future tasks". Criterion (b) is a forward-
// looking judgment no count can answer, so `below` means only that the past-
// recurrence proxy for (a) did not fire. Encoding it as a filter here would
// suppress exactly the class the threshold most wants: a pattern seen once that
// obviously governs every future task.
const all = Array.from(byPattern.values()).map((c) => ({
  ...c,
  mechanical_proxy: c.attempts > 1 || c.occurrences >= 2 ? 'pass' : 'below',
}))

all.sort(
  (a, b) =>
    b.occurrences + b.sources.length + b.attempts -
    (a.occurrences + a.sources.length + a.attempts),
)

log(
  'mined ' + all.length + ' distinct patterns; ' +
  all.filter((c) => c.mechanical_proxy === 'pass').length +
  ' pass the past-recurrence proxy (a rank, not a filter)',
)

phase('Promote')

const metrics =
  mined.filter(Boolean).map((r) => r.metrics_line).filter(Boolean)[0] ||
  '(loop-metrics.sh unavailable)'

const report = await agent(
  'You are the ONLY writer in this run. Follow ' + R + '/references/briefs/retro-promote.md.\n' +
  'Date: ' + args.today + '    Change: ' + (args.changeId || 'manual') + '\n' +
  'Metrics line (verbatim, never re-count): ' + metrics + '\n\n' +
  'CANDIDATES — already deduped across sources and ranked, most-corroborated first.\n' +
  'mechanical_proxy "pass" = it already recurred, so criterion (a) is satisfied.\n' +
  'mechanical_proxy "below" = only the past-recurrence proxy for (a) did not fire. Admit it on\n' +
  'criterion (b) — applies to >=2 future tasks — whenever that holds, and name which criterion\n' +
  'you used in Watch next.\n' +
  JSON.stringify(all, null, 1) + '\n\n' +
  'Write: AGENTS.md (60-line cap by wc -l, fixed tags, consolidate then evict the least load-bearing), ' +
  'docs/concepts/lessons.md (one entry per PATTERN, stamped, linked from docs/index.md), ' +
  'prune promoted bullets from .do-it/loop-memo.md "Tried & failed", ' +
  'append the ### Retrospective block to .do-it/progress.md, and one line to docs/log.md.\n' +
  'Return the report block verbatim. Nothing above or below it.',
  { label: 'promote', phase: 'Promote', model: 'opus', effort: 'high' },
)

if (report) log(report)

return { patterns: all.length, promoted_report: report }
