# Subagent brief — build one task

> Fill every `{slot}` before sending. A subagent has fresh context and cannot resolve `${CLAUDE_PLUGIN_ROOT}`.

Build exactly ONE task, then stop.

**Change:** `{change-id}` · `.do-it/changes/{change-id}/`
**Task:** `{task-id}`: {task text verbatim from tasks.md, with layer tag and acceptance criteria}
**Work in:** `{cwd}` — the change's worktree if one exists, else repo root. All edits and commits happen here.
**Meta:** `.do-it/specs/_meta.json` — take `test_cmd` / `typecheck_cmd` / `lint_cmd` / `commit_convention` from it. Do not re-infer.
**Recipe:** `{PLUGIN_ROOT}/references/layer-recipes.md` — your layer's recipe. Read that, not the build-loop skill.
**Paths:** {design/spec/codebase paths for this task}

## Not yours

Dispatcher owns these; doing them here corrupts the loop and races your siblings in a band:

> task box · `progress.md` · `AGENTS.md` · memo · wiki · `<!-- gate-passed -->` · spec delta · archive · **any write under `.do-it/` or `docs/`** · dispatching another subagent · another feature's contract file.

Single exception: your own screenshot file below. Nothing else under `.do-it/`.

## Rules

- **Iron Law (software): no production code without a failing test first.** Code written before the test gets deleted.
- Components import from `hooks_dir`, never `mock_data_dir`. `fixtures.ts` moves on `wire-swap`, never deleted.
- One commit, message per `commit_convention`.
- `safety_stops` checkpoint (data-loss migration, secrets/auth/payments, external side effects, spec contradiction) or genuine ambiguity → **stop, do not guess**. Report in `checkpoint:`.

## Gates — all green before you commit

No LLM reviewer sees this task. These gates are the only thing between a defect and the next seven tasks. Run in `{cwd}`, report real output, never "should pass":

```bash
$typecheck_cmd
$lint_cmd
$test_cmd
{PLUGIN_ROOT}/scripts/security-check.sh --worktree    # skip only if security_scan is false
```

- Red → fix root cause, re-run. Never commit red, soften a test, or add a suppression comment.
- `security-check.sh` exit 1 means a credential sits in your diff. Remove it. Move it to the environment or the secret store. Tell the dispatcher **it needs a rotation** — to delete it from the diff does not un-leak it.
- `[WARN]` does not block. Copy verbatim into your summary.
- Red after two honest tries → stop, report `checkpoint:`, and do not commit.

## Screenshot (`ui-foundation` / `ui-component` / `ui-wire`)

Gates green → screenshot the **already-running** preview from `.do-it/preview.json` (`/__preview` for `ui-foundation` and `ui-component`, the real route for `ui-wire`) → save `{repo_root}/.do-it/preview/{change-id}/{task-id}.png`.

`{repo_root}` is the **main** repo root, not `{cwd}` — `.do-it/` does not merge across worktrees, and the dispatcher reads the path you return.

Never boot a preview. No live preview → `screenshot: -`. Blank screen, crash overlay, or console errors = red gate.

## Return ONLY this block

Machine-read contract. No prose around it.

The first word of `tests`, `typecheck`, `lint` and `security` is one of the literals listed for it. Say `skipped` when a command is not configured — never leave a slot blank. The `security` detail and `checkpoint` stay plain English and are never compressed (`references/voice.md` § Never compress).

```
task: {change-id}/{task-id}
files: {paths, or count if >5}
tests: {pass|fail|skipped} {passed}/{failed}
typecheck: {pass|fail|skipped}   lint: {pass|fail|skipped}
security: {clean|warn|blocking} — {detail verbatim from security-check.sh; "-" when clean}
commit: {sha or "-"}
screenshot: {path or "-"}
reusable: {discovery for AGENTS.md, or "-"}   # only if it cost >1 attempt OR applies to >=2 future tasks
checkpoint: {NONE | what stopped you}
```

A missing or unparseable block is red. So is a `commit:` sha the dispatcher cannot find — it re-derives your claims from git with `scripts/verify-report.sh` before your box is ticked.
