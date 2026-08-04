# 🌿 git-master

**Best-practice git workflow for feature-branch development on GitHub**

Gitmoji + Conventional Commits · PR automation · semver releases · branch hygiene · safety hooks

[![Version](https://img.shields.io/badge/version-1.1.1-3F7EE0?style=flat-square)](./.claude-plugin/plugin.json)
[![Type](https://img.shields.io/badge/type-plugin-8A4FFF?style=flat-square)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Commands](https://img.shields.io/badge/commands-9-16A34A?style=flat-square)](#-commands)
[![Hooks](https://img.shields.io/badge/hooks-3-EA580C?style=flat-square)](#%EF%B8%8F-safety-hooks)
[![Convention](https://img.shields.io/badge/commits-gitmoji%20%2B%20conventional-F59E0B?style=flat-square)](#%EF%B8%8F-commit-format)
[![Author](https://img.shields.io/badge/by-Flying%20Web%20Solutions-0EA5E9?style=flat-square)](https://flyingweb.ie)

> **Codex CLI:** invoke `$git-master <commit|pr|release|branch-cleanup|hotfix|workflow-status|rebase|stash|cherry-pick>`. Claude Code keeps `/git-master:<workflow>`. Review and trust the bundled safety hooks with `/hooks`.

---

## 🧭 What it does

git-master turns "I finished the code" into a clean, reviewable, releasable history — without you memorising conventions. It ships **9 command-style workflows**, **2 reference skills**, and **safety hooks that block destructive git operations before they run**.

```mermaid
flowchart LR
    A["🌱 main"] -->|"/commit"| B["feature/branch"]
    B -->|"/rebase"| C["up to date"]
    C -->|"/pr"| D["🔍 Pull Request"]
    D -->|"squash merge"| A
    A -->|"/release"| E["🏷️ v1.2.0 + changelog"]
    A -->|"/branch-cleanup"| F["🧹 pruned branches"]
    A -.->|"urgent"| G["/hotfix"]
    G -.-> D
```

---

## 📋 Commands

| Command | Does | Args |
|---|---|---|
| 📝 `/git-master:commit` | Stage and commit with Gitmoji + Conventional Commits | `[files] [--amend]` |
| 🔀 `/git-master:pr` | Create or review pull requests via `gh` CLI | `[create\|review] [pr-number]` |
| 🏷️ `/git-master:release` | Semver release with auto-grouped changelog | `[--dry-run] [--patch\|--minor\|--major]` |
| 🧹 `/git-master:branch-cleanup` | Audit and prune merged/stale branches | `[base-branch]` |
| 🚑 `/git-master:hotfix` | Branch from main → fix → PR, in one flow | `<description>` |
| 📊 `/git-master:workflow-status` | Current git state at a glance | — |
| 🔁 `/git-master:rebase` | Rebase with safety checks + conflict guidance | `[branch] [--interactive]` |
| 📦 `/git-master:stash` | Smart stash management | `[save\|list\|apply\|pop] [message]` |
| 🍒 `/git-master:cherry-pick` | Guided cherry-pick with conflict help | `<commit-hash> [--no-commit]` |

---

## 🛡️ Safety hooks

Three hooks wire into the Claude Code lifecycle. The **PreToolUse** guard runs *before* any Bash command and refuses the dangerous ones outright.

| Hook | Event | Behaviour |
|---|---|---|
| 📖 `session-context.md` | `SessionStart` | Injects the command table + active rules into context |
| 🚫 `pre-tool-use-guard.sh` | `PreToolUse` (Bash) | Blocks destructive git operations |
| ✅ `post-tool-use-commit-check.sh` | `PostToolUse` (Bash) | Validates commit messages against the format |

### Blocked by the guard

| ❌ Blocked | ✅ Use instead |
|---|---|
| `git push --force` | `git push --force-with-lease` |
| `git reset --hard` | `git reset --soft` / `--mixed` |
| `git clean -f` | `git clean -n` first (preview) |
| `git branch -D main\|master\|develop` | — protected branches |
| Direct push to `main`/`master` | Open a PR |

> [!IMPORTANT]
> The guard is a *safety net*, not a permission system. It prevents accidents; it does not sandbox git.

---

## ✍️ Commit format

```
<emoji> <type>(<scope>): <subject>

<body>          ← optional, wrap at 72 chars, explain WHY
<footer>        ← optional (BREAKING CHANGE:, ticket refs)
```

### Golden rules

1. **Subject** — imperative mood, no period, ≤ 72 chars including emoji
2. **Body** — explains *why*; the diff already shows the *what*
3. **One logical change per commit** — if you write "and", split it
4. **Never commit** generated files, secrets, or large binaries

### Gitmoji reference

| Emoji | Type | When |
|:--:|---|---|
| ✨ | `feat` | New feature |
| 🐛 | `fix` | Bug fix |
| 📝 | `docs` | Documentation |
| 💄 | `style` | UI/style changes |
| ♻️ | `refactor` | Neither fixes nor adds |
| ⚡ | `perf` | Performance |
| ✅ | `test` | Tests |
| 🔧 | `chore` | Build, tooling, config |
| 🚀 | `ci` | CI/CD |
| ⬆️ | `deps` | Dependency upgrades |
| 🔒 | `security` | Security fix |
| 🗑️ | `remove` | Removing code/files |
| 🚨 | `breaking` | Breaking change (+ footer) |

Full list: [`references/gitmoji-map.md`](./references/gitmoji-map.md)

### Example commits

```
✨ feat(auth): add JWT refresh token rotation

Tokens now rotate on each refresh request to prevent replay attacks.
Expired refresh tokens invalidate the entire token family.

Refs: PROJ-456
```

```
🚨 feat(api)!: change pagination from offset to cursor-based

BREAKING CHANGE: All list endpoints now require `cursor` param instead
of `page`. Offset-based pagination is removed.

Migration guide: docs/migration/v3-pagination.md
```

---

## 🌿 Branch naming

```
<type>/<ticket-or-short-description>
```

| Type | Purpose | Example |
|---|---|---|
| `feature/` | New functionality | `feature/user-auth` |
| `fix/` | Bug fix | `fix/login-redirect-loop` |
| `hotfix/` | Urgent production fix | `hotfix/payment-crash` |
| `chore/` | Maintenance, deps, config | `chore/upgrade-node-20` |
| `docs/` | Documentation only | `docs/api-endpoint-guide` |
| `refactor/` | Restructuring, no behaviour change | `refactor/extract-auth-module` |
| `test/` | Adding or fixing tests | `test/payment-edge-cases` |
| `release/` | Release preparation | `release/v2.4.0` |

kebab-case · 3–5 words after the prefix · never work directly on `main`

---

## 🏷️ Releases

`/git-master:release` wraps [`scripts/release.sh`](./scripts/release.sh), which reads Gitmoji commits since the last tag, groups them into a changelog, and creates the tag + GitHub release.

```bash
./release.sh              # auto-detect the bump from commit types
./release.sh --patch      # force patch
./release.sh --minor      # force minor
./release.sh --major      # force major
./release.sh --dry-run    # preview, create nothing
./release.sh --pre alpha  # pre-release → v1.3.0-alpha.1
```

**Preflight** — must be a git repo, `gh` authenticated, on `main`/`master`, clean working tree, pulled.

---

## 🚀 Install

```bash
# One-time: register the marketplace
claude plugin marketplace add flyingwebie/skills

# Install
claude plugin install git-master

# Or project-scoped
claude plugin install git-master --scope project
```

Single session, no install:

```bash
claude --plugin-dir /path/to/skills/git-master
```

### Requirements

| Need | Why |
|---|---|
| `git` | Everything |
| [`gh`](https://cli.github.com) (authenticated) | `/pr`, `/release` |
| `bash` | Hooks and scripts |

---

## 📚 Skills

Both skills are plain `SKILL.md` files — they work in Claude Code, Gemini CLI, and OpenAI Codex CLI.

| Skill | Contents |
|---|---|
| [`git-workflow`](./skills/git-workflow/SKILL.md) | 12-section reference: safety levels, branch naming, commits, feature flow, PRs, merging, worktrees, tagging, hygiene, rebasing, cherry-picking |
| [`commit-conventions`](./skills/commit-conventions/SKILL.md) | Message format, gitmoji decision guide, scopes, validation rules |

---

## 🗂️ Structure

```
git-master/
├── .claude-plugin/
│   └── plugin.json                      # manifest
├── commands/                            # 9 slash commands
│   ├── commit.md  pr.md  release.md
│   ├── branch-cleanup.md  hotfix.md
│   ├── rebase.md  stash.md
│   ├── cherry-pick.md  workflow-status.md
├── hooks/
│   ├── hooks.json                       # SessionStart · PreToolUse · PostToolUse
│   ├── pre-tool-use-guard.sh            # blocks destructive git
│   └── post-tool-use-commit-check.sh    # validates commit messages
├── scripts/
│   ├── release.sh                       # semver + changelog + gh release
│   ├── branch_cleanup.sh
│   └── validate_commit.sh
├── skills/
│   ├── git-workflow/SKILL.md
│   └── commit-conventions/SKILL.md
├── references/
│   └── gitmoji-map.md
├── templates/
│   └── session-context.md
└── SKILL.md
```

---

Part of [**FWS Skills & Plugins**](../README.md) · built by [Flying Web Solutions](https://flyingweb.ie)
