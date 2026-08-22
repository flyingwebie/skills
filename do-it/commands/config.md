---
description: Review and safely upgrade .do-it/specs/_meta.json to the latest Do-it schema and flags.
argument-hint: "[--check|--yes]"
allowed-tools: Bash, Read, AskUserQuestion
---

# /do-it:config — upgrade the project contract

Use `${CLAUDE_PLUGIN_ROOT}/scripts/meta-config.sh`; it owns schema `0.7.0`, validation, aliases, defaults, backups, and atomic writes. Do not reconstruct the migration in prose or edit `_meta.json` directly.

## Arguments

- no args — inspect, show the proposed diff, ask once, then apply.
- `--check` — read-only; never prompt or write. Suitable for CI.
- `--yes` — inspect first, then apply without an interactive confirmation.

Reject unknown arguments and reject `--check --yes` together.

## Process

1. Find the project root containing `.do-it/specs/_meta.json`, starting at `$PWD` and walking upward.
2. If none exists, stop:

   ```text
   No .do-it/specs/_meta.json here. /do-it:config does not create projects; run /do-it:prd for a greenfield project or /do-it:map for a brownfield project.
   ```

3. Run:

   ```bash
   META_CONFIG="${CLAUDE_PLUGIN_ROOT}/scripts/meta-config.sh"
   "$META_CONFIG" inspect --root "$PROJECT_ROOT"
   ```

   Relay the complete report. Four things are blockers · invalid JSON · a non-object root · a missing required identity · an invalid field. Do not repair one with a regex, and do not guess a value. Name the exact fields to fix. Then stop, and run `/do-it:config` again once the project contract is valid.

4. Act by mode:
   - `--check`: stop after inspection. Current is success; drift or invalid state remains non-zero.
   - `--yes`: if inspection has no blockers, run `migrate --apply`.
   - no args: when drift exists, use `AskUserQuestion`: **Apply this config migration?** Options: Apply / Keep current. Only Apply runs `migrate --apply`.

5. After apply, run `validate --root "$PROJECT_ROOT"`, then report the new `spec_version` and backup path. A current config is a no-op and creates no backup.

## Tell the user this after any upgrade to 0.7.0

Say it in plain English. Never compress it — this warning is in the same class as a security finding (`references/voice.md` § Never compress).

> This project's config is now schema 0.7.0. An **older** Do-it build that reads it fails every
> `meta-config.sh resolve` call with exit code 8. That code means `future spec_version`, and the
> script refuses to downgrade. Two callers swallow that failure quietly. They do not stop:
>
> - `scripts/loop-guard.sh` loses `no_progress_limit`. It falls back to its hardcoded default of 3.
>   A project that configured a different stall breaker gets the default, and nothing says so.
> - `scripts/loop-guard.sh` also loses the F0-foundation detection, so "is the required UI foundation
>   archived?" stops being asked and the loop can report complete without it.
>
> The backup at `.do-it/migration-backup/` restores the earlier version when you need to go back.

## Safety

- Preserve existing `false`, `0`, empty values, custom commands/templates, and unknown fields.
- Never create `.do-it/` or `_meta.json` here.
- Never write before the script has shown the target diff.
- `--yes` is confirmation, not permission to bypass validation or ambiguous detection.
