// do-it/workflows/probe.js — the smallest legal workflow.
//
// Answers one question before any real workflow ships on a host: will the
// Workflow tool load a script from an absolute path OUTSIDE the project root?
// A plugin lives in ~/.claude/plugins/…, never in the user's repo, so every
// do-it workflow depends on that being true.
//
// Run:  Workflow({ scriptPath: "<PLUGIN_ROOT>/workflows/probe.js",
//                  args: { pluginRoot: "<PLUGIN_ROOT>" } })
//
// Pass  = the run completes, PROBE-OK comes back, and args.pluginRoot round-trips.
// Fail  = the tool refuses the path. Then nothing in workflows/ ships on this
//         host and every command stays on the Task path. That is a supported
//         outcome, not a broken install.

export const meta = {
  name: 'do-it-probe',
  description: 'Verify a plugin-shipped scriptPath outside the project root is readable by the Workflow tool.',
  phases: [{ title: 'Probe', detail: 'One trivial agent proves the script loaded and ran' }],
}

log('do-it probe: script loaded from scriptPath')

phase('Probe')

const reply = await agent(
  'Reply with exactly: PROBE-OK\nThen run `pwd` with Bash and add its output on a second line. Nothing else.',
  { label: 'probe', phase: 'Probe', model: 'haiku' },
)

log('do-it probe: agent returned ' + (reply === null ? 'null' : 'a value'))

return {
  ok: reply !== null,
  reply,
  plugin_root_round_tripped: args !== undefined && args !== null && typeof args === 'object' && 'pluginRoot' in args,
  args_seen: args === undefined ? 'undefined' : args,
}
