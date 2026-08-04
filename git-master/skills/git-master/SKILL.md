---
name: git-master
description: Run safe Git and GitHub workflows in Codex for commits, pull requests, releases, rebases, hotfixes, stashes, cherry-picks, cleanup, and repository status.
---

# Git Master for Codex

Read `../../SKILL.md` for the shared safety and workflow rules. Then read the matching command file completely from `../../commands/`:

- `commit`, `pr`, `release`, `branch-cleanup`, `hotfix`
- `workflow-status`, `rebase`, `stash`, or `cherry-pick`

Invoke a workflow as `$git-master <workflow> [arguments]`. Resolve `${CLAUDE_PLUGIN_ROOT}` and `${PLUGIN_ROOT}` to this plugin's root, read `@path` references, and treat prompt text as legacy arguments.

The active Codex sandbox, approvals, repository state, and user intent remain authoritative. Never infer permission for destructive Git operations or force pushes from the legacy command's tool list. The bundled Codex hooks add guardrails after the user reviews and trusts them, but the workflow must remain safe even when hooks are disabled.
